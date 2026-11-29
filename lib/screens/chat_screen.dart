import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:record/record.dart';

import '../core/theme/bl_colors.dart';
import '../core/theme/bl_theme.dart';
import '../core/utils/audio_pipeline.dart';
import '../core/utils/image_pipeline.dart';
import '../l10n/app_strings.dart';
import '../models/blood_request_model.dart';
import '../navigation/app_navigator.dart';
import '../providers/user_provider.dart';
import '../services/chat_service.dart';
import '../services/user_service.dart';
import '../services/voice_player.dart';
import '../widgets/chat_message_bubble.dart';
import '../widgets/user_avatar.dart';
import '../widgets/user_report_dialog.dart';
import 'profile_details.dart';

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
  Duration _recordElapsed = Duration.zero;
  Timer? _recordTicker;
  DateTime? _recordStartedAt;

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
      // Restore the draft so the user does not lose what they typed.
      _messageController.text = text;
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
      pending.bytes ??= ImagePipeline.compress(
        await pending.file.readAsBytes(),
      );
      pending.base64 ??= ImagePipeline.toBase64(pending.bytes!);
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
    setState(() => _pendingImages.remove(pending));
    _scrollToEnd();
  }

  /// Mic tap -> runtime permission -> start an AAC/m4a recording into a
  /// temp file. The composer swaps to the recording bar (live timer,
  /// cancel, send). Auto-stops at 60 s via [_recordTicker].
  Future<void> _startRecording() async {
    final String? convId = _conversationId;
    if (!mounted) return;
    if (convId == null) {
      _showSendError();
      return;
    }
    // Runtime permission BEFORE the first recording (Android
    // RECORD_AUDIO / iOS microphone usage description).
    PermissionStatus status;
    try {
      status = await Permission.microphone.request();
    } catch (e) {
      debugPrint('mic permission request failed: $e');
      status = PermissionStatus.denied;
    }
    if (!mounted) return;
    if (!status.isGranted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(t(context,
            'Microphone permission is needed to record voice messages.')),
      ));
      return;
    }
    try {
      final bool hasPerm = await _recorder.hasPermission();
      if (!hasPerm) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(t(context,
                'Microphone permission is needed to record voice messages.')),
          ));
        }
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
      if (mounted) _showSendError();
      return;
    }
    if (!mounted) {
      await _recorder.stop();
      return;
    }
    _recordStartedAt = DateTime.now();
    _recordElapsed = Duration.zero;
    _recordTicker = Timer.periodic(const Duration(milliseconds: 200), (_) {
      final DateTime? started = _recordStartedAt;
      if (started == null || !mounted) return;
      final Duration elapsed = DateTime.now().difference(started);
      setState(() => _recordElapsed = elapsed);
      if (elapsed >=
          const Duration(seconds: AudioPipeline.maxDurationSeconds)) {
        _stopRecording(send: true);
      }
    });
    setState(() => _recording = true);
  }

  /// Stops the recorder. [send] false = discard the temp file; true =
  /// size-check, then hand the bytes to the optimistic pending bubble.
  Future<void> _stopRecording({required bool send}) async {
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
        ? _recordElapsed
        : DateTime.now().difference(started);
    setState(() {
      _recording = false;
      _recordElapsed = Duration.zero;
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
      durationMs: elapsed.inMilliseconds,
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
    pending.base64 ??= AudioPipeline.toBase64(pending.bytes);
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
    setState(() => _pendingVoices.remove(pending));
    _scrollToEnd();
  }

  /// Sort key for merged message/pending rows: stream messages use their
  /// server timestamp, pending optimistic bubbles their local send time.
  static int _rowSortKey(Object item) {
    if (item is ChatMessage) {
      return item.createdAt?.millisecondsSinceEpoch ?? 0;
    }
    if (item is _PendingImage) return item.sentAt.millisecondsSinceEpoch;
    if (item is _PendingVoice) return item.sentAt.millisecondsSinceEpoch;
    return 0;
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
    _recordTicker?.cancel();
    _recorder.dispose();
    // Navigating away stops any in-progress voice playback.
    unawaited(VoicePlayerService.instance.stop());
    _messageController.dispose();
    _messageFocus.dispose();
    _scrollController.dispose();
    super.dispose();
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
                  : StreamBuilder<Map<String, dynamic>>(
                      stream: ChatService.readMarkersStream(convId),
                      builder: (context, readSnap) {
                        final Map<String, dynamic> readBy =
                            readSnap.data ?? const <String, dynamic>{};
                        final Object? otherRead =
                            readBy[_otherUserId ?? ''];
                        DateTime? otherReadAt;
                        if (otherRead is Timestamp) {
                          otherReadAt = otherRead.toDate();
                        }
                        return StreamBuilder<List<ChatMessage>>(
                      stream: ChatService.messagesStream(convId),
                      builder: (context, snapshot) {
                        final List<ChatMessage> messages =
                            snapshot.data ?? const <ChatMessage>[];
                        // Merge pending optimistic bubbles with stream
                        // messages by send time so a voice/image sent
                        // before a text keeps its position.
                        final List<Object> items = <Object>[
                          ...messages,
                          ..._pendingImages,
                          ..._pendingVoices,
                        ]..sort((Object a, Object b) =>
                            _rowSortKey(a).compareTo(_rowSortKey(b)));
                        if (items.isNotEmpty) _scrollToEnd();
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
                        return ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          itemCount: items.length,
                          itemBuilder: (context, i) {
                            final Object item = items[i];
                            if (item is _PendingImage) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: ChatMessageRow(
                                  text: '',
                                  outgoing: true,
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
                                    .skip(i + 1)
                                    .any((Object x) => _rowOutgoing(x));
                            final bool read = m.outgoing &&
                                otherReadAt != null &&
                                m.createdAt != null &&
                                !m.createdAt!.isAfter(otherReadAt) &&
                                isLastOutgoing;
                            final Object? prev = i > 0 ? items[i - 1] : null;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: ChatMessageRow(
                                text: m.text,
                                outgoing: m.outgoing,
                                showAvatar: i == 0 ||
                                    prev == null ||
                                    _rowOutgoing(prev) != m.outgoing,
                                avatar: RemoteUserAvatar(
                                  userId: _otherUserId,
                                  size: 40,
                                ),
                                imageUrl: m.isImage ? m.imageUrl : null,
                                imageBytes:
                                    ImagePipeline.decodeBytes(m.imageBase64),
                                audioBase64:
                                    m.isVoice ? m.audioBase64 : null,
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
              stream: (_otherUserId ?? widget.otherUserId) == null
                  ? Stream<bool>.value(false)
                  : ChatService.blockedEitherWayStream(
                      (_otherUserId ?? widget.otherUserId)!),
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

class _PendingImage {
  _PendingImage(this.file);

  final File file;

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

  final Duration elapsed;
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
            Text(
              AudioPipeline.formatDuration(elapsed.inMilliseconds),
              style: tt.bodyMedium?.copyWith(color: c.hint),
            ),
            const Spacer(),
            Semantics(
              button: true,
              label: t(context, 'Cancel recording'),
              child: InkWell(
                onTap: onCancel,
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding: const EdgeInsets.all(10),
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
                  padding: const EdgeInsets.all(8),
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
                  padding: const EdgeInsets.all(8),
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
