import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../requests/data/services/blood_data_service.dart';
import 'push_service.dart';

/// One notification row on the Notification screen (20/21).
class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.subtitle,
    required this.time,
    this.senderId,
    this.senderName,
    this.conversationId,
    this.requestId,
    this.createdAt,
    this.read = false,
  });

  final String id;

  /// 'message' | 'request' | other.
  final String type;
  final String title;
  final String subtitle;
  final String time;
  final String? senderId;
  final String? senderName;
  final String? conversationId;
  final String? requestId;
  final DateTime? createdAt;
  final bool read;

  // Presentation derived from the notification type.
  IconData get icon => switch (type) {
        'message' => Icons.chat_bubble_outline,
        'fulfilled' => Icons.volunteer_activism_outlined,
        'donate-offer' => Icons.volunteer_activism_outlined,
        'favourite' => Icons.star_outline,
        'request-closed' => Icons.cancel_outlined,
        'expiry' => Icons.event_busy_outlined,
        'campaign' => Icons.campaign_outlined,
        'watch' => Icons.bookmark_outline,
        _ => Icons.bloodtype,
      };
  Color get badgeColor =>
      type == 'message' ? const Color(0xFFFF4747) : const Color(0xFF4FD08A);
  String get badgeLabel => switch (type) {
        'message' => 'Message',
        'donate-offer' || 'fulfilled' || 'favourite' => 'Donation',
        'request-closed' || 'expiry' => 'Request',
        'campaign' => 'Campaign',
        'watch' => 'Saved search',
        _ => 'Blood Request',
      };
  String? get linkLabel => type == 'message' ? 'click here' : null;
}

/// Firestore-backed notifications (`notifications` collection, doc per event,
/// `userId` = recipient).
class NotificationService {
  NotificationService._();

  static FirebaseFirestore get _db => FirebaseFirestore.instance;
  static String? get _myUid => FirebaseAuth.instance.currentUser?.uid;

  static AppNotification _fromDoc(
      QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final Map<String, dynamic> m = doc.data();
    final Object? at = m['createdAt'];
    DateTime? dt;
    if (at is Timestamp) dt = at.toDate();
    String time = '';
    if (dt != null) {
      time =
          '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    }
    // is-checks — a junk-typed field on a legacy doc must not throw
    // inside the inbox stream map for every user.
    String? str(String k) => m[k] is String ? m[k] as String : null;
    return AppNotification(
      id: doc.id,
      type: str('type') ?? 'info',
      title: str('title') ?? '',
      subtitle: str('body') ?? str('subtitle') ?? '',
      time: time,
      senderId: str('senderId'),
      senderName: str('senderName'),
      conversationId: str('conversationId'),
      requestId: str('requestId'),
      createdAt: dt,
      read: m['read'] is bool ? m['read'] as bool : false,
    );
  }

  /// Live notifications for the current user, newest first.
  static Stream<List<AppNotification>> notificationsStream() {
    final String? uid = _myUid;
    if (uid == null) {
      return Stream<List<AppNotification>>.value(const []);
    }
    return _db
        .collection('notifications')
        .where('userId', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snap) =>
            snap.docs.map(_fromDoc).toList(growable: false));
  }

  /// F22: maps a notification [type] to the settings preference category
  /// that gates it ('requests' covers requests/watch/donation events).
  static String categoryOf(String type) => switch (type) {
        'message' => 'chat',
        'campaign' => 'campaigns',
        'announcement' => 'announcements',
        _ => 'requests',
      };

  /// True when the user document [m] allows [type]: the master
  /// notifications switch plus the per-category field (absent = on).
  static bool _docAllows(Map<String, dynamic> m, String type) {
    if (m['notificationsEnabled'] == false) return false;
    final String field = switch (categoryOf(type)) {
      'chat' => 'notifyChat',
      'campaigns' => 'notifyCampaigns',
      'announcements' => 'notifyAnnouncements',
      _ => 'notifyRequests',
    };
    return m[field] != false;
  }

