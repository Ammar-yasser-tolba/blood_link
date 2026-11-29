import 'package:flutter/foundation.dart';

import '../core/constants/profile_options.dart';
import '../models/user_model.dart';
import '../services/app_prefs.dart';

/// The app-wide source of truth for the signed-in user.
///
/// Registered once above [MaterialApp] so every screen reads and writes the
/// same instance. Nothing is stored in a screen-local copy.
class UserProvider extends ChangeNotifier {
  UserModel _user = const UserModel(name: '');

  UserModel get user => _user;

  void updateProfile({
    String? name,
    String? email,
    String? mobile,
    bool? donateBloodEnabled,
    String? bloodGroup,
    String? country,
    String? city,
    DateTime? dateOfBirth,
    String? gender,
    String? about,
    String? emergencyPhone,
    String? emergencyContactName,
    String? avatarAsset,
    String? avatarUrl,
    String? avatarPath,
    List<String>? favourites,
    String? inviteCode,
    String? referredByUid,
    int? invitedCount,
    bool? supplyScopeAll,
  }) {
    _user = _user.copyWith(
      name: name,
      email: email,
      mobile: mobile,
      donateBloodEnabled: donateBloodEnabled,
      bloodGroup: bloodGroup,
      country: country,
      city: city,
      dateOfBirth: dateOfBirth,
      gender: gender,
      about: about,
      emergencyPhone: emergencyPhone,
      emergencyContactName: emergencyContactName,
      avatarAsset: avatarAsset,
      avatarUrl: avatarUrl,
      avatarPath: avatarPath,
      favourites: favourites,
      inviteCode: inviteCode,
      referredByUid: referredByUid,
      invitedCount: invitedCount,
      supplyScopeAll: supplyScopeAll,
    );
    notifyListeners();
  }

  /// Generic single-field update used by [UserService.updateField].
  void updateProfileField(String field, Object? value) {
    updateProfile(
      name: field == 'name' ? value as String? : null,
      email: field == 'email' ? value as String? : null,
      mobile: field == 'mobile' ? value as String? : null,
      donateBloodEnabled:
          field == 'donateBloodEnabled' ? value as bool? : null,
      bloodGroup: field == 'bloodGroup' ? value as String? : null,
      country: field == 'country' ? value as String? : null,
      city: field == 'city' ? value as String? : null,
      dateOfBirth:
          field == 'dateOfBirth' ? value as DateTime? : null,
      gender: field == 'gender' ? value as String? : null,
      about: field == 'about' ? value as String? : null,
      emergencyPhone:
          field == 'emergencyPhone' ? value as String? : null,
      emergencyContactName: field == 'emergencyContactName'
          ? value as String?
          : null,
      avatarAsset: field == 'avatarAsset' ? value as String? : null,
      avatarUrl: field == 'avatarUrl' ? value as String? : null,
      avatarPath: field == 'avatarPath' ? value as String? : null,
      favourites: field == 'favourites'
          ? (value as List?)?.whereType<String>().toList()
          : null,
      inviteCode: field == 'inviteCode' ? value as String? : null,
      referredByUid:
          field == 'referredByUid' ? value as String? : null,
      invitedCount:
          field == 'invitedCount' ? value as int? : null,
      supplyScopeAll:
          field == 'supplyScopeAll' ? value as bool? : null,
    );
  }

  /// Multi-field update used by [UserService.updateFields].
  void updateProfileFields(Map<String, Object?> fields) {
    for (final MapEntry<String, Object?> e in fields.entries) {
      updateProfileField(e.key, e.value);
    }
  }

