import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/utils/date_formatter.dart';
import 'blood_data_service.dart';
import '../../../notifications/data/services/notification_service.dart';

/// One saved search ("watch"): notify me when a new request matches
/// blood group + governorate, optionally urgent-only.
/// Top-level `watches` collection with `userId` = owner so matches can
/// be found across all users when a request is created.
class Watch {
  const Watch({
    required this.id,
    required this.userId,
    this.bloodGroup,
    this.governorate,
    this.urgentOnly = false,
    this.createdAt,
  });

  final String id;
  final String userId;
  final String? bloodGroup;
  final String? governorate;
  final bool urgentOnly;
  final DateTime? createdAt;

  factory Watch.fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final Map<String, dynamic> m = doc.data();
    final Object? at = m['createdAt'];
    final Object? uid = m['userId'];
    final Object? bg = m['bloodGroup'];
    final Object? gov = m['governorate'];
    final Object? urg = m['urgentOnly'];
    return Watch(
      id: doc.id,
      // `is` guards — corrupt console/legacy values must not throw
      // inside a snapshot .map and kill the watches stream.
      userId: uid is String ? uid : '',
      bloodGroup: bg is String ? bg : null,
      governorate: gov is String ? gov : null,
      urgentOnly: urg is bool ? urg : false,
      createdAt: parseStoredDate(at),
    );
  }

  /// True when [bloodType]/[gov]/[isUrgent] satisfy this watch.
  bool matches({
    required String bloodType,
    required String? gov,
    required bool isUrgent,
  }) {
    if (urgentOnly && !isUrgent) return false;
    final String bg = (bloodGroup ?? '').trim().toLowerCase();
    if (bg.isNotEmpty && bg != bloodType.trim().toLowerCase()) {
      return false;
    }
    // Governorate compare goes through the shared city-alias table —
    // a watch saved as 'القاهرة' must still match a request stored as
    // 'Cairo' (and vice versa); plain lowercase equality missed them.
    final String g = BloodDataService.cityKey(governorate);
    if (g.isNotEmpty &&
        g != BloodDataService.cityKey(gov)) {
      return false;
    }
    return true;
  }
}

class WatchService {
  WatchService._();

  static FirebaseFirestore get _db => FirebaseFirestore.instance;
  static String? get _myUid => FirebaseAuth.instance.currentUser?.uid;

  /// Sanitizes a watch doc-id key part — '/' is illegal in Firestore
  /// doc ids; everything else (incl. non-ASCII city names) is kept so
  /// distinct watches can't collapse into one id.
  static String safe(String value) =>
      value.trim().replaceAll('/', '_').replaceAll(RegExp(r'\s+'), '_');

