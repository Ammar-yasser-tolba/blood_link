import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/blood_request_model.dart';
import '../models/pledge_model.dart';
import '../widgets/donation_quiz_dialog.dart';

/// Firestore access for request pledges
/// (`requests/{requestId}/pledges/{pledgerUid}`).
///
/// The pledge document id IS the pledger uid, so the database itself
/// prevents double-pledging. `pledgedUnits` on the request document is a
/// denormalized counter kept in sync by [pledge]/[cancelPledge]; the
/// security rules only allow a non-owner to change that single field by
/// exactly +/-1 while their pledge doc exists/doesn't.
class PledgeService {
  PledgeService._();

  static FirebaseFirestore get _db => FirebaseFirestore.instance;
  static String? get _myUid => FirebaseAuth.instance.currentUser?.uid;

  static CollectionReference<Map<String, dynamic>> _col(String requestId) =>
      _db.collection('requests').doc(requestId).collection('pledges');

  /// "My pledges" index stream: equality-only query on `pledge_index`
  /// (index-free — `where(userId) + orderBy(createdAt)` would need a
  /// composite index), sorted client-side newest-first and capped at
  /// [limit].
  static Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>>
      myPledgesIndexStream({int limit = 100}) {
    final String? uid = _myUid;
    if (uid == null) {
      return Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>>.value(
          const <QueryDocumentSnapshot<Map<String, dynamic>>>[]);
    }
    return _db
        .collection('pledge_index')
        .where('userId', isEqualTo: uid)
        .limit(limit)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snap) {
      final List<QueryDocumentSnapshot<Map<String, dynamic>>> docs =
          snap.docs.toList(growable: true);
      docs.sort((a, b) {
        final DateTime? x = a.data()['createdAt'] is Timestamp
            ? (a.data()['createdAt'] as Timestamp).toDate()
            : null;
        final DateTime? y = b.data()['createdAt'] is Timestamp
            ? (b.data()['createdAt'] as Timestamp).toDate()
            : null;
        if (x == null && y == null) return 0;
        if (x == null) return 1;
        if (y == null) return -1;
        return y.compareTo(x);
      });
      return docs;
    });
  }

  /// Live pledge list for one request, newest first.
  static Stream<List<PledgeModel>> pledgesStream(String requestId) {
    return _col(requestId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snap) => snap.docs
            .map(PledgeModel.fromDoc)
            .toList(growable: false));
  }

  /// The current user's pledge on [requestId], or null.
  static Stream<PledgeModel?> myPledgeStream(String requestId) {
    final String? uid = _myUid;
    if (uid == null) {
      return Stream<PledgeModel?>.value(null);
    }
    return pledgesStream(requestId).map((List<PledgeModel> pledges) {
      for (final PledgeModel p in pledges) {
        if (p.uid == uid) return p;
      }
      return null;
    });
  }

  /// One-shot fetch (fulfilment flow reads the full list anyway).
  /// [strict] rethrows read failures instead of returning an empty list —
  /// fulfilment must not mistake "could not read pledges" for "no
  /// pledges" and report success.
  static Future<List<PledgeModel>> listPledges(String requestId,
      {bool strict = false}) async {
    try {
      final QuerySnapshot<Map<String, dynamic>> snap =
          await _col(requestId).get();
      return snap.docs.map(PledgeModel.fromDoc).toList(growable: false);
    } catch (e) {
      debugPrint('listPledges failed: $e');
      if (strict) rethrow;
      return const <PledgeModel>[];
    }
  }

  /// Creates the pledge doc (id = uid, so duplicates overwrite harmlessly
  /// but we check first for a clean UX), then bumps `pledgedUnits`.
  static Future<bool> pledge({
    required BloodRequestModel request,
    required String name,
    String? avatarUrl,
    Map<String, String>? quizAnswers,
  }) async {
    final String? requestId = request.id;
    final String? uid = _myUid;
    if (requestId == null || requestId.isEmpty || uid == null) {
      return false;
    }
    // Pledges exist only on OPEN requests and never by the owner —
    // enforced client-side too so the UI never relies on rules alone.
    if (!request.isOpen || request.ownerId == uid) return false;
    try {
      final DocumentReference<Map<String, dynamic>> ref =
          _col(requestId).doc(uid);
      final DocumentSnapshot<Map<String, dynamic>> existing =
          await ref.get();
      if (existing.exists) return true; // already pledged
      await ref.set(<String, dynamic>{
        'uid': uid,
        'name': name,
        'avatarUrl': avatarUrl,
        'status': 'pending',
        // T3: only the pass/fail result is stored — the raw quiz answers
        // (health details) must never be persisted on a pledge doc.
        if (quizAnswers != null) ...<String, dynamic>{
          'quizPassed': DonationQuizDialog.isPassed(quizAnswers),
          'quizAt': FieldValue.serverTimestamp(),
        },
        'createdAt': FieldValue.serverTimestamp(),
      });
      // Denormalized counter — rules allow exactly +1 while the pledge
      // doc exists. Best-effort: the pledge itself is the source of truth.
      try {
        await _db.collection('requests').doc(requestId).set(
            <String, dynamic>{
              'pledgedUnits': FieldValue.increment(1),
            },
            SetOptions(merge: true));
      } catch (e) {
        debugPrint('pledgedUnits increment failed: $e');
      }
      // Index entry so "My pledges" can list this user's pledges without
      // scanning every request's subcollection.
      try {
        await _db
            .collection('pledge_index')
            .doc('${requestId}_$uid')
            .set(<String, dynamic>{
          'userId': uid,
          'requestId': requestId,
          'createdAt': FieldValue.serverTimestamp(),
        });
      } catch (e) {
        debugPrint('pledge_index write failed: $e');
      }
      return true;
    } catch (e) {
      debugPrint('pledge failed: $e');
      return false;
    }
  }

  /// T5: the pledger toggles "I'm on my way" on their own pledge doc.
  /// One tap flips it; the timestamp always refreshes to now.
  static Future<bool> setOnMyWay(String requestId, bool value) async {
    final String? uid = _myUid;
    if (uid == null || requestId.isEmpty) return false;
    try {
      await _col(requestId).doc(uid).set(<String, dynamic>{
        'onMyWay': value,
        'onMyWayAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return true;
    } catch (e) {
      debugPrint('setOnMyWay failed: $e');
      return false;
    }
  }

  /// T5: the request owner confirms a pledger arrived. Stamps the pledge
  /// and increments the request's `collectedUnits` exactly once — repeat
  /// calls on an already-arrived pledge are no-ops.
  static Future<bool> confirmArrival(
      String requestId, PledgeModel pledge) async {
    if (pledge.arrived) return true;
    try {
      await _col(requestId).doc(pledge.uid).set(<String, dynamic>{
        'arrived': true,
        'arrivedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      await _db.collection('requests').doc(requestId).set(
          <String, dynamic>{
            'collectedUnits': FieldValue.increment(1),
          }, SetOptions(merge: true));
      return true;
    } catch (e) {
      debugPrint('confirmArrival failed: $e');
      return false;
    }
  }

  /// Cancels the current user's pledge: delete their doc, then -1.
  static Future<bool> cancelPledge(String requestId) async {
    final String? uid = _myUid;
    if (uid == null || requestId.isEmpty) return false;
    try {
      await _col(requestId).doc(uid).delete();
      try {
        await _db.collection('requests').doc(requestId).set(
            <String, dynamic>{
              'pledgedUnits': FieldValue.increment(-1),
            },
            SetOptions(merge: true));
      } catch (e) {
        debugPrint('pledgedUnits decrement failed: $e');
      }
      try {
        await _db
            .collection('pledge_index')
            .doc('${requestId}_$uid')
            .delete();
      } catch (e) {
        debugPrint('pledge_index delete failed: $e');
      }
      return true;
    } catch (e) {
      debugPrint('cancelPledge failed: $e');
      return false;
    }
  }
}
