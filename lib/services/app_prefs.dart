import 'package:shared_preferences/shared_preferences.dart';

/// Single place for all SharedPreferences access in the app.
///
/// Call [init] once in main() before runApp. All reads are synchronous
/// getters backed by the cached instance; writes are fire-and-forget.
class AppPrefs {
  AppPrefs._();

  static const _kLanguage = 'app_language';
  static const _kOnboardingSeen = 'onboarding_seen';
  static const _kCountry = 'selected_country';
  static const _kCity = 'selected_city';
  static const _kLoggedIn = 'auth_logged_in';

  static SharedPreferences? _prefs;

  static Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  // ---- Language ----
  static String? get language => _prefs?.getString(_kLanguage);
  static Future<void> setLanguage(String code) =>
      _prefs?.setString(_kLanguage, code) ?? Future.value();

  // ---- Onboarding ----
  static bool get onboardingSeen => _prefs?.getBool(_kOnboardingSeen) ?? false;
  static Future<void> markOnboardingSeen() =>
      _prefs?.setBool(_kOnboardingSeen, true) ?? Future.value();

  // ---- Country / City ----
  static String? get country => _prefs?.getString(_kCountry);
  static String? get city => _prefs?.getString(_kCity);
  static Future<void> setCountry(String value) =>
      _prefs?.setString(_kCountry, value) ?? Future.value();
  static Future<void> setCity(String value) =>
      _prefs?.setString(_kCity, value) ?? Future.value();

  // ---- Auth session ----
  static bool get loggedIn => _prefs?.getBool(_kLoggedIn) ?? false;
  static Future<void> setLoggedIn(bool value) =>
      _prefs?.setBool(_kLoggedIn, value) ?? Future.value();
}
