import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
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
  static const _kTheme = 'app_theme';
  static const _kGovPromptShown = 'gov_prompt_shown';
  static const _kLeaderboardOptIn = 'leaderboard_opt_in';
  static const _kGuideSeen = 'guide_seen';
  static const _kAssistantAutoRead = 'assistant_auto_read';
  static const _kAssistantEnabled = 'assistant_enabled';
  static const _kVibrate = 'settings_vibrate';

  static SharedPreferences? _prefs;

  /// Live mirror of the notifications toggle — lets the UI react the moment
  /// the user flips it without a restart.
  static final ValueNotifier<bool> notificationsEnabledListenable =
      ValueNotifier<bool>(true);

  /// Live mirror of the assistant auto-read toggle (Phase 2/4).
  static final ValueNotifier<bool> assistantAutoReadListenable =
      ValueNotifier<bool>(false);

  /// Live mirror of the floating-assistant visibility toggle (Phase 3).
  static final ValueNotifier<bool> assistantEnabledListenable =
      ValueNotifier<bool>(true);

  static Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
    notificationsEnabledListenable.value = notificationsEnabled;
    assistantAutoReadListenable.value = assistantAutoRead;
    assistantEnabledListenable.value = assistantEnabled;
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
  static Future<void> clearCity() =>
      _prefs?.remove(_kCity) ?? Future.value();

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

  // ---- Generic raw string slot (JSON blobs like read-id sets) ----
  static String? rawString(String key) => _prefs?.getString(key);
  static Future<void> setRawString(String key, String value) =>
      _prefs?.setString(key, value) ?? Future.value();

  // ---- Leaderboard opt-in (default on; F6) ----
  static bool get leaderboardOptIn =>
      _prefs?.getBool(_kLeaderboardOptIn) ?? true;
  static Future<void> setLeaderboardOptIn(bool value) =>
      _prefs?.setBool(_kLeaderboardOptIn, value) ?? Future.value();

  // ---- Per-type notification preferences (F22) ----
  // Local mirror for the signed-in user's own device; the Firestore
  // users doc is the cross-device source of truth used by
  // NotificationService when deciding whether to write a notification.
  static const List<String> notificationCategories = <String>[
    'requests',
    'chat',
    'campaigns',
    'announcements',
  ];

  static bool notificationAllowed(String category) =>
      (_prefs?.getString('notify_pref_$category') ?? '1') == '1';
  static Future<void> setNotificationAllowed(
          String category, bool value) =>
      _prefs?.setString(
              'notify_pref_$category', value ? '1' : '0') ??
      Future.value();

  // ---- Auto dark schedule (F22): dark only inside [start,end) hours ----
  static bool get autoDark => _prefs?.getBool('auto_dark') ?? false;
  static Future<void> setAutoDark(bool value) =>
      _prefs?.setBool('auto_dark', value) ?? Future.value();
  static int get autoDarkStart => _prefs?.getInt('auto_dark_start') ?? 19;
  static int get autoDarkEnd => _prefs?.getInt('auto_dark_end') ?? 7;
  static Future<void> setAutoDarkHours(int start, int end) async {
    await _prefs?.setInt('auto_dark_start', start);
    await _prefs?.setInt('auto_dark_end', end);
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

  /// Firestore docs contain [Timestamp]s which jsonEncode cannot handle —
  /// convert them (and any other non-JSON value) before caching.
  static Map<String, dynamic> _jsonSafe(Map<String, dynamic> m) {
    m.forEach((String key, dynamic value) {
      if (value is Timestamp) {
        m[key] = value.toDate().toIso8601String();
      } else if (value is Map) {
        m[key] = _jsonSafe(Map<String, dynamic>.from(value));
      } else if (value is List) {
        m[key] = value
            .map((dynamic e) => e is Timestamp
                ? e.toDate().toIso8601String()
                : e is Map
                    ? _jsonSafe(Map<String, dynamic>.from(e))
                    : e)
            .toList();
      } else if (value != null &&
          value is! num &&
          value is! bool &&
          value is! String) {
        m[key] = value.toString();
      }
    });
    return m;
  }

  static Future<void> setProfileCache(Map<String, dynamic> profile) =>
      _prefs?.setString(
            _kProfileCache,
            jsonEncode(_jsonSafe(Map<String, dynamic>.from(profile))),
          ) ??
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
    // Store NEWEST-LAST: the getter reverses, so callers always get
    // newest-first regardless of what is persisted.
    return _prefs?.setStringList(_kRecentIds, ids.reversed.toList()) ??
        Future.value();
  }

  /// Removes a request id (e.g. when the request is deleted).
  static Future<void> removeRecentlyViewedId(String id) {
    final List<String> ids = recentlyViewedIds..remove(id);
    return _prefs?.setStringList(_kRecentIds, ids.reversed.toList()) ??
        Future.value();
  }

  static Future<void> clearRecentlyViewed() =>
      _prefs?.remove(_kRecentIds) ?? Future.value();

  // ---- Theme mode ----
  /// One of 'system', 'light', 'dark'.
  static String? get theme => _prefs?.getString(_kTheme);
  static Future<void> setTheme(String mode) =>
      _prefs?.setString(_kTheme, mode) ?? Future.value();

  // ---- Governorate prompt (one-time sheet for city-less accounts) ----
  static bool get govPromptShown =>
      _prefs?.getBool(_kGovPromptShown) ?? false;
  static Future<void> setGovPromptShown() =>
      _prefs?.setBool(_kGovPromptShown, true) ?? Future.value();

  // ---- Beginner guide (T14): shown once until opened/dismissed ----
  static bool get guideSeen => _prefs?.getBool(_kGuideSeen) ?? false;
  static Future<void> markGuideSeen() =>
      _prefs?.setBool(_kGuideSeen, true) ?? Future.value();

  // ---- Rate Us ----
  static int? get rating => _prefs?.getInt(_kRating);
  static Future<void> setRating(int value) =>
      _prefs?.setInt(_kRating, value) ?? Future.value();

  // ---- Accessibility assistant (default: auto-read OFF, button ON) ----
  static bool get assistantAutoRead =>
      _prefs?.getBool(_kAssistantAutoRead) ?? false;
  static Future<void> setAssistantAutoRead(bool value) {
    assistantAutoReadListenable.value = value;
    return _prefs?.setBool(_kAssistantAutoRead, value) ?? Future.value();
  }

  static bool get assistantEnabled =>
      _prefs?.getBool(_kAssistantEnabled) ?? true;
  static Future<void> setAssistantEnabled(bool value) {
    assistantEnabledListenable.value = value;
    return _prefs?.setBool(_kAssistantEnabled, value) ?? Future.value();
  }

  // ---- Notification vibration (default ON) ----
  static bool get vibrateOnNotifications =>
      _prefs?.getBool(_kVibrate) ?? true;
  static Future<void> setVibrateOnNotifications(bool value) =>
      _prefs?.setBool(_kVibrate, value) ?? Future.value();
}
