import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// One optional post-donation health note (evolution T6):
/// `health_logs/{donorUid}_{requestId}` — hemoglobin and/or blood
/// pressure the donor chooses to record after a fulfilled donation.
/// Doc id is deterministic so re-logging the same donation updates the
/// same entry instead of duplicating.
class HealthLog {
  const HealthLog({
    required this.id,
    this.userId,
    this.requestId = '',
    this.hemoglobin,
    this.systolic,
    this.diastolic,
    this.loggedAt,
  });

  final String id;
  final String? userId;
  final String requestId;
  final double? hemoglobin;
  final int? systolic;
  final int? diastolic;
  final DateTime? loggedAt;

  factory HealthLog.fromData(String id, Map<String, dynamic> m) {
    final Object? at = m['loggedAt'];
    final Object? uid = m['userId'];
    final Object? rid = m['requestId'];
    final Object? hb = m['hemoglobin'];
    final Object? sys = m['systolic'];
    final Object? dia = m['diastolic'];
    return HealthLog(
      id: id,
      // `is` guards — corrupt docs must not throw inside the stream map.
      userId: uid is String ? uid : null,
      requestId: rid is String ? rid : '',
      hemoglobin: hb is num && hb.isFinite ? hb.toDouble() : null,
      systolic: sys is num && sys.isFinite ? sys.toInt() : null,
      diastolic: dia is num && dia.isFinite ? dia.toInt() : null,
      loggedAt: at is Timestamp ? at.toDate() : null,
    );
  }

  factory HealthLog.fromDoc(
      QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    return HealthLog.fromData(doc.id, doc.data());
  }
}

class HealthLogService {
  HealthLogService._();

  static FirebaseFirestore get _db => FirebaseFirestore.instance;
  static String? get _myUid => FirebaseAuth.instance.currentUser?.uid;

  static CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('health_logs');

  static String _docId(String requestId) {
    final String? uid = _myUid;
    if (uid == null) {
      // Unreachable via public callers (all guard uid first) — but a
      // '_null_...' doc id would silently merge strangers' logs.
      throw StateError('health log requires a signed-in user');
    }
    return '${uid}_$requestId';
  }

  /// The current user's health note for one donation, or null.
  static Stream<HealthLog?> forDonationStream(String requestId) {
    final String? uid = _myUid;
    if (uid == null) return Stream<HealthLog?>.value(null);
    return _col.doc(_docId(requestId)).snapshots().map(
        (DocumentSnapshot<Map<String, dynamic>> snap) =>
            snap.exists && snap.data() != null
                ? HealthLog.fromData(snap.id, snap.data()!)
                : null);
  }

  /// Saves (or updates) the health note for a donation. The three
  /// values form a COMPLETE form state: a null value clears that field
  /// (explicit null is written so re-saving without a value actually
  /// removes the old reading — merge:true used to silently keep it).
  /// At least one value must be non-null.
  static Future<bool> log({
    required String requestId,
    double? hemoglobin,
    int? systolic,
    int? diastolic,
  }) async {
    final String? uid = _myUid;
    if (uid == null || requestId.isEmpty) return false;
    if (hemoglobin == null && systolic == null && diastolic == null) {
      return false;
    }
    // Plausibility bounds (mirror the rules): reject nonsense values
    // before they hit Firestore and bounce off the rule checks.
    if (hemoglobin != null && (hemoglobin <= 0 || hemoglobin >= 30)) {
      return false;
    }
    if (systolic != null && (systolic <= 40 || systolic >= 300)) {
      return false;
    }
    if (diastolic != null && (diastolic <= 20 || diastolic >= 200)) {
      return false;
    }
    try {
      // Write ALL three fields every time — the dialog is a full-form
      // editor, so a cleared field must overwrite (and effectively
      // clear) the previously stored value instead of being skipped.
      final Map<String, dynamic> data = <String, dynamic>{
        'userId': uid,
        'requestId': requestId,
        'loggedAt': FieldValue.serverTimestamp(),
        'hemoglobin': hemoglobin,
        'systolic': systolic,
        'diastolic': diastolic,
      };
      await _col.doc(_docId(requestId)).set(data, SetOptions(merge: true));
      return true;
    } catch (e) {
      debugPrint('health log failed: $e');
      return false;
    }
  }
}
