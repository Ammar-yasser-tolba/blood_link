import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/utils/date_formatter.dart';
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
    // is-checks — a non-string field on a legacy/console doc must not
    // throw inside the wall's stream map.
    String? str(String k) => m[k] is String ? m[k] as String : null;
    return ThankYou(
      id: doc.id,
      requestId: str('requestId') ?? '',
      requestTitle: str('requestTitle') ?? '',
      donorUid: str('donorUid') ?? '',
      donorName: str('donorName') ?? '',
      message: str('message') ?? '',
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
    // Rules cap `message` — truncate once here so both the update and
    // create branches stay under it (an over-long note used to get the
    // whole write denied → silent false).
    final String trimmed = message.trim();
    final String safeMessage = trimmed.length > 950
        ? '${trimmed.substring(0, 947)}...'
        : trimmed;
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
          tx.update(ref, <String, dynamic>{'message': safeMessage});
          return;
        }
        tx.set(ref, <String, dynamic>{
          'requestId': requestId,
          'requestTitle': request.title,
          'donorUid': pledge.uid,
          'donorName': pledge.name,
          'donorAvatarUrl': pledge.avatarUrl,
          'message': safeMessage,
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
