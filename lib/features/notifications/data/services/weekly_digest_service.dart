import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../core/theme/bl_theme.dart';
import '../../../../l10n/app_strings.dart';
import '../../../auth/presentation/providers/user_provider.dart';
import 'app_prefs.dart';
import '../../../requests/data/services/blood_data_service.dart';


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

  /// ISO-8601 'YYYY-Wnn' week key. Day-of-year math produced bogus
  /// labels like '2027-W53' around New Year; ISO week numbers fix that
  /// (the year is the one containing the week's Thursday).
  static String _weekKey([DateTime? now]) {
    final DateTime d = now ?? DateTime.now();
    // Thursday of this week determines the ISO year.
    final DateTime thursday =
        _weekStart(d).add(const Duration(days: 3));
    final int isoYear = thursday.year;
    final DateTime jan4 = DateTime(isoYear, 1, 4);
    final int week1Monday =
        _weekStart(jan4).difference(DateTime(isoYear, 1, 1)).inDays;
    final int doy =
        _weekStart(d).difference(DateTime(isoYear, 1, 1)).inDays;
    final int week = ((doy - week1Monday) / 7).floor() + 1;
    return '$isoYear-W${week.toString().padLeft(2, '0')}';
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
      // Normalize through cityKey (Arabic↔English governorate aliases)
      // — plain lowercase equality missed 'القاهرة' vs 'Cairo' matches.
      final String myCity = BloodDataService.cityKey(city);
      final String myGroup = (bloodGroup ?? '').trim().toUpperCase();
      for (final QueryDocumentSnapshot<Map<String, dynamic>> d
          in snap.docs) {
        final Map<String, dynamic> m = d.data();
        if ((m['ownerId'] as String?) == uid) continue;
        if (myCity.isEmpty || myGroup.isEmpty) continue;
        if (BloodDataService.cityKey(m['city'] as String?) != myCity) {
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
    if (AppPrefs.rawString('$_prefKey' '_$uid') == key) return;
    _showing = true;
    try {

    final user = context.read<UserProvider>().user;
    final stats = await _stats(
      uid,
      city: user.city,
      bloodGroup: user.bloodGroup,
    );
    if (!context.mounted) return;
    if (stats.requests == 0 &&
        stats.pledges == 0 &&
        stats.donations == 0) {
      // Still mark the week — the digest is weekly, not per-event.
      await AppPrefs.setRawString('$_prefKey' '_$uid', key);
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
    // Mark the week AFTER the dialog actually displayed — stamping
    // before showDialog meant a crash in between skipped the digest
    // for the whole week.
    await AppPrefs.setRawString('$_prefKey' '_$uid', key);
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
