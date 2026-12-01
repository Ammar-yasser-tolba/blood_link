import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';

import '../../../notifications/data/services/app_prefs.dart';
import '../services/auth_service.dart';

/// Auth state facade backed by Firebase Auth.
///
/// `isLoggedIn` reflects the real Firebase user (restored from disk by the
/// SDK on startup) OR the persisted flag for the brief window before the
/// first auth-state event arrives. All writes go through [AuthService].
class AuthSession {
  AuthSession._();

  static bool _restoredSession = false;
  static StreamSubscription<User?>? _authSub;

  /// Keeps [_restoredSession] honest: when Firebase reports NO user
  /// (token revoked, account deleted on another device, sign-out in a
  /// different isolate), the persisted flag must not keep reporting
  /// logged-in. Lazily subscribed on first [isLoggedIn] read.
  static void _ensureAuthSync() {
    _authSub ??= FirebaseAuth.instance.authStateChanges().listen(
      (User? user) {
        if (user == null) {
          _restoredSession = false;
          // The persisted flag must not keep reporting logged-in when
          // Firebase says there is no user — otherwise a revoked-token
          // session stays "logged in" forever via AppPrefs.loggedIn.
          unawaited(AppPrefs.setLoggedIn(false));
        }
      },
      onError: (_) {},
    );
  }

  static bool get isLoggedIn {
    _ensureAuthSync();
    // AppPrefs.loggedIn mirrors the last known auth state — consulting it
    // closes the restore window where the SDK has not emitted its first
    // auth-state event yet and currentUser is still null.
    return AuthService.isSignedIn ||
        (FirebaseAuth.instance.currentUser != null) ||
        _restoredSession ||
        AppPrefs.loggedIn;
  }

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
      _restoredSession = true;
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
      _restoredSession = true;
      await AppPrefs.setLoggedIn(true);
    }
    return error;
  }

  /// Google sign-in — same session flags as email sign-in on success.
  static Future<String?> signInWithGoogle() async {
    final String? error = await AuthService.signInWithGoogle();
    if (error == null) {
      _restoredSession = true;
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
      _restoredSession = false;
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
