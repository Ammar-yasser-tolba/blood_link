import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'content_service.dart';

/// Writes volunteer sign-ups to the `volunteers` collection.
class VolunteerService {
  VolunteerService._();

  static CollectionReference<Map<String, dynamic>> get _col =>
      FirebaseFirestore.instance.collection('volunteers');

  /// Signs up: the PUBLIC doc carries only display fields (name, role
  /// hints, city...) — `mobile` is written to the owner-only
  /// `private/contact` subcollection so the public list never exposes
  /// phone numbers.
  static Future<bool> signUp({
    required String name,
    required String mobile,
    String? email,
    String? city,
    String? country,
    String? bloodGroup,
    String? notes,
  }) async {
    final String? uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return false;
    try {
      final DocumentReference<Map<String, dynamic>> ref =
          await _col.add(<String, dynamic>{
        'name': name,
        'city': city,
        'country': country,
        'bloodGroup': bloodGroup,
        'notes': notes,
        'ownerId': uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      // Private contact doc — readable only by the owner per rules.
      // mobile AND email are PII: neither belongs on the public doc.
      await ref.collection('private').doc('contact').set(<String, dynamic>{
        'mobile': mobile,
        'email': email,
        'ownerId': uid,
      });
      return true;
    } catch (e) {
      debugPrint('volunteer signUp failed: $e');
      return false;
    }
  }

  /// Live list of volunteers, newest first — the same collection [signUp]
  /// writes to, so new sign-ups appear for everyone immediately.
  static Stream<List<Volunteer>> volunteersStream() {
    return _col
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snap) => snap.docs
            .map((QueryDocumentSnapshot<Map<String, dynamic>> doc) {
          final Map<String, dynamic> d = doc.data();
          final String role = (d['role'] as String?)?.isNotEmpty == true
              ? d['role'] as String
              : ((d['bloodGroup'] as String?)?.isNotEmpty == true
                  ? d['bloodGroup'] as String
                  : 'Volunteer');
          return Volunteer(
            name: (d['name'] as String?) ?? 'Volunteer',
            role: role,
          );
        }).toList(growable: false));
  }
}
