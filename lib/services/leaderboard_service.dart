import 'package:cloud_firestore/cloud_firestore.dart';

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
    // `is` guards — one corrupt doc must not throw inside the stream's
    // .map and kill monthlyStream for every user.
    final Object? uid = m['uid'];
    final Object? name = m['name'];
    final Object? count = m['count'];
    final Object? month = m['month'];
    final Object? sol = m['showOnLeaderboard'];
    return LeaderboardEntry(
      uid: uid is String ? uid : '',
      name: name is String ? name : '',
      count: count is num && count.isFinite ? count.toInt() : 0,
      month: month is String ? month : '',
      showOnLeaderboard: sol is bool ? sol : true,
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
