import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../core/theme/bl_colors.dart';
import '../core/theme/bl_theme.dart';

/// A single chat bubble sized to its text with the design's 12 px radius.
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
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width * 0.66,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: outgoing ? c.bubbleOutgoing : c.bubbleIncoming,
          borderRadius: BorderRadius.circular(BlTheme.radiusField),
        ),
        child: Text(
          text,
          style: tt.bodyMedium?.copyWith(
            color: outgoing ? c.onPrimary : c.ink,
          ),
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
    this.imageBytes,
    this.localFile,
    this.progress,
    this.outgoing = false,
    this.failed = false,
    this.onRetry,
  });

  final String? imageUrl;

  /// In-memory image (Firestore base64 decode) — takes precedence over
  /// [imageUrl] when both are absent/present mix is handled by caller.
  final Uint8List? imageBytes;
  final File? localFile;
  final double? progress;
  final bool outgoing;

  /// Upload failed — shows an error badge; tap retries via [onRetry].
  final bool failed;
  final VoidCallback? onRetry;

  void _openFullScreen(BuildContext context) {
    final BlColors c = context.bl;
    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) => Dialog(
        backgroundColor: c.overlay,
        insetPadding: EdgeInsets.zero,
        child: Stack(
          children: [
            InteractiveViewer(
              child: Center(
                child: localFile != null
                    ? Image.file(localFile!, fit: BoxFit.contain)
                    : imageBytes != null
                        ? Image.memory(imageBytes!, fit: BoxFit.contain)
                        : Image.network(
                        imageUrl ?? '',
                        fit: BoxFit.contain,
                        loadingBuilder:
                            (context, child, loadingProgress) =>
                                loadingProgress == null
                                    ? child
                                    : Center(
                                        child: CircularProgressIndicator(
                                          color: c.onOverlay,
                                        ),
                                      ),
                        errorBuilder: (_, _, _) => Center(
                          child: Icon(Icons.broken_image,
                              color: c.onOverlay.withValues(alpha: 0.7),
                              size: 48),
                        ),
                      ),
              ),
            ),
            PositionedDirectional(
              top: 12,
              end: 12,
              child: IconButton(
                icon: Icon(Icons.close, color: c.onOverlay),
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
    final BlColors c = context.bl;
    final Widget image = localFile != null
        ? Image.file(localFile!, fit: BoxFit.cover)
        : imageBytes != null
            ? Image.memory(imageBytes!, fit: BoxFit.cover)
            : Image.network(
            imageUrl ?? '',
            fit: BoxFit.cover,
            loadingBuilder: (context, child, loadingProgress) =>
                loadingProgress == null
                    ? child
                    : Container(
                        width: 200,
                        height: 140,
                        color: c.bubbleIncoming,
                        child: const Center(
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
            errorBuilder: (_, _, _) => Container(
              width: 200,
              height: 140,
              color: c.bubbleIncoming,
              child: Icon(Icons.broken_image, color: c.hint),
            ),
          );

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width * 0.66,
      ),
      child: InkWell(
        onTap: failed ? onRetry : () => _openFullScreen(context),
        borderRadius: BorderRadius.circular(BlTheme.radiusField),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(BlTheme.radiusField),
          child: Stack(
            alignment: Alignment.center,
            children: [
              image,
              if (progress != null)
                Container(
                  color: c.scrim,
                  child: SizedBox(
                    width: 120,
                    height: 90,
                    child: Center(
                      child: CircularProgressIndicator(
                        value: progress,
                        color: c.onOverlay,
                        backgroundColor: c.onOverlay.withValues(alpha: 0.24),
                      ),
                    ),
                  ),
                ),
              if (failed)
                Container(
                  color: c.scrim,
                  child: Icon(Icons.error_outline,
                      color: c.onOverlay, size: 36),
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
  final Uint8List? imageBytes;
  final File? localImageFile;
  final double? uploadProgress;

  /// Read receipt for outgoing messages: true shows a double check.
  final bool isRead;

  /// Long-press menu (e.g. "Delete for me").
  final VoidCallback? onLongPress;

  /// Pending-image failure state (chat composer uploads).
  final bool imageFailed;
  final VoidCallback? onImageRetry;

  const ChatMessageRow({
    super.key,
    required this.text,
    this.outgoing = false,
    this.showAvatar = true,
    this.avatar,
    this.imageUrl,
    this.imageBytes,
    this.localImageFile,
    this.uploadProgress,
    this.isRead = false,
    this.onLongPress,
    this.imageFailed = false,
    this.onImageRetry,
  });

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final bool isImage =
        imageUrl != null || imageBytes != null || localImageFile != null;
    Widget bubble() => isImage
        ? ChatImageBubble(
            imageUrl: imageUrl,
            imageBytes: imageBytes,
            localFile: localImageFile,
            progress: uploadProgress,
            outgoing: outgoing,
            failed: imageFailed,
            onRetry: onImageRetry,
          )
        : ChatMessageBubble(
            text: text,
            outgoing: outgoing,
          );

    final Widget tappable = onLongPress == null
        ? bubble()
        : GestureDetector(onLongPress: onLongPress, child: bubble());

    if (outgoing) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          tappable,
          if (isRead) ...[
            const SizedBox(width: 4),
            Icon(Icons.done_all, size: 14, color: c.crimson),
          ] else if (text.isNotEmpty || isImage) ...[
            const SizedBox(width: 4),
            Icon(Icons.done, size: 14, color: c.hint),
          ],
        ],
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 40,
          height: 40,
          child: showAvatar
              ? (avatar ??
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: c.avatarFallback,
                    child: Icon(
                      Icons.person_outline,
                      size: 20,
                      color: c.hint,
                    ),
                  ))
              : null,
        ),
        const SizedBox(width: 12),
        Flexible(child: bubble()),
      ],
    );
  }
}
