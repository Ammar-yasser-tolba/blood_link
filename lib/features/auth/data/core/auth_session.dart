import 'package:firebase_auth/firebase_auth.dart';

import '../../../notifications/data/services/app_prefs.dart';
import '../services/auth_service.dart';

/// Auth state facade backed by Firebase Auth.
///
/// Auth state is restored from disk by the Firebase SDK on startup.
/// All writes go through [AuthService].
class AuthSession {
  AuthSession._();

  /// The signed-in account's real email (null when signed out).
  static String? get currentEmail =>
      FirebaseAuth.instance.currentUser?.email;

  /// Stream of auth state — screens that need to react subscribe to this.
  static Stream<User?> authStateChanges() => AuthService.authStateChanges();

  static Future<String?> signIn({
    required String email,
    required String password,
  }) async {
    final String? error = await AuthService.signIn(
      email: email,
      password: password,
    );
    if (error == null) {
      await AppPrefs.setLoggedIn(true);
    }
    return error;
  }

  static Future<String?> signUp({
    required String name,
    required String email,
    required String mobile,
    required String password,
  }) async {
    final String? error = await AuthService.signUp(
      name: name,
      email: email,
      mobile: mobile,
      password: password,
    );
    if (error == null) {
      await AppPrefs.setLoggedIn(true);
    }
    return error;
  }

  /// Google sign-in — same session flags as email sign-in on success.
  static Future<String?> signInWithGoogle() async {
    final String? error = await AuthService.signInWithGoogle();
    if (error == null) {
      await AppPrefs.setLoggedIn(true);
    }
    return error;
  }

  static bool _signingOut = false;

  static Future<void> signOut() async {
    // Re-entrancy guard: a double-tap on Logout fired signOut (and the
    // follow-up navigation reset) twice.
    if (_signingOut) return;
    _signingOut = true;
    try {
      await AuthService.signOut();
      // Don't rely solely on the authStateChanges listener: if its event
      // is delayed or errors (onError swallows it), AppPrefs.loggedIn
      // would keep reporting logged-in. Clear the persisted flag now —
      // a subsequent null-user event just re-confirms it.
      await AppPrefs.setLoggedIn(false);
    } finally {
      _signingOut = false;
    }
  }
}
