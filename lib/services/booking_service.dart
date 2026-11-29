import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/directory_listing_model.dart';

/// One blood-bank appointment booking (evolution T4).
/// Stored under the top-level `bookings` collection — blood banks are a
/// static dataset with no document id, so [bankId] is a stable slug of
/// the listing's title + governorate.
class BankBooking {
  const BankBooking({
    required this.id,
    required this.bankId,
    required this.bankName,
    this.governorate,
    this.userId,
    this.userName = '',
    this.bloodGroup,
    this.date = '',
    this.slot = '',
    this.createdAt,
  });

  final String id;
  final String bankId;
  final String bankName;
  final String? governorate;
  final String? userId;
  final String userName;
  final String? bloodGroup;

  /// 'YYYY-MM-DD' and 'HH:mm' — plain strings keep queries simple.
  final String date;
  final String slot;
  final DateTime? createdAt;

  factory BankBooking.fromDoc(
      QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final Map<String, dynamic> m = doc.data();
    final Object? at = m['createdAt'];
    return BankBooking(
      id: doc.id,
      bankId: (m['bankId'] as String?) ?? '',
      bankName: (m['bankName'] as String?) ?? '',
      governorate: m['governorate'] as String?,
      userId: m['userId'] as String?,
      userName: (m['userName'] as String?) ?? '',
      bloodGroup: m['bloodGroup'] as String?,
      date: (m['date'] as String?) ?? '',
      slot: (m['slot'] as String?) ?? '',
      createdAt: at is Timestamp ? at.toDate() : null,
    );
  }
}

class BookingService {
  BookingService._();

  static FirebaseFirestore get _db => FirebaseFirestore.instance;
  static String? get _myUid => FirebaseAuth.instance.currentUser?.uid;

  static CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('bookings');

  /// Stable id for a directory listing (no Firestore doc exists).
  static String bankIdFor(DirectoryListingModel item) {
    final String raw =
        '${item.title}|${item.governorate ?? ''}'.toLowerCase();
    return raw.replaceAll(RegExp(r'[^a-z0-9]+'), '_');
  }

  /// Hourly slots inside the bank's published hours (fallback 09:00-17:00
  /// for entries without a schedule).
  static List<String> slotsFor(DirectoryListingModel item) {
    final int open = item.opensAtMinute ?? (9 * 60);
    final int close = item.closesAtMinute ?? (17 * 60);
    final List<String> out = <String>[];
    for (int m = open; m + 60 <= close; m += 60) {
      out.add(
          '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}');
    }
    return out.isEmpty ? <String>['09:00'] : out;
  }

  static String dateKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// The current user's active booking at [bankId], or null.
  static Stream<BankBooking?> myBookingStream(String bankId) {
    final String? uid = _myUid;
    if (uid == null) return Stream<BankBooking?>.value(null);
    return _col
        .where('bankId', isEqualTo: bankId)
        .where('userId', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .limit(1)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snap) => snap.docs.isEmpty
            ? null
            : BankBooking.fromDoc(snap.docs.first));
  }

  /// Live count of bookings for [bankId] on [dateKey] — shown inside the
  /// booking sheet so the user sees demand before picking a slot.
  static Stream<int> dayCountStream(String bankId, String dateKey) {
    return _col
        .where('bankId', isEqualTo: bankId)
        .where('date', isEqualTo: dateKey)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snap) => snap.size);
  }

  static Future<bool> book({
    required DirectoryListingModel item,
    required String userName,
    String? bloodGroup,
    required DateTime date,
    required String slot,
  }) async {
    final String? uid = _myUid;
    if (uid == null) return false;
    try {
      await _col.add(<String, dynamic>{
        'bankId': bankIdFor(item),
        'bankName': item.title,
        'governorate': item.governorate,
        'userId': uid,
        'userName': userName,
        'bloodGroup': bloodGroup,
        'date': dateKey(date),
        'slot': slot,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (e) {
      debugPrint('book appointment failed: $e');
      return false;
    }
  }

  static Future<bool> cancel(String bookingId) async {
    try {
      await _col.doc(bookingId).delete();
      return true;
    } catch (e) {
      debugPrint('cancel booking failed: $e');
      return false;
    }
  }
}
