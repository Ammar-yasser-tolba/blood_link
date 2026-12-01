import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/utils/date_formatter.dart';
import 'active_chat_tracker.dart';
import '../../../../features/notifications/data/services/notification_service.dart';
import '../../../../features/auth/data/services/user_service.dart';

/// Parent-doc live markers surfaced by [ChatService.readMarkersStream]:
/// `lastReadBy` (read receipts) plus `blockedBy` (T7 block stamps — the
/// chat screen filters blocked-party messages client-side so
/// [ChatService.messagesStream] stays fetch-free).
typedef ConversationMarkers = ({
  Map<String, dynamic> lastReadBy,
  Map<String, dynamic> blockedBy,

  /// False while the conversation doc does not exist yet (lazy create on
  /// first send) — the screen uses it to mark read only once the doc is
  /// real, covering the "Chat Now" path.
  bool exists,
});

/// One row in the Inbox conversation list (22/34/35).
class ChatConversation {
  const ChatConversation({
    required this.id,
    required this.otherUserId,
    required this.name,
    required this.lastMessage,
    required this.timestamp,
    this.unread = false,
    this.lastMessageIsImage = false,
    this.lastMessageIsVoice = false,
    this.otherUserDeleted = false,
    this.blockedByMe = false,
  });

  /// Firestore `conversations` document id.
  final String id;

  /// The other participant's uid.
  final String otherUserId;
  final String name;
  final String lastMessage;
  final String timestamp;
  final bool unread;

  /// True when the last message is an image — the inbox shows a localized
  /// "Photo" label instead of raw text.
  final bool lastMessageIsImage;

  /// True when the last message is a voice note — the inbox shows a
  /// localized "Voice message" label.
  final bool lastMessageIsVoice;

  /// True when the other participant's `users` doc no longer exists
  /// (account deleted) — the UI shows "Deleted user" instead of the stale
  /// denormalized [name]. Org conversations (`org_*`) are never flagged.
  final bool otherUserDeleted;

  /// T7: true when the current user has blocked this counterpart — the
  /// Inbox renders the row greyed out.
  final bool blockedByMe;
}

/// One bubble inside a chat thread (36).
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.text,
    this.senderId = '',
    this.outgoing = false,
    this.time = '',
    this.type = 'text',
    this.imageUrl,
    this.imageBase64,
    this.audioBase64,
    this.durationMs,
    this.createdAt,
  });

  final String id;
  final String text;
  final String senderId;
  final bool outgoing;
  final String time;

  /// 'text', 'image' or 'voice'.
  final String type;
  final String? imageUrl;

  /// Server timestamp of the message — used for read receipts.
  final DateTime? createdAt;

  /// Firestore-backed image payload (base64 JPEG, fix round 2 — Storage
  /// is not provisioned on the Spark plan).
  final String? imageBase64;

  /// Voice-note payload (base64 AAC/m4a data URI) and its length in ms.
  final String? audioBase64;
  final int? durationMs;

  bool get isImage =>
      type == 'image' &&
      ((imageUrl?.isNotEmpty ?? false) ||
          (imageBase64?.isNotEmpty ?? false));

  bool get isVoice =>
      type == 'voice' && (audioBase64?.isNotEmpty ?? false);
}

/// Firestore-backed chat: `conversations` docs hold both participant ids and
/// names plus last-message metadata; messages live in a `messages`
/// subcollection ordered by `createdAt`.
class ChatService {
  ChatService._();

  static FirebaseFirestore get _db => FirebaseFirestore.instance;
  static CollectionReference<Map<String, dynamic>> get _conversations =>
      _db.collection('conversations');

  static String? get _myUid => FirebaseAuth.instance.currentUser?.uid;

  /// Deterministic conversation id for a pair of users.
  static String conversationId(String a, String b) {
    final List<String> ids = <String>[a, b]..sort();
    return 'c_${ids.join('_')}';
  }

