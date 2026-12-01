import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:gal/gal.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../core/theme/bl_theme.dart';
import '../../../../core/utils/audio_pipeline.dart';
import '../../../../l10n/app_strings.dart';
import '../../../../features/chat/data/services/voice_player.dart';

/// Isolate entry point for `compute()` — top-level so it can run on a
/// worker isolate (base64 voice payloads reach ~1 MB).
Uint8List? _decodeVoicePayloadIsolate(String encoded) =>
    AudioPipeline.decodeBytes(encoded);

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

  /// Fetches [url] bytes over plain HTTP — used only for the gallery
  /// download fallback when the message carries a network URL instead
  /// of an inline base64 payload.
  static Future<Uint8List?> _fetchBytes(String url) async {
    HttpClient? client;
    try {
      client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 8);
      final HttpClientRequest req = await client.getUrl(Uri.parse(url));
      final HttpClientResponse res =
          await req.close().timeout(const Duration(seconds: 15));
      if (res.statusCode != HttpStatus.ok) return null;
      // Cap the download: an unbounded body could exhaust memory on a
      // hostile/huge URL (15 MB is far beyond any chat image).
      const int maxBytes = 15 * 1024 * 1024;
      final BytesBuilder bb = BytesBuilder(copy: false);
      int total = 0;
      await for (final List<int> chunk in res) {
        total += chunk.length;
        if (total > maxBytes) return null;
        bb.add(chunk);
      }
      return bb.takeBytes();
    } catch (_) {
      return null;
    } finally {
      client?.close(force: true);
    }
  }

  /// Saves the image to the device gallery. Source order: decoded
  /// base64 bytes -> pending local file -> network URL. The viewer is a
  /// full-screen dialog, so feedback snackbars are shown on the dialog's
  /// own Scaffold (visible above the image).
  Future<void> _download(BuildContext dialogContext) async {
    Uint8List? bytes = imageBytes;
    if (bytes == null && localFile != null) {
      try {
        bytes = await localFile!.readAsBytes();
      } catch (_) {
        bytes = null;
      }
    }
    if ((bytes == null || bytes.isEmpty) &&
        imageUrl != null &&
        imageUrl!.isNotEmpty) {
      bytes = await _fetchBytes(imageUrl!);
    }
    if (!dialogContext.mounted) return;
    final ScaffoldMessengerState messenger =
        ScaffoldMessenger.of(dialogContext);
    if (bytes == null || bytes.isEmpty) {
      messenger.showSnackBar(SnackBar(
        content: Text(t(dialogContext, 'Could not save image')),
      ));
      return;
    }
    try {
      // Gallery apps need an extension to decode the payload — sniff the
      // magic bytes instead of trusting the URL: a .webp/.jpeg/data-URI
      // image named .jpg could fail to decode on save.
      String ext = 'jpg';
      if (bytes.length > 3 &&
          bytes[0] == 0x89 &&
          bytes[1] == 0x50 &&
          bytes[2] == 0x4E &&
          bytes[3] == 0x47) {
        ext = 'png';
      } else if (bytes.length > 11 &&
          bytes[0] == 0x52 &&
          bytes[1] == 0x49 &&
          bytes[2] == 0x46 &&
          bytes[3] == 0x46 &&
          bytes[8] == 0x57 &&
          bytes[9] == 0x45 &&
          bytes[10] == 0x42 &&
          bytes[11] == 0x50) {
        ext = 'webp';
      }
      await Gal.putImageBytes(
        bytes,
        name:
            'blood_link_${DateTime.now().millisecondsSinceEpoch}.$ext',
      );
      if (!dialogContext.mounted) return;
      messenger.showSnackBar(SnackBar(
        content: Text(t(dialogContext, 'Saved to gallery')),
      ));
    } catch (e) {
      debugPrint('gallery save failed: $e');
      if (!dialogContext.mounted) return;
      messenger.showSnackBar(SnackBar(
        content: Text(t(dialogContext, 'Could not save image')),
      ));
    }
  }

  void _openFullScreen(BuildContext context) {
    final BlColors c = context.bl;
    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) => Dialog(
        backgroundColor: c.overlay,
        insetPadding: EdgeInsets.zero,
        // Scaffold inside the dialog so snackbars (save feedback) render
        // above the full-screen image instead of behind the barrier.
        child: Scaffold(
          backgroundColor: c.overlay,
          body: Stack(
          children: [
            InteractiveViewer(
              child: Center(
                child: localFile != null
                    ? Image.file(localFile!,
                        fit: BoxFit.contain, gaplessPlayback: true)
                    : imageBytes != null
                        ? Image.memory(imageBytes!,
                            fit: BoxFit.contain, gaplessPlayback: true)
                        : Image.network(
                        imageUrl ?? '',
                        fit: BoxFit.contain,
                        gaplessPlayback: true,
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
              start: 12,
              child: IconButton(
                icon: Icon(Icons.download, color: c.onOverlay),
                tooltip: t(dialogContext, 'Download'),
                onPressed: () => _download(dialogContext),
              ),
            ),
            PositionedDirectional(
              top: 12,
              end: 12,
              child: IconButton(
                icon: Icon(Icons.close, color: c.onOverlay),
                tooltip: t(dialogContext, 'Close'),
                onPressed: () => Navigator.of(dialogContext).pop(),
              ),
            ),
          ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    // cacheWidth/Height decode at ~2x the 200x140 bubble — without them
    // every thumbnail kept a full-resolution bitmap in memory.
    final Widget image = localFile != null
        ? Image.file(localFile!,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            cacheWidth: 400,
            cacheHeight: 280)
        : imageBytes != null
            ? Image.memory(imageBytes!,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                cacheWidth: 400,
                cacheHeight: 280)
            : Image.network(
            imageUrl ?? '',
            fit: BoxFit.cover,
            gaplessPlayback: true,
            cacheWidth: 400,
            cacheHeight: 280,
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
    _decode();
  }

  @override
  void didUpdateWidget(ChatVoiceBubble oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The bubble is reused for a different message on list recycling —
    // re-decode or it would keep playing the PREVIOUS clip's audio.
    if (oldWidget.audioBase64 != widget.audioBase64 ||
        oldWidget.audioBytes != widget.audioBytes ||
        oldWidget.id != widget.id) {
      _decode();
    }
  }

  Future<void> _decode() async {
    final Uint8List? provided = widget.audioBytes;
    if (provided != null) {
      _bytes = provided;
      return;
    }
    final String? encoded = widget.audioBase64;
    if (encoded == null || encoded.isEmpty) {
      _bytes = null;
      return;
    }
    // base64Decode of a ~1 MB payload on the UI isolate janks scrolling —
    // decode on a worker isolate (same pattern as the screen prefetch).
    final Uint8List? decoded =
        await compute(_decodeVoicePayloadIsolate, encoded);
    if (!mounted || widget.audioBase64 != encoded) return;
    setState(() => _bytes = decoded);
  }

  Future<void> _toggle() async {
    final Uint8List? bytes = _bytes;
    if (bytes == null || widget.sending || widget.failed) return;
    try {
      await VoicePlayerService.instance.toggle(widget.id, bytes);
    } catch (_) {
      // VoicePlayerService already resets its state on failure — this
      // catch is a last-resort guard so a corrupt clip can never surface
      // as an unhandled async error.
    }
  }

  /// The bubble row for a given playback state. Extracted so the outer
  /// builder can keep inactive bubbles cheap: only the ACTIVE bubble
  /// subscribes to the position ticker (T9).
  Widget _bubbleRow(
    BuildContext context, {
    required bool active,
    required bool playing,
    required Duration pos,
  }) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final Color fg = widget.outgoing ? c.onPrimary : c.ink;
    final Color accent = widget.outgoing ? c.onPrimary : c.crimson;
    final int totalMs = widget.durationMs ?? 0;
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
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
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
  }

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final VoicePlayerService player = VoicePlayerService.instance;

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
        // T9: rebuild on active-id / play-state changes only. The
        // position ticker is subscribed by the ONE active bubble via the
        // nested ValueListenableBuilder — every other visible voice
        // bubble stays static instead of rebuilding on each tick.
        child: AnimatedBuilder(
          animation: Listenable.merge(<Listenable>[
            player.activeId,
            player.isPlaying,
          ]),
          builder: (BuildContext context, _) {
            final bool active = player.activeId.value == widget.id;
            final bool playing = active && player.isPlaying.value;
            if (!active) {
              return _bubbleRow(
                context,
                active: false,
                playing: false,
                pos: Duration.zero,
              );
            }
            return ValueListenableBuilder<Duration>(
              valueListenable: player.position,
              builder: (BuildContext context, Duration pos, _) =>
                  _bubbleRow(
                context,
                active: true,
                playing: playing,
                pos: pos,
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
  /// Required: two voice notes with equal byte length used to collide on
  /// the old length-based fallback id (T11).
  final String voiceId;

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
    required this.voiceId,
    this.voiceSending = false,
    this.voiceFailed = false,
    this.onVoiceRetry,
  });

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final bool isVoice = audioBase64 != null || audioBytes != null;
    // imageUrl must be non-EMPTY — '' used to reach Image.network('')
    // and render a broken-image icon instead of falling back to text.
    final bool isImage = !isVoice &&
        ((imageUrl?.isNotEmpty ?? false) ||
            imageBytes != null ||
            localImageFile != null);
    Widget bubble() => isVoice
        ? ChatVoiceBubble(
            id: voiceId,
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
          // Voice bubbles carry no `text`, so the old
          // `text.isNotEmpty || isImage` check hid the sent tick on
          // every outgoing voice note. Show it once the note is
          // actually sent (pending/failed bubbles show their own
          // spinner/error state inside ChatVoiceBubble).
          ] else if (text.isNotEmpty ||
              isImage ||
              (isVoice && !voiceSending && !voiceFailed)) ...[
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
