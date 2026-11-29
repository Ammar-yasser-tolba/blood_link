import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/user_model.dart';
import '../providers/user_provider.dart';
import 'app_prefs.dart';
import 'notification_service.dart';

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

  static Map<String, dynamic> toMap(UserModel u) => <String, dynamic>{
        'name': u.name,
        'email': u.email,
        'mobile': u.mobile,
        'bloodGroup': u.bloodGroup,
        'country': u.country,
        'city': u.city,
        'dateOfBirth': u.dateOfBirth?.toIso8601String(),
        'gender': u.gender,
        'about': u.about,
        'emergencyPhone': u.emergencyPhone,
        'emergencyContactName': u.emergencyContactName,
        'avatarUrl': u.avatarUrl,
        'donateBloodEnabled': u.donateBloodEnabled,
        'notificationsEnabled': true,
        'inviteCode': u.inviteCode,
        'referredByUid': u.referredByUid,
        'invitedCount': u.invitedCount,
        'supplyScopeAll': u.supplyScopeAll,
        'createdAt': FieldValue.serverTimestamp(),
      };

  /// Creates the user document after sign-up. Partial data allowed.
  static Future<void> createUserDoc(UserModel user) async {
    final String? id = uid;
    if (id == null) return;
    try {
      final Map<String, dynamic> data = toMap(user);
      // Referral program: every account gets a shareable invite code.
      data['inviteCode'] =
          (data['inviteCode'] as String?)?.isNotEmpty == true
              ? data['inviteCode']
              : generateInviteCode();
      final String? email = FirebaseAuth.instance.currentUser?.email;
      if (email != null) data['email'] = email;
      if ((data['mobile'] as String?)?.isEmpty ?? true) {
        final String? mail = email;
        data['mobile'] = (mail != null && mail.endsWith('@bloodlink.app'))
            ? mail.replaceAll('@bloodlink.app', '')
            : '';
      }
      await _col.doc(id).set(data);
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
  /// Sets the new user's `referredByUid`, bumps the inviter's
  /// `invitedCount`, and refreshes the local provider. Invalid or
  /// self codes are ignored silently (sign-up must never fail on it).
  static Future<void> applyReferral(
      UserProvider provider, String? code) async {
    final String clean = (code ?? '').trim().toUpperCase();
    final String? myUid = uid;
    if (clean.isEmpty || myUid == null) return;
    try {
      final QuerySnapshot<Map<String, dynamic>> snap = await _col
          .where('inviteCode', isEqualTo: clean)
          .limit(1)
          .get();
      if (snap.docs.isEmpty) return;
      final String referrerUid = snap.docs.first.id;
      if (referrerUid == myUid) return;
      await _col.doc(myUid).set(<String, dynamic>{
        'referredByUid': referrerUid,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      await _col.doc(referrerUid).set(<String, dynamic>{
        'invitedCount': FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      provider.updateProfileField('referredByUid', referrerUid);
      await AppPrefs.setProfileCache(provider.profileCacheMap());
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
      return doc.data();
    } catch (e) {
      debugPrint('fetchOwnData failed: $e');
      return null;
    }
  }

  /// Loads the current user's document into [provider]. Falls back to the
  /// AppPrefs cache for instant start, then refreshes from Firestore.
  static Future<void> loadCurrentUser(UserProvider provider) async {
    // Instant start from cache.
    final Map<String, dynamic>? cache = AppPrefs.profileCache;
    if (cache != null) {
      provider.applyProfileCache(cache);
    }
    final String? id = uid;
    if (id == null) return;
    try {
      final DocumentSnapshot<Map<String, dynamic>> doc =
          await _col.doc(id).get();
      if (doc.exists && doc.data() != null) {
        provider.applyFirestoreProfile(doc.data()!);
        await AppPrefs.setProfileCache(doc.data()!);
      }
    } catch (e) {
      debugPrint('loadCurrentUser failed: $e');
    }
  }

  /// THE write pattern: provider first, Firestore second, AppPrefs last.
  static Future<void> updateField(
    UserProvider provider, {
    required String field,
    required Object? value,
  }) async {
    provider.updateProfileField(field, value);
    await AppPrefs.setProfileCache(provider.profileCacheMap());
    final String? id = uid;
    if (id == null) return;
    try {
      await _col.doc(id).set(<String, dynamic>{
        field: value,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      // T1.4: a governorate change must reach the donors collection so
      // supply counts and filtered results stay consistent.
      if (field == 'city') {
        unawaited(syncDonorCity(value as String?));
      }
    } catch (e) {
      debugPrint('updateField($field) failed: $e');
    }
  }

  /// Copies the owner's governorate onto their donors doc(s) so donor
  /// entries always match the user document (T1 data consistency).
  /// Best-effort; safe to call after every profile write that may change
  /// the city.
  static Future<void> syncDonorCity(String? city) async {
    final String? id = uid;
    if (id == null) return;
    try {
      final QuerySnapshot<Map<String, dynamic>> snap = await _db
          .collection('donors')
          .where('ownerId', isEqualTo: id)
          .get();
      for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
          in snap.docs) {
        final String? current = doc.data()['city'] as String?;
        if ((current ?? '').trim() != (city ?? '').trim()) {
          await doc.reference.set(<String, dynamic>{
            'city': city,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }
      }
    } catch (e) {
      debugPrint('syncDonorCity failed: $e');
    }
  }

  /// Writes several fields at once (same pattern).
  static Future<void> updateFields(
    UserProvider provider,
    Map<String, Object?> fields,
  ) async {
    provider.updateProfileFields(fields);
    await AppPrefs.setProfileCache(provider.profileCacheMap());
    final String? id = uid;
    if (id == null) return;
    try {
      await _col.doc(id).set(<String, dynamic>{
        ...fields,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      if (fields.containsKey('city')) {
        unawaited(syncDonorCity(fields['city'] as String?));
      }
    } catch (e) {
      debugPrint('updateFields failed: $e');
    }
  }

  /// Writes the provider's whole cacheable profile to Firestore + AppPrefs.
  /// Use after bulk `updateProfile` calls (e.g. profile setup steps).
  static Future<void> persistAll(UserProvider provider) async {
    final Map<String, dynamic> map = provider.profileCacheMap();
    await AppPrefs.setProfileCache(map);
    final String? id = uid;
    if (id == null) return;
    try {
      await _col.doc(id).set(<String, dynamic>{
        ...map,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      // persistAll always carries city — keep the donors doc aligned.
      unawaited(syncDonorCity(map['city'] as String?));
    } catch (e) {
      debugPrint('persistAll failed: $e');
    }
  }

  /// Firestore-only merge write for fields not held by UserProvider
  /// (e.g. settings toggles).
  static Future<void> updateRaw(Map<String, Object?> fields) async {
    final String? id = uid;
    if (id == null) return;
    try {
      await _col.doc(id).set(<String, dynamic>{
        ...fields,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('updateRaw failed: $e');
    }
  }

  /// Toggles [uid] in the current user's favourites: provider first,
  /// Firestore arrayUnion/arrayRemove second, AppPrefs last.
  /// [add] is derived from the provider state so UI and DB never diverge.
  static Future<void> toggleFavourite(
    UserProvider provider,
    String uid,
  ) async {
    final bool add = !provider.user.favourites.contains(uid);
    provider.toggleFavourite(uid);
    await AppPrefs.setProfileCache(provider.profileCacheMap());
    final String? id = UserService.uid;
    if (id == null) return;
    try {
      await _col.doc(id).set(<String, dynamic>{
        'favourites': add
            ? FieldValue.arrayUnion(<String>[uid])
            : FieldValue.arrayRemove(<String>[uid]),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('toggleFavourite failed: $e');
    }
  }

  /// Star/unstar a donor AND notify them when they are newly favourited
  /// ("X added you to favourites"). Un-starring stays silent.
  static Future<void> toggleFavouriteWithNotice(
    UserProvider provider,
    String uid,
  ) async {
    final bool adding = !provider.user.favourites.contains(uid);
    await toggleFavourite(provider, uid);
    final String? myUid = UserService.uid;
    if (!adding || myUid == null) return;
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
    provider.updateProfile(
      name: (u.displayName?.isNotEmpty ?? false)
          ? u.displayName
          : provider.user.name,
      email: (u.email?.isNotEmpty ?? false) ? u.email : provider.user.email,
    );
    final Map<String, dynamic>? existing = await getUser(u.uid);
    if (existing == null) {
      await createUserDoc(provider.user);
    }
    await AppPrefs.setProfileCache(provider.profileCacheMap());
    await loadCurrentUser(provider);
    // Google accounts carry a photoURL: use it as the avatar everywhere
    // until the user uploads their own photo (avatarUrl wins once set).
    final String? googlePhoto = u.photoURL;
    if (googlePhoto != null &&
        googlePhoto.isNotEmpty &&
        (provider.user.avatarUrl ?? '').isEmpty) {
      provider.updateProfile(avatarUrl: googlePhoto);
      await AppPrefs.setProfileCache(provider.profileCacheMap());
      await updateRaw(<String, Object?>{'avatarUrl': googlePhoto});
    }
  }

  /// True when the `users` document for [userId] still exists — used to
  /// render "Deleted user" instead of stale denormalized names/avatars
  /// left behind in conversations and pledges.
  static Future<bool> userExists(String? userId) async {
    if (userId == null || userId.isEmpty) return false;
    try {
      final DocumentSnapshot<Map<String, dynamic>> doc =
          await _col.doc(userId).get();
      return doc.exists;
    } catch (e) {
      debugPrint('userExists failed: $e');
      return true; // on error assume alive — never mislabel a live user
    }
  }

  /// Fetches any user document (for viewing other profiles).
  static Future<Map<String, dynamic>?> getUser(String userId) async {
    try {
      final DocumentSnapshot<Map<String, dynamic>> doc =
          await _col.doc(userId).get();
      return doc.data();
    } catch (e) {
      debugPrint('getUser failed: $e');
      return null;
    }
  }

  /// Best-effort delete of the user document (Delete Account flow).
  static Future<void> deleteUserDoc() async {
    final String? id = uid;
    if (id == null) return;
    try {
      await _col.doc(id).delete();
    } catch (e) {
      debugPrint('deleteUserDoc failed: $e');
    }
  }
}