  static ChatConversation _conversationFromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final Map<String, dynamic> m = doc.data();
    final String myUid = _myUid ?? '';
    // is-checks, not `as` — a corrupt/legacy field type used to throw
    // inside the stream map and kill the whole inbox for every user.
    Map<String, dynamic> mapOf(Object? v) =>
        v is Map ? v.cast<String, dynamic>() : const <String, dynamic>{};
    String? strOf(Object? v) => v is String ? v : null;
    final Map<String, dynamic> names = mapOf(m['participantNames']);
    final List<dynamic> ids =
        m['participantIds'] is List ? m['participantIds'] as List : const [];
    String otherId = '';
    String otherName = '';
    for (final dynamic id in ids) {
      // Legacy docs may carry non-string ids — skip them instead of
      // crashing the whole inbox stream on `as String`.
      if (id is String && id != myUid) {
        otherId = id;
        final Object? n = names[id];
        otherName = n is String ? n : 'User';
      }
    }
    final Object? lastAt = m['lastMessageAt'];
    String timestamp = '';
    DateTime? lastAtDate;
    if (lastAt is Timestamp) {
      lastAtDate = lastAt.toDate();
      final DateTime dt = lastAtDate;
      final DateTime now = DateTime.now();
      if (dt.year == now.year &&
          dt.month == now.month &&
          dt.day == now.day) {
        timestamp =
            '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
      } else {
        timestamp = '${dt.day}/${dt.month}/${dt.year}';
      }
    }
    // Real read state: `lastReadBy` maps uid -> Timestamp of when they last
    // opened the conversation. Unread = last message is newer than my read
    // marker (or I never read it and it isn't mine).
    final Map<String, dynamic> readBy = mapOf(m['lastReadBy']);
    final Object? myRead = readBy[myUid];
    DateTime? myReadAt;
    if (myRead is Timestamp) myReadAt = myRead.toDate();
    final String? lastSender = strOf(m['lastSenderId']);
    final bool lastFromOther = lastSender != null && lastSender != myUid;
    final bool unread = lastFromOther &&
        (myReadAt == null ||
            (lastAtDate != null && lastAtDate.isAfter(myReadAt)));
    return ChatConversation(
      id: doc.id,
      otherUserId: otherId,
      name: otherName,
      lastMessage: strOf(m['lastMessage']) ?? '',
      timestamp: timestamp,
      unread: unread,
      lastMessageIsImage: m['lastMessageType'] == 'image',
      lastMessageIsVoice: m['lastMessageType'] == 'voice',
      // T7: `blockedBy` is stamped on the conversation doc when either
      // participant blocks the other — {uid: true} per blocker.
      blockedByMe: mapOf(m['blockedBy'])[myUid] == true,
    );
  }

  /// Marks the conversation read for the current user — clears the inbox
  /// unread dot live through [conversationsStream].
  static Future<void> markConversationRead(String conversationId) async {
    final String? myUid = _myUid;
    if (myUid == null || conversationId.isEmpty) return;
    try {
      await _conversations.doc(conversationId).set(<String, dynamic>{
        'lastReadBy': <String, dynamic>{
          myUid: FieldValue.serverTimestamp(),
        },
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('markConversationRead failed: ${_errorCode(e)} ($e)');
    }
  }

  /// Live list of my conversations, newest activity first. After mapping,
  /// each counterpart's `users` doc is checked once per snapshot so deleted
  /// accounts render as "Deleted user" instead of their stale name.
  static Stream<List<ChatConversation>> conversationsStream() {
    final String? uid = _myUid;
    if (uid == null) return Stream<List<ChatConversation>>.value(const []);
    return _conversations
        .where('participantIds', arrayContains: uid)
        .orderBy('lastMessageAt', descending: true)
        .snapshots()
        .asyncMap((QuerySnapshot<Map<String, dynamic>> snap) async {
      final List<ChatConversation> items = snap.docs
          .map(_conversationFromDoc)
          .toList(growable: false);
      // Batch the existence checks — one get per unique counterpart.
      final Set<String> ids = <String>{
        for (final ChatConversation c in items)
          if (c.otherUserId.isNotEmpty && !c.otherUserId.startsWith('org_'))
            c.otherUserId,
      };
      final Map<String, bool> exists = <String, bool>{};
      await Future.wait(ids.map((String id) async {
        exists[id] = await UserService.userExists(id);
      }));
      return <ChatConversation>[
        for (final ChatConversation c in items)
          ChatConversation(
            id: c.id,
            otherUserId: c.otherUserId,
            name: c.name,
            lastMessage: c.lastMessage,
            timestamp: c.timestamp,
            unread: c.unread,
            lastMessageIsImage: c.lastMessageIsImage,
            lastMessageIsVoice: c.lastMessageIsVoice,
            otherUserDeleted: exists[c.otherUserId] == false,
            blockedByMe: c.blockedByMe,
          ),
      ];
    });
  }

  /// Count of my conversations with unread incoming messages — powers the
  /// inbox badge on the Home header. Uses the same unread computation as
  /// [conversationsStream] but skips the per-snapshot user-existence
  /// checks, so it stays cheap.
  static Stream<int> unreadConversationsStream() {
    final String? uid = _myUid;
    if (uid == null) return Stream<int>.value(0);
    // Badge accuracy beyond 200 conversations is acceptable to lose.
    return _conversations
        .where('participantIds', arrayContains: uid)
        .orderBy('lastMessageAt', descending: true)
        .limit(200)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snap) => snap.docs
            .map(_conversationFromDoc)
            .where((ChatConversation c) => c.unread)
            .length);
  }

  /// Deterministic conversation id for a pair — returned WITHOUT creating
  /// any document. Conversations only come into existence when the first
  /// message is sent (see [_ensureConversation]); opening a chat and
  /// leaving must never leave an empty conversation behind.
  static String? conversationIdFor({required String otherUserId}) {
    final String? myUid = _myUid;
    if (myUid == null || otherUserId.isEmpty) return null;
    return conversationId(myUid, otherUserId);
  }

  /// Creates the conversation document if it does not exist yet — called
  /// ONLY from the send paths, right before the first message is written.
  /// Deliberately omits `lastMessageAt` so a doc that never receives a
  /// message stays invisible to the Inbox's orderBy query.
  static Future<void> _ensureConversation(
    String conversationId, {
    required String otherUserId,
    required String myName,
    String? otherName,
  }) async {
    final String? myUid = _myUid;
    if (myUid == null ||
        conversationId.isEmpty ||
        otherUserId.isEmpty) {
      return;
    }
    final DocumentReference<Map<String, dynamic>> ref =
        _conversations.doc(conversationId);
    try {
      // No-op when the conversation already exists — a blind merge could
      // clobber participantIds if the counterpart id was unresolved.
      if ((await ref.get()).exists) return;
    } catch (e) {
      debugPrint('ensureConversation check failed: ${_errorCode(e)} ($e)');
      return;
    }
    final Map<String, dynamic> data = <String, dynamic>{
      'participantIds': <String>[myUid, otherUserId],
      'createdAt': FieldValue.serverTimestamp(),
    };
    if (otherName != null && otherName.isNotEmpty) {
      data['participantNames'] = <String, String>{
        myUid: myName.isEmpty ? 'Me' : myName,
        otherUserId: otherName,
      };
    }
    // Transactional create-if-absent: two concurrent first-sends used to
    // both pass the get() check, and the loser's merge-set rewrote
    // createdAt — which the rules' update allowlist rejects, silently
    // dropping the second message. The tx retries on contention and
    // writes NOTHING when the doc already exists.
    try {
      await _db.runTransaction<void>((Transaction tx) async {
        final DocumentSnapshot<Map<String, dynamic>> snap =
            await tx.get(ref);
        if (snap.exists) return;
        tx.set(ref, data);
      });
    } catch (e) {
      debugPrint('ensureConversation write failed: ${_errorCode(e)} ($e)');
    }
  }

  /// Live messages of a conversation, oldest first, capped at the newest
  /// 50 — "Load earlier messages" pages backwards via [olderMessages].
  ///
  /// Pure decode+reverse: the T7 blocked-party filter moved to the
  /// consumer (the screen reads `blockedBy` from [readMarkersStream],
  /// which already listens to the same parent doc). This stream used to
  /// await a parent-doc get on EVERY snapshot, serializing and delaying
  /// every emission — the literal chat flicker. Delete-for-me stays
  /// here because `deletedFor` lives on each message doc (no fetch).
  static Stream<List<ChatMessage>> messagesStream(String conversationId) {
    return _conversations
        .doc(conversationId)
        .collection('messages')
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snap) =>
            _mapMessageDocs(snap.docs.reversed, const <String, dynamic>{}));
  }

  /// One-shot page of messages OLDER than [before] (exclusive) for the
  /// "Load earlier messages" button — same filters as [messagesStream],
  /// returned oldest-first. [rawCount] is the UNFILTERED doc count so the
  /// caller can decide "has more" correctly even when delete-for-me or
  /// block filtering shrank the visible page.
  ///
  /// [beforeId] is the document id of the boundary message: ordering by
  /// `createdAt` alone makes the cursor exclusive on the timestamp, so
  /// messages sharing the exact same timestamp as [before] would be
  /// skipped forever. The composite (createdAt, documentId) cursor pages
  /// correctly through timestamp ties.
  static Future<({List<ChatMessage> messages, int rawCount})>
      olderMessages(
    String conversationId,
    DateTime before, {
    String? beforeId,
  }) async {
    try {
      Query<Map<String, dynamic>> q = _conversations
          .doc(conversationId)
          .collection('messages')
          .orderBy('createdAt', descending: true);
      if (beforeId != null && beforeId.isNotEmpty) {
        q = q
            .orderBy(FieldPath.documentId, descending: true)
            .startAfter(<Object>[Timestamp.fromDate(before), beforeId]);
      } else {
        q = q.startAfter(<Object>[Timestamp.fromDate(before)]);
      }
      final QuerySnapshot<Map<String, dynamic>> snap = await q.limit(50).get();
      final Map<String, dynamic> blockedBy =
          await _blockedByMap(conversationId);
      return (
        messages: _mapMessageDocs(snap.docs.reversed, blockedBy),
        rawCount: snap.docs.length,
      );
    } catch (e) {
      debugPrint('olderMessages failed: ${_errorCode(e)} ($e)');
      // rawCount -1 = ERROR, distinct from a genuinely empty page (0):
      // the screen must not treat a transient failure as "no more
      // history" and permanently hide the load-earlier button.
      return (messages: const <ChatMessage>[], rawCount: -1);
    }
  }

  /// Reads the conversation's `blockedBy` map (empty on any failure —
  /// the functional path must keep working).
  static Future<Map<String, dynamic>> _blockedByMap(
      String conversationId) async {
    try {
      final DocumentSnapshot<Map<String, dynamic>> parent =
          await _conversations.doc(conversationId).get();
      return (parent.data()?['blockedBy'] as Map?)
              ?.cast<String, dynamic>() ??
          const <String, dynamic>{};
    } catch (e) {
      debugPrint('blockedBy read failed: ${_errorCode(e)} ($e)');
      return const <String, dynamic>{};
    }
  }

  /// Applies the shared visibility filters (delete-for-me + T7 block)
  /// and maps docs to [ChatMessage]s, preserving iteration order.
  static List<ChatMessage> _mapMessageDocs(
    Iterable<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
    Map<String, dynamic> blockedBy,
  ) {
    final String? my = _myUid;
    final bool hideIncoming = my != null && blockedBy[my] == true;
    return docs
        .where((QueryDocumentSnapshot<Map<String, dynamic>> d) {
      // "Delete for me" stamps deletedFor.<uid>; hide it for that user.
      final Map<String, dynamic> del =
          (d.data()['deletedFor'] as Map?)?.cast<String, dynamic>() ??
              const <String, dynamic>{};
      if (del[my] == true) return false;
      // T7: blocked counterpart's messages never reach the blocker's view.
      // Object? compare (not `as String?`) — a corrupt senderId must
      // not throw inside the stream's .map and kill it.
      if (hideIncoming && d.data()['senderId'] != my) {
        return false;
      }
      return true;
    }).map(_chatMessageFromDoc).toList(growable: false);
  }

  static ChatMessage _chatMessageFromDoc(
      QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final Map<String, dynamic> m = d.data();
    String? strOf(Object? v) => v is String ? v : null;
    final String sender = strOf(m['senderId']) ?? '';
    final Object? at = m['createdAt'];
    DateTime? createdAt;
    String time = '';
    if (at is Timestamp) {
      createdAt = at.toDate();
      time =
          '${createdAt.hour.toString().padLeft(2, '0')}:${createdAt.minute.toString().padLeft(2, '0')}';
    }
    return ChatMessage(
      id: d.id,
      text: strOf(m['text']) ?? '',
      senderId: sender,
      outgoing: sender == _myUid,
      time: time,
      type: strOf(m['type']) ?? 'text',
      imageUrl: strOf(m['imageUrl']),
      imageBase64: strOf(m['imageBase64']),
      audioBase64: strOf(m['audioBase64']),
      durationMs: m['durationMs'] is num &&
              (m['durationMs'] as num).isFinite
          ? (m['durationMs'] as num).toInt()
          : null,
      createdAt: createdAt,
    );
  }

  /// Live parent-doc markers of a conversation — powers read receipts on
  /// outgoing messages (U3) and the T7 blocked-party message filter. One
  /// listener on the conversation doc feeds both, so the messages stream
  /// itself needs no parent-doc round-trip per snapshot.
  static Stream<ConversationMarkers> readMarkersStream(
      String conversationId) {
    Map<String, dynamic> mapOf(Object? v) =>
        v is Map ? v.cast<String, dynamic>() : const <String, dynamic>{};
    return _conversations.doc(conversationId).snapshots().map(
          (DocumentSnapshot<Map<String, dynamic>> snap) => (
            lastReadBy: mapOf(snap.data()?['lastReadBy']),
            blockedBy: mapOf(snap.data()?['blockedBy']),
            exists: snap.exists,
          ),
        );
  }

  /// "Delete for me": stamps `deletedFor.<myUid>` on the message doc so it
  /// disappears only from my view (the other participant keeps it).
  static Future<bool> deleteMessageForMe(
    String conversationId,
    String messageId,
  ) async {
    final String? myUid = _myUid;
    if (myUid == null || conversationId.isEmpty || messageId.isEmpty) {
      return false;
    }
    try {
      await _conversations.doc(conversationId).collection('messages')
          .doc(messageId).set(<String, dynamic>{
        'deletedFor': <String, dynamic>{myUid: true},
      }, SetOptions(merge: true));
      return true;
    } catch (e) {
      debugPrint('deleteMessageForMe failed: ${_errorCode(e)} ($e)');
      return false;
    }
  }

  /// Returns the other participant's uid of a conversation (for sends that
  /// only know the conversation id).
  static Future<String?> otherParticipantId(String conversationId) async {
    final String? myUid = _myUid;
    try {
      final DocumentSnapshot<Map<String, dynamic>> snap =
          await _conversations.doc(conversationId).get();
      final List<dynamic> ids =
          (snap.data()?['participantIds'] as List?) ?? const [];
      for (final dynamic id in ids) {
        if (id != myUid) return id as String;
      }
    } catch (e) {
      debugPrint('otherParticipantId failed: ${_errorCode(e)} ($e)');
    }
    return null;
  }

  /// Sends a message: writes the message doc, updates the conversation
  /// metadata, and notifies the other participant.
  static Future<bool> sendMessage(
    String conversationId,
    String text, {
    required String otherUserId,
    required String myName,
    String? otherName,
  }) async {
    final String? myUid = _myUid;
    // Rules cap message text at 4000 chars — truncate instead of letting
    // the whole send fail with PERMISSION_DENIED.
    String trimmed = text.trim();
    if (trimmed.length > 4000) {
      trimmed = trimmed.substring(0, 4000);
    }
    if (myUid == null || conversationId.isEmpty || trimmed.isEmpty) {
      return false;
    }
    // T7: a block in either direction forbids new messages — checked
    // client-side too so the UI fails fast instead of relying on rules.
    if (otherUserId.isNotEmpty &&
        await isBlockedEitherWay(otherUserId)) {
      return false;
    }
    try {
      // First send materializes the conversation doc (idempotent merge).
      await _ensureConversation(
        conversationId,
        otherUserId: otherUserId,
        myName: myName,
        otherName: otherName,
      );
      final DocumentReference<Map<String, dynamic>> convRef =
          _conversations.doc(conversationId);
      // Message doc + conversation metadata commit in ONE batch — the
      // inbox row and the message can never diverge.
      final WriteBatch batch = _db.batch();
      final DocumentReference<Map<String, dynamic>> msgRef =
          convRef.collection('messages').doc();
      batch.set(msgRef, <String, dynamic>{
        'text': trimmed,
        'senderId': myUid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      // lastMessage is only an inbox preview — rules cap it at 500
      // chars while message text allows 4000, so store a truncated
      // preview or the whole batch is PERMISSION_DENIED.
      final String preview = trimmed.length > 500
          ? '${trimmed.substring(0, 497)}...'
          : trimmed;
      batch.set(convRef, <String, dynamic>{
        'lastMessage': preview,
        'lastMessageType': 'text',
        'lastSenderId': myUid,
        'lastMessageAt': FieldValue.serverTimestamp(),
        // Refresh display names whenever the counterpart's real name is
        // known — fixes conversations stuck on the 'User' placeholder.
        if (otherName != null && otherName.isNotEmpty)
          'participantNames': <String, String>{
            myUid: myName.isEmpty ? 'Me' : myName,
            otherUserId: otherName,
          },
      }, SetOptions(merge: true));
      await batch.commit();
      // Notification for the recipient — routed through
      // NotificationService.notify so the Settings → Chat mute is
      // respected. Best-effort and unawaited: notify() never throws.
      // Skipped entirely when the recipient is inside this conversation
      // (ActiveChatTracker) — the banner/push would cover the chat they
      // are already reading.
      if (otherUserId.isNotEmpty &&
          !ActiveChatTracker.isViewing(otherUserId, conversationId)) {
        unawaited(NotificationService.notify(
          userId: otherUserId,
          type: 'message',
          title: 'New message',
          body: trimmed,
          senderId: myUid,
          senderName: myName.isEmpty ? 'Someone' : myName,
          conversationId: conversationId,
          messageId: msgRef.id,
        ));
      }
      return true;
    } catch (e) {
      debugPrint('sendMessage failed: ${_errorCode(e)} ($e)');
      return false;
    }
  }

  /// Sends an image message: writes an image-type message doc carrying
  /// the base64 payload, updates the conversation metadata and notifies
  /// the other participant. [imageData] is the base64 string produced by
  /// ImagePipeline (Storage is unavailable on the Spark plan).
  static Future<bool> sendImageMessage(
    String conversationId,
    String imageData, {
    required String otherUserId,
    required String myName,
    String? otherName,
  }) async {
    final String? myUid = _myUid;
    // Rules cap imageBase64 at 400k chars — fail fast client-side.
    if (myUid == null ||
        conversationId.isEmpty ||
        imageData.isEmpty ||
        imageData.length > 400000) {
      return false;
    }
    if (otherUserId.isNotEmpty &&
        await isBlockedEitherWay(otherUserId)) {
      return false;
    }
    try {
      await _ensureConversation(
        conversationId,
        otherUserId: otherUserId,
        myName: myName,
        otherName: otherName,
      );
      final DocumentReference<Map<String, dynamic>> convRef =
          _conversations.doc(conversationId);
      final WriteBatch batch = _db.batch();
      final DocumentReference<Map<String, dynamic>> msgRef =
          convRef.collection('messages').doc();
      batch.set(msgRef, <String, dynamic>{
        'type': 'image',
        'imageBase64': imageData,
        'senderId': myUid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      batch.set(convRef, <String, dynamic>{
        'lastMessage': 'Photo',
        'lastMessageType': 'image',
        'lastSenderId': myUid,
        'lastMessageAt': FieldValue.serverTimestamp(),
        // Refresh display names whenever the counterpart's real name is
        // known — fixes conversations stuck on the 'User' placeholder.
        if (otherName != null && otherName.isNotEmpty)
          'participantNames': <String, String>{
            myUid: myName.isEmpty ? 'Me' : myName,
            otherUserId: otherName,
          },
      }, SetOptions(merge: true));
      await batch.commit();
      if (otherUserId.isNotEmpty &&
          !ActiveChatTracker.isViewing(otherUserId, conversationId)) {
        unawaited(NotificationService.notify(
          userId: otherUserId,
          type: 'message',
          title: 'New message',
          body: 'Sent a photo',
          senderId: myUid,
          senderName: myName.isEmpty ? 'Someone' : myName,
          conversationId: conversationId,
          messageId: msgRef.id,
        ));
      }
      return true;
    } catch (e) {
      debugPrint('sendImageMessage failed: ${_errorCode(e)} ($e)');
      return false;
    }
  }

  /// Sends a voice-note message: writes a voice-type message doc carrying
  /// the FULL base64 payload plus [durationMs] at create time (message
  /// UPDATE rules only allow `deletedFor`, so nothing may be added later),
  /// updates the conversation metadata and notifies the other participant.
  /// [audioData] is the base64 data URI produced by AudioPipeline.
  static Future<bool> sendVoiceMessage(
    String conversationId,
    String audioData, {
    required int durationMs,
    required String otherUserId,
    required String myName,
    String? otherName,
  }) async {
    final String? myUid = _myUid;
    // Rules caps: audioBase64 ≤ 1M chars, durationMs ≤ 60s.
    if (myUid == null ||
        conversationId.isEmpty ||
        audioData.isEmpty ||
        audioData.length > 800000 ||
        durationMs <= 0 ||
        durationMs > 60000) {
      return false;
    }
    if (otherUserId.isNotEmpty &&
        await isBlockedEitherWay(otherUserId)) {
      return false;
    }
    try {
      await _ensureConversation(
        conversationId,
        otherUserId: otherUserId,
        myName: myName,
        otherName: otherName,
      );
      final DocumentReference<Map<String, dynamic>> convRef =
          _conversations.doc(conversationId);
      final WriteBatch batch = _db.batch();
      final DocumentReference<Map<String, dynamic>> msgRef =
          convRef.collection('messages').doc();
      batch.set(msgRef, <String, dynamic>{
        'type': 'voice',
        'audioBase64': audioData,
        'durationMs': durationMs,
        'senderId': myUid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      batch.set(convRef, <String, dynamic>{
        'lastMessage': 'Voice message',
        'lastMessageType': 'voice',
        'lastSenderId': myUid,
        'lastMessageAt': FieldValue.serverTimestamp(),
        // Refresh display names whenever the counterpart's real name is
        // known — fixes conversations stuck on the 'User' placeholder.
        if (otherName != null && otherName.isNotEmpty)
          'participantNames': <String, String>{
            myUid: myName.isEmpty ? 'Me' : myName,
            otherUserId: otherName,
          },
      }, SetOptions(merge: true));
      await batch.commit();
      if (otherUserId.isNotEmpty &&
          !ActiveChatTracker.isViewing(otherUserId, conversationId)) {
        unawaited(NotificationService.notify(
          userId: otherUserId,
          type: 'message',
          title: 'New message',
          body: 'Sent a voice message',
          senderId: myUid,
          senderName: myName.isEmpty ? 'Someone' : myName,
          conversationId: conversationId,
          messageId: msgRef.id,
        ));
      }
      return true;
    } catch (e) {
      debugPrint('sendVoiceMessage failed: ${_errorCode(e)} ($e)');
      return false;
    }
  }

  /// Deletes a conversation and its messages subcollection (best effort).
  /// Messages are removed first because the rules check the parent doc for
  /// participation. The other participant simply sees the conversation gone
  /// on their next refresh — nothing breaks.
  static Future<bool> deleteConversation(String conversationId) async {
    if (conversationId.isEmpty) return false;
    final DocumentReference<Map<String, dynamic>> ref =
        _conversations.doc(conversationId);
    try {
      // Tombstone FIRST: once the parent doc is gone, the messages read
      // rule only allows the lazy-listen path when NO tombstone exists.
      // Without it, the other participant's undeleted messages would be
      // readable by every signed-in user.
      try {
        await _db.collection('conversation_tombstones').doc(conversationId)
            .set(<String, dynamic>{
          'userId': _myUid,
          'createdAt': FieldValue.serverTimestamp(),
        });
      } catch (e) {
        debugPrint('conversation tombstone failed: ${_errorCode(e)} ($e)');
      }
      // Page through the messages subcollection in batches of 400.
      // Rules allow a participant to hard-delete ONLY their own
      // messages (senderId == auth) — the old loop tried to delete the
      // other participant's messages too, so the whole batch was
      // denied and the conversation could never be deleted. Their
      // remaining messages become unreadable once the parent doc is
      // gone (the messages read rule requires the parent to exist).
      final String? myUid = _myUid;
      for (;;) {
        Query<Map<String, dynamic>> q = ref.collection('messages');
        if (myUid != null) {
          q = q.where('senderId', isEqualTo: myUid);
        }
        final QuerySnapshot<Map<String, dynamic>> snap =
            await q.limit(400).get();
        if (snap.docs.isEmpty) break;
        final WriteBatch batch = _db.batch();
        for (final QueryDocumentSnapshot<Map<String, dynamic>> d
            in snap.docs) {
          batch.delete(d.reference);
        }
        await batch.commit();
        if (snap.docs.length < 400) break;
      }
      await ref.delete();
      return true;
    } catch (e) {
      debugPrint('deleteConversation failed: ${_errorCode(e)} ($e)');
      return false;
    }
  }

  // ------------------------------------------------------------------
  // T7 — block & report
  // ------------------------------------------------------------------

  static CollectionReference<Map<String, dynamic>> get _blocks =>
      _db.collection('blocks');

  static String _blockDocId(String blocker, String blocked) =>
      '${blocker}_$blocked';

  /// Blocks [otherUserId]: writes the directional `blocks` doc (used by
  /// the security rules to reject NEW conversations between the pair)
  /// and stamps `blockedBy.<me>` on the existing conversation doc, which
  /// hides their messages from my view and greys the Inbox row.
  static Future<bool> blockUser({
    required String otherUserId,
    String otherName = '',
  }) async {
    final String? my = _myUid;
    if (my == null || otherUserId.isEmpty || otherUserId == my) {
      return false;
    }
    try {
      final String convId = conversationId(my, otherUserId);
      final DocumentReference<Map<String, dynamic>> convRef =
          _conversations.doc(convId);
      // Block doc + conversation stamp commit in ONE batch — a partial
      // failure can no longer leave the pair blocked in one place only.
      final WriteBatch batch = _db.batch();
      final DocumentReference<Map<String, dynamic>> blockRef =
          _blocks.doc(_blockDocId(my, otherUserId));
      // Re-blocking an existing doc is an UPDATE the rules deny — only
      // write when absent (the block is already in place either way).
      if (!(await blockRef.get()).exists) {
        batch.set(blockRef, <String, dynamic>{
          'blockerId': my,
          'blockedId': otherUserId,
          'blockedName': otherName,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      if ((await convRef.get()).exists) {
        batch.update(convRef, <String, dynamic>{
          'blockedBy.$my': true,
        });
      }
      await batch.commit();
      return true;
    } catch (e) {
      debugPrint('blockUser failed: ${_errorCode(e)} ($e)');
      return false;
    }
  }

  /// Removes my block on [otherUserId] and clears the conversation stamp.
  static Future<bool> unblockUser(String otherUserId) async {
    final String? my = _myUid;
    if (my == null || otherUserId.isEmpty) return false;
    try {
      final String convId = conversationId(my, otherUserId);
      final DocumentReference<Map<String, dynamic>> convRef =
          _conversations.doc(convId);
      // Same atomicity as blockUser: block doc + conversation stamp in
      // one batch.
      final WriteBatch batch = _db.batch();
      batch.delete(_blocks.doc(_blockDocId(my, otherUserId)));
      if ((await convRef.get()).exists) {
        batch.update(convRef, <String, dynamic>{
          'blockedBy.$my': FieldValue.delete(),
        });
      }
      await batch.commit();
      return true;
    } catch (e) {
      debugPrint('unblockUser failed: ${_errorCode(e)} ($e)');
      return false;
    }
  }

  /// Live list of users I have blocked (Settings → Blocked users).
  static Stream<List<BlockedUser>> blockedUsersStream() {
    final String? my = _myUid;
    if (my == null) {
      return Stream<List<BlockedUser>>.value(const <BlockedUser>[]);
    }
    return _blocks
        .where('blockerId', isEqualTo: my)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snap) => snap.docs
            .map((QueryDocumentSnapshot<Map<String, dynamic>> d) {
          final Map<String, dynamic> m = d.data();
          final Object? at = m['createdAt'];
          final Object? bid = m['blockedId'];
          final Object? bname = m['blockedName'];
          return BlockedUser(
            id: bid is String ? bid : '',
            name: bname is String ? bname : '',
            createdAt: parseStoredDate(at),
          );
        }).toList(growable: false));
  }

  /// True when a block exists in EITHER direction between me and
  /// [otherUserId] — used to disable the composer.
  static Future<bool> isBlockedEitherWay(String otherUserId) async {
    final String? my = _myUid;
    if (my == null || otherUserId.isEmpty) return false;
    try {
      final List<DocumentSnapshot<Map<String, dynamic>>> snaps =
          await Future.wait(<Future<DocumentSnapshot<Map<String, dynamic>>>>[
        _blocks.doc(_blockDocId(my, otherUserId)).get(),
        _blocks.doc(_blockDocId(otherUserId, my)).get(),
      ]);
      return snaps.any((DocumentSnapshot<Map<String, dynamic>> s) =>
          s.exists);
    } catch (e) {
      debugPrint('isBlockedEitherWay failed: ${_errorCode(e)} ($e)');
      return false;
    }
  }

  /// Live version of [isBlockedEitherWay] — merges both directional docs.
  static Stream<bool> blockedEitherWayStream(String otherUserId) {
    final String? my = _myUid;
    if (my == null || otherUserId.isEmpty) {
      return Stream<bool>.value(false);
    }
    late StreamController<bool> ctrl;
    StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? subA;
    StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? subB;
    // Cancelled flag: onCancel must also stop PENDING retry timers —
    // they check this before re-listening, and the delayed futures
    // otherwise keep closures alive after the stream is gone.
    bool cancelled = false;
    bool a = false;
    bool b = false;
    void emit() {
      if (!ctrl.isClosed) ctrl.add(a || b);
    }

    ctrl = StreamController<bool>(
      onListen: () {
        // The `blocks` rules deny reads on docs that do not exist yet, so
        // a pair with no block history produces PERMISSION_DENIED on
        // these listens. That outcome (unblocked) is already the default
        // state — swallow the error instead of letting it escape as an
        // unhandled async exception. Firestore can also TERMINATE the
        // listener after the error, so a block created later would never
        // be observed — retry with backoff (bounded) to recover.
        int retriesA = 0;
        int retriesB = 0;
        void listenA() {
          subA = _blocks
              .doc(_blockDocId(my, otherUserId))
              .snapshots()
              .listen((DocumentSnapshot<Map<String, dynamic>> s) {
            retriesA = 0;
            a = s.exists;
            emit();
          }, onError: (Object e) {
            debugPrint('blockedEitherWayStream(A) error: $e');
            subA = null;
            if (retriesA++ < 5 && !cancelled) {
              Future.delayed(
                Duration(seconds: 5 * retriesA),
                () {
                  if (!cancelled && subA == null) listenA();
                },
              );
            }
          });
        }

        void listenB() {
          subB = _blocks
              .doc(_blockDocId(otherUserId, my))
              .snapshots()
              .listen((DocumentSnapshot<Map<String, dynamic>> s) {
            retriesB = 0;
            b = s.exists;
            emit();
          }, onError: (Object e) {
            debugPrint('blockedEitherWayStream(B) error: $e');
            subB = null;
            if (retriesB++ < 5 && !cancelled) {
              Future.delayed(
                Duration(seconds: 5 * retriesB),
                () {
                  if (!cancelled && subB == null) listenB();
                },
              );
            }
          });
        }

        listenA();
        listenB();
      },
      onCancel: () {
        cancelled = true;
        subA?.cancel();
        subB?.cancel();
        subA = null;
        subB = null;
      },
    );
    return ctrl.stream;
  }

  /// Stores a user report for review (`reports` collection). [reason] is
  /// a short machine key; [details] carries the user's free-text note.
  static Future<bool> reportUser({
    required String reportedId,
    String? reportedName,
    String? conversationId,
    String? requestId,
    required String reason,
    String? details,
  }) async {
    final String? my = _myUid;
    if (my == null || reportedId.isEmpty) return false;
    try {
      await _db.collection('reports').add(<String, dynamic>{
        'reporterId': my,
        'reportedId': reportedId,
        'reportedName': reportedName,
        'conversationId': conversationId,
        'requestId': requestId,
        'reason': reason,
        // Rules cap details at 2000 chars — truncate like notify() does
        // so an over-long note can't get the report denied.
        'details': details != null && details.length > 1900
            ? '${details.substring(0, 1897)}...'
            : details,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (e) {
      debugPrint('reportUser failed: ${_errorCode(e)} ($e)');
      return false;
    }
  }

  /// FirebaseException.code when available, else the runtime type — every
  /// chat failure log names the exact error for diagnosis.
  static String _errorCode(Object e) =>
      e is FirebaseException ? e.code : e.runtimeType.toString();
}

/// One row in the current user's block list (T7, Settings).
class BlockedUser {
  const BlockedUser({required this.id, this.name = '', this.createdAt});

  /// The blocked user's uid.
  final String id;
  final String name;
  final DateTime? createdAt;
}
