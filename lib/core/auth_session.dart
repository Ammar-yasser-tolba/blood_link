import '../services/app_prefs.dart';

/// Minimal local auth state for the current app session.
///
/// No backend is wired yet. Once the form validators accept the entered
/// credentials, this class holds the signed-in identity so Splash can choose
/// Home instead of Onboarding/Login. The logged-in flag is persisted through
/// [AppPrefs] so it survives app restarts.
class AuthSession {
  AuthSession._();

  static String? _currentName;
  static String? _currentMobile;
  static bool _restoredSession = false;

  /// Call once after [AppPrefs.init] to restore the persisted session flag.
  static void restore() {
    _restoredSession = AppPrefs.loggedIn;
  }

  static bool get isLoggedIn => _currentMobile != null || _restoredSession;
  static String? get currentName => _currentName;
  static String? get currentMobile => _currentMobile;

  /// Establishes a local session after the login form has been validated.
  static bool signIn({required String mobile, required String password}) {
    final cleanedMobile = mobile.trim();
    if (cleanedMobile.isEmpty || password.isEmpty) return false;

    _currentMobile = cleanedMobile;
    _restoredSession = true;
    AppPrefs.setLoggedIn(true);
    return true;
  }

  /// Establishes a local session after the sign-up form has been validated.
  static bool signUp({
    required String name,
    required String mobile,
    required String password,
  }) {
    final cleanedName = name.trim();
    final cleanedMobile = mobile.trim();
    if (cleanedName.isEmpty || cleanedMobile.isEmpty || password.isEmpty) {
      return false;
    }

    _currentName = cleanedName;
    _currentMobile = cleanedMobile;
    _restoredSession = true;
    AppPrefs.setLoggedIn(true);
    return true;
  }

  static void signOut() {
    _currentName = null;
    _currentMobile = null;
    _restoredSession = false;
    AppPrefs.setLoggedIn(false);
  }
}
