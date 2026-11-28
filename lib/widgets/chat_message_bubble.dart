import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_dimens.dart';
import '../core/app_text_styles.dart';

/// A single chat bubble with the design's 12 px radius and 50 px minimum
/// height. UI only — no tap action is visible in the source design.
class ChatMessageBubble extends StatelessWidget {
  final String text;
  final bool outgoing;

  const ChatMessageBubble({
    super.key,
    required this.text,
    this.outgoing = false,
  });

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: AppDimens.chatBubbleMaxWidth),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
        decoration: BoxDecoration(
          color: outgoing
              ? AppColors.chatBubbleOutgoing
              : AppColors.chatBubbleIncoming,
          borderRadius: BorderRadius.circular(AppDimens.chatBubbleRadius),
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: outgoing
              ? AppTextStyles.chatMessageOutgoing
              : AppTextStyles.chatMessage,
        ),
      ),
    );
  }
}

/// Aligns a bubble and reserves the 40 px avatar column used by incoming
/// messages. [showAvatar] is false for consecutive messages, but the column is
/// still reserved so the bubble keeps the same x position.
class ChatMessageRow extends StatelessWidget {
  final String text;
  final bool outgoing;
  final bool showAvatar;

  /// Optional avatar widget for incoming messages; defaults to the grey
  /// person placeholder.
  final Widget? avatar;

  const ChatMessageRow({
    super.key,
    required this.text,
    this.outgoing = false,
    this.showAvatar = true,
    this.avatar,
  });

  @override
  Widget build(BuildContext context) {
    if (outgoing) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [ChatMessageBubble(text: text, outgoing: true)],
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: AppDimens.chatAvatarSize,
          height: AppDimens.chatAvatarSize,
          child: showAvatar
              ? (avatar ??
                  Semantics(
                    label: 'Contact photo placeholder',
                    child: CircleAvatar(
                      radius: AppDimens.chatAvatarSize / 2,
                      backgroundColor: AppColors.avatarPlaceholderBackground,
                      child: const Icon(
                        Icons.person_outline,
                        size: 20,
                        color: AppColors.hint,
                      ),
                    ),
                  ))
              : null,
        ),
        const SizedBox(width: AppDimens.chatAvatarGap),
        Flexible(child: ChatMessageBubble(text: text)),
      ],
    );
  }
}
