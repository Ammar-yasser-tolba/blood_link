import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:record/record.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../core/theme/bl_theme.dart';
import '../../../../core/utils/audio_pipeline.dart';
import '../../../../core/utils/image_pipeline.dart';
import '../../../../l10n/app_strings.dart';
import '../../../../features/requests/data/models/blood_request_model.dart';
import '../../../../core/navigation/app_navigator.dart';
import '../../../../features/auth/presentation/providers/user_provider.dart';
import '../../../../features/chat/data/services/active_chat_tracker.dart';
import '../../../../features/chat/data/services/chat_service.dart';
import '../../../../features/assistant/data/services/screen_content_registry.dart';
import '../../../../features/auth/data/services/user_service.dart';
import '../../../../features/chat/data/services/voice_player.dart';
import '../../../../core/widgets/bl/bl_button.dart';
import '../widgets/chat_message_bubble.dart';
import '../../../../features/account/presentation/widgets/user_avatar.dart';
import '../../../../features/requests/presentation/widgets/user_report_dialog.dart';
import '../../../../features/account/presentation/screens/profile_details.dart';

/// Chat screen (flow 36) backed by Firestore.
///
/// Pass [conversationId] when opening an existing conversation (Inbox), or
/// [otherUserId]+[otherName] to open/create it on the fly (Chat Now buttons).
/// Messages stream live so two devices see them in real time.
class ChatScreen extends StatefulWidget {
  final VoidCallback? onBack;

  /// Existing `conversations` document id (from the Inbox).
  final String? conversationId;

  /// The other participant (used to open/create the conversation).
  final String? otherUserId;
  final String? otherName;

