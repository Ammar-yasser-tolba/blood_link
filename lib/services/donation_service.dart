import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/donation_record.dart';

/// Firestore access for completed donations
/// (`users/{donorUid}/donations/{requestId}`).
///
/// Records are written ONLY by the request owner when a request is marked
/// fulfilled (the rules verify `markedByUid` owns a fulfilled request).
/// Doc id = requestId keeps writes idempotent.
/// Outcome of [DonationService.recordDonation] — the caller only stamps
/// donor/leaderboard aggregates when the record was NEWLY created, so a
/// repeated fulfilment of the same request cannot double-count.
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

  /// Writes one donation record under [donorUid]'s user doc. Called by the
  /// request owner during fulfilment — the rules require the request to be
  /// fulfilled and owned by [markedByUid]. Idempotent: an existing record
  /// for (donorUid, requestId) is reported as [DonationRecordResult
  /// .alreadyRecorded] without writing (updates are denied by rules).
  static Future<DonationRecordResult> recordDonation({
    required String donorUid,
    required String markedByUid,
    required String requestId,
    required String requestTitle,
    String? hospitalName,
    String? bloodType,
    String? amount,
    String? city,
  }) async {
    try {
      final DocumentReference<Map<String, dynamic>> ref =
          _col(donorUid).doc(requestId);
      // Atomic create-if-absent: concurrent fulfilments must not both
      // observe "missing" and return created (which would double-stamp
      // donorCount/leaderboard/badges for the same donation).
      return await _db.runTransaction<DonationRecordResult>((
          Transaction tx) async {
        final DocumentSnapshot<Map<String, dynamic>> snap =
            await tx.get(ref);
        if (snap.exists) return DonationRecordResult.alreadyRecorded;
        tx.set(ref, <String, dynamic>{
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
    } catch (e) {
      debugPrint('recordDonation failed: $e');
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
      String donorUid, String requestId) async {
    try {
      // Idempotency: skip unless THIS donation was recorded.
      final DocumentSnapshot<Map<String, dynamic>> donation = await _col(
              donorUid)
          .doc(requestId)
          .get();
      if (!donation.exists) return true;
      // Prefer the deterministic donors/{uid} doc; fall back to a legacy
      // random-id doc for pre-migration entries.
      DocumentReference<Map<String, dynamic>>? ref =
          _db.collection('donors').doc(donorUid);
      DocumentSnapshot<Map<String, dynamic>> donorSnap =
          await ref.get();
      if (!donorSnap.exists) {
        final QuerySnapshot<Map<String, dynamic>> snap = await _db
            .collection('donors')
            .where('ownerId', isEqualTo: donorUid)
            .limit(1)
            .orderBy(FieldPath.documentId)
            .get();
        if (snap.docs.isEmpty) return true;
        ref = snap.docs.first.reference;
        donorSnap = await ref.get();
      }
      // Idempotent per (donor, request): a re-stamp for the SAME request
      // must not bump donationCount again.
      if (donorSnap.data()?['lastDonationRequestId'] == requestId) {
        return true;
      }
      await ref.set(<String, dynamic>{
        'lastDonationAt': FieldValue.serverTimestamp(),
        // The rules bind this stamp to a specific fulfilled request —
        // they verify the donation record for it exists.
        'lastDonationRequestId': requestId,
        // Public badge counters — rules allow the fulfiller to change
        // exactly these display fields on a donor doc.
        'donationCount': FieldValue.increment(1),
        'verifiedDonor': true,
      }, SetOptions(merge: true));
      return true;
    } catch (e) {
      debugPrint('stampLastDonation failed: $e');
      return false;
    }
  }
}
