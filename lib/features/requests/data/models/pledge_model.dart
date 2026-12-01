import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/utils/date_formatter.dart';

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
    this.onMyWay = false,
    this.onMyWayAt,
    this.arrived = false,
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

  /// T5: the pledger tapped "I'm on my way"; [onMyWayAt] is when.
  final bool onMyWay;
  final DateTime? onMyWayAt;

  /// T5: the request owner confirmed the pledger arrived; the request's
  /// `collectedUnits` was incremented once at that moment.
  final bool arrived;

  factory PledgeModel.fromDoc(
      QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final Map<String, dynamic> m = doc.data();
    final Object? at = m['createdAt'];
    return PledgeModel(
      // Type-guarded reads: a wrong-typed field used to throw inside
      // the stream's .map() and silently froze the pledge list.
      uid: m['uid'] is String ? m['uid'] as String : doc.id,
      name: m['name'] is String ? m['name'] as String : '',
      avatarUrl: m['avatarUrl'] is String ? m['avatarUrl'] as String : null,
      createdAt: parseStoredDate(at),
      status: m['status'] is String ? m['status'] as String : 'pending',
      quizPassed: m['quizPassed'] is bool ? m['quizPassed'] as bool : null,
      onMyWay: m['onMyWay'] is bool ? m['onMyWay'] as bool : false,
      onMyWayAt: parseStoredDate(m['onMyWayAt']),
      arrived: m['arrived'] is bool ? m['arrived'] as bool : false,
    );
  }
}