  /// Writes a notification for [userId] (e.g. "your request was posted").
  /// Skipped when the recipient disabled this notification category.
  static Future<void> notify({
    required String userId,
    required String type,
    required String title,
    required String body,
    String? senderId,
    String? senderName,
    String? conversationId,
    String? requestId,
    String? requestOwnerId,
    String? watchId,
    String? messageId,
  }) async {
    try {
      // F22: respect the recipient's per-type preference (read from
      // their user doc so it works across devices).
      // Recipient doc + both block directions in PARALLEL — sequential
      // awaits tripled the latency of every notification.
      final List<dynamic> checks = await Future.wait(<Future<dynamic>>[
        _db.collection('users').doc(userId).get(),
        if (senderId != null && senderId.isNotEmpty) ...<Future<dynamic>>[
          _db.collection('blocks').doc('${userId}_$senderId').get(),
          _db.collection('blocks').doc('${senderId}_$userId').get(),
        ],
      ]);
      final DocumentSnapshot<Map<String, dynamic>> recip =
          checks[0] as DocumentSnapshot<Map<String, dynamic>>;
      // Ghost recipients (no users doc — deleted/incomplete signup) get
      // neither an in-app notification nor a push.
      if (!recip.exists) return;
      // F22: respect the recipient's per-type preference.
      if (!_docAllows(recip.data() ?? const <String, dynamic>{}, type)) {
        return;
      }
      // T7: a block in EITHER direction silences notifications between
      // the pair — previously only recipient→sender was checked.
      if (senderId != null && senderId.isNotEmpty &&
          ((checks[1] as DocumentSnapshot).exists ||
              (checks[2] as DocumentSnapshot).exists)) {
        return;
      }
      // Rules cap title/body sizes — truncate so long chat messages and
      // names can't get the whole notification write denied.
      final String safeTitle = title.length > 200
          ? '${title.substring(0, 197)}...'
          : title;
      final String safeBody = body.length > 950
          ? '${body.substring(0, 947)}...'
          : body;
      // Deterministic ids for EVERY relation-bound type: each describes
      // ONE relation/event, so a re-write can only ever update the same
      // doc — a modified client can no longer mint unlimited notification
      // docs (in-app spam + push relay) per relation. The rules bind
      // notificationId to these exact patterns.
      final String? dedupeId = switch (type) {
        'favourite' || 'donate-offer' =>
          '${type}_${senderId ?? ''}_${userId}_${requestId ?? ''}',
        // Per-MESSAGE id bound to the real message doc — every message
        // gets its own inbox entry (the earlier per-conversation id
        // collapsed messages 2+ into push-only, invisible without FCM).
        'message' =>
          'message_${conversationId ?? ''}_${senderId ?? ''}_${messageId ?? ''}',
        'fulfilled' || 'request-closed' || 'request' || 'campaign' =>
          '${type}_${requestId ?? ''}_$userId',
        'watch' => 'watch_${watchId ?? ''}_${requestId ?? ''}',
        _ => null,
      };
      final bool dedupeable = dedupeId != null;
      final DocumentReference<Map<String, dynamic>> docRef = dedupeable
          ? _db.collection('notifications').doc(dedupeId)
          : _db.collection('notifications').doc();
      // NO pre-read: the recipient can't read a doc addressed to
      // someone else (and a missing doc is denied too), so docRef.get()
      // threw PERMISSION_DENIED for EVERY favourite/donate-offer and
      // silently killed both notification types. Attempt the write
      // directly — on an existing doc it's an UPDATE the rules deny,
      // which we treat as "already notified" and still push below.
      try {
        await docRef.set(<String, dynamic>{
          'userId': userId,
          'type': type,
          'title': safeTitle,
          'body': safeBody,
          'senderId': senderId,
          'senderName': senderName,
          'conversationId': conversationId,
          'requestId': requestId,
          'requestOwnerId': requestOwnerId,
          'watchId': watchId,
          'messageId': messageId,
          'createdAt': FieldValue.serverTimestamp(),
          'read': false,
        });
      } catch (e) {
        // Dedupeable types: a denied write means the doc already exists
        // (update is sender-forbidden) — the relation was already
        // notified, so fall through to the push. Any OTHER write failure
        // aborts like before (no push without an in-app record).
        if (!dedupeable) {
          debugPrint('notify write failed: $e');
          return;
        }
        // A denied write is USUALLY "doc already exists" (legit
        // re-event), but the rules also deny when the relation is
        // GONE (unfriended, pledge cancelled, request fulfilled) —
        // pushing then would send a phantom notification with no
        // in-app record. Re-validate the relation before pushing.
        if (!await _relationStillValid(
          type: type,
          userId: userId,
          conversationId: conversationId,
          requestId: requestId,
          watchId: watchId,
        )) {
          return;
        }
      }
      // FCM push (issues 12+13): reached ONLY after every in-app rule
      // above passed — same prefs/blocks/active-chat suppression apply.
      // Fire-and-forget; failures never affect the in-app notification.
      // For dedupeable re-events the push still fires so a legit
      // re-pledge after cancel reaches the recipient.
      unawaited(PushService.sendPush(
        userId: userId,
        type: type,
        title: safeTitle,
        body: safeBody,
        notificationId: docRef.id,
        senderId: senderId,
        senderName: senderName,
        conversationId: conversationId,
        requestId: requestId,
      ));
    } catch (e) {
      debugPrint('notify failed: $e');
    }
  }

