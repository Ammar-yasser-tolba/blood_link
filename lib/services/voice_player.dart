import 'dart:async';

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
    // Request transient audio focus (Android) / duck-others (iOS) so a
    // phone call or another app taking audio focus pauses playback
    // instead of leaving the bubble stuck in "playing". Best-effort.
    unawaited(_player
        .setAudioContext(
          AudioContext(
            android: const AudioContextAndroid(
              audioFocus: AndroidAudioFocus.gainTransient,
            ),
            iOS: AudioContextIOS(
              options: const {
                AVAudioSessionOptions.duckOthers,
              },
            ),
          ),
        )
        .catchError((Object e) {
      debugPrint('voice player audio context failed: $e');
    }));
    _player.onPlayerStateChanged.listen((PlayerState s) {
      isPlaying.value = s == PlayerState.playing;
      if (s == PlayerState.completed) {
        activeId.value = null;
        position.value = Duration.zero;
      } else if ((s == PlayerState.paused || s == PlayerState.stopped) &&
          activeId.value != null &&
          !_pausedByUser) {
        // Interrupted by the system (call, focus loss): return the
        // bubble to the idle play icon instead of a stuck pause state.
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

  /// True only while the USER paused playback — a pause/stop state
  /// change without this flag is a system interruption.
  bool _pausedByUser = false;

  /// Id of the message currently loaded in the player (null = idle).
  final ValueNotifier<String?> activeId = ValueNotifier<String?>(null);

  /// Whether the active message is currently playing (vs paused).
  final ValueNotifier<bool> isPlaying = ValueNotifier<bool>(false);

  /// Playback position of the active message.
  final ValueNotifier<Duration> position = ValueNotifier<Duration>(
    Duration.zero,
  );

  /// Monotonic token: rapid taps on different bubbles launch overlapping
  /// stop/play futures — only the LATEST request may touch player state,
  /// otherwise an older play() landing last hijacks the UI/audio pair.
  int _playSeq = 0;

  /// Plays [bytes] for [messageId], or toggles pause/resume when the
  /// same message is already loaded. Any other message is stopped first.
  /// Player calls are wrapped: a failure resets the UI state instead of
  /// leaving a bubble stuck in "playing".
  Future<void> toggle(String messageId, Uint8List bytes) async {
    if (activeId.value == messageId) {
      try {
        if (isPlaying.value) {
          _pausedByUser = true;
          await _player.pause();
        } else {
          _pausedByUser = false;
          await _player.resume();
        }
        return;
      } catch (e) {
        debugPrint('voice toggle failed: $e');
        // Fall through: reset and play fresh — resume() on a player
        // with nothing loaded used to be a silent no-op.
      }
    }
    await _play(messageId, bytes);
  }

  Future<void> _play(String messageId, Uint8List bytes) async {
    final int seq = ++_playSeq;
    _pausedByUser = false;
    try {
      await _player.stop();
      if (seq != _playSeq) return; // superseded by a newer tap
      position.value = Duration.zero;
      activeId.value = messageId;
      isPlaying.value = false;
      await _player.play(
        BytesSource(bytes, mimeType: 'audio/mp4'),
      );
      if (seq != _playSeq) {
        // A newer request started while play() was in flight — undo the
        // UI claim so it doesn't sit on the wrong bubble.
        activeId.value = null;
        isPlaying.value = false;
        position.value = Duration.zero;
      }
    } catch (e) {
      debugPrint('voice play failed: $e');
      // Only reset UI if THIS play is still the current one — a stale
      // failure must not clear the state of a newer tap whose audio is
      // actually playing.
      if (seq == _playSeq) {
        activeId.value = null;
        isPlaying.value = false;
        position.value = Duration.zero;
      }
    }
  }

  /// Stops playback and clears the active message.
  Future<void> stop() async {
    _playSeq++; // invalidate any in-flight _play before clearing state
    _pausedByUser = false;
    await _player.stop();
    activeId.value = null;
    isPlaying.value = false;
    position.value = Duration.zero;
  }

  /// Releases the underlying player. The service is app-lifetime, so this
  /// is only for completeness/tests — chat screens call [stop] instead.
  Future<void> dispose() => _player.dispose();
}
