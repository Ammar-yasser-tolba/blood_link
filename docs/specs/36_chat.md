# Chat — design spec

Source image: `Screens/36_Chat.png` (375 × 812 logical px, iPhone X frame).
Screen name: **Chat**. Code file: `lib/screens/chat_screen.dart`.

> Measurement note: vision input is unavailable on `opencode/big-pickle`. This image was read once with Windows OCR (text + word boxes) and sampled with `System.Drawing` (colours, edges, radii). Values below are measured from the 375×812 screenshot; font metrics are inferred from OCR ink boxes and marked approximate.

## Global
- Background: pure white `#FFFFFF`.
- LTR layout. SafeArea top/bottom; conversation area scrolls (`SingleChildScrollView`) so the keyboard cannot clip bubbles.
- Horizontal screen padding: 20 px for header and input bar; bubbles use 22 px side margins.
- System sans-serif (SF Pro in the iOS capture); no custom font identifiable → project default (Roboto/system).
- Status bar (`9:41`, signal/Wi-Fi/battery) is OS-drawn and not rebuilt.

## Header
- Back chevron: dark `#191C1F`, visible x32–40 / y68–88; use existing `ArrowBack.svg` 24 × 24 with a 48 × 48 hit target and `Semantics(label: 'Back')`.
- Title: `Cameron Williamson`, centered, ink x100–275 / y73–88. Estimated 18 px, weight 600, `#000000`.
- No divider under the header.

## Message list
Five bubbles, all 50 px tall with ~12 px corner radius. No timestamps or read receipts are visible.

1. Incoming (left), fill `#F5F5F8`, box x74–178 / y136–186 (104 × 50). Text `Hi, Kmn acn?`, ink x89–164 / y156–168, `#000000`, estimated 12 px regular. Text centred in bubble; horizontal padding ~14 px. **No avatar** (consecutive-message style), but the 40 px avatar column + 14 px gap is still reserved so the bubble starts at x74.
2. Incoming (left), same fill, box x74–296 / y212–262 (222 × 50). Text `Sunt in culpa qui Officia deserunt`, ink x88–282 / y232–245, `#000000`, estimated 12 px regular. Avatar: 40 × 40 circle at x20–59 / y217–256, vertically centred with the bubble.
3. Outgoing (right), fill `#08A9E6`, box x130–352 / y304–354 (222 × 50). Same text, ink x144–338 / y324–337, `#FFFFFF`, estimated 12 px regular.
4. Outgoing (right), same fill/box width, y384–434. Same text, ink x144–338 / y404–417, white.
5. Incoming (left), `#F5F5F8`, box x74–296 / y476–526 (222 × 50). Same text, ink x88–282 / y496–509, black. Avatar: 40 × 40 circle at x20–59 / y481–520.

Vertical gaps between bubble edges: 26 px (1→2), 42 px (2→3), 30 px (3→4), 42 px (4→5). Top gap from header to first bubble: ~36 px. Use responsive max bubble width ≈ 222 px (≈66% of the 335 px content width); let the short bubble size to its text plus padding.

## Composer / input bar
- Box: x22–352 / y744–792 → width 330, height 48, radius ~12, fill `#F5F5F8`, no border.
- Hint text: `Type Message`, ink x36–129 / y764–778, estimated 12–14 px regular, colour approx `#6B7280` (sample region is light gray; exact colour not isolatable from antialiasing).
- Left text padding: ~14 px. Vertical centering.
- Send control: red circle `#FF4747`, bounds x318–335 / y759–776 (18 × 18), centred vertically at y768. Use `Icons.send` in white inside the circle; provide a 48 × 48 tap target via an inflated `InkWell`.
- No attachment/camera icon is visible.

## Interactions (UI only in Phase 1)
- Back chevron: reserved for navigation (wired in Phase 2).
- Message bubbles: static; no tap action visible.
- `Type Message` field: UI-only `TextEditingController`/`FocusNode`; `textInputAction: send`, `keyboardType: text`, no validation or send logic.
- Send button: empty callback until backend exists.

## Design inconsistencies / unclear
- `Hi, Kmn acn?` is kept verbatim (likely intentional chat shorthand).
- `Sunt in culpa qui Officia deserunt` repeats three times with capital `Officia`; kept verbatim.
- Exact hint colour and font weight are approximate; no custom font is identifiable.
- No exported image asset exists for screen 36; the two visible contact avatars use neutral circular placeholders (consistent with the project's other photo placeholders).

## Later additions (voice branch)

- Voice notes: mic button in the composer, `_RecordingBar` (live timer,
  cancel, send), `ChatVoiceBubble` playback via `VoicePlayerService`.
  Full spec: `docs/specs/chat_voice.md`.
- Image bubbles: tap opens the fullscreen viewer, which now includes a
  Download action (gallery save via `gal`).
