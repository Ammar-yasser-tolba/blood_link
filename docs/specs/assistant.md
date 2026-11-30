# AI Health Assistant + Accessibility Assistant

Branch: `assistant`. Two related features:

1. **AI chat screen** — bilingual (EN/AR) health Q&A backed by a local
   Node.js proxy (`server/index.js`) that calls the Gemini REST API.
2. **Floating accessibility assistant** — a draggable on-screen button
   offering chat, screen reading (TTS), and voice commands.

## Server (`server/`)

- No database. `express` is the only dependency; Node 18+ global `fetch`
  calls Gemini `generateContent`.
- `GET /health` → `{ok:true, model:"<model>"}`.
- `GET /assistant/topics` → `{topics:[{id,title:{ar,en}}]}` (public KB list).
- `POST /assistant/chat` → `{message, history? (max 12), language?,
  personal?}` → `{reply, source:'kb'|'ai', topic?}`.
- **Knowledge-base layer** (`server/knowledge.js`): 16 bilingual topics
  describing the app's real flows (donate, create request, pledge,
  arrival, eligibility, emergency numbers, every screen, thank-you wall,
  leaderboard/badges, floating assistant). The message is normalized
  (Arabic diacritics/tatweel/alef/taa-marbuta + lowercase) and scored
  against keywords; a hit above threshold answers instantly
  (`source:'kb'`, no Gemini call, still rate-limited, works without
  `GEMINI_API_KEY`). Otherwise the FULL KB is appended to the Gemini
  system prompt → `source:'ai'`.
- **Personal layer**: `personal` accepts only the allow-listed keys
  `bloodGroup`, `lastDonation`, `openPledges`, `language` (values
  length-capped). The block is sanitized, injected into the system
  prompt for that single request, and never logged or stored.
- `trust proxy` is set only when `NODE_ENV=production` or
  `TRUST_PROXY=1` (local clients cannot spoof `req.ip`).
- Model fallback (`gemini-2.0-flash`) triggers ONLY on HTTP 404 with a
  model-not-found body — never on 400/other errors.
- Server-side system prompt: Blood Link health assistant for Egypt;
  answers in the user's language, ≤180 words; never diagnoses, never
  prescribes; emergencies → call 123; every reply ends with the
  one-line disclaimer "معلومات توعوية وليست بديلاً عن استشارة الطبيب".
- Model: `gemini-2.5-flash` (exposed via `/health`).
- Env: `PORT` (default 3000), `GEMINI_API_KEY` (tiny hand-rolled .env
  loader, no dependency).
- Errors: missing key → 503 `server_not_configured`; upstream 429 → 429
  `quota`; 20 s timeout → 504; other → 502 `upstream`; per-IP 20
  req/min → 429 `rate_limited`. The API key is never leaked.
- Run: `cd server && npm install`, set `$env:GEMINI_API_KEY`, `node index.js`.
  Deploy: Render Web Service, root dir `server`, start `node index.js`.
  See `server/README-server.md`.

## App config

- `lib/core/constants/assistant_config.dart` — `assistantBaseUrl`
  default `http://10.0.2.2:3000` (emulator loopback). Real device → PC
  LAN IP; deployed → `https://` URL.
- `android:usesCleartextTraffic="true"` lives in the DEBUG manifest only
  (`android/app/src/debug/AndroidManifest.xml`) — release builds talk
  https only.

## AI chat screen (`lib/screens/assistant/ai_chat_screen.dart`)

- `BlTopBar` "Health Assistant" + back; fixed disclaimer banner
  (badgeInfoBg/badgeInfoFg): informational only, emergency → 123.
- User bubbles end-aligned (`bubbleOutgoing`), assistant bubbles
  start-aligned (`surface` + `fieldBorder`), max width 0.78 of screen.
- Every assistant bubble has a speaker `IconButton` → TTS reads that reply.
- Typing indicator: three animated dots. Error card: localized reason +
  Retry.
- Composer: rounded field + send + mic (STT, `ar_EG` with `en_US`
  fallback, RECORD_AUDIO runtime permission + rationale). Transcript
  fills the field.
- TTS toggle (volume icon) in the top bar: auto-reads new assistant
  replies, language matches the reply; stops on leaving. The toggle
  listens to `AppPrefs.assistantAutoReadListenable` so Settings changes
  apply live.
- KB answers show a small "From the app" chip (`source:'kb'`).
- Sends carry the real app locale and the signed-in user's OWN personal
  block (blood group, last donation, open pledges, language — built by
  `AssistantPersonalContext.fromUser` in `_personalContext`).
- Failed sends mark the user turn `sendFailed` → excluded from the
  history payload; history is capped at 12 turns server-side.
- 504 maps to a distinct "taking too long" error card.
- 5 s client-side cooldown between sends; `AuthService.signOut` calls
  `AssistantService.reset()` (history + cooldown) so sessions never
  leak across accounts.

## Services

- `lib/services/assistant_service.dart` — `chat(message, {history})` →
  reply string; typed exceptions (notConfigured/quota/rateLimited/
  offline/upstream); in-memory session history capped at 12 turns;
  no URL leaks in UI errors.
- `lib/services/assistant_nav_tracker.dart` — `ValueNotifier<Type?>`
  of the current screen; updated by `AppNavigator` push/replace/reset
  and by `AssistantRouteObserver` pops.
- `lib/services/screen_reader_registry.dart` — map of screen
  `runtimeType` → English summary key (passed through `t()` at speak
  time). Covers Home, BloodRequest, Search, More, Inbox, Notification,
  Settings, PostDetails, ProfileDetails, BloodDonor; unknown → generic.

## Floating assistant (`lib/widgets/assistant_floating_button.dart`)

- Inserted ONLY in `main.dart`'s `MaterialApp.builder` as a `Stack`
  overlay (44 px circle, draggable vertically, accessibility icon at
  70 % opacity).
- Visible only when `AuthService.isSignedIn` AND
  `AppPrefs.assistantEnabled` AND current screen is not splash /
  welcome / login / signup / verification / forget-password.
- Tap → `BlCard` bottom sheet:
  - **Ask the assistant** → `AiChatScreen`.
  - **Read this screen** → TTS speaks the registry summary of the
    current screen.
  - **Voice command** → STT → keyword parser:
    الطلبات/requests → `BloodRequestScreen`; المتبرعين/donors →
    `BloodDonorScreen`; المزيد/more → `MoreScreen`; الرسائل/inbox/chat →
    `InboxScreen`; الإعدادات/settings → `SettingsScreen`;
    الإسعاف/ambulance/123 → dialer `123`; unmatched → speak
    "Command not recognized" + reopen sheet.
- `AssistantRouteObserver` is a `NavigatorObserver` reporting PageRoute
  pops to the tracker.

## Settings (`settings_screen.dart` → Accessibility section)

- `AppPrefs.assistantEnabled` (default true) — floating button.
- `AppPrefs.assistantAutoRead` (default false) — mirrors the chat
  screen TTS toggle.
- `AppPrefs.vibrateOnNotifications` (default true) — when ON,
  `InAppBanner.show` fires `HapticFeedback.mediumImpact()`.