  /// Re-checks that the relation behind a dedupeable notification still
  /// exists after a denied (already-written) doc — prevents phantom
  /// pushes when the relation was torn down between the action and
  /// this unawaited notify. Any read error counts as "still valid" so a
  /// transient failure never swallows a legit re-event push.
  static Future<bool> _relationStillValid({
    required String type,
    required String userId,
    String? conversationId,
    String? requestId,
    String? watchId,
  }) async {
    try {
      switch (type) {
        case 'message':
          if (conversationId == null || conversationId.isEmpty) {
            return false;
          }
          final DocumentSnapshot<Map<String, dynamic>> conv =
              await _db.collection('conversations').doc(conversationId).get();
          final List<dynamic> ids =
              conv.data()?['participantIds'] is List
                  ? conv.data()!['participantIds'] as List
                  : const [];
          final String? me = _myUid;
          return conv.exists &&
              me != null &&
              ids.contains(me) &&
              ids.contains(userId);
        case 'donate-offer':
          if (requestId == null || requestId.isEmpty) return false;
          final DocumentSnapshot<Map<String, dynamic>> req =
              await _db.collection('requests').doc(requestId).get();
          final String? me = _myUid;
          return req.exists &&
              (req.data()?['status'] ?? 'open') == 'open' &&
              me != null &&
              await _db
                  .collection('requests')
                  .doc(requestId)
                  .collection('pledges')
                  .doc(me)
                  .get()
                  .then((DocumentSnapshot<Map<String, dynamic>> d) =>
                      d.exists);
        case 'favourite':
          final DocumentSnapshot<Map<String, dynamic>> me =
              await _db.collection('users').doc(_myUid ?? '').get();
          final List<dynamic> favs =
              me.data()?['favourites'] is List
                  ? me.data()!['favourites'] as List
                  : const [];
          return favs.contains(userId);
        case 'fulfilled' || 'request-closed':
          if (requestId == null || requestId.isEmpty) return false;
          final DocumentSnapshot<Map<String, dynamic>> pledge =
              await _db
                  .collection('requests')
                  .doc(requestId)
                  .collection('pledges')
                  .doc(userId)
                  .get();
          return pledge.exists;
        case 'request' || 'campaign':
          if (requestId == null || requestId.isEmpty) return false;
          final DocumentSnapshot<Map<String, dynamic>> req =
              await _db.collection('requests').doc(requestId).get();
          return req.exists &&
              (req.data()?['status'] ?? 'open') == 'open';
        case 'watch':
          if (watchId == null ||
              watchId.isEmpty ||
              requestId == null ||
              requestId.isEmpty) {
            return false;
          }
          final List<dynamic> results = await Future.wait(<Future<dynamic>>[
            _db.collection('watches').doc(watchId).get(),
            _db.collection('requests').doc(requestId).get(),
          ]);
          final DocumentSnapshot<Map<String, dynamic>> w =
              results[0] as DocumentSnapshot<Map<String, dynamic>>;
          final DocumentSnapshot<Map<String, dynamic>> r =
              results[1] as DocumentSnapshot<Map<String, dynamic>>;
          return w.exists &&
              w.data()?['userId'] == userId &&
              r.exists &&
              (r.data()?['status'] ?? 'open') == 'open';
        default:
          return true;
      }
    } catch (_) {
      return true; // transient read failure — don't swallow legit pushes
    }
  }

