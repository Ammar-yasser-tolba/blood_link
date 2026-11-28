import 'dart:convert';

import 'package:flutter/foundation.dart';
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
  static const _kNotify = 'settings_notifications';
  static const _kProfileCache = 'profile_cache';
  static const _kRecentIds = 'recently_viewed_ids';
  static const _kRating = 'app_rating';

  static SharedPreferences? _prefs;

  /// Live mirror of the notifications toggle — lets the UI react the moment
  /// the user flips it without a restart.
  static final ValueNotifier<bool> notificationsEnabledListenable =
      ValueNotifier<bool>(true);

  static Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
    notificationsEnabledListenable.value = notificationsEnabled;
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

  // ---- Settings toggles ----
  static bool get notificationsEnabled =>
      _prefs?.getBool(_kNotify) ?? true;
  static Future<void> setNotificationsEnabled(bool value) {
    notificationsEnabledListenable.value = value;
    return _prefs?.setBool(_kNotify, value) ?? Future.value();
  }

  // ---- Cached profile (instant start before Firestore responds) ----
  static Map<String, dynamic>? get profileCache {
    final String? raw = _prefs?.getString(_kProfileCache);
    if (raw == null) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  static Future<void> setProfileCache(Map<String, dynamic> profile) =>
      _prefs?.setString(_kProfileCache, jsonEncode(profile)) ??
      Future.value();

  static Future<void> clearProfileCache() =>
      _prefs?.remove(_kProfileCache) ?? Future.value();

  // ---- Recently viewed request ids (Post Details) ----
  static List<String> get recentlyViewedIds =>
      (_prefs?.getStringList(_kRecentIds) ?? const <String>[]).reversed.toList();

  static Future<void> addRecentlyViewedId(String id) {
    final List<String> ids = recentlyViewedIds..remove(id);
    ids.insert(0, id);
    if (ids.length > 10) ids.removeRange(10, ids.length);
    return _prefs?.setStringList(_kRecentIds, ids) ?? Future.value();
  }

  /// Removes a request id (e.g. when the request is deleted).
  static Future<void> removeRecentlyViewedId(String id) {
    final List<String> ids = recentlyViewedIds..remove(id);
    return _prefs?.setStringList(_kRecentIds, ids.reversed.toList()) ??
        Future.value();
  }

  static Future<void> clearRecentlyViewed() =>
      _prefs?.remove(_kRecentIds) ?? Future.value();

  // ---- Rate Us ----
  static int? get rating => _prefs?.getInt(_kRating);
  static Future<void> setRating(int value) =>
      _prefs?.setInt(_kRating, value) ?? Future.value();
}
