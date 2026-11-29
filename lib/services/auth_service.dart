import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'app_prefs.dart';
import 'user_service.dart';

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

  /// Google sign-in (google_sign_in v7 / Credential Manager on Android).
  /// Returns null on success, `'cancelled'` when the user dismisses the
  /// account sheet, or an error code string otherwise.
  static Future<String?> signInWithGoogle() async {
    try {
      await GoogleSignIn.instance.initialize();
      final GoogleSignInAccount account =
          await GoogleSignIn.instance.authenticate();
      final String? idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) return 'unknown';
      await _auth.signInWithCredential(
        GoogleAuthProvider.credential(idToken: idToken),
      );
      return null;
    } on GoogleSignInException catch (e) {
      return e.code == GoogleSignInExceptionCode.canceled
          ? 'cancelled'
          : 'google-${e.code.name}';
    } on FirebaseAuthException catch (e) {
      return e.code;
    } catch (e) {
      debugPrint('signInWithGoogle failed: $e');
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

  /// True when the signed-in account has an email+password provider —
  /// Google-only accounts have no password and need different flows.
  static bool get hasPasswordProvider {
    final User? user = _auth.currentUser;
    if (user == null) return false;
    return user.providerData
        .any((UserInfo p) => p.providerId == 'password');
  }

  /// Fresh Google ID token for re-authentication (account deletion and
  /// setting a first password on a Google-only account).
  static Future<String?> _googleIdToken() async {
    try {
      await GoogleSignIn.instance.initialize();
      final GoogleSignInAccount account =
          await GoogleSignIn.instance.authenticate();
      final String? idToken = account.authentication.idToken;
      return (idToken == null || idToken.isEmpty) ? null : idToken;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      debugPrint('_googleIdToken failed: $e');
      return null;
    } catch (e) {
      debugPrint('_googleIdToken failed: $e');
      return null;
    }
  }

  /// Re-authenticates the current Google-only user with a fresh Google
  /// credential. Returns null on success, an error code otherwise.
  static Future<String?> _reauthenticateGoogle() async {
    final User? user = _auth.currentUser;
    if (user == null) return 'unknown';
    final String? idToken = await _googleIdToken();
    if (idToken == null) return 'cancelled';
    try {
      await user.reauthenticateWithCredential(
        GoogleAuthProvider.credential(idToken: idToken),
      );
      return null;
    } on FirebaseAuthException catch (e) {
      return e.code;
    } catch (e) {
      debugPrint('google reauth failed: $e');
      return 'unknown';
    }
  }

  /// Sets a password on a Google-only account (they have none). Re-auths
  /// with Google first when Firebase demands a recent login.
  static Future<String?> setPassword(String newPassword) async {
    final User? user = _auth.currentUser;
    if (user == null) return 'unknown';
    try {
      await user.updatePassword(newPassword);
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        final String? reauth = await _reauthenticateGoogle();
        if (reauth != null) return reauth;
        try {
          await user.updatePassword(newPassword);
          return null;
        } on FirebaseAuthException catch (e2) {
          return e2.code;
        }
      }
      return e.code;
    } catch (e) {
      debugPrint('setPassword failed: $e');
      return 'unknown';
    }
  }

  /// Deletes a Google-only account: re-authenticates with a fresh Google
  /// credential, runs the same cleanup as [deleteAccountWithPassword],
  /// then deletes the auth account.
  static Future<String?> deleteAccountWithGoogle() async {
    final User? user = _auth.currentUser;
    if (user == null) return 'unknown';
    final String? reauth = await _reauthenticateGoogle();
    if (reauth != null) return reauth == 'cancelled' ? 'cancelled' : reauth;
    return _deleteAccount(user);
  }

  /// Shared post-reauthentication deletion: Storage avatar, user doc,
  /// owned requests/donors, then the auth account itself.
  static Future<String?> _deleteAccount(User user) async {
    final String uid = user.uid;
    await _deleteAvatar(uid);
    await UserService.deleteUserDoc();
    await _deleteOwnedContent(uid);
    try {
      await user.delete();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        // Fresh Google credential covers Google-only accounts; password
        // accounts retry through the password path instead.
        final String? retry = await _reauthenticateGoogle();
        if (retry != null) {
          debugPrint('delete retry reauth failed: $retry');
          return 'delete-failed';
        }
        try {
          await _auth.currentUser?.delete();
        } catch (e2) {
          debugPrint('delete retry failed: $e2');
          return 'delete-failed';
        }
      } else {
        debugPrint('user.delete failed: ${e.code}');
        return 'delete-failed';
      }
    } catch (e) {
      debugPrint('user.delete failed: $e');
      return 'delete-failed';
    }
    await signOut();
    return null;
  }

  /// Deletes the Firebase account (caller deletes Firestore data first).
  static Future<void> deleteAccount() async {
    try {
      await _auth.currentUser?.delete();
    } catch (e) {
      debugPrint('deleteAccount auth error: $e');
    }
    await signOut();
  }

  /// Full account deletion, ordered so no half-deleted state remains:
  ///
  /// 1. Re-authenticate with EmailAuthCredential(email, password) — on
  ///    failure nothing is touched and the error code is returned.
  /// 2. Best-effort delete of the Storage avatar, the `users` doc, and the
  ///    user's own `requests`/`donors` docs.
  /// 3. `currentUser.delete()`; on `requires-recent-login` we sign in once
  ///    more with the same credentials and retry exactly once.
  /// 4. Only after the auth account is gone do we sign out.
  ///
  /// Returns null on success, an error code/message otherwise.
  static Future<String?> deleteAccountWithPassword(String password) async {
    final User? user = _auth.currentUser;
    final String? email = user?.email;
    if (user == null || email == null) return 'unknown';

    try {
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: email, password: password),
      );
    } on FirebaseAuthException catch (e) {
      return e.code; // wrong-password etc. — nothing was deleted
    } catch (e) {
      debugPrint('reauthenticate failed: $e');
      return 'unknown';
    }

    final String uid = user.uid;

    // 2. Firestore + Storage cleanup (best effort).
    await _deleteAvatar(uid);
    await UserService.deleteUserDoc();
    await _deleteOwnedContent(uid);

    // 3. Auth account deletion with one requires-recent-login retry.
    try {
      await user.delete();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        try {
          await _auth.signInWithEmailAndPassword(
            email: email,
            password: password,
          );
          await _auth.currentUser?.delete();
        } catch (e2) {
          debugPrint('delete retry failed: $e2');
          return 'delete-failed';
        }
      } else {
        debugPrint('user.delete failed: ${e.code}');
        return 'delete-failed';
      }
    } catch (e) {
      debugPrint('user.delete failed: $e');
      return 'delete-failed';
    }

    // 4. Auth account is gone — sign out locally.
    await signOut();
    return null;
  }

  /// Changes the signed-in user's password: re-authenticates with the
  /// current password first (wrong password -> nothing changes), then
  /// `updatePassword`. On `requires-recent-login` the re-auth is retried
  /// once before giving up. Returns null on success, error code otherwise.
  static Future<String?> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final User? user = _auth.currentUser;
    final String? email = user?.email;
    if (user == null || email == null) return 'unknown';

    Future<void> reauth() => user.reauthenticateWithCredential(
          EmailAuthProvider.credential(
            email: email,
            password: currentPassword,
          ),
        );

    try {
      await reauth();
    } on FirebaseAuthException catch (e) {
      return e.code; // wrong-password etc. — nothing changed
    } catch (e) {
      debugPrint('changePassword reauth failed: $e');
      return 'unknown';
    }

    try {
      await user.updatePassword(newPassword);
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        try {
          await reauth();
          await user.updatePassword(newPassword);
          return null;
        } on FirebaseAuthException catch (e2) {
          return e2.code;
        } catch (e2) {
          debugPrint('changePassword retry failed: $e2');
          return 'unknown';
        }
      }
      return e.code;
    } catch (e) {
      debugPrint('changePassword failed: $e');
      return 'unknown';
    }
  }

  static Future<void> _deleteAvatar(String uid) async {
    try {
      await FirebaseStorage.instance
          .ref('users/$uid/avatar.jpg')
          .delete();
    } catch (_) {
      // No avatar uploaded — fine.
    }
  }

  /// Best-effort removal of the deleted user's own requests and donors so
  /// their content does not linger in public lists.
  static Future<void> _deleteOwnedContent(String uid) async {
    final FirebaseFirestore db = FirebaseFirestore.instance;
    for (final String collection in <String>['requests', 'donors']) {
      try {
        final QuerySnapshot<Map<String, dynamic>> snap = await db
            .collection(collection)
            .where('ownerId', isEqualTo: uid)
            .get();
        final WriteBatch batch = db.batch();
        for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
            in snap.docs) {
          batch.delete(doc.reference);
        }
        await batch.commit();
      } catch (e) {
        debugPrint('cleanup $collection failed: $e');
      }
    }
  }

  static Future<void> signOut() async {
    await _auth.signOut();
    await AppPrefs.setLoggedIn(false);
    await AppPrefs.clearProfileCache();
  }
}
