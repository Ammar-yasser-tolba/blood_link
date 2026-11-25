import 'package:firebase_auth/firebase_auth.dart';

import '../services/app_prefs.dart';
import '../services/auth_service.dart';

/// Auth state facade backed by Firebase Auth.
///
/// `isLoggedIn` reflects the real Firebase user (restored from disk by the
/// SDK on startup) OR the persisted flag for the brief window before the
/// first auth-state event arrives. All writes go through [AuthService].
class AuthSession {
  AuthSession._();

  static bool _restoredSession = false;

  /// Call once after [AppPrefs.init] + Firebase init.
  static void restore() {
    _restoredSession = AppPrefs.loggedIn;
  }

  static bool get isLoggedIn =>
      AuthService.isSignedIn ||
      (FirebaseAuth.instance.currentUser != null) ||
      _restoredSession;

  static String? get currentMobile => FirebaseAuth.instance.currentUser?.email
      ?.replaceAll('@bloodlink.app', '');

  static String? get currentName => null;

  /// Stream of auth state — screens that need to react subscribe to this.
  static Stream<User?> authStateChanges() => AuthService.authStateChanges();

  static Future<String?> signIn({
    required String mobile,
    required String password,
  }) async {
    final String? error = await AuthService.signIn(
      mobile: mobile,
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
    required String mobile,
    required String password,
  }) async {
    final String? error = await AuthService.signUp(
      name: name,
      mobile: mobile,
      password: password,
    );
    if (error == null) {
      _restoredSession = true;
      await AppPrefs.setLoggedIn(true);
    }
    return error;
  }

  static Future<void> signOut() async {
    _restoredSession = false;
    await AuthService.signOut();
  }
}
