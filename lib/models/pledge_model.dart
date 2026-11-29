import 'package:cloud_firestore/cloud_firestore.dart';

/// One donation pledge on a blood request
/// (`requests/{requestId}/pledges/{pledgerUid}`). The document id IS the
/// pledger's uid, so a user can never pledge the same request twice.
class PledgeModel {
  const PledgeModel({
    required this.uid,
    this.name = '',
    this.avatarUrl,
    this.createdAt,
    this.status = 'pending',
    this.quizPassed,
  });

  final String uid;
  final String name;
  final String? avatarUrl;
  final DateTime? createdAt;

  /// 'pending' today; kept as a field so a future "confirmed/cancelled"
  /// lifecycle can reuse the same document shape.
  final String status;

  /// T3: result of the pre-donation readiness quiz stored on the pledge.
  /// Null on pledges created before the quiz existed.
  final bool? quizPassed;

  factory PledgeModel.fromDoc(
      QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final Map<String, dynamic> m = doc.data();
    final Object? at = m['createdAt'];
    return PledgeModel(
      uid: (m['uid'] as String?) ?? doc.id,
      name: (m['name'] as String?) ?? '',
      avatarUrl: m['avatarUrl'] as String?,
      createdAt: at is Timestamp ? at.toDate() : null,
      status: (m['status'] as String?) ?? 'pending',
      quizPassed: m['quizPassed'] as bool?,
    );
  }
}
