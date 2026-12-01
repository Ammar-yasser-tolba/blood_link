import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../../assistant/data/core/constants/assistant_config.dart';
import '../../presentation/screens/notification_screen.dart';
import 'app_prefs.dart';
import '../../presentation/services/in_app_banner.dart';
import '../../presentation/services/in_app_notifier.dart';
import 'notification_service.dart';

/// FCM push notifications (issues 12+13).
///
/// The app backend (`server/index.js`, same host as the assistant) owns
/// delivery: [sendPush] is called from [NotificationService.notify] AFTER
/// every in-app rule (category prefs, master switch, blocks, active-chat
/// suppression) has already passed, so pushes obey exactly the same
/// rules as the in-app notifications. This class only handles the device
/// side: token lifecycle, foreground display and tap routing.
///
/// Token storage: `users/{uid}.fcmTokens` is a map `{token: platform}`
/// ('android' | 'ios' | ...). The server prunes tokens FCM reports as
/// unregistered.
class PushService {
  PushService._();

  static FirebaseMessaging get _messaging => FirebaseMessaging.instance;
  static FirebaseFirestore get _db => FirebaseFirestore.instance;

  static const String tokenField = 'fcmTokens';

  static bool _started = false;
  static bool _permDone = false;

  /// Call once after Firebase init (app start). Safe to call again —
  /// a failed permission/token attempt leaves [_permDone] false so the
  /// next call retries ONLY that part (listeners are never doubled).
  static Future<void> init() async {
    if (!_started) {
      _started = true;
      try {
      // Listeners live for the app lifetime — the streams retain them,
      // so no subscription handles need to be stored.
      // ignore: deprecated_member_use
      _messaging.onTokenRefresh.listen((String t) => _saveToken(t));
      FirebaseMessaging.onMessage.listen(_onForegroundMessage);
      FirebaseMessaging.onMessageOpenedApp
          .listen((RemoteMessage m) => PushRouter.open(m.data));
      // Re-save the token whenever a session appears — init can run
      // before Firebase Auth finishes restoring the persisted user.
      FirebaseAuth.instance.authStateChanges().listen((User? u) {
        if (u != null) _saveCurrentToken();
      });
      } catch (e) {
        debugPrint('PushService.init listeners failed: $e');
        // Listeners failed — allow a later init() to retry them.
        _started = false;
      }
    }
    if (_permDone) return;
    // Permission/token-save and the initial-message lookup are INDEPENDENT
    // — a throw in one used to skip the other and leave pushes dead until
    // the next app start. Failures leave _permDone false → retryable.
    try {
      final NotificationSettings settings =
          await _messaging.requestPermission();
      // iOS 'provisional'/'ephemeral' deliver notifications quietly —
      // they are NOT 'authorized', and requiring authorized meant those
      // users never got a saved token (and _permDone blocked retries).
      if (settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional) {
        await _saveCurrentToken();
      }
      _permDone = true;
    } catch (e) {
      debugPrint('PushService.init permission/token failed: $e');
    }
    try {
      final RemoteMessage? initial =
          await _messaging.getInitialMessage();
      if (initial != null) {
        // Defer one frame so the navigator/providers are mounted.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          PushRouter.open(initial.data);
        });
      }
    } catch (e) {
      debugPrint('PushService.init initialMessage failed: $e');
    }
  }

  static String get _platform {
    if (kIsWeb) return 'web';
    return Platform.operatingSystem;
  }

  static Future<void> _saveCurrentToken() async {
    try {
      // ignore: deprecated_member_use
      final String? token = await _messaging.getToken();
      if (token != null && token.isNotEmpty) await _saveToken(token);
    } catch (e) {
      debugPrint('push token fetch failed: $e');
    }
  }

  /// Public retry hook: call after the profile doc exists so an FCM
  /// token that arrived before profile creation (and was correctly
  /// dropped by [_saveToken]) gets persisted now.
  static Future<void> refreshToken() => _saveCurrentToken();

  /// Merges {token: platform} into
  /// users/{uid}/private/profile.fcmTokens — the owner-only private doc
  /// (the public users doc is readable by every signed-in user, so push
  /// tokens must not live there). Deep merge preserves other devices'
  /// tokens.
  static Future<void> _saveToken(String token) async {
    final String? uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || token.isEmpty) return;
    try {
      // set(merge), NOT update(): set(merge) deep-merges the nested
      // fcmTokens map (preserving other devices' tokens) AND creates the
      // private doc when the profile predates the private-doc split —
      // update() would fail on a missing doc and silently drop tokens
      // for legacy accounts.
      final DocumentReference<Map<String, dynamic>> ref = _db
          .collection('users')
          .doc(uid)
          .collection('private')
          .doc('profile');
      await ref.set(<String, dynamic>{
        tokenField: <String, dynamic>{token: _platform},
      }, SetOptions(merge: true));
      // One-time migration cleanup: accounts created before the
      // private-doc split still carry fcmTokens on the PUBLIC users
      // doc — remove the field so tokens stop being world-readable.
      // Best-effort; failure just means the stale copy lingers.
      unawaited(_db
          .collection('users')
          .doc(uid)
          .update(<String, dynamic>{
            tokenField: FieldValue.delete(),
          })
          .catchError((Object _) {}));
      // Remember the last-saved token locally: if FCM rotates the token
      // before sign-out, unregister() can still remove the STALE entry.
      unawaited(AppPrefs.setRawString('fcm_last_token', token));
    } catch (e) {
      debugPrint('push token save failed: $e');
    }
  }

  /// Removes THIS device's token from the user doc. Called on sign-out
  /// (and account deletion, which routes through signOut) so pushes stop
  /// reaching a signed-out device.
  static Future<void> unregister() async {
    final String? uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      // ignore: deprecated_member_use
      final String? token = await _messaging.getToken();
      // Also remove the last-saved token — if FCM rotated since the
      // save, getToken() returns the NEW token and the stale one would
      // keep receiving pushes on this signed-out device.
      final String? lastSaved = AppPrefs.rawString('fcm_last_token');
      final DocumentReference<Map<String, dynamic>> ref = _db
          .collection('users')
          .doc(uid)
          .collection('private')
          .doc('profile');
      // Transaction: a concurrent _saveToken merge committing between a
      // plain get()+update would be silently dropped, leaving this
      // device subscribed after sign-out.
      final bool removed = await _db.runTransaction<bool>((Transaction tx) async {
        final DocumentSnapshot<Map<String, dynamic>> snap =
            await tx.get(ref);
        final Object? raw = snap.data()?[tokenField];
        if (raw is! Map) return false;
        final Map<String, dynamic> tokens =
            Map<String, dynamic>.from(raw);
        bool didRemove = false;
        for (final String? t in <String?>[token, lastSaved]) {
          if (t != null && t.isNotEmpty && tokens.remove(t) != null) {
            didRemove = true;
          }
        }
        if (!didRemove) return false;
        tx.update(ref, <String, dynamic>{tokenField: tokens});
        return true;
      });
      if (!removed) return;
      unawaited(AppPrefs.setRawString('fcm_last_token', ''));
    } catch (e) {
      debugPrint('push unregister failed: $e');
    }
  }

  /// Foreground display: show the SAME in-app banner the Firestore
  /// notification would have produced — never a duplicate system tray
  /// notification while the app is open.
  static void _onForegroundMessage(RemoteMessage message) {
    // Same gate InAppNotifier applies — the FCM path used to bypass the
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
    // mark it so InAppNotifier doesn't show a second banner.
    InAppNotifier.noteExternallyBannered(
        data['notificationId'] as String?);
    InAppBanner.show(
      ctx,
      message: text,
      dedupeKey:
          'p_${(data['notificationId'] as String?) ?? text}',
      onTap: () => PushRouter.open(data),
    );
  }

  /// Server trigger — POST /push on the app backend. Called only from
  /// NotificationService AFTER all in-app rules passed. Fire-and-forget:
  /// every failure is swallowed, pushes are best-effort.
  static Future<void> sendPush({
    required String userId,
    required String type,
    required String title,
    required String body,
    String? notificationId,
    String? senderId,
    String? senderName,
    String? conversationId,
    String? requestId,
  }) async {
    try {
      final Map<String, String> data = <String, String>{
        'type': type,
        'notificationId': ?notificationId,
        'senderId': ?senderId,
        'senderName': ?senderName,
        'conversationId': ?conversationId,
        'requestId': ?requestId,
      };
      final HttpClient client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 8);
      try {
        final HttpClientRequest req =
            await client.postUrl(Uri.parse('$assistantBaseUrl/push'));
        req.headers.contentType = ContentType.json;
        if (appApiKey.isNotEmpty) {
          req.headers.set('X-App-Key', appApiKey);
        }
        // The app key ships inside the APK, so the server ALSO requires a
        // Firebase ID token proving the caller is a real signed-in user —
        // anonymous internet users can no longer spam pushes.
        final String? idToken =
            await FirebaseAuth.instance.currentUser?.getIdToken();
        if (idToken != null && idToken.isNotEmpty) {
          req.headers.set('Authorization', 'Bearer $idToken');
        }
        req.write(jsonEncode(<String, dynamic>{
          'userId': userId,
          'type': type,
          'title': title,
          'body': body,
          'data': data,
        }));
        // Drain the response — an unread body keeps the connection
        // active and client.close() (non-force) would stall on it.
        final HttpClientResponse res = await req
            .close()
            .timeout(const Duration(seconds: 10));
        await res.drain<void>();
      } finally {
        // force: true — never wait on half-open keep-alive sockets.
        client.close(force: true);
      }
    } catch (e) {
      debugPrint('sendPush failed: $e');
    }
  }
}

/// Maps an FCM `data` payload to the same target the in-app banner
/// uses (openNotificationTarget) — one routing table for both paths.
class PushRouter {
  PushRouter._();

  static void open(Map<String, dynamic> data) {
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
