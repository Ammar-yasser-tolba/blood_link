import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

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
}
