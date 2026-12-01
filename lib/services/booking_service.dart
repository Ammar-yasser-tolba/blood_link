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
    // `is` guards — one corrupt booking doc must not throw inside the
    // stream's .map and kill myBookingStream/dayCountStream.
    String? s(String k) => m[k] is String ? m[k] as String : null;
    return BankBooking(
      id: doc.id,
      bankId: s('bankId') ?? '',
      bankName: s('bankName') ?? '',
      governorate: s('governorate'),
      userId: s('userId'),
      userName: s('userName') ?? '',
      bloodGroup: s('bloodGroup'),
      date: s('date') ?? '',
      slot: s('slot') ?? '',
      createdAt: at is Timestamp ? at.toDate() : null,
    );
  }
}

/// Result of [BookingService.book] — distinguishes a real duplicate
/// (same bank + same day already booked by this user) from failures.
enum BookResult { booked, duplicate, failed }

class BookingService {
  BookingService._();

  static FirebaseFirestore get _db => FirebaseFirestore.instance;
  static String? get _myUid => FirebaseAuth.instance.currentUser?.uid;

  static CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('bookings');

  /// Stable id for a directory listing (no Firestore doc exists).
  /// A short FNV-1a suffix of the RAW title+governorate disambiguates
  /// slug collisions ('St. Mary' vs 'St Mary' both slugged to st_mary).
  static String bankIdFor(DirectoryListingModel item) {
    final String raw =
        '${item.title}|${item.governorate ?? ''}'.toLowerCase();
    final String slug = raw.replaceAll(RegExp(r'[^a-z0-9]+'), '_');
    int hash = 0x811c9dc5;
    for (final int unit in raw.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
    }
    return '${slug}_${hash.toRadixString(16)}';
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
    // Degenerate hours (close <= open, or a window too short for a
    // full hour) must NOT emit a fake '09:00' slot outside real hours.
    return out;
  }

