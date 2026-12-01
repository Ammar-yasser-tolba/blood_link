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
            .map((QueryDocumentSnapshot<Map<String, dynamic>> d) =>
                d.data()['donorUid'] as String? ?? '')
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
      // One rating per request per donor — rules allow create only.
      // The read rule cannot evaluate a doc that does not exist yet
      // (resource == null), so this get() throws permission-denied for a
      // FIRST-time rating — that is "not rated yet", not a failure.
      // An existing rating is readable by the owner and short-circuits.
      bool exists = false;
      try {
        exists = (await ref.get()).exists;
      } catch (_) {
        exists = false;
      }
      if (exists) return true;
      await ref.set(<String, dynamic>{
        'requestId': requestId,
        'requestOwnerId': ownerId,
        'donorUid': pledge.uid,
        'donorName': pledge.name,
        'stars': stars,
        'comment': (comment ?? '').trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      unawaited(_bumpDonorAggregate(
        donorUid: pledge.uid,
        requestId: requestId,
        deltaSum: stars,
        deltaCount: 1,
      ));
      return true;
    } catch (e) {
      debugPrint('submitRating failed: $e');
      return false;
    }
  }

  /// Increments ratingSum/ratingCount on the donor's donors doc
  /// (found by ownerId). Best-effort — the rating doc is the source of
  /// truth and rules constrain non-owner writes to these counters.
  static Future<void> _bumpDonorAggregate({
    required String donorUid,
    required String requestId,
    required int deltaSum,
    required int deltaCount,
  }) async {
    if (deltaSum == 0 && deltaCount == 0) return;
    try {
      // Prefer the deterministic donors/{uid} doc; fall back to a legacy
      // random-id doc for pre-migration entries.
      DocumentReference<Map<String, dynamic>>? ref =
          _db.collection('donors').doc(donorUid);
      if (!(await ref.get()).exists) {
        final QuerySnapshot<Map<String, dynamic>> snap = await _db
            .collection('donors')
            .where('ownerId', isEqualTo: donorUid)
            .limit(1)
            .orderBy(FieldPath.documentId)
            .get();
        if (snap.docs.isEmpty) return;
        ref = snap.docs.first.reference;
      }
      await ref.set(<String, dynamic>{
        'ratingSum': FieldValue.increment(deltaSum),
        'ratingCount': FieldValue.increment(deltaCount),
        'updatedAt': FieldValue.serverTimestamp(),
        // The rules bind this aggregate bump to a real rating doc on a
        // fulfilled request the caller owns.
        'lastRatingRequestId': requestId,
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('rating aggregate failed: $e');
    }
  }
}