  const ChatScreen({
    super.key,
    this.onBack,
    this.conversationId,
    this.otherUserId,
    this.otherName,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final FocusNode _messageFocus = FocusNode();
  final ScrollController _scrollController = ScrollController();

  String? _conversationId;
  String? _otherUserId;

  /// True when the counterpart's user doc no longer exists — the header
  /// shows "Deleted user" instead of a stale denormalized name.
  bool _otherUserDeleted = false;

  /// Optimistic image uploads shown as outgoing bubbles with progress
  /// until the Firestore message arrives through the stream.
  final List<_PendingImage> _pendingImages = <_PendingImage>[];

  /// Optimistic voice notes shown as outgoing bubbles until the
  /// Firestore message arrives through the stream.
  final List<_PendingVoice> _pendingVoices = <_PendingVoice>[];

  /// Voice recorder state: idle -> recording -> send/cancel. Recording
  /// auto-stops at [AudioPipeline.maxDurationSeconds].
  final AudioRecorder _recorder = AudioRecorder();
  bool _recording = false;

  /// True during the async permission/start gap of [_startRecording] —
  /// blocks a second tap before [_recording] flips true.
  bool _recordStarting = false;

  /// T4: the 200 ms ticker only notifies this — the screen-level setState
  /// used to rebuild the whole message list (and re-resolve every cached
  /// image) five times a second while recording.
  final ValueNotifier<Duration> _recordElapsed =
      ValueNotifier<Duration>(Duration.zero);
  Timer? _recordTicker;
  DateTime? _recordStartedAt;

  /// T8: pages of history older than the streamed newest-50 window,
  /// prepended above it. [_streamMessages] mirrors the latest snapshot
  /// so "Load earlier" knows the oldest loaded timestamp.
  final List<ChatMessage> _olderMessages = <ChatMessage>[];
  List<ChatMessage> _streamMessages = const <ChatMessage>[];
  bool _hasEarlier = true;
  bool _loadingEarlier = false;

  /// Stable stream objects (perf round): created ONCE per conversation in
  /// [_openStreams] so a parent-doc emission never hands the inner
  /// StreamBuilder a new stream — the old inline `stream:` argument
  /// resubscribed on every rebuild and flashed the list empty.
  Stream<ConversationMarkers>? _markersStream;
  Stream<List<ChatMessage>>? _messagesStream;

  /// Composer-block banner stream (perf round): cached per other-user id
  /// so screen rebuilds never resubscribe it.
  final Map<String, Stream<bool>> _blockedStreams =
      <String, Stream<bool>>{};

  Stream<bool> _blockedStreamFor(String? uid) {
    if (uid == null || uid.isEmpty) {
      return Stream<bool>.value(false);
    }
    return _blockedStreams.putIfAbsent(
        uid, () => ChatService.blockedEitherWayStream(uid));
  }

  /// Bookkeeping listener on the broadcast messages stream — runs BEFORE
  /// the StreamBuilder's own subscription (order of subscription) so
  /// [_olderMessages]/[_streamMessages]/scroll state are current by the
  /// time build() merges items. Keeps build() side-effect free.
  StreamSubscription<List<ChatMessage>>? _messagesSub;

  /// Kept so dispose can unregister THIS instance's describer by
  /// identity (two stacked ChatScreens share the 'ChatScreen' key).
  late final ScreenDescriber _assistantDescriber;

  /// Ids ever seen in the stream window — drives the T3 auto-scroll rule
  /// (scroll only when a NEW id arrived AND the viewport is near bottom).
  final Set<String> _seenMessageIds = <String>{};

  /// True once the first non-empty window scrolled the list to the
  /// bottom — opening a chat must land on the latest message, not the
  /// top of the history.
  bool _didInitialScroll = false;

  /// Message ids the user deleted "for me" this session. They must never
  /// be rescued into [_olderMessages] (a departed deleted id used to
  /// resurrect through the history pager) and are pruned from it.
  final Set<String> _deletedForMeIds = <String>{};

  /// True once [ChatService.markConversationRead] ran for the current
  /// conversation — the markers listener marks read exactly once when
  /// the doc first exists (covers the "Chat Now" path).
  bool _didInitialReadMark = false;
  StreamSubscription<ConversationMarkers>? _markersSub;

  /// Base64 decode cache (perf round): keyed per message, capped at 40
  /// entries (oldest evicted). Decoding itself runs OFF the main isolate
  /// via [compute] — [_prefetchDecode] fills this cache and the rows just
  /// look entries up, so rebuilds never re-decode ~300 KB payloads.
  final Map<String, Uint8List> _decodedMedia = <String, Uint8List>{};
  static const int _decodedMediaCap = 40;

  /// Keys currently being decoded on a worker isolate — prevents
  /// duplicate decode jobs while a payload is in flight.
  final Set<String> _decodingMedia = <String>{};

  /// Cache LOOKUP only (LRU refresh on hit). Misses return null — the
  /// row renders its placeholder until [_prefetchDecode] lands.
  Uint8List? _cachedDecode(String key, String? encoded) {
    if (encoded == null || encoded.isEmpty) return null;
    final Uint8List? hit = _decodedMedia.remove(key);
    if (hit == null) return null;
    _decodedMedia[key] = hit;
    return hit;
  }

  /// Kicks a one-shot off-isolate decode for [encoded] into the cache.
  /// Called from [_onStreamMessages] / history paging — NOT from build —
  /// so each payload is decoded exactly once per session.
  void _prefetchDecode(
    String key,
    String? encoded,
    bool isAudio,
  ) {
    if (encoded == null ||
        encoded.isEmpty ||
        _decodedMedia.containsKey(key) ||
        _decodingMedia.contains(key)) {
      return;
    }
    _decodingMedia.add(key);
    final Future<Uint8List?> job = isAudio
        ? compute(_decodeAudioPayloadIsolate, encoded)
        : compute(_decodeImagePayloadIsolate, encoded);
    unawaited(job.then((Uint8List? bytes) {
      _decodingMedia.remove(key);
      if (bytes == null || bytes.isEmpty || !mounted) return;
      if (_decodedMedia.length >= _decodedMediaCap) {
        _decodedMedia.remove(_decodedMedia.keys.first);
      }
      _decodedMedia[key] = bytes;
      // Rows rebuild to pick the decoded bytes up.
      setState(() {});
    }));
  }

  Uint8List? _imageBytes(ChatMessage m) =>
      _cachedDecode('img_${m.id}', m.imageBase64);

  /// Voice notes share the same cache (key prefix 'voice_') so bubbles
  /// scrolled back into view do not re-decode (T13).
  Uint8List? _voiceBytes(ChatMessage m) =>
      _cachedDecode('voice_${m.id}', m.audioBase64);

  /// Warms the decode cache for every media message in [messages].
  void _prefetchMedia(List<ChatMessage> messages) {
    for (final ChatMessage m in messages) {
      if (m.imageBase64 != null) {
        _prefetchDecode('img_${m.id}', m.imageBase64, false);
      }
      if (m.audioBase64 != null) {
        _prefetchDecode('voice_${m.id}', m.audioBase64, true);
      }
    }
  }

  /// (Re)creates the stable streams for [_conversationId] plus the
  /// bookkeeping listener. Called from initState and didUpdateWidget —
  /// the conversation id is deterministic per participant pair, so this
  /// normally runs exactly once per screen.
  void _openStreams() {
    _messagesSub?.cancel();
    _messagesSub = null;
    _markersSub?.cancel();
    _markersSub = null;
    final String? convId = _conversationId;
    if (convId == null) {
      _markersStream = null;
      _messagesStream = null;
      return;
    }
    _markersSub?.cancel();
    _markersSub = null;
    _didInitialReadMark = false;
    // Broadcast so the bookkeeping listener and the StreamBuilder share
    // ONE underlying Firestore subscription instead of two.
    _markersStream =
        ChatService.readMarkersStream(convId).asBroadcastStream();
    _markersSub = _markersStream!.listen((ConversationMarkers markers) {
      // The conversation doc is created lazily on first send — mark read
      // once it actually exists (the "Chat Now" path never got the
      // initState mark because widget.conversationId was null).
      if (markers.exists && !_didInitialReadMark) {
        _didInitialReadMark = true;
        ChatService.markConversationRead(convId);
      }
    }, onError: (Object e) => debugPrint('markers stream error: $e'));
    final Stream<List<ChatMessage>> messages =
        ChatService.messagesStream(convId).asBroadcastStream();
    _messagesStream = messages;
    _messagesSub = messages.listen(
      _onStreamMessages,
      onError: (Object e) => debugPrint('messages stream error: $e'),
    );
  }

  /// Runs on EVERY messages emission BEFORE the StreamBuilder rebuilds
  /// (subscription order guarantees this):
  /// - T7: rescues ids that slid out of the newest-50 window into
  ///   [_olderMessages] so nothing a user saw ever disappears.
  /// - T3: auto-scrolls only when an id was never seen before AND the
  ///   viewport is near the bottom.
  /// - T10: keeps [_streamMessages] current here so build() stays pure.
  void _onStreamMessages(List<ChatMessage> window) {
    final Set<String> windowIds =
        window.map((ChatMessage m) => m.id).toSet();
    // Oldest timestamp still inside the stream window — only messages
    // older than this may be rescued into history paging.
    int? oldestKey;
    for (final ChatMessage m in window) {
      final int? k = m.createdAt?.millisecondsSinceEpoch;
      if (k != null && (oldestKey == null || k < oldestKey)) oldestKey = k;
    }
    for (final ChatMessage old in _streamMessages) {
      if (windowIds.contains(old.id)) continue;
      if (_deletedForMeIds.contains(old.id)) continue;
      if (_olderMessages.any((ChatMessage m) => m.id == old.id)) {
        continue;
      }
      // Rescue ONLY genuine window slides: the departed message must be
      // older than everything still in the window. Anything else leaving
      // the window was removed for a reason (delete-for-me, block) and
      // must not resurrect through the history pager.
      final int? oldKey = old.createdAt?.millisecondsSinceEpoch;
      if (oldKey == null || oldestKey == null || oldKey >= oldestKey) {
        continue;
      }
      // Verify before resurrecting: a delete-for-me stamped on ANOTHER
      // device also ejects the message from the window, and _deletedForMeIds
      // only knows about THIS device's deletes — without the doc check the
      // stale copy would render for the rest of the session.
      unawaited(_verifyRescue(old));
    }
    // A delete-for-me can also live in _olderMessages — drop it there.
    if (_deletedForMeIds.isNotEmpty) {
      _olderMessages.removeWhere(
          (ChatMessage m) => _deletedForMeIds.contains(m.id));
    }
    _streamMessages = window;
    _prefetchMedia(window);
    // Sent-but-unconfirmed pending bubbles: drop each one as soon as the
    // real message lands in the stream window — never after notify,
    // which used to leave a visible double render.
    if (_pendingImages.isNotEmpty || _pendingVoices.isNotEmpty) {
      // FIFO pairing per payload: the OLD base64-equality check removed
      // EVERY pending sharing an identical payload — resending the same
      // photo/voice killed the new pending bubble instantly. Now each
      // window message confirms at most ONE pending, oldest-first, and
      // only messages stamped at/after the pending's send time count
      // (server-vs-device clock skew tolerance: 30 s).
      const Duration skew = Duration(seconds: 30);
      _confirmPendingMedia<_PendingImage>(
        _pendingImages,
        payloadOf: (p) => p.base64,
        sentAtOf: (p) => p.sentAt,
        window: window,
        messagePayload: (m) => m.imageBase64,
        skew: skew,
        // A FAILED pending must stay put for its Retry path — letting a
        // stream message consume it would strand the real pending.
        failedOf: (p) => p.failed,
      );
      _confirmPendingMedia<_PendingVoice>(
        _pendingVoices,
        payloadOf: (p) => p.base64,
        sentAtOf: (p) => p.sentAt,
        window: window,
        messagePayload: (m) => m.audioBase64,
        skew: skew,
        failedOf: (p) => p.failed,
      );
    }
    bool hasNew = false;
    bool hasNewIncoming = false;
    for (final ChatMessage m in window) {
      if (_seenMessageIds.add(m.id)) {
        hasNew = true;
        if (!m.outgoing) hasNewIncoming = true;
      }
    }
    // Bound memory: the id set only exists to detect NEW arrivals —
    // past a long conversation's worth, keep only the current window's
    // ids so nothing is falsely reported as new afterwards.
    if (_seenMessageIds.length > 2000) {
      _seenMessageIds
        ..clear()
        ..addAll(windowIds);
    }
    // Read receipt: a new incoming message while the chat is open marks
    // the conversation read for me.
    if (hasNewIncoming && _conversationId != null) {
      ChatService.markConversationRead(_conversationId!);
    }
    if (hasNew) _scrollToEndIfNearBottom();
    // First load: pixels=0 is NOT "near bottom" for the T3 rule, so jump
    // unconditionally once — the chat opens on the newest message.
    if (!_didInitialScroll && window.isNotEmpty) {
      _didInitialScroll = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scrollController.hasClients) return;
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      });
    }
  }

  /// Re-checks a window-departed message against its Firestore doc before
  /// rescuing it into history: skips messages hard-deleted or stamped
  /// `deletedFor` me on another device (this device's
  /// [_deletedForMeIds] can't see those).
  Future<void> _verifyRescue(ChatMessage old) async {
    final String? convId = _conversationId;
    final String? my = context.read<UserProvider>().uid;
    if (convId == null || my == null || !mounted) return;
    try {
      final DocumentSnapshot<Map<String, dynamic>> doc = await FirebaseFirestore
          .instance
          .collection('conversations')
          .doc(convId)
          .collection('messages')
          .doc(old.id)
          .get();
      if (!mounted || !doc.exists) return;
      final Map<String, dynamic> del =
          (doc.data()?['deletedFor'] as Map?)?.cast<String, dynamic>() ??
              const <String, dynamic>{};
      if (del[my] == true) {
        _deletedForMeIds.add(old.id);
        return;
      }
      if (_streamMessages.any((ChatMessage m) => m.id == old.id) ||
          _olderMessages.any((ChatMessage m) => m.id == old.id)) {
        return;
      }
      setState(() => _insertOlder(old));
    } catch (_) {
      // Read failure: don't resurrect — the next window slide retries.
    }
  }

  /// Inserts [m] into [_olderMessages] keeping ascending createdAt order
  /// (display order is re-sorted at merge anyway; this keeps the paging
  /// math and dedupe sane).
  void _insertOlder(ChatMessage m) {
    final int key = m.createdAt?.millisecondsSinceEpoch ?? 0;
    int i = _olderMessages.length;
    while (i > 0) {
      final int pk =
          _olderMessages[i - 1].createdAt?.millisecondsSinceEpoch ?? 0;
      if (pk <= key) break;
      i--;
    }
    _olderMessages.insert(i, m);
  }

  /// T3: jump to the end ONLY when the viewport is already near the
  /// bottom (~250 px) — a user reading older messages keeps their place
  /// when new messages arrive. Own sends still call [_scrollToEnd]
  /// explicitly from the send handlers.
  void _scrollToEndIfNearBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final ScrollPosition pos = _scrollController.position;
      if (pos.maxScrollExtent - pos.pixels < 250) {
        pos.jumpTo(pos.maxScrollExtent);
      }
    });
  }

  /// Fetches the next 50 messages older than the oldest loaded one and
  /// prepends them. Hides the button once a short page comes back.
  Future<void> _loadEarlierMessages(String convId) async {
    if (_loadingEarlier || !_hasEarlier) return;
    DateTime? oldest;
    String? oldestId;
    for (final ChatMessage m in <ChatMessage>[
      ..._olderMessages,
      ..._streamMessages,
    ]) {
      final DateTime? at = m.createdAt;
      if (at == null) continue;
      if (oldest == null || at.isBefore(oldest)) {
        oldest = at;
        oldestId = m.id;
      } else if (at.isAtSameMomentAs(oldest) &&
          oldestId != null &&
          m.id.compareTo(oldestId) < 0) {
        // Timestamp tie: the (createdAt desc, documentId desc) boundary
        // is the SMALLEST doc id at the oldest timestamp.
        oldestId = m.id;
      }
    }
    if (oldest == null) return;
    setState(() => _loadingEarlier = true);
    final ({List<ChatMessage> messages, int rawCount}) page =
        await ChatService.olderMessages(convId, oldest,
            beforeId: oldestId);
    if (!mounted) return;
    // T8: capture the viewport before prepending — after the insert the
    // ListView shifts down by the added height, so we jump by that delta
    // post-frame and the same messages stay in view.
    final double pixelsBefore = _scrollController.hasClients
        ? _scrollController.position.pixels
        : 0;
    final double maxBefore = _scrollController.hasClients
        ? _scrollController.position.maxScrollExtent
        : 0;
    setState(() {
      _loadingEarlier = false;
      if (page.rawCount < 0) {
        // Fetch failed — keep _hasEarlier true so the user can retry;
        // a snackbar explains why nothing was prepended.
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(t(context, 'Could not load earlier messages. Try again.')),
        ));
        return;
      }
      // hasMore is decided on the RAW doc count — delete-for-me / block
      // filtering can shrink the visible page below 50 while older
      // messages still exist.
      if (page.rawCount < 50) _hasEarlier = false;
      // Prepend keeping oldest-first order; dedupe against itself.
      final Set<String> known =
          _olderMessages.map((ChatMessage m) => m.id).toSet();
      _olderMessages.insertAll(
        0,
        page.messages.where((ChatMessage m) => !known.contains(m.id)),
      );
      _prefetchMedia(page.messages);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final ScrollPosition pos = _scrollController.position;
      final double delta = pos.maxScrollExtent - maxBefore;
      if (delta <= 0) return;
      final double target = pixelsBefore + delta;
      pos.jumpTo(
          target > pos.maxScrollExtent ? pos.maxScrollExtent : target);
    });
  }

  @override
  void initState() {
    super.initState();
    _otherUserId = widget.otherUserId;
    // The conversation id is deterministic — computing it never creates a
    // document. The doc only appears when the first message is sent, so
    // opening a chat and leaving creates nothing.
    _conversationId = widget.conversationId ??
        (widget.otherUserId != null
            ? ChatService.conversationIdFor(
                otherUserId: widget.otherUserId!)
            : null);
    if (_conversationId != null) {
      // Only an EXISTING conversation (opened from the Inbox) is marked
      // read — a not-yet-created one has no doc to update.
      if (widget.conversationId != null) {
        ChatService.markConversationRead(_conversationId!);
      }
      if (_otherUserId == null || _otherUserId!.isEmpty) {
        _resolveOtherUser();
      }
    }
    _checkOtherUserDeleted();
    _openStreams();
    // Accessibility assistant: let "Read this screen" speak the recent
    // messages of THIS conversation while the screen is open.
    _assistantDescriber = (_) => _describeForAssistant();
    ScreenContentRegistry.register('ChatScreen', _assistantDescriber);
    // The user is reading this conversation — suppress incoming-message
    // notifications (in-app + push) for it while the screen is open.
    ActiveChatTracker.setActive(_conversationId);
  }

  /// Spoken summary for the floating assistant: counterpart name + the
  /// last few visible messages (sender + preview).
  Future<String> _describeForAssistant() async {
    final String me = t(context, 'Me');
    final String sender = (widget.otherName?.isNotEmpty == true)
        ? widget.otherName!
        : t(context, 'Someone');
    final List<ChatMessage> recent = _streamMessages.length >
            ScreenContentRegistry.maxItems
        ? _streamMessages.sublist(
            _streamMessages.length - ScreenContentRegistry.maxItems)
        : _streamMessages;
    final List<String> items = <String>[
      for (final ChatMessage m in recent)
        if (m.type == 'image')
          '${m.outgoing ? me : sender}: ${t(context, 'Sent a photo')}'
        else if (m.type == 'voice')
          '${m.outgoing ? me : sender}: ${t(context, 'Sent a voice message')}'
        else if (m.text.trim().isNotEmpty)
          '${m.outgoing ? me : sender}: ${m.text.trim()}',
    ];
    return ScreenContentRegistry.assemble(
      context,
      title: sender,
      items: items,
      totalCount: _streamMessages.length,
    );
  }

  @override
  void didUpdateWidget(ChatScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The conversation id derives only from the widget params — rebuild
    // the stable streams if they ever change.
    if (oldWidget.conversationId != widget.conversationId ||
        oldWidget.otherUserId != widget.otherUserId) {
      // Release this screen's view of the OLD conversation before
      // claiming the new one (refcounted tracker).
      ActiveChatTracker.leave(oldWidget.conversationId ??
          (oldWidget.otherUserId != null
              ? ChatService.conversationIdFor(
                  otherUserId: oldWidget.otherUserId!)
              : null));
      _otherUserId = widget.otherUserId;
      _conversationId = widget.conversationId ??
          (widget.otherUserId != null
              ? ChatService.conversationIdFor(
                  otherUserId: widget.otherUserId!)
              : null);
      // Bookkeeping belongs to the OLD conversation — reset it.
      _seenMessageIds.clear();
      _deletedForMeIds.clear();
      _didInitialReadMark = false;
      _streamMessages = const <ChatMessage>[];
      _olderMessages.clear();
      _hasEarlier = true;
      // Per-conversation UI state must not leak into the new chat:
      // pending bubbles would retry-send to the WRONG conversation and
      // cached decodes/blocked streams belong to the old counterpart.
      _pendingImages.clear();
      _pendingVoices.clear();
      _decodedMedia.clear();
      _decodingMedia.clear();
      _blockedStreams.clear();
      _didInitialScroll = false;
      _otherUserDeleted = false;
      // An in-progress recording belongs to the OLD conversation — stop
      // and discard it, or the finished voice note would be sent into
      // the NEW chat (_sendPendingVoice reads the current conv id).
      _recordTicker?.cancel();
      _recordTicker = null;
      _recordStartedAt = null;
      _recordStarting = false;
      _recordElapsed.value = Duration.zero;
      if (_recording) {
        _recording = false;
        unawaited(_recorder.stop());
      }
      _openStreams();
      _checkOtherUserDeleted();
      ActiveChatTracker.setActive(_conversationId);
    }
  }

  Future<void> _resolveOtherUser() async {
    final String? id =
        await ChatService.otherParticipantId(_conversationId!);
    if (mounted && id != null) {
      setState(() => _otherUserId = id);
      _checkOtherUserDeleted();
    }
  }

  /// Deleted-account guard: org conversations (`org_*`) have no user doc
  /// by design, so they are never flagged.
  Future<void> _checkOtherUserDeleted() async {
    final String? id = _otherUserId ?? widget.otherUserId;
    if (id == null || id.isEmpty || id.startsWith('org_')) return;
    final bool exists = await UserService.userExists(id);
    if (mounted && !exists) setState(() => _otherUserDeleted = true);
  }

  /// T7: report the counterpart — reason picker + optional details,
  /// stored in `reports` for review.
  Future<void> _reportUser() async {
    final String? id = _otherUserId ?? widget.otherUserId;
    if (id == null || id.isEmpty || id.startsWith('org_')) return;
    final bool? sent = await UserReportDialog.show(
      context,
      reportedId: id,
      reportedName: widget.otherName,
      conversationId: _conversationId,
    );
    if (!mounted || sent != true) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(t(context, 'Report submitted. Thank you.')),
    ));
  }

  /// T7: block/unblock toggle with confirmation. Blocking writes the
  /// directional block doc + stamps the conversation so the counterpart's
  /// messages disappear from this view live.
  Future<void> _toggleBlock() async {
    final String? id = _otherUserId ?? widget.otherUserId;
    if (id == null || id.isEmpty || id.startsWith('org_')) return;
    final bool blocked =
        await ChatService.isBlockedEitherWay(id);
    if (!mounted) return;
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(t(ctx, blocked ? 'Unblock user' : 'Block user')),
        content: Text(t(ctx, blocked
            ? 'Unblock this user? You will be able to message each other again.'
            : 'Block this user? They will not be able to start a new conversation with you, and their messages will be hidden from you.')),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(t(ctx, 'Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(t(ctx, blocked ? 'Unblock' : 'Block')),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final bool done = blocked
        ? await ChatService.unblockUser(id)
        : await ChatService.blockUser(
            otherUserId: id,
            otherName: widget.otherName ?? '',
          );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(t(context,
          done ? (blocked ? 'User unblocked' : 'User blocked')
              : 'Something went wrong. Try again.')),
    ));
  }

  void _showSendError({VoidCallback? onRetry, bool tooLarge = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(t(
          context,
          tooLarge
              ? 'Image is too large. Please choose a smaller photo.'
              : 'Message failed to send. Try again.',
        )),
        action: onRetry == null
            ? null
            : SnackBarAction(
                label: t(context, 'Retry'),
                onPressed: onRetry,
              ),
      ),
    );
  }

  Future<void> _send() async {
    final String text = _messageController.text;
    if (text.trim().isEmpty) return;
    // Never a silent no-op: if the conversation id could not be resolved
    // (signed out / no counterpart), show a visible error.
    final String? convId = _conversationId;
    if (!mounted) return;
    if (convId == null) {
      _showSendError();
      return;
    }
    _messageController.clear();
    String? otherId = _otherUserId ?? widget.otherUserId;
    if (otherId == null || otherId.isEmpty) {
      otherId = await ChatService.otherParticipantId(convId);
      if (otherId != null && mounted) {
        setState(() => _otherUserId = otherId);
      }
    }
    if (!mounted) return;
    final bool sent = await ChatService.sendMessage(
      convId,
      text,
      otherUserId: otherId ?? '',
      myName: context.read<UserProvider>().user.name,
      otherName: widget.otherName,
    );
    if (!mounted) return;
    if (!sent) {
      // Restore the draft so the user does not lose what they typed —
      // but only into an EMPTY controller: anything typed during the
      // in-flight send must not be clobbered.
      if (_messageController.text.trim().isEmpty) {
        _messageController.text = text;
      }
      _showSendError();
      return;
    }
    _scrollToEnd();
  }

  /// Gallery pick -> Storage upload (progress on the pending bubble) ->
  /// image-type message. Every failure surfaces a snackbar.
  Future<void> _sendImage() async {
    final String? convId = _conversationId;
    if (!mounted) return;
    if (convId == null) {
      _showSendError();
      return;
    }
    XFile? picked;
    try {
      picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        // Downscale huge gallery photos — multi-MB uploads time out on
        // mobile networks and were the observed "failed to send" cause.
        maxWidth: 1600,
        maxHeight: 1600,
      );
    } catch (e) {
      debugPrint('pickImage failed: $e');
      if (mounted) _showSendError();
      return;
    }
    if (picked == null || !mounted) return;
    final _PendingImage pending = _PendingImage(File(picked.path));
    setState(() {
      _pendingImages.add(pending);
      pending.sending = true;
    });
    _scrollToEnd();
    await _uploadAndSendImage(pending);
  }

  /// Compress (ImagePipeline: ≤1024 px, <250 KB JPEG → base64) then write
  /// the image message with the payload inside the Firestore doc — no
  /// Storage involved (Spark plan has no bucket). On failure the bubble
  /// stays flagged `failed` and the snackbar offers a Retry action.
  Future<void> _uploadAndSendImage(_PendingImage pending) async {
    final String? convId = _conversationId;
    if (convId == null || !mounted) return;
    setState(() {
      pending.sending = true;
      pending.failed = false;
      pending.progress = 0;
    });
    try {
      // Compress on a worker isolate — decode+resize of a multi-MB photo
      // must not jank the UI thread.
      pending.bytes ??= await compute(
        compressForIsolate,
        await pending.file.readAsBytes(),
      );
      pending.base64 ??= await compute(
        encodeForIsolate,
        (pending.bytes!, 'image/jpeg'),
      );
      // Encode work is the "upload" — report a smooth fake progress so the
      // pending bubble animates instead of sitting static.
      setState(() => pending.progress = 0.6);
    } catch (e) {
      debugPrint('image compress failed: $e');
      if (!mounted) return;
      setState(() {
        pending.sending = false;
        pending.failed = true;
      });
      _showSendError(
        onRetry: () => _uploadAndSendImage(pending),
        tooLarge: e is ImageTooLargeException,
      );
      return;
    }
    String? otherId = _otherUserId ?? widget.otherUserId;
    if (otherId == null || otherId.isEmpty) {
      otherId = await ChatService.otherParticipantId(convId);
      if (otherId != null && mounted) {
        setState(() => _otherUserId = otherId);
      }
    }
    if (!mounted) return;
    final bool sent = await ChatService.sendImageMessage(
      convId,
      pending.base64!,
      otherUserId: otherId ?? '',
      myName: context.read<UserProvider>().user.name,
      otherName: widget.otherName,
    );
    if (!mounted) return;
    if (!sent) {
      setState(() {
        pending.sending = false;
        pending.failed = true;
      });
      _showSendError(onRetry: () => _uploadAndSendImage(pending));
      return;
    }
    // Keep the pending bubble until the real message lands in the
    // stream window ([_onStreamMessages] removes it) — removing it here
    // raced the stream and flashed a double render.
    setState(() => pending.sending = false);
    _scrollToEnd();
  }

  /// Mic tap -> runtime permission -> start an AAC/m4a recording into a
  /// temp file. The composer swaps to the recording bar (live timer,
  /// cancel, send). Auto-stops at 60 s via [_recordTicker].
  Future<void> _startRecording() async {
    // Re-entrancy guard: the async permission/start gap lets a second
    // tap slip in and start a second recorder.
    if (_recording || _recordStarting) return;
    final String? convId = _conversationId;
    if (!mounted) return;
    if (convId == null) {
      _showSendError();
      return;
    }
    _recordStarting = true;
    // Runtime permission BEFORE the first recording (Android
    // RECORD_AUDIO / iOS microphone usage description).
    PermissionStatus status;
    try {
      status = await Permission.microphone.request();
    } catch (e) {
      debugPrint('mic permission request failed: $e');
      status = PermissionStatus.denied;
    }
    if (!mounted) {
      _recordStarting = false;
      return;
    }
    if (!status.isGranted) {
      _recordStarting = false;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(t(context,
            'Microphone permission is needed to record voice messages.')),
      ));
      return;
    }
    try {
      final bool hasPerm = await _recorder.hasPermission();
      if (!hasPerm) {
        _recordStarting = false;
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(t(context,
                'Microphone permission is needed to record voice messages.')),
          ));
        }
        return;
      }
      // Conversation may have switched during the permission awaits —
      // a recording started now would send into the NEW chat.
      if (!mounted || _conversationId != convId) {
        _recordStarting = false;
        return;
      }
      final String path =
          '${Directory.systemTemp.path}/bl_voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          // 32 kbps mono voice — a full 60 s note stays ~240 KB raw,
          // well under the 300 KB target.
          bitRate: 32000,
          sampleRate: 44100,
          numChannels: 1,
          autoGain: true,
          echoCancel: true,
          noiseSuppress: true,
        ),
        path: path,
      );
    } catch (e) {
      debugPrint('recorder start failed: $e');
      _recordStarting = false;
      if (mounted) _showSendError();
      return;
    }
    if (!mounted || _conversationId != convId) {
      _recordStarting = false;
      await _recorder.stop();
      return;
    }
    _recordStarting = false;
    _recordStartedAt = DateTime.now();
    _recordElapsed.value = Duration.zero;
    _recordTicker = Timer.periodic(const Duration(milliseconds: 200), (_) {
      final DateTime? started = _recordStartedAt;
      if (started == null || !mounted) return;
      final Duration elapsed = DateTime.now().difference(started);
      _recordElapsed.value = elapsed;
      if (elapsed >=
          const Duration(seconds: AudioPipeline.maxDurationSeconds)) {
        _stopRecording(send: true);
      }
    });
    setState(() => _recording = true);
  }

  /// Re-entrancy guard: the 60 s auto-stop ticker and a user tap can both
  /// call this — two overlapping stops can return the same file path and
  /// produce duplicate voice bubbles.
  bool _stoppingRecording = false;

  /// Stops the recorder. [send] false = discard the temp file; true =
  /// size-check, then hand the bytes to the optimistic pending bubble.
  Future<void> _stopRecording({required bool send}) async {
    if (_stoppingRecording) return;
    _stoppingRecording = true;
    try {
      await _stopRecordingInner(send: send);
    } finally {
      _stoppingRecording = false;
    }
  }

  Future<void> _stopRecordingInner({required bool send}) async {
    _recordTicker?.cancel();
    _recordTicker = null;
    final DateTime? started = _recordStartedAt;
    _recordStartedAt = null;
    String? path;
    try {
      path = await _recorder.stop();
    } catch (e) {
      debugPrint('recorder stop failed: $e');
    }
    if (!mounted) return;
    final Duration elapsed = started == null
        ? _recordElapsed.value
        : DateTime.now().difference(started);
    setState(() {
      _recording = false;
      _recordElapsed.value = Duration.zero;
    });
    if (!send || path == null || path.isEmpty) {
      if (path != null && path.isNotEmpty) {
        File(path).delete().ignore();
      }
      return;
    }
    final File file = File(path);
    Uint8List bytes;
    try {
      bytes = await file.readAsBytes();
    } catch (e) {
      debugPrint('voice file read failed: $e');
      bytes = Uint8List(0);
    }
    file.delete().ignore();
    if (!mounted) return;
    if (bytes.isEmpty) {
      _showSendError();
      return;
    }
    if (bytes.length > AudioPipeline.hardLimitBytes) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(t(context,
            'Voice message is too large. Please record a shorter one.')),
      ));
      return;
    }
    final _PendingVoice pending = _PendingVoice(
      bytes: bytes,
      // Rules cap durationMs at 60000 — a late ticker tick could push
      // elapsed past it and get the message rejected.
      durationMs: elapsed.inMilliseconds.clamp(1, 60000),
    );
    setState(() {
      _pendingVoices.add(pending);
      pending.sending = true;
    });
    _scrollToEnd();
    await _sendPendingVoice(pending);
  }

  /// Sends a recorded voice note: base64 data URI (AudioPipeline) ->
  /// voice-type Firestore doc. Mirrors [_uploadAndSendImage]: on failure
  /// the bubble stays flagged `failed` and Retry resends the same bytes.
  Future<void> _sendPendingVoice(_PendingVoice pending) async {
    final String? convId = _conversationId;
    if (convId == null || !mounted) return;
    setState(() {
      pending.sending = true;
      pending.failed = false;
    });
    pending.base64 ??= await compute(
      encodeForIsolate,
      (pending.bytes, 'audio/mp4'),
    );
    String? otherId = _otherUserId ?? widget.otherUserId;
    if (otherId == null || otherId.isEmpty) {
      otherId = await ChatService.otherParticipantId(convId);
      if (otherId != null && mounted) {
        setState(() => _otherUserId = otherId);
      }
    }
    if (!mounted) return;
    final bool sent = await ChatService.sendVoiceMessage(
      convId,
      pending.base64!,
      durationMs: pending.durationMs,
      otherUserId: otherId ?? '',
      myName: context.read<UserProvider>().user.name,
      otherName: widget.otherName,
    );
    if (!mounted) return;
    if (!sent) {
      setState(() {
        pending.sending = false;
        pending.failed = true;
      });
      _showSendError(onRetry: () => _sendPendingVoice(pending));
      return;
    }
    // Same pending-bubble rule as images: the stream removes it.
    setState(() => pending.sending = false);
    _scrollToEnd();
  }

  /// Sort key for merged message/pending rows: stream messages use their
  /// server timestamp, pending optimistic bubbles their local send time.
  /// A stream message whose serverTimestamp is still pending has
  /// createdAt == null — it must sort as "now" (bottom), not 0 (top).
  static int _rowSortKey(Object item, int pendingKey) {
    if (item is ChatMessage) {
      return item.createdAt?.millisecondsSinceEpoch ?? pendingKey;
    }
    if (item is _PendingImage) return item.sentAt.millisecondsSinceEpoch;
    if (item is _PendingVoice) return item.sentAt.millisecondsSinceEpoch;
    return pendingKey;
  }

  /// Outgoing flag for merged rows (pending bubbles are always outgoing).
  static bool _rowOutgoing(Object item) {
    if (item is ChatMessage) return item.outgoing;
    return true;
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      }
    });
  }

  @override
  void dispose() {
    ScreenContentRegistry.unregister('ChatScreen', _assistantDescriber);
    // leave(), not clear(): a stacked second ChatScreen (profile → chat)
    // may still be viewing — wiping the tracker would re-enable
    // notifications for a conversation on screen.
    ActiveChatTracker.leave(_conversationId);
    _messagesSub?.cancel();
    _markersSub?.cancel();
    _recordElapsed.dispose();
    _recordTicker?.cancel();
    // Stop any in-progress recording BEFORE disposing the recorder so
    // the native session closes cleanly (no orphaned mic capture).
    unawaited(_recorder.stop());
    _recorder.dispose();
    // Navigating away stops any in-progress voice playback.
    unawaited(VoicePlayerService.instance.stop());
    _messageController.dispose();
    _messageFocus.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  /// Confirms sent-but-unconfirmed media pendings against the stream
  /// window, oldest-first per payload. Each window message consumes at
  /// most ONE pending; a pending only matches a message stamped at or
  /// after its own send time (minus [skew] for clock drift), so an
  /// identical older message can never swallow a fresh resend.
  void _confirmPendingMedia<P>(
    List<P> pending, {
    required String? Function(P) payloadOf,
    required DateTime Function(P) sentAtOf,
    required List<ChatMessage> window,
    required String? Function(ChatMessage) messagePayload,
    required Duration skew,
    bool Function(P)? failedOf,
  }) {
    if (pending.isEmpty) return;
    // Oldest pendings first so FIFO order is preserved per payload.
    final List<P> ordered = List<P>.of(pending)
      ..sort((P a, P b) => sentAtOf(a).compareTo(sentAtOf(b)));
    final Set<String> consumed = <String>{};
    for (final ChatMessage m in window) {
      if (consumed.contains(m.id)) continue;
      final String? payload = messagePayload(m);
      final DateTime? msgAt = m.createdAt;
      if (payload == null || payload.isEmpty || msgAt == null) continue;
      // Oldest still-pending bubble this message can confirm.
      for (final P p in ordered) {
        if (!pending.contains(p)) continue;
        // Failed pendings keep their retry state — never consumed.
        if (failedOf?.call(p) ?? false) continue;
        if (payloadOf(p) != payload) continue;
        if (msgAt.isBefore(sentAtOf(p).subtract(skew))) continue;
        pending.remove(p);
        consumed.add(m.id);
        break;
      }
    }
  }

  /// Long-press action: confirm then stamp `deletedFor` on the message.
  Future<void> _confirmDeleteForMe(
    BuildContext context,
    String convId,
    String messageId,
  ) async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(t(ctx, 'Delete message?')),
        content: Text(t(ctx, 'This removes the message only for you.')),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(t(ctx, 'Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(t(ctx, 'Delete')),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ChatService.deleteMessageForMe(convId, messageId);
      if (!mounted) return;
      // Drop it everywhere it could still render: the id is barred from
      // window-rescue, and a copy may already sit in _olderMessages
      // (outside the stream window, so no emission would prune it).
      setState(() {
        _deletedForMeIds.add(messageId);
        _olderMessages.removeWhere((ChatMessage m) => m.id == messageId);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final String? convId = _conversationId;
    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(
          children: [
            _ChatHeader(
              name: _otherUserDeleted
                  ? t(context, 'Deleted user')
                  : (widget.otherName ?? t(context, 'Chat')),
              otherUserId: _otherUserId ?? widget.otherUserId,
              onBack: widget.onBack ?? () => Navigator.of(context).maybePop(),
              // T7: report / block menu — only for real users (org chats
              // and unresolved counterparts get no menu).
              actions: (_otherUserId ?? widget.otherUserId) != null &&
                      !(_otherUserId ?? widget.otherUserId)!
                          .startsWith('org_')
                  ? PopupMenuButton<String>(
                      icon: Icon(Icons.more_vert, color: c.ink),
                      tooltip: t(context, 'More'),
                      onSelected: (String v) {
                        if (v == 'report') {
                          _reportUser();
                        } else if (v == 'block') {
                          _toggleBlock();
                        }
                      },
                      itemBuilder: (BuildContext ctx) =>
                          <PopupMenuEntry<String>>[
                        PopupMenuItem<String>(
                          value: 'report',
                          child: Text(t(ctx, 'Report user')),
                        ),
                        PopupMenuItem<String>(
                          value: 'block',
                          child: Text(t(ctx, 'Block / unblock user')),
                        ),
                      ],
                    )
                  : null,
            ),
            Expanded(
              child: convId == null
                  ? Center(child: Text(t(context, 'Could not open chat')))
                  : StreamBuilder<ConversationMarkers>(
                      stream: _markersStream,
                      builder: (context, markersSnap) {
                        final ConversationMarkers markers =
                            markersSnap.data ??
                                (
                                  lastReadBy: const <String, dynamic>{},
                                  blockedBy: const <String, dynamic>{},
                                  exists: false,
                                );
                        final Map<String, dynamic> readBy =
                            markers.lastReadBy;
                        final Object? otherRead =
                            readBy[_otherUserId ?? ''];
                        DateTime? otherReadAt;
                        if (otherRead is Timestamp) {
                          otherReadAt = otherRead.toDate();
                        }
                        return StreamBuilder<List<ChatMessage>>(
                      stream: _messagesStream,
                      builder: (context, snapshot) {
                        final List<ChatMessage> messages =
                            snapshot.data ?? const <ChatMessage>[];
                        // T6: the blocked-party filter moved here from the
                        // service — `blockedBy.<myUid>` on the parent doc
                        // hides the counterpart's incoming messages,
                        // identical semantics to the old asyncMap filter.
                        final String? myUid = UserService.uid;
                        final bool hideIncoming = myUid != null &&
                            markers.blockedBy[myUid] == true;
                        final List<ChatMessage> visibleMessages =
                            hideIncoming
                                ? messages
                                    .where((ChatMessage m) => m.outgoing)
                                    .toList(growable: false)
                                : messages;
                        // T8: history pages older than the newest-50
                        // window sit above it; dedupe in case the stream
                        // window grew to overlap a fetched page.
                        final Set<String> streamIds = messages
                            .map((ChatMessage m) => m.id)
                            .toSet();
                        // Merge pending optimistic bubbles with stream
                        // messages by send time so a voice/image sent
                        // before a text keeps its position. pendingSortKey
                        // is captured ONCE so the comparator stays
                        // consistent within a single sort pass.
                        final int pendingSortKey =
                            DateTime.now().millisecondsSinceEpoch;
                        final List<Object> items = <Object>[
                          ..._olderMessages.where(
                              (ChatMessage m) =>
                                  !streamIds.contains(m.id) &&
                                  (!hideIncoming || m.outgoing)),
                          ...visibleMessages,
                          ..._pendingImages,
                          ..._pendingVoices,
                        ]..sort((Object a, Object b) => _rowSortKey(
                                a, pendingSortKey)
                            .compareTo(_rowSortKey(b, pendingSortKey)));
                        // The stream caps at the newest 50 — a short first
                        // page with nothing older loaded means there is no
                        // earlier history, so the button stays hidden.
                        // Use the UNFILTERED window size: when the
                        // counterpart is blocked, visibleMessages drops
                        // every incoming doc and would hide the button
                        // even though older history exists.
                        final bool showEarlier = _hasEarlier &&
                            items.isNotEmpty &&
                            !(messages.length < 50 &&
                                _olderMessages.isEmpty);
                        if (snapshot.hasError) {
                          return Center(
                            child: Text(t(context, 'Could not load messages')),
                          );
                        }
                        if (items.isEmpty && snapshot.hasData) {
                          return Center(
                            child: Text(
                              t(context, 'No messages yet. Say hello!'),
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(color: c.inkMuted),
                            ),
                          );
                        }
                        // T5: ONE avatar instance per build shared by
                        // every incoming row — N RemoteUserAvatar widgets
                        // used to each fire their own users-doc lookup.
                        final Widget otherAvatar = RemoteUserAvatar(
                          userId: _otherUserId,
                          size: 40,
                        );
                        return ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          itemCount: items.length + (showEarlier ? 1 : 0),
                          itemBuilder: (context, i) {
                            if (showEarlier && i == 0) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: BlButton(
                                  label: t(context,
                                      'Load earlier messages'),
                                  variant: BlButtonVariant.secondary,
                                  height: 40,
                                  expanded: true,
                                  loading: _loadingEarlier,
                                  onPressed: _loadingEarlier
                                      ? null
                                      : () => _loadEarlierMessages(convId),
                                ),
                              );
                            }
                            final int index = showEarlier ? i - 1 : i;
                            final Object item = items[index];
                            if (item is _PendingImage) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: ChatMessageRow(
                                  text: '',
                                  outgoing: true,
                                  voiceId: item.id,
                                  localImageFile: item.file,
                                  uploadProgress: item.failed
                                      ? null
                                      : (item.sending ? item.progress : null),
                                  imageFailed: item.failed,
                                  onImageRetry: () =>
                                      _uploadAndSendImage(item),
                                ),
                              );
                            }
                            if (item is _PendingVoice) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: ChatMessageRow(
                                  text: '',
                                  outgoing: true,
                                  audioBytes: item.bytes,
                                  voiceDurationMs: item.durationMs,
                                  voiceId: item.id,
                                  voiceSending: item.sending,
                                  voiceFailed: item.failed,
                                  onVoiceRetry: () =>
                                      _sendPendingVoice(item),
                                ),
                              );
                            }
                            final ChatMessage m = item as ChatMessage;
                            final bool isLastOutgoing = m.outgoing &&
                                !items
                                    .skip(index + 1)
                                    .any((Object x) => _rowOutgoing(x));
                            final bool read = m.outgoing &&
                                otherReadAt != null &&
                                m.createdAt != null &&
                                !m.createdAt!.isAfter(otherReadAt) &&
                                isLastOutgoing;
                            final Object? prev =
                                index > 0 ? items[index - 1] : null;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: ChatMessageRow(
                                text: m.text,
                                outgoing: m.outgoing,
                                showAvatar: index == 0 ||
                                    prev == null ||
                                    _rowOutgoing(prev) != m.outgoing,
                                avatar: otherAvatar,
                                imageUrl: m.isImage ? m.imageUrl : null,
                                // T2: decode once per message via the
                                // screen cache — the SAME Uint8List keeps
                                // Image.memory provider identity across
                                // rebuilds (no blank flash, no re-decode).
                                imageBytes:
                                    m.isImage ? _imageBytes(m) : null,
                                audioBase64:
                                    m.isVoice ? m.audioBase64 : null,
                                // T13: voice bytes come through the same
                                // decode cache so scrolled-back bubbles
                                // do not re-decode on State recreation.
                                audioBytes:
                                    m.isVoice ? _voiceBytes(m) : null,
                                voiceDurationMs: m.durationMs,
                                voiceId: m.id,
                                isRead: read,
                                onLongPress: () => _confirmDeleteForMe(
                                  context,
                                  convId,
                                  m.id,
                                ),
                              ),
                            );
                          },
                        );
                      },
                        );
                      },
                    ),
            ),
            // T7: while a block exists in either direction the composer
            // is replaced by an explanatory banner — no new messages.
            StreamBuilder<bool>(
              stream: _blockedStreamFor(_otherUserId ?? widget.otherUserId),
              builder: (BuildContext context, AsyncSnapshot<bool> blockedSnap) {
                if (blockedSnap.data == true) {
                  return Container(
                    width: double.infinity,
                    color: c.surface,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    child: Text(
                      t(context, "You can't message this user"),
                      textAlign: TextAlign.center,
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: c.hint),
                    ),
                  );
                }
                if (_recording) {
                  return _RecordingBar(
                    elapsed: _recordElapsed,
                    onCancel: () => _stopRecording(send: false),
                    onSend: () => _stopRecording(send: true),
                  );
                }
                return _ComposerBar(
                  controller: _messageController,
                  focusNode: _messageFocus,
                  onSend: _send,
                  onImageTap: _sendImage,
                  onMicTap: _startRecording,
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Chat header: back arrow + the other participant's avatar and name.
/// Tapping the avatar opens that user's profile (real data + Chat/Call
/// actions on Profile Details). Org conversations (`org_*` ids) have no
/// user document, so the avatar is display-only there.
class _ChatHeader extends StatelessWidget {
  const _ChatHeader({
    required this.name,
    required this.otherUserId,
    required this.onBack,
    this.actions,
  });

  final String name;
  final String? otherUserId;
  final VoidCallback onBack;

  /// Optional trailing widget (T7 overflow menu).
  final Widget? actions;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final bool rtl = Directionality.of(context) == TextDirection.rtl;
    final String? otherId = otherUserId;
    final bool canOpenProfile = otherId != null &&
        otherId.isNotEmpty &&
        !otherId.startsWith('org_');

    final Widget avatar = RemoteUserAvatar(userId: otherId, size: 40);

    return Container(
      height: 56,
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.divider)),
      ),
      child: Row(
        children: <Widget>[
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 8),
            child: Semantics(
              button: true,
              label: t(context, 'Back'),
              child: InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: onBack,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Transform.scale(
                    scaleX: rtl ? -1 : 1,
                    alignment: Alignment.center,
                    child: SvgPicture.asset(
                      'assets/images/Icons/ArrowBack.svg',
                      width: 22,
                      height: 22,
                      fit: BoxFit.contain,
                      colorFilter:
                          ColorFilter.mode(c.ink, BlendMode.srcIn),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Semantics(
              button: canOpenProfile,
              label: name,
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: canOpenProfile
                    ? () => AppNavigator.push(
                          context,
                          ProfileDetailsScreen(
                            subject: BloodRequestModel(
                              title: name,
                              ownerId: otherId,
                              ownerName: name,
                            ),
                          ),
                        )
                    : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 4, vertical: 8),
                  child: Row(
                    children: <Widget>[
                      avatar,
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          name,
                          style: tt.titleMedium?.copyWith(color: c.ink),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          ?actions,
        ],
      ),
    );
  }
}

/// Isolate entry points for [compute] — must be top-level so they can
/// run on a worker isolate.
Uint8List? _decodeImagePayloadIsolate(String encoded) =>
    decodeForIsolate(encoded);

Uint8List? _decodeAudioPayloadIsolate(String encoded) =>
    AudioPipeline.decodeBytes(encoded);

class _PendingImage {
  _PendingImage(this.file);

  final File file;

  /// Stable row id — ChatMessageRow.voiceId is required (unused for
  /// images, but keeps the constructor honest).
  final String id = 'pi_${DateTime.now().microsecondsSinceEpoch}';

  /// Local send time — used to interleave pending bubbles with stream
  /// messages by chronological order.
  final DateTime sentAt = DateTime.now();
  double progress = 0;

  /// Compressed JPEG bytes + base64 payload produced by ImagePipeline.
  Uint8List? bytes;
  String? base64;

  /// True while an upload/send attempt failed — the bubble stays and a
  /// Retry snackbar action (or re-tap) resends the same file.
  bool failed = false;
  bool sending = false;
}

/// Optimistic voice note: recorded AAC bytes + duration, encoded to a
/// base64 data URI only when the send is attempted (cached for retries).
class _PendingVoice {
  _PendingVoice({required this.bytes, required this.durationMs});

  final Uint8List bytes;
  final int durationMs;
  final String id =
      'pv_${DateTime.now().microsecondsSinceEpoch}';

  /// Local send time — used to interleave pending bubbles with stream
  /// messages by chronological order.
  final DateTime sentAt = DateTime.now();
  String? base64;
  bool failed = false;
  bool sending = false;
}

/// In-composer recording state: pulsing red dot, live `m:ss` timer,
/// cancel (discard) and send (stop + send) buttons.
class _RecordingBar extends StatelessWidget {
  const _RecordingBar({
    required this.elapsed,
    required this.onCancel,
    required this.onSend,
  });

  /// T4: the 200 ms ticker writes here; only the `m:ss` label rebuilds
  /// via the ValueListenableBuilder below — the screen stays untouched.
  final ValueListenable<Duration> elapsed;
  final VoidCallback onCancel;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 12),
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsetsDirectional.only(start: 12, end: 4),
        decoration: BoxDecoration(
          color: c.field,
          borderRadius: BorderRadius.circular(BlTheme.radiusField),
        ),
        child: Row(
          children: <Widget>[
            Icon(Icons.fiber_manual_record, size: 12, color: c.crimson),
            const SizedBox(width: 8),
            Text(
              t(context, 'Recording'),
              style: tt.bodyMedium?.copyWith(color: c.ink),
            ),
            const SizedBox(width: 8),
            ValueListenableBuilder<Duration>(
              valueListenable: elapsed,
              builder: (BuildContext context, Duration d, _) => Text(
                AudioPipeline.formatDuration(d.inMilliseconds),
                style: tt.bodyMedium?.copyWith(color: c.hint),
              ),
            ),
            const Spacer(),
            Semantics(
              button: true,
              label: t(context, 'Cancel recording'),
              child: InkWell(
                onTap: onCancel,
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Icon(Icons.close, size: 20, color: c.hint),
                ),
              ),
            ),
            Semantics(
              button: true,
              label: t(context, 'Send voice message'),
              child: InkWell(
                onTap: onSend,
                borderRadius: BorderRadius.circular(24),
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: Center(
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: c.crimson,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.send,
                        size: 14,
                        color: c.onPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ComposerBar extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onSend;
  final VoidCallback onImageTap;
  final VoidCallback onMicTap;

  const _ComposerBar({
    required this.controller,
    required this.focusNode,
    required this.onSend,
    required this.onImageTap,
    required this.onMicTap,
  });

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 12),
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsetsDirectional.only(start: 8, end: 4),
        decoration: BoxDecoration(
          color: c.field,
          borderRadius: BorderRadius.circular(BlTheme.radiusField),
        ),
        child: Row(
          children: [
            Semantics(
              button: true,
              label: t(context, 'Send photo'),
              child: InkWell(
                onTap: onImageTap,
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding: const EdgeInsets.all(13),
                  child: Icon(
                    Icons.image_outlined,
                    size: 22,
                    color: c.hint,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Semantics(
              button: true,
              label: t(context, 'Record voice message'),
              child: InkWell(
                onTap: onMicTap,
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding: const EdgeInsets.all(13),
                  child: Icon(
                    Icons.mic_none,
                    size: 22,
                    color: c.hint,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: TextField(
                controller: controller,
                focusNode: focusNode,
                // Matches the messages rules text cap (4000 chars).
                maxLength: 4000,
                textInputAction: TextInputAction.send,
                keyboardType: TextInputType.text,
                decoration: InputDecoration(
                  hintText: t(context, 'Type Message'),
                  hintStyle: tt.bodyMedium?.copyWith(color: c.hint),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  // maxLength enforcement stays, but no visible counter.
                  counterText: '',
                ),
                style: tt.bodyMedium?.copyWith(color: c.ink),
                onSubmitted: (_) => onSend(),
              ),
            ),
            Semantics(
              button: true,
              label: t(context, 'Send message'),
              child: InkWell(
                onTap: onSend,
                borderRadius: BorderRadius.circular(24),
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: Center(
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: c.crimson,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.send,
                        size: 14,
                        color: c.onPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
