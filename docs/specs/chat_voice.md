# Chat voice messages — spec

Voice notes in 1:1 chat (and org chats). No dedicated design image; the
bubble reuses the existing chat bubble chrome (radius, outgoing/incoming
colours) with a play control, progress bar and duration label.

## Message shape (Firestore, create-time only)

```
messages/{id}:
  type: 'voice'
  audioBase64: 'data:audio/mp4;base64,<…>'   // full payload at CREATE
  durationMs: int
  senderId, createdAt
```

`conversations.lastMessage = 'Voice message'`,
`lastMessageType = 'voice'` → Inbox shows the localized "Voice message"
label (same pattern as `Photo` for images).

Rules note: message UPDATE allows only `deletedFor`, so the entire
payload must be written at create — nothing may be patched in later.

## Limits

- Hard auto-stop at **60 s** (`AudioPipeline.maxDurationSeconds`), driven
  by a 200 ms ticker in `chat_screen.dart`.
- Encoder: AAC-LC (`AudioEncoder.aacLc`), 32 kbps mono 44.1 kHz → a full
  60 s note is ~240 KB raw, under the 300 KB target.
- Hard fail above **700 KB raw** (~933 KB base64) with a localized
  "record a shorter one" snackbar — same spirit as `ImageTooLargeException`.
- Base64 decode cap mirrors the limit so oversized/corrupt docs render
  as an error icon instead of decoding garbage.

## Permissions

- Android: `RECORD_AUDIO` in the manifest + runtime
  `Permission.microphone.request()` before the first recording
  (permission_handler). `minSdk` needed ≥ 23 for `record`; the app's
  `flutter.minSdkVersion` resolves to 24 on Flutter 3.47, and
  `compileSdk` was raised to 37 for `permission_handler_android` 14.x.
- iOS: `NSMicrophoneUsageDescription` in `Info.plist`.

## States / UX

- Composer idle → mic icon beside the image icon.
- Recording → `_RecordingBar` replaces the composer: red record dot,
  "Recording" label, live `m:ss` timer, cancel (discard temp file) and
  send (stop + send) buttons.
- Send → `_PendingVoice` optimistic bubble (spinner → failed/retry),
  same pattern as `_PendingImage`. Pending bubbles and stream messages
  are merged by send time so ordering is preserved when a text is sent
  right after a voice.
- Bubble → `ChatVoiceBubble`: play/pause icon, 3 px progress bar,
  `elapsed / total` while playing, `m:ss` total otherwise. Sending shows
  a spinner; failed shows an error icon with retry; undecodable payload
  shows an error icon.

## Playback

`VoicePlayerService` (lib/services/voice_player.dart) — app-wide single
`AudioPlayer` (audioplayers 6.x). Source = decoded base64 bytes via
`BytesSource(mimeType: 'audio/mp4')` — no temp files, no Storage.
Starting another bubble stops the previous one; only one voice plays at
a time. `ChatScreen.dispose` stops playback when leaving the screen.

## Image download (viewer)

Tapping an image bubble opens the existing fullscreen viewer, which now
has a Download icon in its chrome (top-start; close stays top-end).
Source order: decoded `imageBase64` → pending local file → `imageUrl`
fetched via `HttpClient`. Saved with `gal` (`putImageBytes`), which
requests permission itself. Feedback snackbars render on a Scaffold
inside the dialog so they are visible above the full-screen image:
"Saved to gallery" / "Could not save image" (localized EN+AR).

Permissions: Android `WRITE_EXTERNAL_STORAGE` `maxSdkVersion=29`
(MediaStore on 10+); iOS `NSPhotoLibraryAddUsageDescription`.
