import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../core/utils/server_api.dart';
import '../models/donation_record.dart';
import 'leaderboard_service.dart';

/// Firestore access for completed donations
/// (`users/{donorUid}/donations/{requestId}`).
///
/// Records are written ONLY by the request owner when a request is marked
/// fulfilled (the rules verify `markedByUid` owns a fulfilled request).
/// Doc id = requestId keeps writes idempotent.
///
/// Outcome of [DonationService.recordFulfillment] — the caller only
/// stamps donor/leaderboard aggregates when the record was NEWLY
/// created, so a repeated fulfilment of the same request cannot
/// double-count.
enum DonationRecordResult {
  created,
  alreadyRecorded,
  failed,

  /// The donation RECORD committed but the server-side aggregate stamp
  /// failed. The donation is real (safe to notify/thank), the aggregates
  /// are retried via stampLastDonation — distinct from `failed`, where
  /// even the record may not exist.
  stampFailed,
}

class DonationService {
  DonationService._();

  static FirebaseFirestore get _db => FirebaseFirestore.instance;
  static String? get _myUid => FirebaseAuth.instance.currentUser?.uid;

  static CollectionReference<Map<String, dynamic>> _col(String uid) =>
      _db.collection('users').doc(uid).collection('donations');

  /// Live donation history for the current user, newest first.
  static Stream<List<DonationRecord>> donationsStream() {
    final String? uid = _myUid;
    if (uid == null) {
      return Stream<List<DonationRecord>>.value(const <DonationRecord>[]);
    }
    return _col(uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snap) => snap.docs
            .map(DonationRecord.fromDoc)
            .toList(growable: false));
  }

  /// Live count of the current user's completed donations ("Blood given").
  static Stream<int> donationCountStream() {
    return donationsStream().map((List<DonationRecord> d) => d.length);
  }

  /// Fulfilment write in TWO steps — the donation record is a client
  /// transaction (rules verify the pledge + fulfilled request), then
  /// the donor/leaderboard aggregates go through `POST
  /// /donor-aggregate` which performs proof-check + aggregate writes +
  /// `aggregateCounted` flip in ONE server transaction.
  ///
  /// The aggregates used to be a client batch gated by rules checking
  /// the flag was unset — but rules can't verify the same batch flipped
  /// it, so a modified client could replay the +1 forever. Server-side
  /// enforcement closes that; rules now deny client writes to those
  /// fields entirely.
  ///
  /// A stamp failure returns `failed` — the donation record persists,
  /// so a retry reports alreadyRecorded and the caller's
  /// stampLastDonation repair re-calls the endpoint (which is
  /// idempotent via the flag).
  ///
  /// [donorName] is the leaderboard display name snapshot.
  static Future<DonationRecordResult> recordFulfillment({
    required String donorUid,
    required String markedByUid,
    required String requestId,
    required String requestTitle,
    required String donorName,
    String? hospitalName,
    String? bloodType,
    String? amount,
    String? city,
  }) async {
    try {
      final DocumentReference<Map<String, dynamic>> donationRef =
          _col(donorUid).doc(requestId);
      // ---- Donation record (client tx — rules verify pledge + --------
      // fulfilled request) -------------------------------------------
      final DonationRecordResult created =
          await _db.runTransaction<DonationRecordResult>((
              Transaction tx) async {
        final DocumentSnapshot<Map<String, dynamic>> donationSnap =
            await tx.get(donationRef);
        if (donationSnap.exists) {
          return DonationRecordResult.alreadyRecorded;
        }
        tx.set(donationRef, <String, dynamic>{
          'requestId': requestId,
          'requestTitle': requestTitle,
          'hospitalName': hospitalName,
          'bloodType': bloodType,
          'amount': amount,
          'city': city,
          'donorUid': donorUid,
          'markedByUid': markedByUid,
          'createdAt': FieldValue.serverTimestamp(),
        });
        return DonationRecordResult.created;
      });
      if (created != DonationRecordResult.created) return created;

      // ---- Aggregates via the server (proof + writes + flag flip ----
      // in ONE transaction — see _stampDonationAggregate).
      final bool stamped = await _stampDonationAggregate(
        donorUid: donorUid,
        requestId: requestId,
      );
      if (!stamped) {
        debugPrint('recordFulfillment aggregates failed');
        // The donation record IS committed — report stampFailed so the
        // caller can still notify/thank (the donation is real) while a
        // repair pass retries the aggregates.
        return DonationRecordResult.stampFailed;
      }
      return DonationRecordResult.created;
    } catch (e) {
      debugPrint('recordFulfillment failed: $e');
      return DonationRecordResult.failed;
    }
  }

  /// Stamps the donor doc + monthly leaderboard for a recorded donation
  /// via `POST /donor-aggregate {op:'donation'}`. The server verifies
  /// the donation doc (markedByUid == caller, request fulfilled +
  /// owned, aggregateCounted unset) and writes everything atomically —
  /// exactly once per donation. Returns false on transport/server
  /// failure so callers can retry via stampLastDonation.
  static Future<bool> _stampDonationAggregate({
    required String donorUid,
    required String requestId,
  }) async {
    final Map<String, dynamic>? res = await postAssistantApi(
      '/donor-aggregate',
      <String, Object?>{
        'op': 'donation',
        'donorUid': donorUid,
        'requestId': requestId,
        // Device-local month — monthlyStream queries by the same key,
        // so the server must file the entry under THIS bucket (server
        // UTC month would hide boundary donations).
        'month': LeaderboardService.currentMonthKey(),
      },
    );
    return res != null && res['ok'] == true;
  }

  /// Repairs donations whose server-side aggregate stamp never landed
  /// (`aggregateCounted` unset — transport failure, `no_donor`, or a
  /// `stampFailed` result the caller didn't retry). Scoped to donations
  /// THIS user marked as fulfiller — the read rule exposes exactly
  /// those. Best-effort, capped, never throws.
  static Future<void> sweepUncountedAggregates() async {
    final String? uid = _myUid;
    if (uid == null) return;
    try {
      final QuerySnapshot<Map<String, dynamic>> snap = await _db
          .collectionGroup('donations')
          .where('markedByUid', isEqualTo: uid)
          .limit(50)
          .get();
      for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
          in snap.docs) {
        try {
          if (doc.data()['aggregateCounted'] == true) continue;
          final List<String> segs = doc.reference.path.split('/');
          if (segs.length < 4 ||
              segs[0] != 'users' ||
              segs[2] != 'donations') {
            continue;
          }
          await _stampDonationAggregate(
            donorUid: segs[1],
            requestId: doc.id,
          );
        } catch (e) {
          debugPrint('donation aggregate repair failed: $e');
        }
      }
    } catch (e) {
      debugPrint('donation aggregate sweep failed: $e');
    }
  }

  /// Repair stamp for a recorded donation whose aggregate write died
  /// mid-flight (recordFulfillment returned `failed` after Tx1, or a
  /// legacy donation predates the flag). Delegates to the same
  /// `/donor-aggregate` endpoint — the server re-verifies the donation
  /// doc and flips `aggregateCounted` atomically, so this is a safe
  /// no-op once counted.
  ///
  /// Idempotent on (requestId, donorUid): skips unless THIS donation
  /// was recorded and not yet counted. Returns false only on a thrown
  /// error / endpoint failure (missing record = true, nothing to do).
  static Future<bool> stampLastDonation(
    String donorUid,
    String requestId, {
    String? donorName,
  }) async {
    try {
      // Idempotency: skip unless THIS donation was recorded and its
      // aggregate flip hasn't committed yet.
      final DocumentSnapshot<Map<String, dynamic>> donation = await _col(
              donorUid)
          .doc(requestId)
          .get();
      if (!donation.exists) return true;
      if (donation.data()?['aggregateCounted'] == true) return true;
      return await _stampDonationAggregate(
        donorUid: donorUid,
        requestId: requestId,
      );
    } catch (e) {
      debugPrint('stampLastDonation failed: $e');
      return false;
    }
  }
}
