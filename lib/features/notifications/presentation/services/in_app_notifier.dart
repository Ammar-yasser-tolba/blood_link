import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/navigation/app_navigator.dart';
import '../../../../l10n/app_strings.dart';
import '../../../chat/presentation/screens/chat_screen.dart';
import '../../../requests/data/models/blood_request_model.dart';
import '../../../requests/data/services/blood_data_provider.dart';
import '../../../requests/presentation/screens/post_details_screen.dart';
import '../../data/services/app_prefs.dart';
import '../../data/services/notification_service.dart';
import 'in_app_banner.dart';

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

  /// FCM foreground display — wired to PushService.onForegroundMessage
  /// from main() so the data layer never imports presentation code.
  /// Shows the SAME in-app banner the Firestore notification would have
  /// produced — never a duplicate system tray notification.
  static void handleForegroundPush(RemoteMessage message) {
    // Same gate _onItems applies — the FCM path used to bypass the
    // user's notifications toggle when prefs/Firestore diverged.
    if (!AppPrefs.notificationsEnabled) return;
    final Map<String, dynamic> data = message.data;
    final String title =
        message.notification?.title ?? (data['title'] as String? ?? '');
    final String body =
        message.notification?.body ?? (data['body'] as String? ?? '');
    final BuildContext? ctx = InAppBanner.navigatorKey?.currentContext;
    if (ctx == null) return;
    final String text = title.isEmpty
        ? body
        : body.isEmpty
            ? title
            : '$title — $body';
    if (text.isEmpty) return;
    // The same event also arrives via the Firestore notifications stream —
    // mark it so this listener doesn't show a second banner.
    noteExternallyBannered(data['notificationId'] as String?);
    InAppBanner.show(
      ctx,
      message: text,
      dedupeKey: 'p_${(data['notificationId'] as String?) ?? text}',
      onTap: () => openPushData(data),
    );
  }

  /// FCM tap / cold-start routing — wired to PushService.onPushOpen.
  /// Maps an FCM `data` payload to the same target the in-app banner
  /// uses (openNotificationTarget) — one routing table for both paths.
  static void openPushData(Map<String, dynamic> data) {
    final BuildContext? ctx = InAppBanner.navigatorKey?.currentContext;
    if (ctx == null) return;
    final AppNotification n = AppNotification(
      id: (data['notificationId'] as String?) ?? '',
      type: (data['type'] as String?) ?? 'info',
      title: (data['title'] as String?) ?? '',
      subtitle: (data['body'] as String?) ?? '',
      time: '',
      senderId: data['senderId'] as String?,
      senderName: data['senderName'] as String?,
      conversationId: data['conversationId'] as String?,
      requestId: data['requestId'] as String?,
    );
    try {
      openNotificationTarget(
        ctx,
        n,
        navigator: InAppBanner.navigatorKey?.currentState,
      );
    } catch (e) {
      // A payload with id:'' (or a stale route) used to surface as a
      // caught-but-logged exception on every cold-start tap.
      debugPrint('push route failed: $e');
    }
  }
}

/// Shared notification tap routing: marks the notification read, then opens
/// the Chat screen for message-type notifications or Post Details for
/// request-type ones. Used by the list tile and the Home banner.
Future<void> openNotificationTarget(
  BuildContext context,
  AppNotification n, {
  NavigatorState? navigator,
}) async {
  // Tapping a notification marks it read (the badge only counts unread).
  NotificationService.markRead(n.id);
  // When called from the app-level banner listener there is no screen
  // context under the Navigator — navigate through the root
  // NavigatorState instead (fix round 2, T3).
  void pushScreen(Widget screen) {
    if (navigator != null) {
      navigator.push(MaterialPageRoute<void>(builder: (_) => screen));
    } else {
      AppNavigator.push(context, screen);
    }
  }

  if (n.type == 'message') {
    // Flow: message/conversation -> Chat (36).
    pushScreen(
      ChatScreen(
        conversationId: n.conversationId,
        otherUserId: n.senderId,
        otherName: n.senderName ?? t(context, 'User'),
      ),
    );
    return;
  }
  if (n.type == 'request' || n.requestId != null) {
    // Flow: Blood Request item -> Post Details (16). requestById only
    // covers the newest-300 window — fall back to a direct doc fetch so
    // notifications for older requests still open.
    BloodRequestModel? request =
        context.read<BloodDataProvider>().requestById(n.requestId);
    request ??= await context
        .read<BloodDataProvider>()
        .fetchRequestById(n.requestId ?? '');
    if (!context.mounted) return;
    if (request == null) {
      // The request was deleted — never open a broken screen.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t(context, 'This request is no longer available')),
        ),
      );
      return;
    }
    pushScreen(PostDetailsScreen(request: request));
  }
}
