import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

import 'user_service.dart';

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
    final Map<String, dynamic> names =
        (m['participantNames'] as Map?)?.cast<String, dynamic>() ??
            const <String, dynamic>{};
    final List<dynamic> ids = (m['participantIds'] as List?) ?? const [];
    String otherId = '';
    String otherName = '';
    for (final dynamic id in ids) {
      if (id != myUid) {
        otherId = id as String;
        otherName = (names[id] as String?) ?? 'User';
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
    final Map<String, dynamic> readBy =
        (m['lastReadBy'] as Map?)?.cast<String, dynamic>() ??
            const <String, dynamic>{};
    final Object? myRead = readBy[myUid];
    DateTime? myReadAt;
    if (myRead is Timestamp) myReadAt = myRead.toDate();
    final bool lastFromOther =
        (m['lastSenderId'] as String?) != null &&
            m['lastSenderId'] != myUid;
    final bool unread = lastFromOther &&
        (myReadAt == null ||
            (lastAtDate != null && lastAtDate.isAfter(myReadAt)));
    return ChatConversation(
      id: doc.id,
      otherUserId: otherId,
      name: otherName,
      lastMessage: (m['lastMessage'] as String?) ?? '',
      timestamp: timestamp,
      unread: unread,
      lastMessageIsImage: m['lastMessageType'] == 'image',
      lastMessageIsVoice: m['lastMessageType'] == 'voice',
      // T7: `blockedBy` is stamped on the conversation doc when either
      // participant blocks the other — {uid: true} per blocker.
      blockedByMe:
          ((m['blockedBy'] as Map?)?.cast<String, dynamic>() ??
                  const <String, dynamic>{})[myUid] ==
              true,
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
    return _conversations
        .where('participantIds', arrayContains: uid)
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
    await ref.set(data, SetOptions(merge: true));
  }

  /// Live messages of a conversation, oldest first. T7: when the current
  /// user has blocked the counterpart (`blockedBy.<myUid>` on the
  /// conversation doc), the blocked party's incoming messages are hidden
  /// from this view — the other participant is unaffected.
  static Stream<List<ChatMessage>> messagesStream(String conversationId) {
    return _conversations
        .doc(conversationId)
        .collection('messages')
        .orderBy('createdAt')
        .snapshots()
        .asyncMap((QuerySnapshot<Map<String, dynamic>> snap) async {
      Map<String, dynamic> blockedBy = const <String, dynamic>{};
      try {
        final DocumentSnapshot<Map<String, dynamic>> parent =
            await _conversations.doc(conversationId).get();
        blockedBy = (parent.data()?['blockedBy'] as Map?)
                ?.cast<String, dynamic>() ??
            const <String, dynamic>{};
      } catch (e) {
        debugPrint('blockedBy read failed: ${_errorCode(e)} ($e)');
      }
      final String? my = _myUid;
      final bool hideIncoming =
          my != null && blockedBy[my] == true;
      return snap.docs
          .where((QueryDocumentSnapshot<Map<String, dynamic>> d) {
        // "Delete for me" stamps deletedFor.<uid>; hide it for that user.
        final Map<String, dynamic> del =
            (d.data()['deletedFor'] as Map?)?.cast<String, dynamic>() ??
                const <String, dynamic>{};
        if (del[my] == true) return false;
        // T7: blocked counterpart's messages never reach the blocker's view.
        if (hideIncoming && (d.data()['senderId'] as String?) != my) {
          return false;
        }
        return true;
      }).map((QueryDocumentSnapshot<Map<String, dynamic>> d) {
          final Map<String, dynamic> m = d.data();
          final String sender = (m['senderId'] as String?) ?? '';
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
            text: (m['text'] as String?) ?? '',
            senderId: sender,
            outgoing: sender == _myUid,
            time: time,
            type: (m['type'] as String?) ?? 'text',
            imageUrl: m['imageUrl'] as String?,
            imageBase64: m['imageBase64'] as String?,
            audioBase64: m['audioBase64'] as String?,
            durationMs: (m['durationMs'] as num?)?.toInt(),
            createdAt: createdAt,
          );
        }).toList(growable: false);
    });
  }

  /// Live `lastReadBy` map of a conversation — powers read receipts on
  /// outgoing messages (U3).
  static Stream<Map<String, dynamic>> readMarkersStream(String conversationId) {
    return _conversations.doc(conversationId).snapshots().map(
          (DocumentSnapshot<Map<String, dynamic>> snap) =>
              (snap.data()?['lastReadBy'] as Map?)?.cast<String, dynamic>() ??
                  const <String, dynamic>{},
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
    final String trimmed = text.trim();
    if (myUid == null || conversationId.isEmpty || trimmed.isEmpty) {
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
      await convRef.collection('messages').add(<String, dynamic>{
        'text': trimmed,
        'senderId': myUid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await convRef.set(<String, dynamic>{
        'lastMessage': trimmed,
        'lastMessageType': 'text',
        'lastSenderId': myUid,
        'lastMessageAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      // Notification for the recipient (Stage 8) — best-effort: a
      // notification failure must never fail the message send itself.
      if (otherUserId.isNotEmpty) {
        try {
          await _db.collection('notifications').add(<String, dynamic>{
            'userId': otherUserId,
            'senderId': myUid,
            'type': 'message',
            'title': 'New message',
            'body': trimmed,
            'senderName': myName.isEmpty ? 'Someone' : myName,
            'conversationId': conversationId,
            'createdAt': FieldValue.serverTimestamp(),
            'read': false,
          });
        } catch (e) {
          debugPrint('chat notification failed: ${_errorCode(e)} ($e)');
        }
      }
      return true;
    } catch (e) {
      debugPrint('sendMessage failed: ${_errorCode(e)} ($e)');
      return false;
    }
  }

  /// Uploads a picked image to Storage under
  /// `conversations/{conversationId}/` and returns its download URL.
  /// [onProgress] receives 0..1 upload progress when provided.
  static Future<String?> uploadChatImage(
    String conversationId,
    File file, {
    void Function(double progress)? onProgress,
  }) async {
    try {
      final String ext = file.path.split('.').last.toLowerCase();
      final String contentType = switch (ext) {
        'png' => 'image/png',
        'webp' => 'image/webp',
        'gif' => 'image/gif',
        'heic' || 'heif' => 'image/heic',
        _ => 'image/jpeg',
      };
      final String name =
          '${DateTime.now().millisecondsSinceEpoch}.$ext';
      final Reference ref = FirebaseStorage.instance
          .ref('conversations/$conversationId/$name');
      final UploadTask task = ref.putFile(
          file, SettableMetadata(contentType: contentType));
      if (onProgress != null) {
        await for (final TaskSnapshot s in task.snapshotEvents) {
          final int total = s.totalBytes;
          if (total > 0) onProgress(s.bytesTransferred / total);
        }
      }
      final TaskSnapshot snap = await task;
      return await snap.ref.getDownloadURL();
    } catch (e) {
      debugPrint('uploadChatImage failed: ${_errorCode(e)} ($e)');
      return null;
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
    if (myUid == null ||
        conversationId.isEmpty ||
        imageData.isEmpty) {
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
      await convRef.collection('messages').add(<String, dynamic>{
        'type': 'image',
        'imageBase64': imageData,
        'senderId': myUid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await convRef.set(<String, dynamic>{
        'lastMessage': 'Photo',
        'lastMessageType': 'image',
        'lastSenderId': myUid,
        'lastMessageAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      if (otherUserId.isNotEmpty) {
        try {
          await _db.collection('notifications').add(
              <String, dynamic>{
            'userId': otherUserId,
            'senderId': myUid,
            'type': 'message',
            'title': 'New message',
            'body': 'Sent a photo',
            'senderName': myName.isEmpty ? 'Someone' : myName,
            'conversationId': conversationId,
            'createdAt': FieldValue.serverTimestamp(),
            'read': false,
          });
        } catch (e) {
          debugPrint('chat notification failed: ${_errorCode(e)} ($e)');
        }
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
    if (myUid == null ||
        conversationId.isEmpty ||
        audioData.isEmpty) {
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
      await convRef.collection('messages').add(<String, dynamic>{
        'type': 'voice',
        'audioBase64': audioData,
        'durationMs': durationMs,
        'senderId': myUid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await convRef.set(<String, dynamic>{
        'lastMessage': 'Voice message',
        'lastMessageType': 'voice',
        'lastSenderId': myUid,
        'lastMessageAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      if (otherUserId.isNotEmpty) {
        try {
          await _db.collection('notifications').add(
              <String, dynamic>{
            'userId': otherUserId,
            'senderId': myUid,
            'type': 'message',
            'title': 'New message',
            'body': 'Sent a voice message',
            'senderName': myName.isEmpty ? 'Someone' : myName,
            'conversationId': conversationId,
            'createdAt': FieldValue.serverTimestamp(),
            'read': false,
          });
        } catch (e) {
          debugPrint('chat notification failed: ${_errorCode(e)} ($e)');
        }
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
      // Page through the messages subcollection in batches of 400.
      for (;;) {
        final QuerySnapshot<Map<String, dynamic>> snap = await ref
            .collection('messages')
            .limit(400)
            .get();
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
      await _blocks.doc(_blockDocId(my, otherUserId)).set(
          <String, dynamic>{
            'blockerId': my,
            'blockedId': otherUserId,
            'blockedName': otherName,
            'createdAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true));
      final String convId = conversationId(my, otherUserId);
      final DocumentReference<Map<String, dynamic>> convRef =
          _conversations.doc(convId);
      if ((await convRef.get()).exists) {
        await convRef.update(<String, dynamic>{
          'blockedBy.$my': true,
        });
      }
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
      await _blocks.doc(_blockDocId(my, otherUserId)).delete();
      final String convId = conversationId(my, otherUserId);
      final DocumentReference<Map<String, dynamic>> convRef =
          _conversations.doc(convId);
      if ((await convRef.get()).exists) {
        await convRef.update(<String, dynamic>{
          'blockedBy.$my': FieldValue.delete(),
        });
      }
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
          return BlockedUser(
            id: (m['blockedId'] as String?) ?? '',
            name: (m['blockedName'] as String?) ?? '',
            createdAt: at is Timestamp ? at.toDate() : null,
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
        // unhandled async exception.
        subA = _blocks
            .doc(_blockDocId(my, otherUserId))
            .snapshots()
            .listen((DocumentSnapshot<Map<String, dynamic>> s) {
          a = s.exists;
          emit();
        }, onError: (Object e) {
          debugPrint('blockedEitherWayStream(A) error: $e');
        });
        subB = _blocks
            .doc(_blockDocId(otherUserId, my))
            .snapshots()
            .listen((DocumentSnapshot<Map<String, dynamic>> s) {
          b = s.exists;
          emit();
        }, onError: (Object e) {
          debugPrint('blockedEitherWayStream(B) error: $e');
        });
      },
      onCancel: () {
        subA?.cancel();
        subB?.cancel();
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
        'reason': reason,
        'details': details,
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