  static String dateKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// The current user's active booking at [bankId], or null.
  /// A booking whose `date` is in the past is NOT active — fetch a few
  /// recent docs and filter client-side (a server-side date>=today range
  /// would need another composite index).
  static Stream<BankBooking?> myBookingStream(String bankId) {
    final String? uid = _myUid;
    if (uid == null) return Stream<BankBooking?>.value(null);
    // Recompute per emission — this stream lives indefinitely, so a
    // `today` captured at subscribe time would keep yesterday's booking
    // "active" after midnight until the screen is reopened.
    return _col
        .where('bankId', isEqualTo: bankId)
        .where('userId', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .limit(5)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snap) {
      final String today = dateKey(DateTime.now());
      // A user can hold several future bookings (book() only blocks
      // same bank+day) — the OLD code returned the first (newest-
      // created) active doc, hiding the SOONEST appointment. Pick the
      // earliest date, then earliest slot.
      BankBooking? best;
      for (final QueryDocumentSnapshot<Map<String, dynamic>> d
          in snap.docs) {
        final BankBooking b = BankBooking.fromDoc(d);
        // '' date = legacy doc — treat as active rather than hide it.
        if (b.date.isNotEmpty && b.date.compareTo(today) < 0) continue;
        if (best == null ||
            b.date.compareTo(best.date) < 0 ||
            (b.date == best.date && b.slot.compareTo(best.slot) < 0)) {
          best = b;
        }
      }
      return best;
    });
  }

  /// Live count of bookings for [bankId] on [dateKey] — shown inside the
  /// booking sheet so the user sees demand before picking a slot.
  /// Reads the denormalized `booking_counts` doc (bookings themselves are
  /// owner-only under the security rules, so a raw count query would be
  /// denied for other users).
  static Stream<int> dayCountStream(String bankId, String dateKey) {
    return _db
        .collection('booking_counts')
        .doc('${bankId}_$dateKey')
        .snapshots()
        .map((DocumentSnapshot<Map<String, dynamic>> snap) =>
            (snap.data()?['count'] as num?)?.toInt() ?? 0);
  }

  static Future<BookResult> book({
    required DirectoryListingModel item,
    required String userName,
    String? bloodGroup,
    required DateTime date,
    required String slot,
  }) async {
    final String? uid = _myUid;
    if (uid == null) return BookResult.failed;
    final String bankId = bankIdFor(item);
    final String day = dateKey(date);
    try {
      // T4.1: one active appointment per user per bank per day. Cancel
      // deletes the doc, so any matching doc means a live booking.
      final QuerySnapshot<Map<String, dynamic>> existing = await _col
          .where('bankId', isEqualTo: bankId)
          .where('userId', isEqualTo: uid)
          .where('date', isEqualTo: day)
          .limit(1)
          .get();
      if (existing.docs.isNotEmpty) return BookResult.duplicate;
      // Deterministic doc id per user+bank+day inside a transaction:
      // a concurrent second book() sees the doc and returns `duplicate`
      // instead of an update the rules would deny or a silent overwrite.
      final DocumentReference<Map<String, dynamic>> ref =
          _col.doc('${uid}_${bankId}_$day');
      final bool created = await _db.runTransaction<bool>(
          (Transaction tx) async {
        if ((await tx.get(ref)).exists) return false;
        tx.set(ref, <String, dynamic>{
          'bankId': bankId,
          'bankName': item.title,
          'governorate': item.governorate,
          'userId': uid,
          'userName': userName,
          'bloodGroup': bloodGroup,
          'date': day,
          'slot': slot,
          'createdAt': FieldValue.serverTimestamp(),
        });
        // Demand counter for the booking sheet — same transaction so a
        // failed booking never inflates the count.
        tx.set(
            _db.collection('booking_counts').doc('${bankId}_$day'),
            <String, dynamic>{
              'bankId': bankId,
              'date': day,
              'count': FieldValue.increment(1),
              'updatedAt': FieldValue.serverTimestamp(),
            },
            SetOptions(merge: true));
        return true;
      });
      return created ? BookResult.booked : BookResult.duplicate;
    } catch (e) {
      debugPrint('book appointment failed: $e');
      return BookResult.failed;
    }
  }

  static Future<bool> cancel(String bookingId) async {
    final String? uid = _myUid;
    if (uid == null || bookingId.isEmpty) return false;
    try {
      // One transaction: verify ownership, delete the booking AND
      // decrement the day counter atomically — the old delete-then-
      // decrement pair could leave the counter drifted high when the
      // second write failed, and a crash between them lost the pairing.
      return await _db.runTransaction<bool>((Transaction tx) async {
        final DocumentSnapshot<Map<String, dynamic>> doc =
            await tx.get(_col.doc(bookingId));
        if (!doc.exists || doc.data()?['userId'] != uid) return false;
        final String? bankId = doc.data()?['bankId'] as String?;
        final String? day = doc.data()?['date'] as String?;
        // ALL reads before ANY write — Firestore transactions reject a
        // read issued after a write, so the count doc must be fetched
        // BEFORE tx.delete (the old order threw every cancel).
        DocumentSnapshot<Map<String, dynamic>>? countSnap;
        DocumentReference<Map<String, dynamic>>? countRef;
        if (bankId != null && day != null && day.isNotEmpty) {
          countRef = _db
              .collection('booking_counts')
              .doc('${bankId}_$day');
          countSnap = await tx.get(countRef);
        }
        tx.delete(_col.doc(bookingId));
        if (countRef != null && countSnap != null) {
          final int count =
              (countSnap.data()?['count'] as num?)?.toInt() ?? 0;
          // Only decrement an existing positive count — increment(-1)
          // on a missing doc would create count: -1 (negative demand).
          if (countSnap.exists && count > 0) {
            tx.set(countRef, <String, dynamic>{
              'count': FieldValue.increment(-1),
              'updatedAt': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
          }
        }
        return true;
      });
    } catch (e) {
      debugPrint('cancel booking failed: $e');
      return false;
    }
  }
}
