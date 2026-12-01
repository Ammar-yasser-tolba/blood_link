import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../core/utils/server_api.dart';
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

  /// Submits a rating for [pledge] on [request] — CREATE-ONLY (rules
  /// deny owner updates; the same doc id makes re-submits no-ops).
  /// Stamps the donor's aggregate counters best-effort via the server.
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
      // count the aggregate for ONE rating. A direct set is atomic
      // — the loser gets permission-denied (create rules reject writes
      // to an existing doc) and falls into the exists check below.
      // The server reads the STORED stars from the rating doc when it
      // stamps the aggregate, so a repair pass can't substitute a
      // different value than what was actually saved.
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
        // silently swallowed.
        DocumentSnapshot<Map<String, dynamic>>? existing;
        try {
          existing = await ref.get();
        } catch (_) {}
        if (existing == null || !existing.exists) {
          debugPrint('submitRating write failed');
          return false;
        }
      }
      // Aggregate via `POST /donor-aggregate {op:'rating'}`: the server
      // verifies the rating doc (requestOwnerId == caller, request
      // fulfilled + owned, aggregateCounted unset, donor doc exists)
      // and writes ratingSum/ratingCount + flips the flag in ONE
      // transaction — exactly once, and a modified client can no
      // longer replay the bump by skipping the flag flip (rules deny
      // client writes to those fields entirely). Best-effort: the
      // rating doc is the source of truth; a failed stamp is retried
      // the next time the same rating is submitted (the endpoint is
      // idempotent via the flag).
      await _stampRatingAggregate(
        donorUid: pledge.uid,
        requestId: requestId,
      );
      return true;
    } catch (e) {
      debugPrint('submitRating failed: $e');
      return false;
    }
  }

  /// Repairs ratings whose server-side aggregate stamp never landed
  /// (`aggregateCounted` unset — transport failure or `no_donor`).
  /// Scoped to ratings THIS user owns as request owner. Best-effort,
  /// capped, never throws.
  static Future<void> sweepUncountedAggregates() async {
    final String? uid = _myUid;
    if (uid == null) return;
    try {
      final QuerySnapshot<Map<String, dynamic>> snap = await _col
          .where('requestOwnerId', isEqualTo: uid)
          .limit(50)
          .get();
      for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
          in snap.docs) {
        try {
          if (doc.data()['aggregateCounted'] == true) continue;
          final Object? rid = doc.data()['requestId'];
          final Object? did = doc.data()['donorUid'];
          if (rid is! String || rid.isEmpty ||
              did is! String || did.isEmpty) {
            continue;
          }
          await _stampRatingAggregate(donorUid: did, requestId: rid);
        } catch (e) {
          debugPrint('rating aggregate repair failed: $e');
        }
      }
    } catch (e) {
      debugPrint('rating aggregate sweep failed: $e');
    }
  }

  /// Stamps ratingSum/ratingCount on the donor's donors doc via
  /// `POST /donor-aggregate {op:'rating'}`. The server reads the STORED
  /// stars from the rating doc (so a retry can't substitute a different
  /// value) and flips `aggregateCounted` atomically. Best-effort —
  /// returns void; failures are logged inside postAssistantApi.
  static Future<void> _stampRatingAggregate({
    required String donorUid,
    required String requestId,
  }) async {
    await postAssistantApi('/donor-aggregate', <String, Object?>{
      'op': 'rating',
      'donorUid': donorUid,
      'requestId': requestId,
    });
  }
}
