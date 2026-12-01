import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../assistant/data/core/constants/assistant_config.dart';
import '../../presentation/models/user_model.dart';
import '../../presentation/providers/user_provider.dart';
import '../../../notifications/data/services/app_prefs.dart';
import '../../../requests/data/services/blood_data_service.dart';
import '../../../notifications/data/services/notification_service.dart';
import '../../../notifications/data/services/push_service.dart';

/// Firestore access for the `users` collection (doc id = uid).
///
/// ONE WRITE PATTERN (used everywhere): update [UserProvider] first so the
/// UI changes instantly, then write to Firestore, then persist the cached
/// copy through [AppPrefs].
class UserService {
  UserService._();

  static FirebaseFirestore get _db => FirebaseFirestore.instance;
  static CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('users');

  static String? get uid => FirebaseAuth.instance.currentUser?.uid;

  /// PII fields that must NEVER sit on the public `users/{uid}` doc —
  /// every signed-in user can read that collection, so phone/email/DOB/
  /// emergency contacts/FCM tokens live in the owner-only
  /// `users/{uid}/private/profile` subcollection instead.
  static const Set<String> privateProfileFields = <String>{
    'mobile',
    'email',
    'dateOfBirth',
    'emergencyPhone',
    'emergencyContactName',
    'fcmTokens',
  };

  static DocumentReference<Map<String, dynamic>> _privateDoc(String id) =>
      _col.doc(id).collection('private').doc('profile');

  /// Public profile fields — safe for every signed-in reader.
  static Map<String, dynamic> toPublicMap(UserModel u) => <String, dynamic>{
        'name': u.name,
        'bloodGroup': u.bloodGroup,
        'country': u.country,
        'city': u.city,
        // Normalized city key — the notifications rules bind broadcast
        // recipients by comparing this field (raw spellings differ
        // across Arabic/English aliases).
        'cityKey': BloodDataService.cityKey(u.city),
        'gender': u.gender,
        'about': u.about,
        'avatarUrl': u.avatarUrl,
        'donateBloodEnabled': u.donateBloodEnabled,
        'notificationsEnabled': true,
        'inviteCode': u.inviteCode,
        // referredByUid is SERVER-OWNED now (POST /api/referral via the
        // admin SDK) — writing it client-side was a referral-forgery
        // path the rules no longer allow.
        'invitedCount': u.invitedCount,
        'supplyScopeAll': u.supplyScopeAll,
        'createdAt': FieldValue.serverTimestamp(),
      };

  /// Private profile fields — owner-only subcollection.
  static Map<String, dynamic> toPrivateMap(UserModel u) => <String, dynamic>{
        'mobile': u.mobile,
        'email': u.email,
        'dateOfBirth': u.dateOfBirth?.toIso8601String(),
        'emergencyPhone': u.emergencyPhone,
        'emergencyContactName': u.emergencyContactName,
        'updatedAt': FieldValue.serverTimestamp(),
      };

  /// Splits a flat field map into its public/private halves for the
  /// routed writes below.
  static Map<String, dynamic> _splitPublic(Map<String, dynamic> fields) =>
      Map<String, dynamic>.fromEntries(fields.entries
          .where((e) => !privateProfileFields.contains(e.key)));

  static Map<String, dynamic> _splitPrivate(Map<String, dynamic> fields) =>
      Map<String, dynamic>.fromEntries(fields.entries
          .where((e) => privateProfileFields.contains(e.key)));

