import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/constants/profile_options.dart';
import '../models/user_model.dart';
import '../../../notifications/data/services/app_prefs.dart';

/// The app-wide source of truth for the signed-in user.
///
/// Registered once above [MaterialApp] so every screen reads and writes the
/// same instance. Nothing is stored in a screen-local copy.
class UserProvider extends ChangeNotifier {
  UserModel _user = const UserModel(name: '');

  /// True once real profile data (AppPrefs cache or Firestore doc) has
  /// been applied. [UserService.persistAll] refuses to write before this
  /// — persisting default field values over a live profile would wipe
  /// inviteCode/favourites/invitedCount/supplyScopeAll.
  bool _profileLoaded = false;
  bool get profileLoaded => _profileLoaded;

  UserModel get user => _user;

  String? get uid => FirebaseAuth.instance.currentUser?.uid;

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
    bool? isAdmin,
    Set<String> clearFields = const <String>{},
  }) {
    _user = _user.copyWith(
      clearFields: clearFields,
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
      isAdmin: isAdmin,
    );
    _notify();
  }

  /// Notification suppression depth: [updateProfileFields] applies ~20
  /// fields through [updateProfileField] — without this each field fired
  /// its own notifyListeners() and rebuilt every watcher ~20 times.
  int _notifyDepth = 0;

  /// Bumped on EVERY profile mutation (edits, clears, cache/Firestore
  /// applies). [UserService.loadCurrentUser] snapshots it around the
  /// Firestore get() so a doc fetched before a local edit can't
  /// overwrite the newer in-memory state when it lands.
  int _mutationVersion = 0;
  int get mutationVersion => _mutationVersion;

  void _notify() {
    _mutationVersion++;
    if (_notifyDepth == 0) notifyListeners();
  }

  /// Nullable profile fields that [clearProfileFields] may reset.
  /// Non-nullable fields (name/email/mobile/favourites/...) keep their
  /// type defaults and are intentionally excluded.
  static const Set<String> clearableProfileFields = <String>{
    'donateBloodEnabled',
    'bloodGroup',
    'country',
    'city',
    'dateOfBirth',
    'gender',
    'about',
    'emergencyPhone',
    'emergencyContactName',
    'avatarUrl',
    'avatarPath',
    'inviteCode',
    'referredByUid',
  };

  /// Resets the named nullable fields to null — the ONLY way to clear a
  /// profile field, since copyWith's `?? this.x` treats null as "keep".
  void clearProfileFields(Set<String> fields) {
    final Set<String> safe = fields
        .where(clearableProfileFields.contains)
        .toSet();
    if (safe.isEmpty) return;
    _user = _user.copyWith(clearFields: safe);
    _notify();
  }

  /// Generic single-field update used by [UserService.updateField].
  /// Mismatched runtime types are ignored (treated as "keep current")
  /// instead of throwing on the `as` cast. Pass [clear] = true to reset
  /// a nullable field to null (e.g. the field was deleted on Firestore).
  /// Field names [updateProfileField] actually maps onto the model.
  /// Unknown names used to fall through to an all-null copyWith that
  /// STILL bumped _mutationVersion — a settings write with a stray key
  /// could cancel an in-flight loadCurrentUser apply.
  static const Set<String> _knownProfileFields = <String>{
    'name', 'email', 'mobile', 'donateBloodEnabled', 'bloodGroup',
    'country', 'city', 'dateOfBirth', 'gender', 'about',
    'emergencyPhone', 'emergencyContactName', 'avatarAsset',
    'avatarUrl', 'avatarPath', 'favourites', 'inviteCode',
    'referredByUid', 'invitedCount', 'supplyScopeAll', 'isAdmin',
  };

  void updateProfileField(String field, Object? value, {bool clear = false}) {
    if (!_knownProfileFields.contains(field)) return;
    if (clear) {
      clearProfileFields(<String>{field});
      return;
    }
    // Safe casts: `is T?` accepts both T and null; anything else keeps
    // the current value (copyWith treats null as "unchanged").
    updateProfile(
      name: field == 'name' ? (value is String? ? value : null) : null,
      email: field == 'email' ? (value is String? ? value : null) : null,
      mobile: field == 'mobile' ? (value is String? ? value : null) : null,
      donateBloodEnabled: field == 'donateBloodEnabled'
          ? (value is bool? ? value : null)
          : null,
      bloodGroup:
          field == 'bloodGroup' ? (value is String? ? value : null) : null,
      country: field == 'country' ? (value is String? ? value : null) : null,
      city: field == 'city' ? (value is String? ? value : null) : null,
      dateOfBirth: field == 'dateOfBirth'
          ? (value is DateTime? ? value : null)
          : null,
      gender: field == 'gender' ? (value is String? ? value : null) : null,
      about: field == 'about' ? (value is String? ? value : null) : null,
      emergencyPhone: field == 'emergencyPhone'
          ? (value is String? ? value : null)
          : null,
      emergencyContactName: field == 'emergencyContactName'
          ? (value is String? ? value : null)
          : null,
      avatarAsset: field == 'avatarAsset'
          ? (value is String? ? value : null)
          : null,
      avatarUrl: field == 'avatarUrl'
          ? (value is String? ? value : null)
          : null,
      avatarPath: field == 'avatarPath'
          ? (value is String? ? value : null)
          : null,
      favourites: field == 'favourites'
          ? (value is List ? value.whereType<String>().toList() : null)
          : null,
      inviteCode:
          field == 'inviteCode' ? (value is String? ? value : null) : null,
      referredByUid: field == 'referredByUid'
          ? (value is String? ? value : null)
          : null,
      invitedCount: field == 'invitedCount'
          ? (value is int? ? value : null)
          : null,
      supplyScopeAll: field == 'supplyScopeAll'
          ? (value is bool? ? value : null)
          : null,
      isAdmin: field == 'isAdmin' ? (value is bool? ? value : null) : null,
    );
  }

  /// Multi-field update used by [UserService.updateFields]. Applies all
  /// fields silently, then notifies ONCE. [clearFields] names nullable
  /// fields to reset to null (see [clearProfileFields]).
  void updateProfileFields(
    Map<String, Object?> fields, {
    Set<String> clearFields = const <String>{},
  }) {
    _notifyDepth++;
    try {
      for (final MapEntry<String, Object?> e in fields.entries) {
        updateProfileField(e.key, e.value);
      }
      // Filter FIRST: non-clearable keys (name, email, favourites…)
      // must not bump _mutationVersion or replace _user — an empty
      // effective set used to spuriously trip the stale-apply guard in
      // loadCurrentUser and silently discard an in-flight refresh.
      final Set<String> effectiveClears = clearFields
          .where(clearableProfileFields.contains)
          .toSet();
      if (effectiveClears.isNotEmpty) {
        _mutationVersion++;
        _user = _user.copyWith(clearFields: effectiveClears);
      }
    } finally {
      _notifyDepth--;
    }
    notifyListeners();
  }

  /// Applies the AppPrefs profile cache for instant start.
  void applyProfileCache(Map<String, dynamic> cache) {
    _profileLoaded = true;
    // A key PRESENT with a null value means the field was cleared
    // upstream (Firestore doc / prefs) — without this the stale
    // in-memory value survived every reload and persistAll wrote it
    // back, resurrecting deleted data. 'country' is excluded: null is
    // normalized to Egypt below, never cleared.
    final Set<String> clear = <String>{
      for (final String k in clearableProfileFields)
        if (k != 'country' && cache.containsKey(k) && cache[k] == null) k,
    };
    // The cache comes from SharedPreferences JSON — a corrupted or
    // legacy-typed value must degrade to null, not throw `as String?`
    // inside every profile load.
    String? str(String key) => cache[key] is String ? cache[key] as String : null;
    bool? boolean(String key) =>
        cache[key] is bool ? cache[key] as bool : null;
    int? integer(String key) => switch (cache[key]) {
          int v => v,
          num v => v.toInt(),
          _ => null,
        };
    updateProfileFields(<String, Object?>{
      'name': str('name'),
      'email': str('email'),
      'mobile': str('mobile'),
      'bloodGroup': str('bloodGroup'),
      // Egypt is the only country — normalize empty/missing to 'Egypt'.
      'country': _normalizeCountry(str('country')),
      'city': str('city'),
      'avatarUrl': str('avatarUrl'),
      'avatarPath': str('avatarPath'),
      // Absent favourites key = keep current (null-means-keep contract);
      // only an actual List replaces the in-memory set — a legacy doc
      // without the field must not wipe it.
      if (cache['favourites'] is List)
        'favourites':
            (cache['favourites'] as List).whereType<String>().toList(),
      'donateBloodEnabled': boolean('donateBloodEnabled'),
      'gender': str('gender'),
      'about': str('about'),
      'emergencyPhone': str('emergencyPhone'),
      'emergencyContactName': str('emergencyContactName'),
      'inviteCode': str('inviteCode'),
      'referredByUid': str('referredByUid'),
      'invitedCount': integer('invitedCount'),
      'supplyScopeAll': boolean('supplyScopeAll'),
      // Only override when the doc actually carries the flag — the
      // SharedPreferences cache never stores it, so a missing key must
      // not reset a loaded admin session back to false.
      'isAdmin': cache['isAdmin'] is bool ? cache['isAdmin'] : null,
      if (cache['dateOfBirth'] is String)
        'dateOfBirth': DateTime.tryParse(cache['dateOfBirth'] as String),
      // Legacy docs may store a Firestore Timestamp instead of the ISO
      // string — previously dropped silently (birth date "lost").
      if (cache['dateOfBirth'] is Timestamp)
        'dateOfBirth': (cache['dateOfBirth'] as Timestamp).toDate(),
      // Epoch-millis ints survive JSON round-trips too — parseStoredDate
      // supports them elsewhere, keep parity on the cache path.
      if (cache['dateOfBirth'] is int)
        'dateOfBirth':
            DateTime.fromMillisecondsSinceEpoch(cache['dateOfBirth'] as int),
    }, clearFields: clear);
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
  /// [ownerUid] tags the blob with the account it belongs to — the cache
  /// is device-global, so [UserService.loadCurrentUser] refuses to apply
  /// a cache written by a different account.
  Map<String, dynamic> profileCacheMap({String? ownerUid}) => <String, dynamic>{
        'ownerUid': ownerUid,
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
    _mutationVersion++;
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
    _mutationVersion++;
    notifyListeners();
  }

  void setFavourites(List<String> favourites) {
    _user = _user.copyWith(favourites: List<String>.of(favourites));
    _mutationVersion++;
    notifyListeners();
  }

  bool isFavourite(String? uid) =>
      uid != null && _user.favourites.contains(uid);

  /// Resets to a signed-out empty profile.
  void clear() {
    _user = const UserModel(name: '');
    _profileLoaded = false;
    _mutationVersion++;
    notifyListeners();
  }
}
