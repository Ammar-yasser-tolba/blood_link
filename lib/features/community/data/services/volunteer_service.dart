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
      // Deterministic doc id = one volunteer doc per user, atomically.
      // The old query-then-add flow raced: two concurrent sign-ups both
      // saw "no doc" and created permanent duplicates.
      final DocumentReference<Map<String, dynamic>> ref =
          _col.doc(uid);
      final DocumentSnapshot<Map<String, dynamic>> snap = await ref.get();
      final bool isNew = !snap.exists;
      final Map<String, dynamic> publicData = <String, dynamic>{
        'name': name,
        'city': city,
        'country': country,
        'bloodGroup': bloodGroup,
        'notes': notes,
        'ownerId': uid,
        'createdAt': FieldValue.serverTimestamp(),
      };
      // Create rules require present optional fields to be typed —
      // writing city:null etc. used to get the whole sign-up denied.
      // Absent keys pass on both create and merge-update.
      publicData.removeWhere((String k, dynamic v) => v == null);
      await ref.set(publicData, SetOptions(merge: true));
      // Private contact doc — readable only by the owner per rules.
      // mobile AND email are PII: neither belongs on the public doc.
      // If this write fails, roll back a NEWLY created public doc so no
      // phantom volunteer (public entry with no contact) is left behind.
      try {
        await ref.collection('private').doc('contact').set(<String, dynamic>{
          'mobile': mobile,
          'email': email,
          'ownerId': uid,
        });
      } catch (e) {
        if (isNew) {
          try {
            await ref.delete();
          } catch (_) {}
        }
        rethrow;
      }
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
          // `is` guards — one corrupt volunteer doc must not throw
          // inside the stream's .map.
          String? s(String k) => d[k] is String ? d[k] as String : null;
          final String? roleRaw = s('role');
          final String role = (roleRaw != null && roleRaw.isNotEmpty)
              ? roleRaw
              : ((s('bloodGroup')?.isNotEmpty == true)
                  ? s('bloodGroup')!
                  : 'Volunteer');
          return Volunteer(
            name: s('name') ?? 'Volunteer',
            role: role,
          );
        }).toList(growable: false));
  }
}
