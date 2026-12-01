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
enum DonationRecordResult { created, alreadyRecorded, failed }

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

  /// Fulfilment write in TWO sequential transactions — NOT one.
  ///
  /// Rules `get()`/`exists()` only see COMMITTED state, never writes
  /// pending in the same transaction: the donor-stamp branch verifies
  /// `donationStampVerified(...)` which reads the donation doc — inside
  /// a single tx that doc doesn't exist yet, so the stamp was ALWAYS
  /// permission-denied and the whole transaction (donation record
  /// included) aborted for every donor who has a donors doc.
  ///
  /// Tx1 creates the donation record (idempotent via alreadyRecorded —
  /// rules verify the pledge + fulfilled request, all committed state).
  /// Tx2 then stamps the donor doc + bumps the leaderboard; by then the
  /// donation doc is committed and donationStampVerified passes. Both
  /// aggregate writes carry their own idempotency guards
  /// (lastDonationRequestId / board.requestId) read inside the tx.
  ///
  /// A Tx2 failure returns `failed` — the donation record persists, so
  /// a retry reports alreadyRecorded and the caller's stampLastDonation
  /// repair covers the donor stamp (the leaderboard count is the only
  /// field that can stay missing, same as the pre-atomic behavior).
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
      final DocumentReference<Map<String, dynamic>> userRef =
          _db.collection('users').doc(donorUid);
      // Resolve the donor doc OUTSIDE the transaction (the legacy
      // random-id fallback needs a query, which transactions can't run).
      // Deterministic donors/{uid} is preferred; the query result is
      // re-read inside the tx so a stale pointer can't corrupt data.
      DocumentReference<Map<String, dynamic>> donorRef =
          _db.collection('donors').doc(donorUid);
      DocumentSnapshot<Map<String, dynamic>> donorProbe =
          await donorRef.get();
      if (!donorProbe.exists) {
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
        }
      }
      final String month = LeaderboardService.currentMonthKey();
      final DocumentReference<Map<String, dynamic>> boardRef = _db
          .collection('leaderboard')
          .doc(LeaderboardService.entryId(donorUid, month));
      // ---- Tx1: donation record only --------------------------------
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

      // ---- Tx2: aggregates, AFTER the donation doc is committed -----
      try {
        await _db.runTransaction<void>((Transaction tx) async {
          // ALL reads before ANY write — Firestore transactions reject
          // a read issued after a write, so the donor/user/board docs
          // must all be fetched up front (the old order threw whenever
          // the donor stamp was needed, losing the leaderboard count).
          final DocumentSnapshot<Map<String, dynamic>> donorSnap =
              await tx.get(donorRef);
          final DocumentSnapshot<Map<String, dynamic>> userSnap =
              await tx.get(userRef);
          final DocumentSnapshot<Map<String, dynamic>> boardSnap =
              await tx.get(boardRef);
          // The donation doc itself must be read too — its
          // aggregateCounted flag is the exactly-once token the rules
          // check (committed state only, so the flip below is invisible
          // to THIS tx's rule evaluation but blocks every later replay).
          final DocumentSnapshot<Map<String, dynamic>> donationSnap =
              await tx.get(donationRef);
          final bool aggregatesPending =
              donationSnap.data()?['aggregateCounted'] != true;
          // Donor stamp — idempotent per request via
          // lastDonationRequestId AND the donation doc's
          // aggregateCounted flag. Only when a donor doc actually
          // exists; a missing doc means nothing to stamp.
          if (aggregatesPending &&
              donorSnap.exists &&
              donorSnap.data()?['lastDonationRequestId'] != requestId) {
            tx.set(donorRef, <String, dynamic>{
              'lastDonationAt': FieldValue.serverTimestamp(),
              'lastDonationRequestId': requestId,
              'donationCount': FieldValue.increment(1),
              'verifiedDonor': true,
            }, SetOptions(merge: true));
          }

          // Leaderboard — same shape LeaderboardService.recordDonation
          // wrote, plus a per-request replay guard read inside the tx.
          final bool show =
              userSnap.data()?['leaderboardOptIn'] as bool? ?? true;
          final bool alreadyCounted =
              !aggregatesPending ||
              boardSnap.data()?['requestId'] == requestId;
          if (!alreadyCounted) {
            tx.set(boardRef, <String, dynamic>{
              'uid': donorUid,
              'name': donorName,
              'month': month,
              'count': FieldValue.increment(1),
              'showOnLeaderboard': show,
              'requestId': requestId,
              'markedByUid': markedByUid,
              'updatedAt': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
          }
          // Flip the exactly-once token unconditionally: the tx is
          // atomic, so reaching this point means every pending aggregate
          // wrote (or was already counted). Legacy donations counted
          // before this flag existed get it stamped here too, closing
          // the lastDonationRequestId-alternation replay on them.
          if (aggregatesPending) {
            tx.update(donationRef, <String, dynamic>{
              'aggregateCounted': true,
            });
          }
        });
      } catch (e) {
        debugPrint('recordFulfillment aggregates failed: $e');
        return DonationRecordResult.failed;
      }
      return DonationRecordResult.created;
    } catch (e) {
      debugPrint('recordFulfillment failed: $e');
      return DonationRecordResult.failed;
    }
  }

  /// Best-effort stamp of `lastDonationAt` on the donor's donors/{id} doc
  /// (found by ownerId). Display-only field; rules allow any signed-in
  /// user to change ONLY this field on a donor doc.
  ///
  /// Idempotent on (requestId, donorUid): the stamp + counter bump only
  /// run when the donation record for that pair exists — a second
  /// fulfilment of the same request cannot double-count. Returns false
  /// only on a thrown error (missing record / no donor doc = true, there
  /// is simply nothing to stamp).
  static Future<bool> stampLastDonation(
    String donorUid,
    String requestId, {
    String? donorName,
  }) async {
    try {
      // Idempotency: skip unless THIS donation was recorded.
      final DocumentSnapshot<Map<String, dynamic>> donation = await _col(
              donorUid)
          .doc(requestId)
          .get();
      if (!donation.exists) return true;
      // Exactly-once token: if the aggregate flip already committed,
      // the donor/leaderboard counts were already applied — re-stamping
      // would double-count (and the rules now deny it anyway).
      if (donation.data()?['aggregateCounted'] == true) return true;
      // Prefer the deterministic donors/{uid} doc; fall back to a legacy
      // random-id doc for pre-migration entries. A missing donor doc
      // only skips the donor stamp — the leaderboard count must still
      // land before the flag flips or it is lost forever.
      DocumentReference<Map<String, dynamic>> ref =
          _db.collection('donors').doc(donorUid);
      DocumentSnapshot<Map<String, dynamic>> donorSnap = await ref.get();
      if (!donorSnap.exists) {
        // Same no-__name__-index fallback as recordFulfillment.
        final QuerySnapshot<Map<String, dynamic>> snap = await _db
            .collection('donors')
            .where('ownerId', isEqualTo: donorUid)
            .get();
        if (snap.docs.isNotEmpty) {
          ref = snap.docs
              .reduce((a, b) => a.id.compareTo(b.id) <= 0 ? a : b)
              .reference;
          donorSnap = await ref.get();
        }
      }
      final bool donorStampNeeded =
          donorSnap.exists &&
          donorSnap.data()?['lastDonationRequestId'] != requestId;
      // Leaderboard inputs — same shape Tx2 writes, guarded by the
      // board doc's own requestId so a counted board is never re-bumped.
      final String month = LeaderboardService.currentMonthKey();
      final DocumentReference<Map<String, dynamic>> boardRef = _db
          .collection('leaderboard')
          .doc(LeaderboardService.entryId(donorUid, month));
      final String? markedBy = _myUid;
      final List<dynamic> extra = await Future.wait(<Future<dynamic>>[
        _db.collection('users').doc(donorUid).get(),
        boardRef.get(),
      ]);
      final DocumentSnapshot<Map<String, dynamic>> userSnap =
          extra[0] as DocumentSnapshot<Map<String, dynamic>>;
      final DocumentSnapshot<Map<String, dynamic>> boardSnap =
          extra[1] as DocumentSnapshot<Map<String, dynamic>>;
      final bool boardNeeded = markedBy != null &&
          boardSnap.data()?['requestId'] != requestId;
      final Object? userName = userSnap.data()?['name'];
      final Object? donorDocName = donorSnap.data()?['name'];
      // Flip aggregateCounted in the SAME batch as every aggregate —
      // the rules verify the flag is still unset (committed state), so
      // this batch can only ever count the donation once, and no
      // aggregate can be skipped without the flag staying unset for a
      // later repair.
      final WriteBatch batch = _db.batch();
      batch.update(donation.reference, <String, dynamic>{
        'aggregateCounted': true,
      });
      if (donorStampNeeded) {
        batch.set(ref, <String, dynamic>{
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
          'markedByUid': markedBy,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      await batch.commit();
      return true;
    } catch (e) {
      debugPrint('stampLastDonation failed: $e');
      return false;
    }
  }
}