  /// Creates the user document after sign-up. Partial data allowed.
  static Future<void> createUserDoc(UserModel user) async {
    final String? id = uid;
    if (id == null) return;
    try {
      final Map<String, dynamic> data = toPublicMap(user);
      // Referral program: every account gets a shareable invite code.
      data['inviteCode'] =
          (data['inviteCode'] as String?)?.isNotEmpty == true
              ? data['inviteCode']
              : generateInviteCode();
      final Map<String, dynamic> privateData = toPrivateMap(user);
      final String? email = FirebaseAuth.instance.currentUser?.email;
      if (email != null) privateData['email'] = email;
      if ((privateData['mobile'] as String?)?.isEmpty ?? true) {
        final String? mail = email;
        privateData['mobile'] =
            (mail != null && mail.endsWith('@bloodlink.app'))
                ? mail.replaceAll('@bloodlink.app', '')
                : '';
      }
      // Null values are SKIPPED, not written: create rules require
      // present-but-null optional fields (about/avatarUrl/etc.) to be
      // absent-or-typed, so a user who skipped the photo step used to
      // get the whole users-doc create denied. Absent keys are fine on
      // both create and merge-update.
      data.removeWhere((String k, dynamic v) => v == null);
      // Null/empty private values are skipped so a re-create never wipes
      // fields the provider simply doesn't hold.
      privateData.removeWhere(
          (String k, dynamic v) => v == null || v == '');
      // Merge (not overwrite): a concurrent write between the existence
      // check and this create must not be wiped.
      // When the doc ALREADY exists (retry / social re-link), create-only
      // fields must not be rewritten: notificationsEnabled:true used to
      // silently re-enable a user's muted notifications, and createdAt
      // churned on every call.
      final DocumentSnapshot<Map<String, dynamic>> existing =
          await _col.doc(id).get();
      if (existing.exists) {
        data.remove('notificationsEnabled');
        data.remove('createdAt');
        data.remove('referredByUid');
        data.remove('invitedCount');
        // inviteCode is pinned set-once by the rules — an existing doc
        // keeps its code, and a doc MISSING one can't be backfilled
        // client-side (the write would be denied). Drop it entirely.
        final Object? exCode = existing.data()?['inviteCode'];
        if (exCode is String && exCode.isNotEmpty) {
          data['inviteCode'] = exCode;
        } else {
          data.remove('inviteCode');
        }
      }
      await _col.doc(id).set(data, SetOptions(merge: true));
      if (privateData.isNotEmpty) {
        await _privateDoc(id).set(privateData, SetOptions(merge: true));
      }
      _forgetUserDoc(id);
      // The profile doc now exists — persist any FCM token that was
      // fetched before it (the pre-profile write is intentionally
      // dropped to avoid ghost users docs).
      unawaited(PushService.refreshToken());
    } catch (e) {
      debugPrint('createUserDoc failed: $e');
    }
  }

  /// Short human-friendly invite code, e.g. "BL-4K9X2Q".
  static String generateInviteCode() {
    const String alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final Random random = Random.secure();
    return 'BL-${List<String>.generate(6, (_) => alphabet[random.nextInt(alphabet.length)]).join()}';
  }

