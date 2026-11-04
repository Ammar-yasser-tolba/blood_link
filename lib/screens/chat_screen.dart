import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_dimens.dart';
import '../core/app_text_styles.dart';
import '../navigation/app_flow.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/chat_message_bubble.dart';

/// Chat screen rebuilt from docs/specs/36_chat.md.
///
/// UI only: the composer owns its controllers but performs no send/validation
/// logic. [onBack] is wired in the navigation phase.
class ChatScreen extends StatefulWidget {
  final VoidCallback? onBack;

  const ChatScreen({super.key, this.onBack});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final FocusNode _messageFocus = FocusNode();

  static const String _repeatedMessage = 'Sunt in culpa qui Officia deserunt';

  @override
  void dispose() {
    _messageController.dispose();
    _messageFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            AuthTopBar(
              title: 'Cameron Williamson',
              titleStyle: AppTextStyles.listSectionTitle.copyWith(color: Colors.black),
              showDivider: false,
              onBack: widget.onBack ?? () {
                Navigator.of(context).maybePop();
              },
            ),
            Expanded(
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimens.screenPadding,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: const [
                      SizedBox(height: 36),
                      ChatMessageRow(
                        text: 'Hi, Kmn acn?',
                        showAvatar: false,
                      ),
                      SizedBox(height: 26),
                      ChatMessageRow(text: _repeatedMessage),
                      SizedBox(height: 42),
                      ChatMessageRow(text: _repeatedMessage, outgoing: true),
                      SizedBox(height: 30),
                      ChatMessageRow(text: _repeatedMessage, outgoing: true),
                      SizedBox(height: 42),
                      ChatMessageRow(text: _repeatedMessage),
                      SizedBox(height: AppDimens.xl),
                    ],
                  ),
                ),
              ),
            ),
            _ComposerBar(
              controller: _messageController,
              focusNode: _messageFocus,
              onSend: () {
                // TODO(backend): remove when Firebase is added
                AppFlow.goNext(context, currentIndex: AppFlow.chatIndex);
              },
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

  const _ComposerBar({
    required this.controller,
    required this.focusNode,
    required this.onSend,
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
            const SizedBox(width: 14),
            Expanded(
              child: TextField(
                controller: controller,
                focusNode: focusNode,
                textInputAction: TextInputAction.send,
                keyboardType: TextInputType.text,
                decoration: const InputDecoration(
                  hintText: 'Type Message',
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
              label: 'Send message',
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
