import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'app_prefs.dart';

/// Firebase Auth wrapper. Screens keep using mobile + password; every mobile
/// is mapped to a synthetic email `<mobile>@bloodlink.app` so Firebase
/// Email/Password auth can be used without changing the UI.
class AuthService {
  AuthService._();

  static FirebaseAuth get _auth => FirebaseAuth.instance;

  static String syntheticEmail(String mobile) =>
      '${mobile.trim()}@bloodlink.app';

  static User? get currentUser => _auth.currentUser;
  static bool get isSignedIn => _auth.currentUser != null;

  /// Stream of auth state changes — drives splash/login routing.
  static Stream<User?> authStateChanges() => _auth.authStateChanges();

  /// Creates the Firebase account. Returns null on success, error message
  /// otherwise.
  static Future<String?> signUp({
    required String name,
    required String mobile,
    required String password,
  }) async {
    try {
      await _auth.createUserWithEmailAndPassword(
        email: syntheticEmail(mobile),
        password: password,
      );
      return null;
    } on FirebaseAuthException catch (e) {
      return _message(e);
    } catch (e) {
      return 'Sign up failed. Please try again.';
    }
  }

  static Future<String?> signIn({
    required String mobile,
    required String password,
  }) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: syntheticEmail(mobile),
        password: password,
      );
      return null;
    } on FirebaseAuthException catch (e) {
      return _message(e);
    } catch (e) {
      return 'Login failed. Please try again.';
    }
  }

  static Future<String?> sendPasswordReset(String mobile) async {
    try {
      await _auth.sendPasswordResetEmail(email: syntheticEmail(mobile));
      return null;
    } on FirebaseAuthException catch (e) {
      return _message(e);
    } catch (e) {
      return 'Could not send reset email. Please try again.';
    }
  }

  static Future<void> signOut() async {
    await _auth.signOut();
    await AppPrefs.setLoggedIn(false);
    await AppPrefs.clearProfileCache();
  }

  /// Best-effort account deletion: deletes the Firestore user doc first
  /// (handled by caller via UserService), then the Firebase account. Never
  /// throws — failures are logged and we still sign out locally.
  static Future<void> deleteAccount() async {
    try {
      await _auth.currentUser?.delete();
    } catch (e) {
      debugPrint('deleteAccount auth error: $e');
      try {
        // May require recent login; sign out anyway so UI never hangs.
        await _auth.currentUser?.delete();
      } catch (_) {}
    }
    await signOut();
  }

  static String _message(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Wrong mobile number or password.';
      case 'email-already-in-use':
        return 'An account with this mobile number already exists.';
      case 'weak-password':
        return 'Password is too weak (min 6 characters).';
      case 'invalid-email':
        return 'Invalid mobile number.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      default:
        return e.message ?? 'Something went wrong. Please try again.';
    }
  }
}
