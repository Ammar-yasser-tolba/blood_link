import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/app_dimens.dart';
import '../core/app_text_styles.dart';
import '../l10n/app_strings.dart';
import '../providers/user_provider.dart';
import '../services/chat_service.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/chat_message_bubble.dart';
import '../widgets/user_avatar.dart';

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
  bool _resolving = false;

  /// Optimistic image uploads shown as outgoing bubbles with progress
  /// until the Firestore message arrives through the stream.
  final List<_PendingImage> _pendingImages = <_PendingImage>[];

  @override
  void initState() {
    super.initState();
    _conversationId = widget.conversationId;
    _otherUserId = widget.otherUserId;
    if (_conversationId == null && widget.otherUserId != null) {
      _resolving = true;
      _resolveConversation();
    } else {
      // Opening a conversation marks it read for me — the inbox dot clears
      // immediately and stays cleared (lastReadBy on the doc).
      if (_conversationId != null) {
        ChatService.markConversationRead(_conversationId!);
      }
      if ((_otherUserId == null || _otherUserId!.isEmpty) &&
          _conversationId != null) {
        _resolveOtherUser();
      }
    }
  }

  Future<void> _resolveOtherUser() async {
    final String? id =
        await ChatService.otherParticipantId(_conversationId!);
    if (mounted && id != null) setState(() => _otherUserId = id);
  }

  Future<void> _resolveConversation() async {
    final String myName =
        context.read<UserProvider>().user.name;
    final String? id = await ChatService.openConversation(
      otherUserId: widget.otherUserId!,
      otherName: widget.otherName ?? 'User',
      myName: myName,
    );
    if (!mounted) return;
    setState(() {
      _conversationId = id;
      _resolving = false;
    });
    if (id != null) ChatService.markConversationRead(id);
  }

  void _showSendError() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(t(context, 'Message failed to send. Try again.')),
      ),
    );
  }

  Future<void> _send() async {
    final String text = _messageController.text;
    if (text.trim().isEmpty) return;
    // Never a silent no-op: if the conversation id is still unresolved,
    // retry the lookup once before giving up with a visible error.
    String? convId = _conversationId;
    if (convId == null && widget.otherUserId != null) {
      await _resolveConversation();
      convId = _conversationId;
    }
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
    String? convId = _conversationId;
    if (convId == null && widget.otherUserId != null) {
      await _resolveConversation();
      convId = _conversationId;
    }
    if (!mounted) return;
    if (convId == null) {
      _showSendError();
      return;
    }
    final XFile? picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    if (picked == null || !mounted) return;
    final File file = File(picked.path);
    final _PendingImage pending = _PendingImage(file);
    setState(() => _pendingImages.add(pending));
    _scrollToEnd();

    final String? url = await ChatService.uploadChatImage(
      convId,
      file,
      onProgress: (double p) {
        if (mounted) setState(() => pending.progress = p);
      },
    );
    if (!mounted) return;
    if (url == null) {
      setState(() => _pendingImages.remove(pending));
      _showSendError();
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
      url,
      otherUserId: otherId ?? '',
      myName: context.read<UserProvider>().user.name,
    );
    if (!mounted) return;
    setState(() => _pendingImages.remove(pending));
    if (!sent) _showSendError();
    _scrollToEnd();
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
    _messageController.dispose();
    _messageFocus.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String? convId = _conversationId;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            AuthTopBar(
              title: widget.otherName ?? t(context, 'Chat'),
              avatar: RemoteUserAvatar(
                userId: _otherUserId,
                size: AppDimens.chatAvatarSize,
              ),
              titleStyle:
                  AppTextStyles.listSectionTitle.copyWith(color: Colors.black),
              showDivider: false,
              onBack: widget.onBack ?? () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: convId == null
                  ? Center(
                      child: _resolving
                          ? const CircularProgressIndicator()
                          : Text(t(context, 'Could not open chat')),
                    )
                  : StreamBuilder<List<ChatMessage>>(
                      stream: ChatService.messagesStream(convId),
                      builder: (context, snapshot) {
                        final List<ChatMessage> messages =
                            snapshot.data ?? const <ChatMessage>[];
                        if (messages.isNotEmpty) _scrollToEnd();
                        if (snapshot.hasError) {
                          return Center(
                            child: Text(t(context, 'Could not load messages')),
                          );
                        }
                        if (messages.isEmpty && snapshot.hasData) {
                          return Center(
                            child: Text(
                              t(context, 'No messages yet. Say hello!'),
                              style: AppTextStyles.bodyMuted,
                            ),
                          );
                        }
                        return ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppDimens.screenPadding,
                            vertical: 12,
                          ),
                          itemCount: messages.length + _pendingImages.length,
                          itemBuilder: (context, i) {
                            if (i >= messages.length) {
                              final _PendingImage p =
                                  _pendingImages[i - messages.length];
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: ChatMessageRow(
                                  text: '',
                                  outgoing: true,
                                  localImageFile: p.file,
                                  uploadProgress: p.progress,
                                ),
                              );
                            }
                            final ChatMessage m = messages[i];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: ChatMessageRow(
                                text: m.text,
                                outgoing: m.outgoing,
                                showAvatar: i == 0 ||
                                    messages[i - 1].outgoing != m.outgoing,
                                avatar: RemoteUserAvatar(
                                  userId: _otherUserId,
                                  size: AppDimens.chatAvatarSize,
                                ),
                                imageUrl: m.isImage ? m.imageUrl : null,
                              ),
                            );
                          },
                        );
                      },
                    ),
            ),
            _ComposerBar(
              controller: _messageController,
              focusNode: _messageFocus,
              onSend: _send,
              onImageTap: _sendImage,
            ),
          ],
        ),
      ),
    );
  }
}

class _PendingImage {
  _PendingImage(this.file);

  final File file;
  double progress = 0;
}

class _ComposerBar extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onSend;
  final VoidCallback onImageTap;

  const _ComposerBar({
    required this.controller,
    required this.focusNode,
    required this.onSend,
    required this.onImageTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppDimens.screenPadding),
      child: Container(
        height: AppDimens.composerHeight,
        decoration: BoxDecoration(
          color: AppColors.chatBubbleIncoming,
          borderRadius: BorderRadius.circular(AppDimens.composerRadius),
        ),
        child: Row(
          children: [
            const SizedBox(width: 8),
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
                    color: AppColors.iconMuted,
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
                  hintStyle: AppTextStyles.chatHint,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
                style: AppTextStyles.chatMessage,
                onSubmitted: (_) => onSend(),
              ),
            ),
            Semantics(
              button: true,
              label: t(context, 'Send message'),
              child: InkWell(
                onTap: onSend,
                borderRadius: BorderRadius.circular(24),
                child: const SizedBox(
                  width: 48,
                  height: 48,
                  child: Center(
                    child: SizedBox(
                      width: AppDimens.sendButtonSize,
                      height: AppDimens.sendButtonSize,
                      child: CircleAvatar(
                        backgroundColor: AppColors.primary,
                        child: Icon(
                          Icons.send,
                          size: 11,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
          ],
        ),
      ),
    );
  }
}
