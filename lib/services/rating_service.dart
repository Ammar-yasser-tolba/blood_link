import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/blood_request_model.dart';
import '../models/pledge_model.dart';

/// Donor ratings & reviews (evolution T2).
///
/// One rating per (request, pledger): doc id `${requestId}_${donorUid}`
/// under the top-level `ratings` collection. Only the request owner of a
/// FULFILLED request may create it (enforced by rules). Aggregate
/// `ratingSum`/`ratingCount` are denormalized onto the donor's `donors`
/// doc so lists and profiles show the average without extra reads.
class RatingService {
  RatingService._();

  static FirebaseFirestore get _db => FirebaseFirestore.instance;
  static String? get _myUid => FirebaseAuth.instance.currentUser?.uid;

  static CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('ratings');

  static String _docId(String requestId, String donorUid) =>
      '${requestId}_$donorUid';

  /// Live ratings the CURRENT user (as request owner) already left on
  /// [requestId] — used to show "Rated" instead of "Rate" in the
  /// pledges dialog.
  static Stream<Set<String>> myRatingsStream(String requestId) {
    final String? uid = _myUid;
    if (uid == null) return Stream<Set<String>>.value(const <String>{});
    return _col
        .where('requestId', isEqualTo: requestId)
        .where('requestOwnerId', isEqualTo: uid)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snap) => snap.docs
            .map((QueryDocumentSnapshot<Map<String, dynamic>> d) {
              final Object? v = d.data()['donorUid'];
              return v is String ? v : '';
            })
            .where((String s) => s.isNotEmpty)
            .toSet());
  }

  /// Submits (or overwrites — same doc id) a rating for [pledge] on
  /// [request]. Updates the donor's aggregate counters best-effort.
  static Future<bool> submitRating({
    required BloodRequestModel request,
    required PledgeModel pledge,
    required int stars,
    String? comment,
  }) async {
    final String? requestId = request.id;
    final String? ownerId = _myUid;
    if (requestId == null ||
        requestId.isEmpty ||
        ownerId == null ||
        stars < 1 ||
        stars > 5) {
      return false;
    }
    try {
      final DocumentReference<Map<String, dynamic>> ref =
          _col.doc(_docId(requestId, pledge.uid));
      // Create-only write, NO read pre-check: the old get()->set() pair
      // let two concurrent submits both pass the exists check and both
      // bump the donor aggregate for ONE rating. A direct set is atomic
      // — the loser gets permission-denied (create rules reject writes
      // to an existing doc) and falls into the exists check below.
      // The stars that count toward the aggregate are the ones STORED
      // on the rating doc — a repair pass after a failed bump must not
      // use a different value the user typed on retry.
      int countedStars = stars;
      try {
        await ref.set(<String, dynamic>{
          'requestId': requestId,
          'requestOwnerId': ownerId,
          'donorUid': pledge.uid,
          'donorName': pledge.name,
          'stars': stars,
          // Rules cap comment at 1000 chars — truncate like notify()
          // does for title/body so an over-long note can't get the
          // whole rating write denied.
          'comment': (comment ?? '').trim().length > 950
              ? '${(comment ?? '').trim().substring(0, 947)}...'
              : (comment ?? '').trim(),
          'createdAt': FieldValue.serverTimestamp(),
        });
      } catch (_) {
        // Denied — almost always "already rated". Verify before
        // reporting success so a genuine rules/other failure isn't
        // silently swallowed, and read the STORED stars for the
        // aggregate repair below.
        DocumentSnapshot<Map<String, dynamic>>? existing;
        try {
          existing = await ref.get();
        } catch (_) {}
        if (existing == null || !existing.exists) {
          debugPrint('submitRating write failed');
          return false;
        }
        countedStars = existing.data()?['stars'] as int? ?? stars;
      }
      // Aggregate exactly-once via a single-use rating_marks doc: its
      // CREATE is atomic, so of N concurrent callers exactly one wins
      // the duty to bump ratingSum/ratingCount. If the bump then fails
      // the marker is deleted so a later submit retries it — the old
      // fire-and-forget bump could be lost forever.
      final DocumentReference<Map<String, dynamic>> markRef = _db
          .collection('rating_marks')
          .doc(_docId(requestId, pledge.uid));
      bool acquired = false;
      try {
        await markRef.set(<String, dynamic>{
          'ownerId': ownerId,
          'requestId': requestId,
          'donorUid': pledge.uid,
          'createdAt': FieldValue.serverTimestamp(),
        });
        acquired = true;
      } catch (_) {
        acquired = false; // marker exists — aggregate already counted
      }
      if (acquired) {
        final bool bumped = await _bumpDonorAggregate(
          donorUid: pledge.uid,
          requestId: requestId,
          deltaSum: countedStars,
          deltaCount: 1,
        );
        if (!bumped) {
          // Release the marker so the next submitRating retries.
          try {
            await markRef.delete();
          } catch (_) {}
        }
      }
      return true;
    } catch (e) {
      debugPrint('submitRating failed: $e');
      return false;
    }
  }

  /// Increments ratingSum/ratingCount on the donor's donors doc
  /// (found by ownerId). Best-effort — the rating doc is the source of
  /// truth and rules constrain non-owner writes to these counters.
  static Future<bool> _bumpDonorAggregate({
    required String donorUid,
    required String requestId,
    required int deltaSum,
    required int deltaCount,
  }) async {
    if (deltaSum == 0 && deltaCount == 0) return true;
    try {
      // Prefer the deterministic donors/{uid} doc; fall back to a legacy
      // random-id doc for pre-migration entries.
      DocumentReference<Map<String, dynamic>>? ref =
          _db.collection('donors').doc(donorUid);
      if (!(await ref.get()).exists) {
        // No orderBy(documentId) — __name__ can't be composite-indexed;
        // pick the smallest legacy id client-side instead.
        final QuerySnapshot<Map<String, dynamic>> snap = await _db
            .collection('donors')
            .where('ownerId', isEqualTo: donorUid)
            .get();
        // No donor doc yet — report failure so the caller RELEASES the
        // marker. Keeping it would freeze the aggregate forever: a
        // donor who creates their entry later would never get this
        // rating counted (previously returned true = marker stuck).
        if (snap.docs.isEmpty) return false;
        ref = snap.docs
            .reduce((a, b) => a.id.compareTo(b.id) <= 0 ? a : b)
            .reference;
      }
      // Exactly-once token on the rating doc itself: the rules check
      // aggregateCounted == unset before allowing the donor aggregate
      // bump, and this batch flips it atomically with the bump — the
      // lastRatingRequestId-alternation replay is closed.
      final DocumentReference<Map<String, dynamic>> ratingRef =
          _col.doc('${requestId}_$donorUid');
      final DocumentSnapshot<Map<String, dynamic>> ratingSnap =
          await ratingRef.get();
      if (ratingSnap.data()?['aggregateCounted'] == true) return true;
      final WriteBatch batch = _db.batch();
      batch.update(ratingRef, <String, dynamic>{
        'aggregateCounted': true,
      });
      batch.set(ref, <String, dynamic>{
        'ratingSum': FieldValue.increment(deltaSum),
        'ratingCount': FieldValue.increment(deltaCount),
        'updatedAt': FieldValue.serverTimestamp(),
        // The rules bind this aggregate bump to a real rating doc on a
        // fulfilled request the caller owns.
        'lastRatingRequestId': requestId,
      }, SetOptions(merge: true));
      await batch.commit();
      return true;
    } catch (e) {
      debugPrint('rating aggregate failed: $e');
      return false;
    }
  }
}
