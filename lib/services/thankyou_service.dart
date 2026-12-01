import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../core/utils/date_formatter.dart';
import '../models/blood_request_model.dart';
import '../models/pledge_model.dart';

/// One thank-you note left by a request owner for a pledger
/// (`thank_yous/{requestId}_{pledgerUid}`). Mirrored to a top-level
/// collection so the global Thank-you Wall can list recent notes
/// without scanning every request's subcollections.
class ThankYou {
  const ThankYou({
    required this.id,
    required this.requestId,
    required this.requestTitle,
    required this.donorUid,
    required this.donorName,
    required this.message,
    this.createdAt,
  });

  final String id;
  final String requestId;
  final String requestTitle;
  final String donorUid;
  final String donorName;
  final String message;
  final DateTime? createdAt;

  factory ThankYou.fromDoc(
      QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final Map<String, dynamic> m = doc.data();
    final Object? at = m['createdAt'];
    return ThankYou(
      id: doc.id,
      requestId: (m['requestId'] as String?) ?? '',
      requestTitle: (m['requestTitle'] as String?) ?? '',
      donorUid: (m['donorUid'] as String?) ?? '',
      donorName: (m['donorName'] as String?) ?? '',
      message: (m['message'] as String?) ?? '',
      createdAt: parseStoredDate(at),
    );
  }
}

class ThankYouService {
  ThankYouService._();

  static FirebaseFirestore get _db => FirebaseFirestore.instance;

  static String docId(String requestId, String donorUid) =>
      '${requestId}_$donorUid';

  /// Request owner posts a thank-you note for one pledger. Doc id is
  /// deterministic so a second note overwrites the first (one note per
  /// donor per request).
  static Future<bool> postThanks({
    required BloodRequestModel request,
    required PledgeModel pledge,
    required String message,
  }) async {
    final String? requestId = request.id;
    final String? ownerId = request.ownerId;
    if (requestId == null ||
        requestId.isEmpty ||
        ownerId == null ||
        pledge.uid.isEmpty ||
        message.trim().isEmpty) {
      return false;
    }
    try {
      // Transactional upsert on the deterministic doc id: a second call
      // updates ONLY the message (rules pin every other field), so the
      // owner's custom note replaces the auto thank-you instead of being
      // silently discarded.
      final DocumentReference<Map<String, dynamic>> ref = _db
          .collection('thank_yous')
          .doc(docId(requestId, pledge.uid));
      await _db.runTransaction<void>((Transaction tx) async {
        if ((await tx.get(ref)).exists) {
          tx.update(ref, <String, dynamic>{'message': message.trim()});
          return;
        }
        tx.set(ref, <String, dynamic>{
          'requestId': requestId,
          'requestTitle': request.title,
          'donorUid': pledge.uid,
          'donorName': pledge.name,
          'donorAvatarUrl': pledge.avatarUrl,
          'message': message.trim(),
          'ownerId': ownerId,
          'createdAt': FieldValue.serverTimestamp(),
        });
      });
      return true;
    } catch (e) {
      debugPrint('postThanks failed: $e');
      return false;
    }
  }

  /// All thank-yous for one request (drives the "already thanked" state).
  static Stream<List<ThankYou>> forRequestStream(String requestId) {
    return _db
        .collection('thank_yous')
        .where('requestId', isEqualTo: requestId)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snap) => snap.docs
            .map(ThankYou.fromDoc)
            .toList(growable: false));
  }

  /// Global wall: newest notes first.
  static Stream<List<ThankYou>> wallStream({int limit = 50}) {
    return _db
        .collection('thank_yous')
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snap) => snap.docs
            .map(ThankYou.fromDoc)
            .toList(growable: false));
  }
}
