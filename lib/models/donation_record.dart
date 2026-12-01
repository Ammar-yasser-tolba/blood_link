import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/utils/date_formatter.dart';

/// One completed donation (`users/{donorUid}/donations/{requestId}`).
/// Written by the request owner when a request is marked fulfilled, once
/// per pledger. Powers "My donations", the "Blood given" stat and the
/// 90-day eligibility countdown.
class DonationRecord {
  const DonationRecord({
    required this.id,
    required this.requestId,
    this.requestTitle = '',
    this.hospitalName,
    this.bloodType,
    this.amount,
    this.city,
    this.createdAt,
  });

  /// Firestore document id (equals [requestId]).
  final String id;
  final String requestId;
  final String requestTitle;
  final String? hospitalName;
  final String? bloodType;
  final String? amount;
  final String? city;
  final DateTime? createdAt;

  factory DonationRecord.fromDoc(
      QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final Map<String, dynamic> m = doc.data();
    final Object? at = m['createdAt'];
    return DonationRecord(
      id: doc.id,
      requestId: (m['requestId'] as String?) ?? doc.id,
      requestTitle: (m['requestTitle'] as String?) ?? '',
      hospitalName: m['hospitalName'] as String?,
      bloodType: m['bloodType'] as String?,
      amount: m['amount']?.toString(),
      city: m['city'] as String?,
      createdAt: parseStoredDate(at),
    );
  }
}
