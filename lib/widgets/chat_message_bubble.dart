import 'dart:io';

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

/// Image bubble: capped width, rounded corners, tap opens a full-screen
/// viewer. [localFile]+[progress] render an optimistic pending upload.
class ChatImageBubble extends StatelessWidget {
  const ChatImageBubble({
    super.key,
    this.imageUrl,
    this.localFile,
    this.progress,
    this.outgoing = false,
  });

  final String? imageUrl;
  final File? localFile;
  final double? progress;
  final bool outgoing;

  void _openFullScreen(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: EdgeInsets.zero,
        child: Stack(
          children: [
            InteractiveViewer(
              child: Center(
                child: localFile != null
                    ? Image.file(localFile!, fit: BoxFit.contain)
                    : Image.network(
                        imageUrl ?? '',
                        fit: BoxFit.contain,
                        loadingBuilder:
                            (context, child, loadingProgress) =>
                                loadingProgress == null
                                    ? child
                                    : const Center(
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                        ),
                                      ),
                        errorBuilder: (_, _, _) => const Center(
                          child: Icon(Icons.broken_image,
                              color: Colors.white54, size: 48),
                        ),
                      ),
              ),
            ),
            PositionedDirectional(
              top: 12,
              end: 12,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () => Navigator.of(dialogContext).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget image = localFile != null
        ? Image.file(localFile!, fit: BoxFit.cover)
        : Image.network(
            imageUrl ?? '',
            fit: BoxFit.cover,
            loadingBuilder: (context, child, loadingProgress) =>
                loadingProgress == null
                    ? child
                    : Container(
                        width: 200,
                        height: 140,
                        color: AppColors.chatBubbleIncoming,
                        child: const Center(
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
            errorBuilder: (_, _, _) => Container(
              width: 200,
              height: 140,
              color: AppColors.chatBubbleIncoming,
              child: const Icon(Icons.broken_image, color: AppColors.hint),
            ),
          );

    return ConstrainedBox(
      constraints: const BoxConstraints(
        maxWidth: AppDimens.chatBubbleMaxWidth,
      ),
      child: InkWell(
        onTap: () => _openFullScreen(context),
        borderRadius: BorderRadius.circular(AppDimens.chatBubbleRadius),
        child: ClipRRect(
          borderRadius:
              BorderRadius.circular(AppDimens.chatBubbleRadius),
          child: Stack(
            alignment: Alignment.center,
            children: [
              image,
              if (progress != null)
                Container(
                  color: Colors.black38,
                  child: SizedBox(
                    width: 120,
                    height: 90,
                    child: Center(
                      child: CircularProgressIndicator(
                        value: progress,
                        color: Colors.white,
                        backgroundColor: Colors.white24,
                      ),
                    ),
                  ),
                ),
            ],
          ),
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

  /// When set the row renders an image bubble instead of a text bubble.
  final String? imageUrl;
  final File? localImageFile;
  final double? uploadProgress;

  const ChatMessageRow({
    super.key,
    required this.text,
    this.outgoing = false,
    this.showAvatar = true,
    this.avatar,
    this.imageUrl,
    this.localImageFile,
    this.uploadProgress,
  });

  @override
  Widget build(BuildContext context) {
    final bool isImage =
        imageUrl != null || localImageFile != null;
    Widget bubble() => isImage
        ? ChatImageBubble(
            imageUrl: imageUrl,
            localFile: localImageFile,
            progress: uploadProgress,
            outgoing: outgoing,
          )
        : ChatMessageBubble(
            text: text,
            outgoing: outgoing,
          );

    if (outgoing) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [bubble()],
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
        Flexible(child: bubble()),
      ],
    );
  }
}
