import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import 'app_prefs.dart';
import 'in_app_banner.dart';
import 'notification_service.dart';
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
  static final Set<String> _seenIds = <String>{};
  static bool _primed = false;
  static BuildContext? _ctx;
  static final List<Timer> _pendingTimers = <Timer>[];

  /// Starts listening. [context] must sit UNDER MaterialApp (has
  /// Localizations + providers); the app's root Navigator is used for
  /// tap targets so banners work on every screen and tab.
  static void start(BuildContext context) {
    if (_sub != null) return;
    _ctx = context;
    _sub = NotificationService.notificationsStream().listen(
      (List<AppNotification> items) => _onItems(items),
      onError: (Object e) => debugPrint('notifications listener: $e'),
    );
  }

  static void stop() {
    _sub?.cancel();
    _sub = null;
    _primed = false;
    _seenIds.clear();
    for (final Timer t in _pendingTimers) {
      t.cancel();
    }
    _pendingTimers.clear();
    _ctx = null;
  }

  static void _onItems(List<AppNotification> items) {
    final BuildContext? context = _ctx;
    if (context == null) return;
    final List<AppNotification> fresh = items
        .where((AppNotification n) =>
            !n.read && !_seenIds.contains(n.id))
        .toList();
    for (final AppNotification n in items) {
      _seenIds.add(n.id);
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
    _banner(fresh.first);
  }

  static void _banner(AppNotification n) {
    final BuildContext? context = _ctx;
    if (context == null) return;
    InAppBanner.show(
      context,
      message: '${t(context, n.title)} — ${n.subtitle}',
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
