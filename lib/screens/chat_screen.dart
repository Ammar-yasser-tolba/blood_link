import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_dimens.dart';
import '../core/app_text_styles.dart';
import '../services/chat_service.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/chat_message_bubble.dart';
import '../l10n/app_strings.dart';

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

  /// Bubble spacing preserved from the original layout.
  static const List<double> _gaps = <double>[36, 26, 42, 30, 42];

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
                    children: [
                      for (int i = 0; i < ChatService.sampleMessages.length; i++)
                        ...[
                          SizedBox(height: _gaps[i]),
                          ChatMessageRow(
                            text: ChatService.sampleMessages[i].text,
                            outgoing: ChatService.sampleMessages[i].outgoing,
                            showAvatar: i != 0,
                          ),
                        ],
                      const SizedBox(height: AppDimens.xl),
                    ],
                  ),
                ),
              ),
            ),
            _ComposerBar(
              controller: _messageController,
              focusNode: _messageFocus,
              onSend: () {
                // TODO(backend): sending a message needs Firebase; the flow
                // has no screen after Chat, so this stays a placeholder.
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