  /// F16: links a brand-new account to the inviter behind [code].
  /// The whole flow runs SERVER-SIDE (`POST /api/referral`): the admin
  /// SDK resolves inviteCode -> inviter uid and performs the
  /// referredByUid/invitedCount writes that rules can no longer verify
  /// client-side (self-asserted referredByUid used to let anyone credit
  /// arbitrary inviters). An empty [code] resumes an interrupted
  /// referral. Invalid codes and repeat calls are ignored silently —
  /// sign-up must never fail on it.
  static Future<void> applyReferral(
      UserProvider provider, String? code) async {
    final String clean = (code ?? '').trim().toUpperCase();
    final String? myUid = uid;
    if (myUid == null) return;
    try {
      // Cheap pre-check: already counted -> nothing to do (the server
      // is idempotent too, this just saves a round-trip).
      final DocumentSnapshot<Map<String, dynamic>> me =
          await _col.doc(myUid).get();
      final Map<String, dynamic>? meData = me.data();
      if (meData?['referredByUid'] != null &&
          meData?['referralCounted'] == true) {
        return;
      }
      // No pending referral and no code supplied — nothing to do.
      if (clean.isEmpty && meData?['referredByUid'] == null) return;

      final String? idToken =
          await FirebaseAuth.instance.currentUser?.getIdToken();
      if (idToken == null || idToken.isEmpty) return;
      String? referredByUid;
      final HttpClient client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 8);
      try {
        final HttpClientRequest req = await client
            .postUrl(Uri.parse('$assistantBaseUrl/referral'));
        req.headers.contentType = ContentType.json;
        if (appApiKey.isNotEmpty) {
          req.headers.set('X-App-Key', appApiKey);
        }
        req.headers.set('Authorization', 'Bearer $idToken');
        req.write(jsonEncode(<String, dynamic>{'code': clean}));
        final HttpClientResponse res =
            await req.close().timeout(const Duration(seconds: 10));
        final String body =
            await res.transform(utf8.decoder).join();
        if (res.statusCode == 200) {
          final dynamic decoded = jsonDecode(body);
          if (decoded is Map && decoded['applied'] == true) {
            referredByUid = decoded['referredByUid'] as String?;
          }
        }
      } finally {
        client.close(force: true);
      }
      if (referredByUid != null && referredByUid.isNotEmpty) {
        _forgetUserDoc(myUid);
        _forgetUserDoc(referredByUid);
        provider.updateProfileField('referredByUid', referredByUid);
        await AppPrefs.setProfileCache(
            provider.profileCacheMap(ownerUid: uid));
      }
    } catch (e) {
      debugPrint('applyReferral failed: $e');
    }
  }

  /// Reads the current user's document fields (used by Settings to load
  /// per-type notification preferences). Returns null when unavailable.
  static Future<Map<String, dynamic>?> fetchOwnData() async {
    final String? id = uid;
    if (id == null) return null;
    try {
      final DocumentSnapshot<Map<String, dynamic>> doc =
          await _col.doc(id).get();
      final Map<String, dynamic>? data = doc.data();
      if (data == null) return null;
      // Merge private fields too — callers may read PII keys (e.g. the
      // settings screen's own-data snapshot).
      try {
        final DocumentSnapshot<Map<String, dynamic>> priv =
            await _privateDoc(id).get();
        if (priv.exists && priv.data() != null) {
          return <String, dynamic>{...data, ...priv.data()!};
        }
      } catch (_) {}
      return data;
    } catch (e) {
      debugPrint('fetchOwnData failed: $e');
      return null;
    }
  }

  /// Generation counter for [loadCurrentUser]: authStateChanges fires on
  /// every sign-in/out/switch, and a slow Firestore get() from an OLDER
  /// call must never overwrite a newer profile (or repopulate the
  /// provider after sign-out cleared it).
  static int _profileLoadGeneration = 0;

  /// Loads the current user's document into [provider]. Falls back to the
  /// AppPrefs cache for instant start, then refreshes from Firestore.
  static Future<void> loadCurrentUser(UserProvider provider) async {
    final int generation = ++_profileLoadGeneration;
    final String? id = uid;
    if (id == null) {
      provider.clear();
      return;
    }
    // Instant start from cache — ONLY when the cache belongs to the
    // signed-in uid. The prefs blob is device-global: after an account
    // switch it still holds the PREVIOUS user's PII, and applying it
    // (then persisting) would leak/resurrect the wrong profile.
    final Map<String, dynamic>? cache = AppPrefs.profileCache;
    if (cache != null && cache['ownerUid'] == id) {
      provider.applyProfileCache(cache);
    }
    // Snapshot the mutation counter AFTER the cache apply: any local
    // edit landing while the Firestore get() is in flight bumps it, and
    // the stale doc must not overwrite the newer in-memory state.
    final int editVersion = provider.mutationVersion;
    try {
      final DocumentSnapshot<Map<String, dynamic>> doc =
          await _col.doc(id).get();
      // Stale-response guards: a newer load started, OR the signed-in
      // uid changed (sign-out / account switch) while the get() was in
      // flight — applying now would resurrect the wrong user's PII.
      if (generation != _profileLoadGeneration) return;
      if (FirebaseAuth.instance.currentUser?.uid != id) return;
      if (provider.mutationVersion != editVersion) return;
      if (doc.exists && doc.data() != null) {
        // Merge the owner-only private doc (mobile/email/DOB/emergency
        // contacts) over the public profile — other users never see it.
        Map<String, dynamic> merged = doc.data()!;
        try {
          final DocumentSnapshot<Map<String, dynamic>> priv =
              await _privateDoc(id).get();
          if (priv.exists && priv.data() != null) {
            merged = <String, dynamic>{...merged, ...priv.data()!};
          }
        } catch (e) {
          debugPrint('private profile read failed: $e');
        }
        // The private-doc await opened a SECOND async gap — re-run the
        // stale-response guards or a sign-out/edit landing in between
        // would be overwritten by this now-older snapshot.
        if (generation != _profileLoadGeneration) return;
        if (FirebaseAuth.instance.currentUser?.uid != id) return;
        if (provider.mutationVersion != editVersion) return;
        provider.applyFirestoreProfile(merged);
        // Cache the PROVIDER-shaped map (with ownerUid) — caching the
        // raw Firestore doc dropped the tag, so the next launch's
        // ownerUid check failed and instant-start never engaged.
        await AppPrefs.setProfileCache(
            provider.profileCacheMap(ownerUid: id));
        // One-time PII migration: docs written before the private-doc
        // split still carry sensitive fields on the PUBLIC users doc
        // (world-readable). Copy them into the private doc, then strip
        // them from the public one. Best-effort — retried on every
        // load until the public doc is clean.
        final Map<String, dynamic> stale =
            _splitPrivate(Map<String, dynamic>.from(doc.data()!));
        if (stale.isNotEmpty) {
          unawaited(() async {
            try {
              await _privateDoc(id).set(<String, dynamic>{
                ...stale,
                'updatedAt': FieldValue.serverTimestamp(),
              }, SetOptions(merge: true));
              await _col.doc(id).update(<String, dynamic>{
                for (final String k in stale.keys)
                  k: FieldValue.delete(),
              });
              _forgetUserDoc(id);
            } catch (e) {
              debugPrint('PII migration failed: $e');
            }
          }());
        }
        // Backfill cityKey for docs written before the field existed —
        // broadcast notification rules compare it, so a missing/stale
        // value would silently exclude the user from request alerts.
        // `is String` guards — a console/legacy doc with a non-String
        // city used to throw here and skip the whole profile apply.
        final Object? rawCity = merged['city'];
        final Object? rawCityKey = merged['cityKey'];
        final String wantKey =
            BloodDataService.cityKey(rawCity is String ? rawCity : null);
        if ((rawCityKey is String ? rawCityKey : '') != wantKey) {
          unawaited(() async {
            try {
              await _col.doc(id).set(<String, dynamic>{
                'cityKey': wantKey,
                'updatedAt': FieldValue.serverTimestamp(),
              }, SetOptions(merge: true));
              _forgetUserDoc(id);
            } catch (e) {
              debugPrint('cityKey backfill failed: $e');
            }
          }());
        }
        // Self-heal an interrupted referral: referredByUid is set but
        // the inviter's invitedCount bump never landed (referralCounted
        // stays false) — resume it with no code needed.
        if (merged['referredByUid'] != null &&
            merged['referralCounted'] != true) {
          unawaited(applyReferral(provider, null));
        }
      }
    } catch (e) {
      debugPrint('loadCurrentUser failed: $e');
    }
  }

  /// THE write pattern: provider first, Firestore second, AppPrefs last.
  /// Returns false when the Firestore write fails so callers can roll
  /// back optimistic UI state (the provider/prefs update still happened).
  static Future<bool> updateField(
    UserProvider provider, {
    required String field,
    required Object? value,
  }) async {
    // A null value CLEARS the field — the provider must reset it too,
    // not keep the stale in-memory copy (which persistAll would then
    // write back over the cleared Firestore value).
    provider.updateProfileField(field, value,
        clear: value == null);
    await AppPrefs.setProfileCache(
        provider.profileCacheMap(ownerUid: UserService.uid));
    // A null value for a NON-clearable field (name/email/mobile/
    // favourites/...) is a provider no-op — writing null to Firestore
    // anyway would diverge the doc from the in-memory model and the
    // next persistAll would resurrect the stale value.
    if (value == null &&
        !UserProvider.clearableProfileFields.contains(field)) {
      return true;
    }
    final String? id = uid;
    if (id == null) return false;
    try {
      // PII fields route to the owner-only private doc; everything else
      // stays on the public users doc.
      final DocumentReference<Map<String, dynamic>> ref =
          privateProfileFields.contains(field)
              ? _privateDoc(id)
              : _col.doc(id);
      await ref.set(<String, dynamic>{
        field: value,
        // Derived normalized key — the notifications rules bind
        // broadcast recipients on cityKey, so a city edit must keep it
        // in sync (cityKey('') when the city is cleared).
        if (field == 'city')
          'cityKey': BloodDataService.cityKey(value as String?),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      _forgetUserDoc(id);
      // T1: profile card fields must reach the donors doc(s) so donor
      // entries, cards and search results never show stale values.
      if (_donorSyncFields.contains(field)) {
        unawaited(syncDonorProfile(provider.user));
      }
      return true;
    } catch (e) {
      debugPrint('updateField($field) failed: $e');
      return false;
    }
  }

  /// User fields mirrored onto `donors` docs (name/phone/bloodGroup/city).
  static const Set<String> _donorSyncFields = <String>{
    'name',
    'mobile',
    'bloodGroup',
    'city',
  };

  /// Copies the owner's profile card fields onto every donors doc they
  /// own so donor entries always match the user document. Best-effort;
  /// docs already in sync are skipped. Safe to call after every profile
  /// write that may change any of the four fields.
  static Future<void> syncDonorProfile(UserModel user) async {
    final String? id = uid;
    if (id == null) return;
    final String name = user.name.trim();
    final String phone = user.mobile.trim();
    final String? bloodGroup = user.bloodGroup;
    final String? city = user.city;
    try {
      final QuerySnapshot<Map<String, dynamic>> snap = await _db
          .collection('donors')
          .where('ownerId', isEqualTo: id)
          .get();
      for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
          in snap.docs) {
        final Map<String, dynamic> d = doc.data();
        // Only push NON-EMPTY profile values onto the public donor doc:
        // the old code wrote null/'' over donors.bloodGroup/city whenever
        // the PROFILE field was unset — silently corrupting the public
        // listing on every unrelated profile save.
        final Map<String, dynamic> payload = <String, dynamic>{
          'name': name,
          'phone': phone,
          'updatedAt': FieldValue.serverTimestamp(),
        };
        // `is String` guards — one corrupt donor doc must not abort
        // the whole sync loop.
        String ds(String k) {
          final Object? v = d[k];
          return v is String ? v : '';
        }

        var dirty = ds('name') != name || ds('phone') != phone;
        if (bloodGroup != null && bloodGroup.isNotEmpty) {
          payload['bloodGroup'] = bloodGroup;
          dirty = dirty || ds('bloodGroup') != bloodGroup;
        }
        if (city != null && city.isNotEmpty) {
          payload['city'] = city;
          dirty = dirty || ds('city') != city;
        }
        if (!dirty) continue;
        await doc.reference.set(payload, SetOptions(merge: true));
      }
    } catch (e) {
      debugPrint('syncDonorProfile failed: $e');
    }
  }

  /// Writes several fields at once (same pattern). Returns false on
  /// Firestore failure so callers can detect divergence — the provider
  /// and prefs are already optimistically updated either way.
  static Future<bool> updateFields(
    UserProvider provider,
    Map<String, Object?> fields,
  ) async {
    provider.updateProfileFields(
      fields,
      clearFields: <String>{
        for (final MapEntry<String, Object?> e in fields.entries)
          if (e.value == null) e.key,
      },
    );
    await AppPrefs.setProfileCache(provider.profileCacheMap(ownerUid: uid));
    final String? id = uid;
    if (id == null) return false;
    try {
      // Route PII fields to the private doc, public fields to the
      // users doc — a single mixed write would leak the private half.
      // Null values for non-clearable fields are provider no-ops;
      // skip them here too so Firestore never diverges from the model.
      final Map<String, dynamic> writable = <String, dynamic>{
        for (final MapEntry<String, Object?> e in fields.entries)
          if (e.value != null ||
              UserProvider.clearableProfileFields.contains(e.key))
            e.key: e.value,
      };
      // Derived normalized city key — kept in sync whenever city is
      // part of this write (broadcast notification binding).
      if (writable.containsKey('city')) {
        writable['cityKey'] =
            BloodDataService.cityKey(writable['city'] as String?);
      }
      final Map<String, dynamic> pub =
          _splitPublic(<String, dynamic>{...writable});
      final Map<String, dynamic> priv =
          _splitPrivate(<String, dynamic>{...writable});
      if (pub.isNotEmpty) {
        await _col.doc(id).set(<String, dynamic>{
          ...pub,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      if (priv.isNotEmpty) {
        await _privateDoc(id).set(<String, dynamic>{
          ...priv,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      _forgetUserDoc(id);
      if (_donorSyncFields.any(fields.containsKey)) {
        unawaited(syncDonorProfile(provider.user));
      }
      return true;
    } catch (e) {
      debugPrint('updateFields failed: $e');
      return false;
    }
  }

  /// Writes the provider's whole cacheable profile to Firestore + AppPrefs.
  /// Use after bulk `updateProfile` calls (e.g. profile setup steps).
  /// No-op until the provider has actually loaded a profile — writing
  /// default field values would wipe inviteCode/favourites/invitedCount.
  /// Returns false when the Firestore write failed so callers can
  /// surface the error instead of silently diverging — `avatarPath`
  /// (a device-local picker path) stays in the AppPrefs cache but is
  /// stripped from the Firestore payload: it is meaningless to other
  /// clients and leaks the local filesystem layout.
  static Future<bool> persistAll(UserProvider provider) async {
    if (!provider.profileLoaded) return false;
    final Map<String, dynamic> cacheMap = provider.profileCacheMap(ownerUid: uid);
    await AppPrefs.setProfileCache(cacheMap);
    final String? id = uid;
    if (id == null) return false;
    try {
      final Map<String, dynamic> map = Map<String, dynamic>.from(cacheMap)
        // ownerUid tags the device-local cache only — it is not a
        // profile field and would be rejected by the rules allowlist.
        ..remove('avatarPath')
        ..remove('ownerUid')
        // Server-owned / multi-device fields: invitedCount is bumped by
        // applyReferral on OTHER devices (and self-edits are rules-
        // denied — a stale value would fail the WHOLE write), and
        // favourites change via toggleFavourite's direct write. Writing
        // either from this device's possibly-stale provider state is a
        // lost update. They stay in the AppPrefs cache above.
        ..remove('invitedCount')
        ..remove('favourites')
        // inviteCode is set ONCE at account creation and pinned by the
        // rules — a stale/null provider copy would make the whole
        // persistAll write permission-denied. It stays in the cache.
        ..remove('inviteCode')
        // Server-owned referral fields — same lost-update/denied-write
        // problem as invitedCount; they stay in the AppPrefs cache.
        ..remove('referredByUid')
        ..remove('referralCounted');
      // PII half goes to the owner-only private doc; the public doc
      // only ever receives safe fields.
      final Map<String, dynamic> pub = _splitPublic(map);
      final Map<String, dynamic> priv = _splitPrivate(map);
      // Derived normalized city key — persistAll is the bulk profile
      // path, so a city change here must refresh cityKey too.
      if (pub.containsKey('city')) {
        pub['cityKey'] =
            BloodDataService.cityKey(pub['city'] as String?);
      }
      if (pub.isNotEmpty) {
        await _col.doc(id).set(<String, dynamic>{
          ...pub,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      if (priv.isNotEmpty) {
        await _privateDoc(id).set(<String, dynamic>{
          ...priv,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      _forgetUserDoc(id);
      // persistAll always carries the full card — keep donors aligned.
      unawaited(syncDonorProfile(provider.user));
      return true;
    } catch (e) {
      debugPrint('persistAll failed: $e');
      return false;
    }
  }

  /// Firestore-only merge write for fields not held by UserProvider
  /// (e.g. settings toggles). Returns false when the write fails so
  /// callers can surface the error instead of silently diverging.
  static Future<bool> updateRaw(Map<String, Object?> fields) async {
    final String? id = uid;
    if (id == null) return false;
    try {
      final Map<String, dynamic> pub =
          _splitPublic(<String, dynamic>{...fields});
      final Map<String, dynamic> priv =
          _splitPrivate(<String, dynamic>{...fields});
      if (pub.isNotEmpty) {
        await _col.doc(id).set(<String, dynamic>{
          ...pub,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      if (priv.isNotEmpty) {
        await _privateDoc(id).set(<String, dynamic>{
          ...priv,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      _forgetUserDoc(id);
      return true;
    } catch (e) {
      debugPrint('updateRaw failed: $e');
      return false;
    }
  }

  /// Toggles [uid] in the current user's favourites: provider first,
  /// Firestore arrayUnion/arrayRemove second, AppPrefs last.
  /// [add] is derived from the provider state so UI and DB never diverge.
  /// Returns true only when the write persisted — callers must not send
  /// "added to favourites" notifications on a rolled-back toggle.
  static Future<bool> toggleFavourite(
    UserProvider provider,
    String uid,
  ) async {
    final bool add = !provider.user.favourites.contains(uid);
    provider.toggleFavourite(uid);
    // ownerUid must be the SIGNED-IN user's uid — the [uid] parameter
    // here is the favourited donor's id and would mis-tag the
    // device-global cache (next launch would reject it, or worse,
    // apply this profile to the donor's own session on this device).
    // Written only AFTER the uid check — the signed-out rollback below
    // reverts the provider but can't un-write a stale prefs cache.
    final String? id = UserService.uid;
    if (id == null) {
      provider.toggleFavourite(uid);
      return false;
    }
    await AppPrefs.setProfileCache(
        provider.profileCacheMap(ownerUid: UserService.uid));
    try {
      await _col.doc(id).set(<String, dynamic>{
        'favourites': add
            ? FieldValue.arrayUnion(<String>[uid])
            : FieldValue.arrayRemove(<String>[uid]),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      _forgetUserDoc(id);
      return true;
    } catch (e) {
      // Roll the optimistic provider/prefs flip back — otherwise the UI
      // shows a favourite that was never persisted.
      debugPrint('toggleFavourite failed: $e');
      provider.toggleFavourite(uid);
      unawaited(AppPrefs.setProfileCache(
          provider.profileCacheMap(ownerUid: UserService.uid)));
      return false;
    }
  }

  /// Star/unstar a donor AND notify them when they are newly favourited
  /// ("X added you to favourites"). Un-starring stays silent, and a
  /// failed write sends NO notification.
  static Future<void> toggleFavouriteWithNotice(
    UserProvider provider,
    String uid,
  ) async {
    final bool adding = !provider.user.favourites.contains(uid);
    final bool persisted = await toggleFavourite(provider, uid);
    final String? myUid = UserService.uid;
    if (!adding || !persisted || myUid == null) return;
    final String myName = provider.user.name.trim().isEmpty
        ? 'Someone'
        : provider.user.name.trim();
    unawaited(NotificationService.notify(
      userId: uid,
      type: 'favourite',
      title: 'New favourite',
      body: '$myName added you to favourites.',
      senderId: myUid,
      senderName: myName,
    ));
  }

  /// After a social (Google) sign-in: copies the Firebase profile
  /// (display name / email) into the provider, creates the `users` doc
  /// when it does not exist yet, caches locally and reloads — the account
  /// then behaves exactly like an email-registered one.
  static Future<void> ensureProfileForSocialSignIn(
    UserProvider provider,
  ) async {
    final User? u = FirebaseAuth.instance.currentUser;
    if (u == null) return;
    // Read the doc FIRST: provider.updateProfile used to run before this
    // read, so a transient read failure returned early leaving the
    // provider holding Firebase name/email with no persisted profile.
    final DocumentSnapshot<Map<String, dynamic>> existing;
    try {
      existing = await _col.doc(u.uid).get();
    } catch (e) {
      debugPrint('ensureProfileForSocialSignIn read failed: $e');
      return;
    }
    provider.updateProfile(
      name: (u.displayName?.isNotEmpty ?? false)
          ? u.displayName
          : provider.user.name,
      email: (u.email?.isNotEmpty ?? false) ? u.email : provider.user.email,
    );
    if (!existing.exists) {
      await createUserDoc(provider.user);
    }
    await AppPrefs.setProfileCache(provider.profileCacheMap(ownerUid: uid));
    await loadCurrentUser(provider);
    // Google accounts carry a photoURL: use it as the avatar everywhere
    // until the user uploads their own photo (avatarUrl wins once set).
    final String? googlePhoto = u.photoURL;
    if (googlePhoto != null &&
        googlePhoto.isNotEmpty &&
        (provider.user.avatarUrl ?? '').isEmpty) {
      provider.updateProfile(avatarUrl: googlePhoto);
      await AppPrefs.setProfileCache(provider.profileCacheMap(ownerUid: uid));
      await updateRaw(<String, Object?>{'avatarUrl': googlePhoto});
    }
  }

  /// Session-scoped existence cache. The inbox checks every counterpart
  /// on EVERY conversations snapshot (N+1 gets); caching collapses that
  /// to one get per user per app session. A user deleted-then-restored
  /// within the same session may stay stale — acceptable.
  static final Map<String, bool> _existsCache = <String, bool>{};

  /// True when the `users` document for [userId] still exists — used to
  /// render "Deleted user" instead of stale denormalized names/avatars
  /// left behind in conversations and pledges.
  static Future<bool> userExists(String? userId) async {
    if (userId == null || userId.isEmpty) return false;
    final bool? cached = _existsCache[userId];
    if (cached != null) return cached;
    try {
      final DocumentSnapshot<Map<String, dynamic>> doc =
          await _col.doc(userId).get();
      return _existsCache[userId] = doc.exists;
    } catch (e) {
      debugPrint('userExists failed: $e');
      return true; // on error assume alive — never mislabel a live user
    }
  }

  /// Session-scoped document cache for [getUser] — avatar/profile lookups
  /// fired per row per rebuild used to re-get the same `users` doc every
  /// time (and blanked the avatar mid-resolve). Capped at 100 entries,
  /// oldest evicted; in-flight calls are deduped into one get.
  static final Map<String, Map<String, dynamic>?> _userDocs =
      <String, Map<String, dynamic>?>{};
  static final Map<String, Future<Map<String, dynamic>?>> _userDocInflight =
      <String, Future<Map<String, dynamic>?>>{};

  /// Timestamp of the last confirmed-MISS per user — misses expire after
  /// [_missCacheTtl] so a freshly created profile becomes visible again.
  static final Map<String, int> _userDocMissAt = <String, int>{};
  static const int _missCacheTtl = 60 * 1000;

  static void _rememberUserDoc(String userId, Map<String, dynamic>? data) {
    if (_userDocs.length >= 100 && !_userDocs.containsKey(userId)) {
      _userDocs.remove(_userDocs.keys.first);
    }
    _userDocs[userId] = data;
  }

  /// Drops a cached doc after a write so the next [getUser] refetches.
  static void _forgetUserDoc(String? userId) {
    if (userId != null) _userDocs.remove(userId);
  }

  /// Fetches any user document (for viewing other profiles).
  static Future<Map<String, dynamic>?> getUser(String userId) {
    if (_userDocs.containsKey(userId)) {
      final Map<String, dynamic>? cached = _userDocs[userId];
      if (cached != null) {
        return Future<Map<String, dynamic>?>.value(cached);
      }
      // Cached miss: serve it only while fresh — an expired miss falls
      // through to a real refetch.
      final int? missedAt = _userDocMissAt[userId];
      final bool fresh = missedAt != null &&
          DateTime.now().millisecondsSinceEpoch - missedAt <
              _missCacheTtl;
      if (fresh) {
        return Future<Map<String, dynamic>?>.value(null);
      }
      _userDocs.remove(userId);
    }
    final Future<Map<String, dynamic>?>? pending =
        _userDocInflight[userId];
    if (pending != null) return pending;
    final Future<Map<String, dynamic>?> future = _fetchUserDoc(userId);
    _userDocInflight[userId] = future;
    return future.whenComplete(() => _userDocInflight.remove(userId));
  }

  static Future<Map<String, dynamic>?> _fetchUserDoc(String userId) async {
    try {
      final DocumentSnapshot<Map<String, dynamic>> doc =
          await _col.doc(userId).get();
      final Map<String, dynamic>? data = doc.data();
      if (data != null) {
        _rememberUserDoc(userId, data);
        _userDocMissAt.remove(userId);
      } else {
        // Confirmed-missing docs are cached only BRIEFLY (see getUser) —
        // a user who creates their profile moments after being looked up
        // must not stay invisible for the whole session. Transient errors
        // below are NOT cached at all so the next call retries.
        _userDocMissAt[userId] =
            DateTime.now().millisecondsSinceEpoch;
        _rememberUserDoc(userId, null);
      }
      return data;
    } catch (e) {
      debugPrint('getUser failed: $e');
      return null;
    }
  }

  /// Best-effort delete of the user document (Delete Account flow).
  /// Returns false on failure so the caller can abort the account
  /// deletion instead of silently leaving orphaned data.
  static Future<bool> deleteUserDoc() async {
    final String? id = uid;
    if (id == null) return false;
    try {
      await _col.doc(id).delete();
      // The private profile doc is NOT auto-deleted with the parent —
      // remove it explicitly or the PII outlives the account.
      try {
        await _privateDoc(id).delete();
      } catch (_) {}
      _forgetUserDoc(id);
      return true;
    } catch (e) {
      debugPrint('deleteUserDoc failed: $e');
      return false;
    }
  }
}
