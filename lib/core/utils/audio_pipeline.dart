import 'dart:convert';
import 'dart:typed_data';

/// Voice-note pipeline: recorded AAC/m4a bytes -> base64 data URI stored
/// inside the Firestore message doc. Same approach as [ImagePipeline] —
/// Firebase Storage is not provisioned on the Spark plan, so the full
/// payload is written at message CREATE time (rules allow no later
/// payload update).
///
/// Size discipline: the recorder targets ~32 kbps AAC so a full 60 s
/// note lands around 240 KB raw. [hardLimitBytes] refuses anything
/// larger — base64 inflates ~4/3, so 700 KB raw ≈ 956 K chars incl. the
/// data-URI prefix, kept under the rules' 1,000,000-char
/// `audioBase64` cap (itself under the 1 MiB Firestore doc limit).
class AudioPipeline {
  AudioPipeline._();

  /// Hard auto-stop for a recording, in seconds.
  static const int maxDurationSeconds = 60;

  /// Soft target for a max-length note at the chosen encoder bitrate.
  static const int targetBytes = 300 * 1024;

  /// Raw-file hard cap; sends above this are refused with a re-record
  /// prompt (same spirit as [ImageTooLargeException]). Sized so the
  /// base64 payload + data-URI prefix stays under the rules'
  /// 800,000-char `audioBase64` cap — a larger recording could never be
  /// sent (sendVoiceMessage rejects it with no specific error).
  static const int hardLimitBytes = 585 * 1024;

  /// Data-URI encoding stored in `audioBase64` on the message doc.
  static String toBase64(Uint8List bytes) =>
      'data:audio/mp4;base64,${base64Encode(bytes)}';

  /// Strips the `data:` prefix when present; returns raw base64.
  static String _payload(String stored) => stored.startsWith('data:')
      ? stored.substring(stored.indexOf(',') + 1)
      : stored;

  /// Decodes a stored `audioBase64` value back to bytes, or null when
  /// missing/malformed/oversized.
  static Uint8List? decodeBytes(String? stored) {
    if (stored == null || stored.isEmpty) return null;
    try {
      final String payload = _payload(stored);
      // ~799 K base64 chars is the theoretical max for hardLimitBytes
      // (incl. the data-URI prefix); a small margin covers overhead.
      if (payload.length > (hardLimitBytes * 4 / 3).ceil() + 1024) {
        return null;
      }
      return base64Decode(payload);
    } catch (_) {
      return null;
    }
  }

  /// Formats milliseconds as `m:ss` for bubble labels and the recorder.
  static String formatDuration(int ms) {
    // Negative input (clock skew / corrupt durationMs) would render
    // '-1:59'-style labels — clamp to zero.
    final int total = ms <= 0 ? 0 : (ms / 1000).round();
    final int m = total ~/ 60;
    final int s = total % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }
}

class VoiceTooLargeException implements Exception {
  const VoiceTooLargeException();
}
