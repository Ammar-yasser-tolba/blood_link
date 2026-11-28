import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'app_prefs.dart';

/// Firebase Auth wrapper. Accounts use REAL emails + password; the mobile
/// number stays a profile field stored on the `users` document.
///
/// Methods return `null` on success or a Firebase error CODE string
/// (`email-already-in-use`, `wrong-password`, ...) on failure — screens
/// translate codes through `authErrorText` in `app_strings.dart`.
class AuthService {
  AuthService._();

  static FirebaseAuth get _auth => FirebaseAuth.instance;

  static User? get currentUser => _auth.currentUser;
  static bool get isSignedIn => _auth.currentUser != null;

  /// Stream of auth state changes — drives splash/login routing.
  static Stream<User?> authStateChanges() => _auth.authStateChanges();

  /// Creates the Firebase account with the real email, then sends the
  /// verification email. Returns null on success, error code otherwise.
  static Future<String?> signUp({
    required String name,
    required String email,
    required String mobile,
    required String password,
  }) async {
    try {
      final UserCredential cred = await _auth
          .createUserWithEmailAndPassword(email: email, password: password);
      if (name.trim().isNotEmpty) {
        await cred.user?.updateDisplayName(name.trim());
      }
      await sendVerificationEmail();
      return null;
    } on FirebaseAuthException catch (e) {
      return e.code;
    } catch (e) {
      debugPrint('signUp failed: $e');
      return 'unknown';
    }
  }

  /// Email + password sign-in. Does NOT require email verification so demo
  /// and existing accounts keep working.
  static Future<String?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return null;
    } on FirebaseAuthException catch (e) {
      return e.code;
    } catch (e) {
      debugPrint('signIn failed: $e');
      return 'unknown';
    }
  }

  static Future<String?> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return null;
    } on FirebaseAuthException catch (e) {
      return e.code;
    } catch (e) {
      debugPrint('sendPasswordReset failed: $e');
      return 'unknown';
    }
  }

  /// (Re)sends the Firebase email-verification link to the current user.
  static Future<String?> sendVerificationEmail() async {
    try {
      await _auth.currentUser?.sendEmailVerification();
      return null;
    } on FirebaseAuthException catch (e) {
      return e.code;
    } catch (e) {
      debugPrint('sendVerificationEmail failed: $e');
      return 'unknown';
    }
  }

  /// Reloads the current user from Firebase and returns the fresh
  /// `emailVerified` flag (null when there is no signed-in user).
  static Future<bool?> reloadEmailVerified() async {
    final User? user = _auth.currentUser;
    if (user == null) return null;
    try {
      await user.reload();
      return user.emailVerified;
    } catch (e) {
      debugPrint('reloadEmailVerified failed: $e');
      return user.emailVerified;
    }
  }

  /// Deletes the Firebase account (caller deletes Firestore data first).
  /// Replaced by the re-authenticated flow in the delete-account item.
  static Future<void> deleteAccount() async {
    try {
      await _auth.currentUser?.delete();
    } catch (e) {
      debugPrint('deleteAccount auth error: $e');
    }
    await signOut();
  }

  static Future<void> signOut() async {
    await _auth.signOut();
    await AppPrefs.setLoggedIn(false);
    await AppPrefs.clearProfileCache();
  }
}
