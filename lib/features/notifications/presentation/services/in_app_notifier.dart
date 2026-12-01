import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../../l10n/app_strings.dart';
import '../../data/services/app_prefs.dart';
import '../../data/services/notification_service.dart';
import 'in_app_banner.dart';
import '../screens/notification_screen.dart';

/// App-level notification banner listener (fix round 2, T3).
///
/// The previous listener lived inside HomeScreen, so switching bottom-nav
/// tabs (pushReplacement unmounts Home) silently killed it — notifications
/// arriving on other tabs never bannered, and the seen-id set reset.
/// This listener lives for the whole app session instead: every
/// notification type (message, request, campaign, watch, thank-you,
/// pledge) flows through the same [InAppBanner] queue — animated in,
/// exactly 3 s, auto-dismiss, tap opens the target, swipe dismisses.
class InAppNotifier {
  InAppNotifier._();

  static StreamSubscription<List<AppNotification>>? _sub;
  static StreamSubscription<User?>? _authSub;
  static final Set<String> _seenIds = <String>{};
  static bool _primed = false;
  static BuildContext? _ctx;
  static String? _boundUid;
  static final List<Timer> _pendingTimers = <Timer>[];

  /// Ids already bannered via the FCM foreground path — the same event
  /// also arrives through the Firestore stream, so we dedupe by id.
  static final Map<String, DateTime> _externallyBannered =
      <String, DateTime>{};

  /// Called by PushService when it shows a foreground banner for an FCM
  /// message, so the Firestore-driven listener skips the duplicate.
  static void noteExternallyBannered(String? notificationId) {
    if (notificationId == null || notificationId.isEmpty) return;
    _externallyBannered[notificationId] = DateTime.now();
    if (_externallyBannered.length > 200) {
      _externallyBannered.remove(_externallyBannered.keys.first);
    }
  }

  /// Starts listening. [context] must sit UNDER MaterialApp (has
  /// Localizations + providers); the app's root Navigator is used for
  /// tap targets so banners work on every screen and tab.
  static void start(BuildContext context) {
    if (_sub != null) return;
    _ctx = context;
    _bind();
    // The notifications stream is bound to the uid at subscribe time —
    // re-bind whenever the signed-in account changes mid-session.
    _authSub ??= FirebaseAuth.instance.authStateChanges().listen((User? u) {
      if ((u?.uid ?? '') != (_boundUid ?? '')) _rebind();
    });
  }

  static void _bind() {
    _boundUid = FirebaseAuth.instance.currentUser?.uid;
    _sub = NotificationService.notificationsStream().listen(
      (List<AppNotification> items) => _onItems(items),
      onError: (Object e) => debugPrint('notifications listener: $e'),
    );
  }

  static void _rebind() {
    _sub?.cancel();
    _sub = null;
    _primed = false;
    _seenIds.clear();
    // Queued banners carry account-A notifications — drop them so they
    // can't fire after sign-out / account switch.
    for (final Timer t in _pendingTimers) {
      t.cancel();
    }
    _pendingTimers.clear();
    _bind();
  }

  static void stop() {
    _authSub?.cancel();
    _authSub = null;
    _sub?.cancel();
    _sub = null;
    _primed = false;
    _seenIds.clear();
    _externallyBannered.clear();
    _boundUid = null;
    for (final Timer t in _pendingTimers) {
      t.cancel();
    }
    _pendingTimers.clear();
    _ctx = null;
  }

  static void _onItems(List<AppNotification> items) {
    final BuildContext? context = _ctx;
    if (context == null) return;
    final DateTime now = DateTime.now();
    final List<AppNotification> fresh = items
        .where((AppNotification n) =>
            !n.read &&
            !_seenIds.contains(n.id) &&
            !_wasBanneredViaPush(n.id, now))
        .toList();
    // Prune stale dedupe entries while we're here.
    _externallyBannered.removeWhere((String _, DateTime t) =>
        now.difference(t) > const Duration(minutes: 2));
    for (final AppNotification n in items) {
      _seenIds.add(n.id);
    }
    // Bound the dedupe set — every emission re-adds up to 100 ids and it
    // was only cleared on rebind/sign-out, growing for the whole session.
    // LinkedHashSet iterates in insertion order, so dropping the oldest
    // entries is safe (they are far outside the newest-100 window anyway).
    if (_seenIds.length > 600) {
      final List<String> oldest = _seenIds.take(_seenIds.length - 500).toList();
      _seenIds.removeAll(oldest);
    }
    if (!_primed) {
      _primed = true;
      // Notifications that arrived while the app was closed are re-shown
      // staggered (max 3, last 24 h) instead of dropped.
      _showReopenBanners(items);
      return;
    }
    if (fresh.isEmpty) return;
    if (!AppPrefs.notificationsEnabled) return;
    // Banner EVERY fresh notification (queue serializes them) — capping
    // at the first silently dropped the rest since _seenIds already
    // marked them. Bound the burst so a flood can't queue forever.
    for (final AppNotification n in fresh.take(5)) {
      _banner(n);
    }
  }

  static bool _wasBanneredViaPush(String id, DateTime now) {
    final DateTime? t = _externallyBannered[id];
    return t != null && now.difference(t) < const Duration(seconds: 30);
  }

  static void _banner(AppNotification n) {
    final BuildContext? context = _ctx;
    if (context == null) return;
    InAppBanner.show(
      context,
      message: '${t(context, n.title)} — ${n.subtitle}',
      // Stable id — two different notifications can share identical
      // text; keying on the notification id keeps both.
      dedupeKey: 'n_${n.id}',
      onTap: () => _openTarget(n),
    );
  }

  static void _openTarget(AppNotification n) {
    final BuildContext? ctx =
        InAppBanner.navigatorKey?.currentContext ?? _ctx;
    if (ctx == null) return;
    openNotificationTarget(
      ctx,
      n,
      navigator: InAppBanner.navigatorKey?.currentState,
    );
  }

  static void _showReopenBanners(List<AppNotification> items) {
    if (!AppPrefs.notificationsEnabled) return;
    final DateTime cutoff =
        DateTime.now().subtract(const Duration(hours: 24));
    final List<AppNotification> queued = items
        .where((AppNotification n) =>
            !n.read &&
            n.createdAt != null &&
            n.createdAt!.isAfter(cutoff))
        .take(3)
        .toList(growable: false);
    for (int i = 0; i < queued.length; i++) {
      final AppNotification n = queued[i];
      late final Timer timer;
      timer = Timer(InAppBanner.stagger * i, () {
        _pendingTimers.remove(timer);
        _banner(n);
      });
      _pendingTimers.add(timer);
    }
  }
}
