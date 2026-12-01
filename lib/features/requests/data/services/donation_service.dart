import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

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
  /// the donor/leaderboard aggregates are stamped client-side: the
  /// rules verify the donation's `aggregateCounted` flag is unset and
  /// the same batch flips it, making the stamp exactly-once.
  ///
  /// A stamp failure returns `stampFailed` — the donation record
  /// persists (safe to notify/thank), and stampLastDonation /
  /// sweepUncountedAggregates retry the aggregates later.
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

      // ---- Aggregates — client batch, exactly-once via the ---------
      // donation doc's aggregateCounted flag (see
      // _applyDonationAggregates).
      final bool stamped = await _applyDonationAggregates(
        donorUid: donorUid,
        requestId: requestId,
        donorName: donorName,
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
  /// in ONE batch together with the `aggregateCounted` flip — the rules
  /// verify the flag is still unset (committed state), so the batch can
  /// only ever count the donation once. Idempotent: skips when the
  /// donation doc is missing or already counted. Returns false only on
  /// a thrown error / commit failure.
  static Future<bool> _applyDonationAggregates({
    required String donorUid,
    required String requestId,
    String? donorName,
  }) async {
    try {
      final DocumentReference<Map<String, dynamic>> donationRef =
          _col(donorUid).doc(requestId);
      final DocumentSnapshot<Map<String, dynamic>> donationSnap =
          await donationRef.get();
      if (!donationSnap.exists) return true; // nothing recorded
      if (donationSnap.data()?['aggregateCounted'] == true) {
        return true; // already counted — safe no-op
      }
      // Prefer the deterministic donors/{uid} doc; fall back to a legacy
      // random-id doc for pre-migration entries. A missing donor doc
      // only skips the donor stamp — the leaderboard count must still
      // land before the flag flips or it is lost forever.
      DocumentReference<Map<String, dynamic>> donorRef =
          _db.collection('donors').doc(donorUid);
      DocumentSnapshot<Map<String, dynamic>> donorSnap =
          await donorRef.get();
      if (!donorSnap.exists) {
        // No orderBy(documentId): Firestore can't composite-index
        // __name__, so that query could FAILED_PRECONDITION. Legacy
        // dupes are rare — pick the smallest id client-side instead.
        final QuerySnapshot<Map<String, dynamic>> snap = await _db
            .collection('donors')
            .where('ownerId', isEqualTo: donorUid)
            .get();
        if (snap.docs.isNotEmpty) {
          donorRef = snap.docs
              .reduce((a, b) => a.id.compareTo(b.id) <= 0 ? a : b)
              .reference;
          donorSnap = await donorRef.get();
        }
      }
      final String month = LeaderboardService.currentMonthKey();
      final DocumentReference<Map<String, dynamic>> boardRef = _db
          .collection('leaderboard')
          .doc(LeaderboardService.entryId(donorUid, month));
      final DocumentSnapshot<Map<String, dynamic>> userSnap =
          await _db.collection('users').doc(donorUid).get();
      final DocumentSnapshot<Map<String, dynamic>> boardSnap =
          await boardRef.get();
      final bool donorStampNeeded =
          donorSnap.exists &&
          donorSnap.data()?['lastDonationRequestId'] != requestId;
      final bool boardNeeded =
          _myUid != null && boardSnap.data()?['requestId'] != requestId;
      final Object? userName = userSnap.data()?['name'];
      final Object? donorDocName = donorSnap.data()?['name'];
      final WriteBatch batch = _db.batch();
      batch.update(donationRef, <String, dynamic>{
        'aggregateCounted': true,
      });
      if (donorStampNeeded) {
        batch.set(donorRef, <String, dynamic>{
          'lastDonationAt': FieldValue.serverTimestamp(),
          // The rules bind this stamp to a specific fulfilled request —
          // they verify the donation record for it exists.
          'lastDonationRequestId': requestId,
          // Public badge counters — rules allow the fulfiller to change
          // exactly these display fields on a donor doc.
          'donationCount': FieldValue.increment(1),
          'verifiedDonor': true,
        }, SetOptions(merge: true));
      }
      if (boardNeeded) {
        batch.set(boardRef, <String, dynamic>{
          'uid': donorUid,
          'name': donorName ??
              (userName is String && userName.isNotEmpty
                  ? userName
                  : (donorDocName is String && donorDocName.isNotEmpty
                      ? donorDocName
                      : 'Donor')),
          'month': month,
          'count': FieldValue.increment(1),
          'showOnLeaderboard':
              userSnap.data()?['leaderboardOptIn'] as bool? ?? true,
          'requestId': requestId,
          'markedByUid': _myUid,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      await batch.commit();
      return true;
    } catch (e) {
      debugPrint('donation aggregate stamp failed: $e');
      return false;
    }
  }

  /// Repairs donations whose aggregate stamp never landed
  /// (`aggregateCounted` unset — a `stampFailed` result the caller
  /// didn't retry, or a legacy donation predating the flag). Scoped to
  /// donations THIS user marked as fulfiller — the read rule exposes
  /// exactly those. Best-effort, capped, never throws.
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
          await _applyDonationAggregates(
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
  /// mid-flight (recordFulfillment returned `stampFailed`, or a legacy
  /// donation predates the flag). Delegates to the same
  /// [_applyDonationAggregates] batch — a safe no-op once counted.
  ///
  /// Idempotent on (requestId, donorUid): skips unless THIS donation
  /// was recorded and not yet counted. Returns false only on a thrown
  /// error (missing record = true, nothing to do).
  static Future<bool> stampLastDonation(
    String donorUid,
    String requestId, {
    String? donorName,
  }) async {
    return _applyDonationAggregates(
      donorUid: donorUid,
      requestId: requestId,
      donorName: donorName,
    );
  }
}
