import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'content_service.dart';

/// Writes volunteer sign-ups to the `volunteers` collection.
class VolunteerService {
  VolunteerService._();

  static Future<bool> signUp({
    required String name,
    required String mobile,
    String? email,
    String? city,
    String? country,
    String? bloodGroup,
    String? notes,
  }) async {
    try {
      await FirebaseFirestore.instance.collection('volunteers').add(
          <String, dynamic>{
            'name': name,
            'mobile': mobile,
            'email': email,
            'city': city,
            'country': country,
            'bloodGroup': bloodGroup,
            'notes': notes,
            'ownerId': FirebaseAuth.instance.currentUser?.uid,
            'createdAt': FieldValue.serverTimestamp(),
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
    return FirebaseFirestore.instance
        .collection('volunteers')
        .orderBy('createdAt', descending: true)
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
