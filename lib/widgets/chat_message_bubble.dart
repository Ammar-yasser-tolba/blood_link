import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../core/theme/bl_colors.dart';
import '../core/theme/bl_theme.dart';
import '../core/utils/audio_pipeline.dart';
import '../services/voice_player.dart';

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

/// Voice-note bubble: play/pause button, thin progress bar and a
/// `m:ss` duration label. Playback goes through [VoicePlayerService] so
/// only one voice message plays at a time app-wide. [audioBytes] is used
/// directly when present (pending uploads); otherwise [audioBase64] is
/// decoded once.
class ChatVoiceBubble extends StatefulWidget {
  const ChatVoiceBubble({
    super.key,
    required this.id,
    this.audioBase64,
    this.audioBytes,
    this.durationMs,
    this.outgoing = false,
    this.sending = false,
    this.failed = false,
    this.onRetry,
  });

  /// Stable id used to track this bubble in [VoicePlayerService].
  final String id;
  final String? audioBase64;
  final Uint8List? audioBytes;
  final int? durationMs;
  final bool outgoing;

  /// Optimistic send in progress — shows a spinner instead of play.
  final bool sending;

  /// Send failed — shows an error badge; tap retries via [onRetry].
  final bool failed;
  final VoidCallback? onRetry;

  @override
  State<ChatVoiceBubble> createState() => _ChatVoiceBubbleState();
}

class _ChatVoiceBubbleState extends State<ChatVoiceBubble> {
  Uint8List? _bytes;

  @override
  void initState() {
    super.initState();
    _bytes = widget.audioBytes ??
        AudioPipeline.decodeBytes(widget.audioBase64);
  }

  Future<void> _toggle() async {
    final Uint8List? bytes = _bytes;
    if (bytes == null || widget.sending || widget.failed) return;
    await VoicePlayerService.instance.toggle(widget.id, bytes);
  }

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final Color fg = widget.outgoing ? c.onPrimary : c.ink;
    final Color accent = widget.outgoing ? c.onPrimary : c.crimson;
    final int totalMs = widget.durationMs ?? 0;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width * 0.66,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: widget.outgoing ? c.bubbleOutgoing : c.bubbleIncoming,
          borderRadius: BorderRadius.circular(BlTheme.radiusField),
        ),
        child: AnimatedBuilder(
          animation: Listenable.merge(<Listenable>[
            VoicePlayerService.instance.activeId,
            VoicePlayerService.instance.isPlaying,
            VoicePlayerService.instance.position,
          ]),
          builder: (BuildContext context, _) {
            final VoicePlayerService player = VoicePlayerService.instance;
            final bool active = player.activeId.value == widget.id;
            final bool playing = active && player.isPlaying.value;
            final Duration pos = active ? player.position.value : Duration.zero;
            final double progress = totalMs > 0
                ? (pos.inMilliseconds / totalMs).clamp(0.0, 1.0)
                : 0.0;
            final String label = playing || (active && pos > Duration.zero)
                ? '${AudioPipeline.formatDuration(pos.inMilliseconds)} / ${AudioPipeline.formatDuration(totalMs)}'
                : AudioPipeline.formatDuration(totalMs);
            return InkWell(
              borderRadius: BorderRadius.circular(BlTheme.radiusField),
              onTap: widget.failed
                  ? widget.onRetry
                  : (_bytes == null ? null : _toggle),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 4, vertical: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    if (widget.sending)
                      SizedBox(
                        width: 28,
                        height: 28,
                        child: Center(
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: accent,
                            ),
                          ),
                        ),
                      )
                    else if (widget.failed || _bytes == null)
                      Icon(Icons.error_outline, size: 24, color: accent)
                    else
                      Icon(
                        playing ? Icons.pause : Icons.play_arrow,
                        size: 26,
                        color: accent,
                      ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 56,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: LinearProgressIndicator(
                          value: widget.sending || widget.failed
                              ? null
                              : progress,
                          minHeight: 3,
                          backgroundColor: fg.withValues(alpha: 0.25),
                          valueColor: AlwaysStoppedAnimation<Color>(accent),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      label,
                      style: tt.bodySmall?.copyWith(color: fg),
                    ),
                  ],
                ),
              ),
            );
          },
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

  /// Voice-note payload (Firestore base64 data URI) and duration.
  final String? audioBase64;
  final Uint8List? audioBytes;
  final int? voiceDurationMs;

  /// Stable id used by [VoicePlayerService] to track the playing bubble.
  final String? voiceId;

  /// Voice-note send state for optimistic pending bubbles.
  final bool voiceSending;
  final bool voiceFailed;
  final VoidCallback? onVoiceRetry;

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
    this.audioBase64,
    this.audioBytes,
    this.voiceDurationMs,
    this.voiceId,
    this.voiceSending = false,
    this.voiceFailed = false,
    this.onVoiceRetry,
  });

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final bool isVoice = audioBase64 != null || audioBytes != null;
    final bool isImage = !isVoice &&
        (imageUrl != null ||
            imageBytes != null ||
            localImageFile != null);
    Widget bubble() => isVoice
        ? ChatVoiceBubble(
            id: voiceId ?? 'voice_${audioBase64?.length ?? 0}_${audioBytes?.length ?? 0}',
            audioBase64: audioBase64,
            audioBytes: audioBytes,
            durationMs: voiceDurationMs,
            outgoing: outgoing,
            sending: voiceSending,
            failed: voiceFailed,
            onRetry: onVoiceRetry,
          )
        : isImage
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