  /// Live count of unread notifications for the current user — drives the
  /// badge on the home bell. Dedicated `read == false` query: deriving
  /// the count from the newest-100 stream undercounted whenever unread
  /// items older than the window existed.
  static Stream<int> unreadCountStream() {
    final String? uid = _myUid;
    if (uid == null) return Stream<int>.value(0);
    return _db
        .collection('notifications')
        .where('userId', isEqualTo: uid)
        .where('read', isEqualTo: false)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snap) => snap.size);
  }

  /// Marks a single notification read (called when it is tapped/opened).
  static Future<void> markRead(String notificationId) async {
    try {
      await _db
          .collection('notifications')
          .doc(notificationId)
          .update(<String, dynamic>{'read': true});
    } catch (e) {
      debugPrint('markRead failed: $e');
    }
  }

  /// Marks every notification of the current user as read. Called when the
  /// Notification screen opens.
  static Future<void> markAllRead() async {
    final String? uid = _myUid;
    if (uid == null) return;
    try {
      final QuerySnapshot<Map<String, dynamic>> snap = await _db
          .collection('notifications')
          .where('userId', isEqualTo: uid)
          .where('read', isEqualTo: false)
          .get();
      if (snap.docs.isEmpty) return;
      // WriteBatch caps at 500 writes — chunk so a large unread backlog
      // cannot fail the whole commit.
      for (int i = 0; i < snap.docs.length; i += 400) {
        final WriteBatch batch = _db.batch();
        final int end =
            (i + 400) < snap.docs.length ? i + 400 : snap.docs.length;
        for (int j = i; j < end; j++) {
          batch.update(snap.docs[j].reference,
              <String, dynamic>{'read': true});
        }
        await batch.commit();
      }
    } catch (e) {
      debugPrint('markAllRead failed: $e');
    }
  }

  /// Broadcast: when a new blood request is created, users whose selected
  /// governorate matches the request's governorate get a notification.
  /// Users with no city set are skipped — never guessed. The request post
  /// itself stays visible to everyone; only notification targeting is
  /// scoped. An empty [governorate] broadcasts to nobody.
  static Future<void> notifyNewRequestToAll({
    required String title,
    String? requestId,
    String? requestOwnerId,
    String? excludeUid,
    String? requesterName,
    String? governorate,
    String type = 'request',
  }) async {
    // Normalize through cityKey — profile cities may be stored in
    // Arabic or legacy spellings that raw lowercase equality misses.
    final String gov = BloodDataService.cityKey(governorate);
    if (gov.isEmpty) return;
    try {
      final QuerySnapshot<Map<String, dynamic>> users =
          await _db.collection('users').get();
      // Blocks are BIDIRECTIONAL (notify() checks both, rules agree):
      // users who blocked the requester AND users the requester blocked
      // must not be notified — two indexed queries, still no
      // per-recipient reads.
      final Set<String> requesterBlockers = <String>{};
      if (requestOwnerId != null && requestOwnerId.isNotEmpty) {
        try {
          final List<QuerySnapshot<Map<String, dynamic>>> blockSnaps =
              await Future.wait(<Future<QuerySnapshot<Map<String, dynamic>>>>[
            _db
                .collection('blocks')
                .where('blockedId', isEqualTo: requestOwnerId)
                .get(),
            _db
                .collection('blocks')
                .where('blockerId', isEqualTo: requestOwnerId)
                .get(),
          ]);
          // First snap: blockerId field = who blocked the requester.
          // Second snap: blockedId field = who the requester blocked.
          for (final QueryDocumentSnapshot<Map<String, dynamic>> b
              in blockSnaps[0].docs) {
            final String? blocker = b.data()['blockerId'] as String?;
            if (blocker != null) requesterBlockers.add(blocker);
          }
          for (final QueryDocumentSnapshot<Map<String, dynamic>> b
              in blockSnaps[1].docs) {
            final String? blocked = b.data()['blockedId'] as String?;
            if (blocked != null) requesterBlockers.add(blocked);
          }
        } catch (e) {
          debugPrint('block lookup for broadcast failed: $e');
        }
      }
      // Per-recipient writes, NOT one big batch: a single rules-denied
      // write (stale user doc, edge-case field) used to fail the WHOLE
      // 400-doc commit and silently drop every notification. Chunks of
      // concurrent individual writes isolate failures per recipient.
      final List<({String uid, String docId})> pendingWrites =
          <({String uid, String docId})>[];
      final Map<String, Map<String, dynamic>> payloads =
          <String, Map<String, dynamic>>{};
      // Push fan-out mirrors the in-app writes below — same recipients,
      // same title/body. Collected here, fired after commits succeed.
      final List<({String uid, String docId})> pushed =
          <({String uid, String docId})>[];
      for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
          in users.docs) {
        if (doc.id == excludeUid) continue;
        if (requesterBlockers.contains(doc.id)) continue;
        // Match the RULES exactly: broadcast eligibility is the stored
        // `cityKey` field (normalized at write/backfill time), not a
        // live recomputation — a stale/missing key means the rules
        // deny the write, so the client must skip the same recipients.
        final Object? ck = doc.data()['cityKey'];
        final String userCity = ck is String ? ck : '';
        if (userCity != gov) continue;
        // F22: skip recipients who muted this notification category.
        if (!_docAllows(doc.data(), type)) continue;
        // Deterministic id — the rules bind broadcast notifications to
        // {type}_{requestId}_{recipientUid} so one request can alert a
        // recipient at most once.
        final DocumentReference<Map<String, dynamic>> notifRef = _db
            .collection('notifications')
            .doc('${type}_${requestId ?? ''}_${doc.id}');
        payloads[notifRef.id] = <String, dynamic>{
          'userId': doc.id,
          'type': type,
          'title': type == 'campaign' ? 'New Campaign' : 'New Blood Request',
          'body': requesterName != null && requesterName.isNotEmpty
              ? '$requesterName posted: "$title"'
              : 'New request: "$title"',
          'requestId': requestId,
          'requestOwnerId': requestOwnerId,
          'createdAt': FieldValue.serverTimestamp(),
          'read': false,
        };
        pendingWrites.add((uid: doc.id, docId: notifRef.id));
      }
      // Flush in small concurrent groups; a denied write only loses its
      // own notification, not the whole broadcast.
      for (int i = 0; i < pendingWrites.length; i += 20) {
        final int end = (i + 20) < pendingWrites.length
            ? i + 20
            : pendingWrites.length;
        await Future.wait(<Future<void>>[
          for (int j = i; j < end; j++)
            () async {
              final ({String uid, String docId}) p = pendingWrites[j];
              try {
                await _db
                    .collection('notifications')
                    .doc(p.docId)
                    .set(payloads[p.docId]!);
                pushed.add(p);
              } catch (e) {
                debugPrint(
                    'broadcast notification to ${p.uid} denied: $e');
              }
            }(),
        ]);
      }
      final String pushTitle =
          type == 'campaign' ? 'New Campaign' : 'New Blood Request';
      final String pushBody = requesterName != null &&
              requesterName.isNotEmpty
          ? '$requesterName posted: "$title"'
          : 'New request: "$title"';
      for (final ({String uid, String docId}) p in pushed) {
        unawaited(PushService.sendPush(
          userId: p.uid,
          type: type,
          title: pushTitle,
          body: pushBody,
          notificationId: p.docId,
          requestId: requestId,
        ));
      }
    } catch (e) {
      debugPrint('notifyNewRequestToAll failed: $e');
    }
  }

  /// Groups notifications into 'Today' / 'Yesterday' / older by real date.
  static Map<String, List<AppNotification>> groupByDay(
      List<AppNotification> items) {
    final Map<String, List<AppNotification>> result =
        <String, List<AppNotification>>{};
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    for (final AppNotification n in items) {
      final DateTime? dt = n.createdAt;
      String section = 'Earlier';
      if (dt != null) {
        final DateTime day = DateTime(dt.year, dt.month, dt.day);
        final int diff = today.difference(day).inDays;
        if (diff <= 0) {
          section = 'Today';
        } else if (diff == 1) {
          section = 'Yesterday';
        }
      }
      result.putIfAbsent(section, () => <AppNotification>[]).add(n);
    }
    // Keep the flow's section order.
    final Map<String, List<AppNotification>> ordered =
        <String, List<AppNotification>>{};
    for (final String key in <String>['Today', 'Yesterday', 'Earlier']) {
      if (result.containsKey(key)) ordered[key] = result[key]!;
    }
    return ordered;
  }
}
