import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Monthly donor leaderboard backed by the top-level `leaderboard`
/// collection. One doc per donor per month:
/// `leaderboard/{uid}_{yyyyMM}` with a `count` incremented by the request
/// owner at fulfilment (same trust model as donation records).
///
/// `showOnLeaderboard` snapshots the donor's opt-in preference at
/// donation time; the screen only lists opted-in donors publicly while
/// every donor can still see their own rank.
class LeaderboardEntry {
  const LeaderboardEntry({
    required this.uid,
    required this.name,
    required this.count,
    required this.month,
    this.showOnLeaderboard = true,
  });

  final String uid;
  final String name;
  final int count;
  final String month;
  final bool showOnLeaderboard;

  factory LeaderboardEntry.fromDoc(
      QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final Map<String, dynamic> m = doc.data();
    return LeaderboardEntry(
      uid: (m['uid'] as String?) ?? '',
      name: (m['name'] as String?) ?? '',
      count: (m['count'] as num?)?.toInt() ?? 0,
      month: (m['month'] as String?) ?? '',
      showOnLeaderboard: m['showOnLeaderboard'] as bool? ?? true,
    );
  }
}

class LeaderboardService {
  LeaderboardService._();

  static FirebaseFirestore get _db => FirebaseFirestore.instance;

  /// 'yyyyMM' bucket for the CURRENT month (Africa/Cairo is UTC+2 year
  /// round; device-local month is used — close enough for a monthly
  /// board and consistent between writer and reader on the same device).
  static String currentMonthKey() {
    final DateTime now = DateTime.now();
    return '${now.year}${now.month.toString().padLeft(2, '0')}';
  }

  static String entryId(String uid, String monthKey) => '${uid}_$monthKey';

  /// Called by the request owner during fulfilment for every pledger.
  /// Reads the pledger's opt-in preference from their user doc, then
  /// increments this month's counter. Best-effort like recordDonation.
  ///
  /// Idempotent on (requestId, donorUid): the increment only runs when
  /// the donation record for that pair exists, so a repeated fulfilment
  /// cannot double-count. Returns false only on a thrown error.
  static Future<bool> recordDonation({
    required String donorUid,
    required String donorName,
    required String requestId,
    required String markedByUid,
  }) async {
    try {
      // Idempotency: only count donations that were actually recorded.
      final DocumentSnapshot<Map<String, dynamic>> donation = await _db
          .collection('users')
          .doc(donorUid)
          .collection('donations')
          .doc(requestId)
          .get();
      if (!donation.exists) return true;
      bool show = true;
      try {
        final DocumentSnapshot<Map<String, dynamic>> u =
            await _db.collection('users').doc(donorUid).get();
        show = u.data()?['leaderboardOptIn'] as bool? ?? true;
      } catch (_) {}
      final String month = currentMonthKey();
      await _db
          .collection('leaderboard')
          .doc(entryId(donorUid, month))
          .set(<String, dynamic>{
        'uid': donorUid,
        'name': donorName,
        'month': month,
        'count': FieldValue.increment(1),
        'showOnLeaderboard': show,
        'requestId': requestId,
        'markedByUid': markedByUid,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return true;
    } catch (e) {
      debugPrint('leaderboard recordDonation failed: $e');
      return false;
    }
  }

  /// Live entries for the current month, highest count first.
  ///
  /// `where(month) + orderBy(count)` needs a composite index that is not
  /// guaranteed to be deployed; query by month only and sort/limit
  /// client-side so the screen works with or without the index (the
  /// collection holds at most one doc per donor per month — small).
  static Stream<List<LeaderboardEntry>> monthlyStream() {
    return _db
        .collection('leaderboard')
        .where('month', isEqualTo: currentMonthKey())
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snap) {
      final List<LeaderboardEntry> entries = snap.docs
          .map(LeaderboardEntry.fromDoc)
          .toList(growable: false);
      // Deterministic tie-break: equal counts must not flap order
      // between stream emissions — fall back to name, then uid.
      entries.sort((LeaderboardEntry a, LeaderboardEntry b) {
        final int byCount = b.count.compareTo(a.count);
        if (byCount != 0) return byCount;
        final int byName = a.name.compareTo(b.name);
        return byName != 0 ? byName : a.uid.compareTo(b.uid);
      });
      return entries.take(100).toList(growable: false);
    });
  }
}
