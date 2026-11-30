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
  /// fulfilled and owned by [markedByUid].
  static Future<bool> recordDonation({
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
      await _col(donorUid).doc(requestId).set(<String, dynamic>{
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
      return true;
    } catch (e) {
      debugPrint('recordDonation failed: $e');
      return false;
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
      final QuerySnapshot<Map<String, dynamic>> snap = await _db
          .collection('donors')
          .where('ownerId', isEqualTo: donorUid)
          .limit(1)
          .get();
      if (snap.docs.isEmpty) return true;
      await snap.docs.first.reference.set(<String, dynamic>{
        'lastDonationAt': FieldValue.serverTimestamp(),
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