  /// Live watches of the current user, newest first.
  ///
  /// No orderBy on the query: `where(userId) + orderBy(createdAt)` needs a
  /// composite index that is not guaranteed to be deployed, and a missing
  /// index fails the whole stream. Sorting client-side works with or
  /// without the index (firestore.indexes.json also declares it).
  static Stream<List<Watch>> myWatchesStream() {
    final String? uid = _myUid;
    if (uid == null) {
      return Stream<List<Watch>>.value(const <Watch>[]);
    }
    return _db
        .collection('watches')
        .where('userId', isEqualTo: uid)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snap) {
      final List<Watch> watches =
          snap.docs.map(Watch.fromDoc).toList(growable: false);
      watches.sort(_newestFirst);
      return watches;
    });
  }

  static int _newestFirst(Watch a, Watch b) {
    final DateTime? x = a.createdAt;
    final DateTime? y = b.createdAt;
    if (x == null && y == null) return 0;
    if (x == null) return 1;
    if (y == null) return -1;
    return y.compareTo(x);
  }

  static Future<bool> addWatch({
    String? bloodGroup,
    String? governorate,
    bool urgentOnly = false,
  }) async {
    final String? uid = _myUid;
    if (uid == null) return false;
    try {
      // Dedupe: an identical watch (same group + governorate + urgency)
      // would only produce duplicate match notifications.
      final QuerySnapshot<Map<String, dynamic>> mine = await _db
          .collection('watches')
          .where('userId', isEqualTo: uid)
          .get();
      final String bg = (bloodGroup ?? '').trim().toLowerCase();
      // Normalize governorate through the shared alias table so 'Cairo'
      // and 'القاهرة' dedupe instead of stacking duplicate watch docs.
      final String gov = BloodDataService.cityKey(governorate);
      for (final QueryDocumentSnapshot<Map<String, dynamic>> d
          in mine.docs) {
        final Map<String, dynamic> m = d.data();
        // `is` guards — one corrupt watch doc must not throw here and
        // make EVERY future addWatch fail.
        final Object? wBg = m['bloodGroup'];
        final Object? wGov = m['governorate'];
        final Object? wUrg = m['urgentOnly'];
        if (((wBg is String ? wBg : '')).trim().toLowerCase() ==
                bg &&
            BloodDataService.cityKey(wGov is String ? wGov : null) ==
                gov &&
            (wUrg is bool ? wUrg : false) == urgentOnly) {
          return true; // already watching this exact combination
        }
      }
      // Deterministic doc id makes the write idempotent — two racing
      // addWatch calls (double-tap before the dedupe query returns)
      // overwrite the SAME doc instead of stacking duplicates. '/' is
      // illegal in doc ids, so sanitize the key parts.
      // '+'/'-' are BOTH stripped by the sanitizer — 'A+' and 'A-'
      // would collide into one doc id and silently replace each other.
      // Encode the sign distinctly before sanitizing.
      final String bgKey = safe(
          bg.replaceAll('+', 'pos').replaceAll('-', 'neg'));
      final String govKey = safe(gov);
      final String docId =
          '${uid}_${bgKey}_${govKey}_${urgentOnly ? 1 : 0}';
      await _db.collection('watches').doc(docId).set(
          <String, dynamic>{
            'userId': uid,
            // Null filters ("Any" blood group / all governorates) are
            // OMITTED, not written as null — the create rule requires a
            // present bloodGroup to be a string, so an explicit null
            // used to get every "Any" watch denied.
            if (bloodGroup != null && bloodGroup.trim().isNotEmpty)
              'bloodGroup': bloodGroup.trim(),
            if (governorate != null && governorate.trim().isNotEmpty)
              'governorate': governorate.trim(),
            'urgentOnly': urgentOnly,
            'createdAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true));
      return true;
    } catch (e) {
      debugPrint('addWatch failed: $e');
      return false;
    }
  }

  static Future<bool> deleteWatch(String watchId) async {
    try {
      await _db.collection('watches').doc(watchId).delete();
      return true;
    } catch (e) {
      debugPrint('deleteWatch failed: $e');
      return false;
    }
  }

  /// Called after a request is created: every watch that matches the
  /// new request's blood group / governorate / urgency gets an
  /// in-app notification (type 'watch'). Best-effort.
  static Future<void> notifyMatches({
    required String title,
    required String requestId,
    required String? requestOwnerId,
    required String bloodType,
    required String? governorate,
    required bool isUrgent,
  }) async {
    try {
      // Watches are few; fetch all and match client-side so watches
      // with a null ("any") blood group or governorate still hit. The
      // limit bounds read cost if the collection ever grows large.
      final QuerySnapshot<Map<String, dynamic>> snap = await _db
          .collection('watches')
          .limit(5000)
          .get();
      // One notification per USER: spelling-variant watches ('Cairo' vs
      // 'cairo', legacy free-text) can both match the same request and
      // would otherwise spam duplicate notifications.
      final Set<String> notified = <String>{};
      for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
          in snap.docs) {
        final Watch w = Watch.fromDoc(doc);
        if (w.userId == requestOwnerId) continue;
        if (!w.matches(
          bloodType: bloodType,
          gov: governorate,
          isUrgent: isUrgent,
        )) {
          continue;
        }
        // Mark notified ONLY after a watch actually matched — adding the
        // uid before matches() meant a user's FIRST non-matching watch
        // suppressed notifications for their SECOND matching one.
        if (!notified.add(w.userId)) continue;
        // Route through NotificationService.notify so the recipient's
        // per-category mute preferences (and block list) are respected —
        // a raw batch write would bypass both.
        unawaited(NotificationService.notify(
          userId: w.userId,
          type: 'watch',
          title: 'Saved search match',
          body: 'New request matching your watch: "$title"',
          // senderId enables the recipient-blocked-sender check in
          // NotificationService.notify — watchers who blocked the
          // requester must not be notified.
          senderId: requestOwnerId,
          requestId: requestId,
          requestOwnerId: requestOwnerId,
          // The rules bind 'watch' notifications to a real watch doc
          // owned by the recipient — cite the doc that matched.
          watchId: w.id,
        ));
      }
    } catch (e) {
      debugPrint('notifyMatches failed: $e');
    }
  }
}