  /// Applies the AppPrefs profile cache for instant start.
  void applyProfileCache(Map<String, dynamic> cache) {
    updateProfileFields(<String, Object?>{
      'name': cache['name'] as String?,
      'email': cache['email'] as String?,
      'mobile': cache['mobile'] as String?,
      'bloodGroup': cache['bloodGroup'] as String?,
      // Egypt is the only country — normalize empty/missing to 'Egypt'.
      'country': _normalizeCountry(cache['country'] as String?),
      'city': cache['city'] as String?,
      'avatarUrl': cache['avatarUrl'] as String?,
      'avatarPath': cache['avatarPath'] as String?,
      'favourites': (cache['favourites'] as List?)
              ?.whereType<String>()
              .toList() ??
          const <String>[],
      'donateBloodEnabled': cache['donateBloodEnabled'] as bool?,
      'gender': cache['gender'] as String?,
      'about': cache['about'] as String?,
      'emergencyPhone': cache['emergencyPhone'] as String?,
      'emergencyContactName':
          cache['emergencyContactName'] as String?,
      'inviteCode': cache['inviteCode'] as String?,
      'referredByUid': cache['referredByUid'] as String?,
      'invitedCount': cache['invitedCount'] as int?,
      'supplyScopeAll': cache['supplyScopeAll'] as bool?,
      if (cache['dateOfBirth'] is String)
        'dateOfBirth': DateTime.tryParse(cache['dateOfBirth'] as String),
    });
  }

  /// Applies a Firestore `users` document.
  void applyFirestoreProfile(Map<String, dynamic> data) {
    // Sync the notifications toggle from the user document so the gate
    // follows the account across devices (AppPrefs stays the fast path).
    final Object? notify = data['notificationsEnabled'];
    if (notify is bool) {
      AppPrefs.setNotificationsEnabled(notify);
    }
    final Object? lb = data['leaderboardOptIn'];
    if (lb is bool) {
      AppPrefs.setLeaderboardOptIn(lb);
    }
    applyProfileCache(data);
  }

  /// Egypt is the only country in the app — empty/missing values stored
  /// on older documents become [kCountryEgypt].
  static String _normalizeCountry(String? country) {
    final String c = (country ?? '').trim();
    return c.isEmpty ? kCountryEgypt : c;
  }

  /// Map of the cacheable profile fields for AppPrefs.
  Map<String, dynamic> profileCacheMap() => <String, dynamic>{
        'name': _user.name,
        'email': _user.email,
        'mobile': _user.mobile,
        'bloodGroup': _user.bloodGroup,
        'country': _normalizeCountry(_user.country),
        'city': _user.city,
        'avatarUrl': _user.avatarUrl,
        'avatarPath': _user.avatarPath,
        'favourites': _user.favourites,
        'donateBloodEnabled': _user.donateBloodEnabled,
        'gender': _user.gender,
        'about': _user.about,
        'emergencyPhone': _user.emergencyPhone,
        'emergencyContactName': _user.emergencyContactName,
        'inviteCode': _user.inviteCode,
        'referredByUid': _user.referredByUid,
        'invitedCount': _user.invitedCount,
        'supplyScopeAll': _user.supplyScopeAll,
        'dateOfBirth': _user.dateOfBirth?.toIso8601String(),
      };

  void setDonateBloodEnabled(bool value) {
    if (_user.donateBloodEnabled == value) {
      return;
    }
    _user = _user.copyWith(donateBloodEnabled: value);
    notifyListeners();
  }

  /// Optimistically toggles [uid] in the favourites list. Persistence is
  /// the caller's job (UserService writes Firestore + AppPrefs).
  void toggleFavourite(String uid) {
    final List<String> favs = List<String>.of(_user.favourites);
    if (!favs.remove(uid)) {
      favs.add(uid);
    }
    _user = _user.copyWith(favourites: favs);
    notifyListeners();
  }

  void setFavourites(List<String> favourites) {
    _user = _user.copyWith(favourites: List<String>.of(favourites));
    notifyListeners();
  }

  bool isFavourite(String? uid) =>
      uid != null && _user.favourites.contains(uid);

  /// Resets to a signed-out empty profile.
  void clear() {
    _user = const UserModel(name: '');
    notifyListeners();
  }
}
