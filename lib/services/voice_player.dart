import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// App-wide single audio player for chat voice notes.
///
/// Guarantees only ONE voice message plays at a time: starting playback
/// for another bubble stops the current one, and [stop] is called when
/// the chat screen is disposed. Playback source is the decoded base64
/// bytes via [BytesSource] — no temp files, no Storage.
class VoicePlayerService {
  VoicePlayerService._() {
    _player.onPlayerStateChanged.listen((PlayerState s) {
      isPlaying.value = s == PlayerState.playing;
      if (s == PlayerState.completed) {
        activeId.value = null;
        position.value = Duration.zero;
      }
    });
    _player.onPlayerComplete.listen((_) {
      activeId.value = null;
      position.value = Duration.zero;
    });
    _player.onPositionChanged.listen((Duration p) => position.value = p);
  }

  static final VoicePlayerService instance = VoicePlayerService._();

  final AudioPlayer _player = AudioPlayer();

  /// Id of the message currently loaded in the player (null = idle).
  final ValueNotifier<String?> activeId = ValueNotifier<String?>(null);

  /// Whether the active message is currently playing (vs paused).
  final ValueNotifier<bool> isPlaying = ValueNotifier<bool>(false);

  /// Playback position of the active message.
  final ValueNotifier<Duration> position = ValueNotifier<Duration>(
    Duration.zero,
  );

  /// Plays [bytes] for [messageId], or toggles pause/resume when the
  /// same message is already loaded. Any other message is stopped first.
  Future<void> toggle(String messageId, Uint8List bytes) async {
    if (activeId.value == messageId) {
      if (isPlaying.value) {
        await _player.pause();
      } else {
        await _player.resume();
      }
      return;
    }
    await _player.stop();
    position.value = Duration.zero;
    activeId.value = messageId;
    isPlaying.value = false;
    await _player.play(
      BytesSource(bytes, mimeType: 'audio/mp4'),
    );
  }

  /// Stops playback and clears the active message.
  Future<void> stop() async {
    await _player.stop();
    activeId.value = null;
    isPlaying.value = false;
    position.value = Duration.zero;
  }

  /// Releases the underlying player. The service is app-lifetime, so this
  /// is only for completeness/tests — chat screens call [stop] instead.
  Future<void> dispose() => _player.dispose();
}
