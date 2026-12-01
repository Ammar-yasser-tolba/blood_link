import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/bl_colors.dart';
import '../core/theme/bl_theme.dart';
import '../l10n/app_strings.dart';
import '../providers/user_provider.dart';
import 'app_prefs.dart';


/// Weekly in-app digest (evolution T8): once per ISO week, on first app
/// open, a dismissible dialog summarizes the user's week — new requests
/// in their governorate matching their blood group, pledges received on
/// their requests, and donations completed. The "already shown" marker
/// is kept in SharedPreferences ([AppPrefs.rawString]).
class WeeklyDigestService {
  WeeklyDigestService._();

  static const String _prefKey = 'digest_week';

  /// Monday 00:00 of the current local week.
  static DateTime _weekStart([DateTime? now]) {
    final DateTime d = now ?? DateTime.now();
    final DateTime day = DateTime(d.year, d.month, d.day);
    // DateTime.weekday: Monday = 1 … Sunday = 7.
    return day.subtract(Duration(days: day.weekday - 1));
  }

  /// 'YYYY-Wnn' key identifying the current week (day-of-year of the
  /// week's Monday). Local-device marker only — a year-boundary edge may
  /// show the digest once extra, which is harmless.
  static String _weekKey([DateTime? now]) {
    final DateTime d = now ?? DateTime.now();
    final int doy =
        _weekStart(d).difference(DateTime(d.year, 1, 1)).inDays;
    return '${d.year}-W${(doy / 7).floor() + 1}';
  }

  /// Computes this week's counts for [uid]. All reads are one-shot.
  static Future<({int requests, int pledges, int donations})> _stats(
    String uid, {
    required String? city,
    required String? bloodGroup,
  }) async {
    final FirebaseFirestore db = FirebaseFirestore.instance;
    final DateTime start = _weekStart();
    final Timestamp since = Timestamp.fromDate(start);

    // New requests this week (single-field range, filtered client-side
    // by governorate + blood group — no composite index needed).
    int requests = 0;
    try {
      final QuerySnapshot<Map<String, dynamic>> snap = await db
          .collection('requests')
          .where('createdAt', isGreaterThanOrEqualTo: since)
          .get();
      final String myCity = (city ?? '').trim().toLowerCase();
      final String myGroup = (bloodGroup ?? '').trim().toUpperCase();
      for (final QueryDocumentSnapshot<Map<String, dynamic>> d
          in snap.docs) {
        final Map<String, dynamic> m = d.data();
        if ((m['ownerId'] as String?) == uid) continue;
        if (myCity.isEmpty || myGroup.isEmpty) continue;
        if (((m['city'] as String?) ?? '').trim().toLowerCase() !=
            myCity) {
          continue;
        }
        if (((m['bloodType'] as String?) ?? '').trim().toUpperCase() !=
            myGroup) {
          continue;
        }
        requests++;
      }
    } catch (e) {
      debugPrint('digest requests failed: $e');
    }

    // Pledges received this week = 'donate-offer' notifications addressed
    // to me (written by PledgeService callers on every pledge).
    int pledges = 0;
    try {
      // Server-side range: previously fetched EVERY notification the
      // user ever received just to count this week's pledges.
      final QuerySnapshot<Map<String, dynamic>> snap = await db
          .collection('notifications')
          .where('userId', isEqualTo: uid)
          .where('createdAt', isGreaterThanOrEqualTo: since)
          .get();
      for (final QueryDocumentSnapshot<Map<String, dynamic>> d
          in snap.docs) {
        final Map<String, dynamic> m = d.data();
        if ((m['type'] as String?) != 'donate-offer') continue;
        final Object? at = m['createdAt'];
        if (at is Timestamp &&
            at.toDate().isAfter(start.subtract(const Duration(seconds: 1)))) {
          pledges++;
        }
      }
    } catch (e) {
      debugPrint('digest pledges failed: $e');
    }

    // Donations completed this week (subcollection, single-field range).
    int donations = 0;
    try {
      final QuerySnapshot<Map<String, dynamic>> snap = await db
          .collection('users')
          .doc(uid)
          .collection('donations')
          .where('createdAt', isGreaterThanOrEqualTo: since)
          .get();
      donations = snap.docs.length;
    } catch (e) {
      debugPrint('digest donations failed: $e');
    }

    return (requests: requests, pledges: pledges, donations: donations);
  }

  /// Re-entrancy guard: maybeShow fires on app open — two rapid calls
  /// (e.g. resume + push tap) must not stack two dialogs.
  static bool _showing = false;

  /// Shows the digest dialog once per week. Safe to call on every app
  /// start — the SharedPreferences marker short-circuits repeats.
  static Future<void> maybeShow(BuildContext context) async {
    if (_showing) return;
    final String? uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || !context.mounted) return;
    final String key = _weekKey();
    if (AppPrefs.rawString(_prefKey) == key) return;
    _showing = true;
    try {

    final user = context.read<UserProvider>().user;
    final stats = await _stats(
      uid,
      city: user.city,
      bloodGroup: user.bloodGroup,
    );
    // Mark shown even when everything is zero — the digest is weekly,
    // not per-event.
    await AppPrefs.setRawString(_prefKey, key);
    if (!context.mounted) return;
    if (stats.requests == 0 &&
        stats.pledges == 0 &&
        stats.donations == 0) {
      return;
    }

    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        backgroundColor: c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BlTheme.radiusCard),
        ),
        title: Text(
          t(dialogContext, 'Your week in Blood Link'),
          style: tt.titleMedium?.copyWith(
            color: c.ink,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _row(dialogContext, tt, c,
                t(dialogContext, 'New matching requests'),
                stats.requests),
            _row(dialogContext, tt, c,
                t(dialogContext, 'Pledges received'), stats.pledges),
            _row(dialogContext, tt, c,
                t(dialogContext, 'Donations completed'),
                stats.donations),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(t(dialogContext, 'Got it')),
          ),
        ],
      ),
    );
    } finally {
      _showing = false;
    }
  }

  static Widget _row(
    BuildContext context,
    TextTheme tt,
    BlColors c,
    String label,
    int count,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: tt.bodyMedium?.copyWith(color: c.ink),
            ),
          ),
          Text(
            '$count',
            style: tt.titleMedium?.copyWith(
              color: c.crimson,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
