# Blood Link — Bug-Fix Prompt #2 (User-Reported Issues)

You are fixing a Flutter + Firebase project. Fix EVERY issue below. Do not refactor unrelated code, do not change the visual design of existing screens, keep the Provider state management, and do NOT add features beyond what is described. After each issue run `flutter analyze` and keep it clean. Do NOT run `flutter build`/`flutter run` except where explicitly stated.

Context: app locale can be Arabic or English (`lib/l10n/app_strings.dart` `t()`). Many strings are localized — any new user-facing string MUST go through `t()` with both EN and AR entries. Firestore rules live in `firestore.rules`; storage rules in `storage.rules`. A previous audit already produced `docs/BUG_FIX_PROMPT.md` — assume those fixes may or may not be applied; make your fixes consistent with the CURRENT code.

---

## ISSUE 1 — Assistant chat says "This assistant is not configured on the server yet."

Symptom: user opens the AI assistant chat (`lib/screens/assistant/ai_chat_screen.dart`) and every message gets the not-configured error.

Root cause (already diagnosed): `server/index.js` returns `503 {error:'server_not_configured'}` when `process.env.GEMINI_API_KEY` is empty (line ~148). The key loader reads `server/.env` ONLY (lines 8-12), but the repo contains `server/KEY.env` (which the loader ignores) and that file's content looks corrupted (`33:$env:GEMINI_API_KEY="paste-your-key-here"` line mixed in). Client maps 503 → `AssistantNotConfiguredException` → the message via `app_strings.dart` (~line 958).

Fix:
- Make the server ALSO read `KEY.env` as a fallback (or document that it must be renamed `.env`) — safest: try `.env` first, then `KEY.env`.
- Fix the `.env` loader to strip surrounding quotes and inline `#` comments, and trim whitespace (also fixes a known bug: `GEMINI_API_KEY="abc"` currently keeps the quotes).
- Ensure `KEY.env` parsing skips malformed lines safely (the `33:$env:...` line must not crash or set a bogus var).
- Do NOT hardcode any API key in the repo. Verify `/health` endpoint still works.
- Tell the user in your final report exactly what they must do: put their real Gemini key in `server/.env` (or fix `KEY.env`) and restart `node index.js`.

## ISSUE 2 — Assistant features must work at full quality (3 sub-features)

The assistant floating button (`lib/widgets/assistant_floating_button.dart`) has THREE features. All three are currently broken or incomplete. Fix ALL of them. The assistant is a core app feature — it must feel polished.

### 2A — "Ask the assistant" chat (`AiChatScreen`)
Already wired to `server/index.js` (`/assistant/chat`) with KB + Gemini + personal context. Verify end-to-end after ISSUE 1 is fixed:
- Chat works in BOTH Arabic and English (server replies in the user's language — `language` param is already sent; verify `ai_chat_screen.dart` passes the real locale, not hardcoded 'en').
- Personal context (`AssistantPersonalContext`: bloodGroup, lastDonation, openPledges, language) is actually populated and sent — verify `_personalContext` in `ai_chat_screen.dart` (~lines 195-230) reads real user data.
- Fix the known bugs in this file from the first audit if not already fixed: STT `onResult` missing `mounted` guard (~253-265), fallback `_speech.initialize()` dropping callbacks (~234-241), `_handleCommand`-equivalent async gaps.
- Quick replies / suggestion chips if the design has them must work.

### 2B — "Read this screen" (TTS screen reader)
Current implementation: `ScreenReaderRegistry.summaryKeyFor(screenName)` returns ONE generic localized string per screen → that's why it reads only a line or two and sometimes in English.

Requirements:
1. **Language**: TTS must speak Arabic when app locale is Arabic. `_speakText` (~line 233) already does `_looksArabic(text) ? 'ar-EG' : 'en-US'` — verify it actually works; ALSO set the TTS language from the app locale up-front (`FlutterTts.setLanguage` on init with `AppPrefs.language`/locale) so Arabic UI text isn't misdetected. Verify every `_summaries` key in `screen_reader_registry.dart` HAS an Arabic translation in `app_strings.dart` — add any missing.
2. **Reads the WHOLE screen content, not just a tagline.** Implement a content-aware reader:
   - Always start with the screen title.
   - Then read the visible content IN ORDER: for list screens, every visible item's main text (request title, donor name, bank name, notification title, chat sender+message preview, etc.), truncated per item (~120 chars) to keep it sane.
   - Practical approach: create a `ScreenContentRegistry` (or extend `ScreenReaderRegistry`) where each major screen registers a `String Function(BuildContext) describe` callback that pulls the actual visible data (e.g. HomeScreen → section titles + up to N request titles; InboxScreen → conversation names + last message; NotificationsScreen → notification titles; ChatScreen → recent messages). Wire `AssistantNavTracker.currentScreenName` (already tracks current screen) to pick the right describer.
   - Fallback: for screens without a registered describer, read title + generic summary + "N items" count if available.
   - Cap total speech (~60-90 seconds worth); if content is longer, read first items then say "and X more — scroll for more" (localized).
   - Never crash: wrap in try/catch, skip null/empty fields, handle loading/empty states ("No requests right now").
   - While reading, show a small "speaking… / tap to stop" affordance if feasible within the existing sheet design (don't redesign screens).
3. Reading must work from EVERY main screen — register describers for at least: Home, Search, Blood Requests, Blood Donors, Blood Banks, My Donations, My Pledges, Inbox, Chat, Notifications, Profile Details, More, Settings, Health Tips, Announcements, Emergency, Leaderboard, Blog/Posts.

### 2C — "Voice command" (speech → navigation)
Current: `_voiceCommand` (~264-300) uses `speech_to_text` + `_handleCommand` (~302-344) maps a few phrases to screens. User reports it does NOTHING when tapped.

Requirements:
1. **Make it actually work**: trace the full path — mic permission (`permission_handler` RECORD_AUDIO — check `AndroidManifest.xml` has it AND runtime request works), `SpeechToText.initialize()` result handling, `listen()` options (`localeId` must match app locale: 'ar_EG'/'ar' for Arabic, 'en_US' for English — verify `AppPrefs.language` is the right source), `onError`/`onStatus` callbacks (STT can fail silently — surface errors via snackbar), auto-stop/timeout so it doesn't listen forever, and the listening UI state (`_listening` flag must reset on done/error/cancel — check it can't get stuck true disabling the button).
2. **Expand commands to cover ALL main destinations** — current `_handleCommand` only knows: requests, donors, more, inbox/chat, settings, ambulance(123). ADD (match Arabic + English + common dialect phrases, case-insensitive `contains` matching is fine but avoid false positives — e.g. 'chat' substring inside other words):
   - **Profile / البروفايل / حسابي / profile** → `ProfileSetupStep1Screen(isEdit: true)` (this is the profile edit screen used elsewhere) or `ProfileDetailsScreen` for own profile — pick whichever the app uses for "my profile" (check how avatar tap navigates: `search_screen.dart` ~140 uses `ProfileSetupStep1Screen(isEdit: true)`).
   - Home / الرئيسية / home → `HomeScreen`
   - Search / بحث / search → `SearchScreen`
   - My donations / تبرعاتي / donations → `MyDonationsScreen`
   - My pledges / وعودي / pledges → `MyPledgesScreen`
   - Notifications / إشعارات / notifications → `NotificationScreen`
   - Blood banks / بنوك الدم / banks → `BloodBanksScreen`
   - Health tips / نصائح / health → `HealthTipsScreen`
   - Announcements / إعلانات / announcements → `AnnouncementsScreen`
   - Emergency / طوارئ / emergency → `EmergencyScreen`
   - Leaderboard / المتصدرين / leaderboard → `LeaderboardScreen`
   - Campaigns / حملات → `CampaignsScreen`, Volunteer / متطوع → volunteer flow, FAQ / أسئلة → `FaqScreen`, Language / لغة → `LanguageScreen`, Theme / مظهر → `ThemeScreen`, Logout / خروج → `LogoutScreen`, Delete account / مسح الحساب → `DeleteAccountScreen`, Watchlist / المفضلة / favorites → `WatchlistScreen`, Blog/posts / مقالات / blog → `BlogScreen`, Compatibility / التوافق → `CompatibilityScreen`, Thank-you wall / جدار الشكر → `ThankyouWallScreen`, Governorate demand / احتياج المحافظات → `GovernorateDemandScreen`, Recent posts / أحدث المشاركات → `RecentPostsScreen`, Tags / الوسوم → `TagsScreen`, AI chat / المساعد / assistant → `AiChatScreen`, Create request / طلب جديد / new request → `CreateRequestScreen`, Donate blood / تبرع / donate → `CreateDonorBloodScreen` or donate flow.
   - Verify EVERY target class exists and constructor matches before wiring (check each file's constructor — most are `const XScreen()`).
   - Keep the ambulance/123 dialer behavior.
   - Order matters: check more specific phrases BEFORE generic ones (e.g. 'new request' before 'request', 'my donations' before 'donations').
   - Unrecognized command: keep current behavior (speak "Command not recognized" + reopen sheet) but ALSO list a few example commands spoken aloud so the user learns what works.
3. Command phrases must be maintainable: put the phrase→destination map in ONE place (e.g. a `List<({List<String> phrases, Widget screen})>` in the floating button file or a small `assistant_commands.dart`) with comments, not scattered if-else.
4. After navigation, the sheet must close cleanly and the target screen must actually appear (use `_rootNavContext()` pattern already there; `AppNavigator.push` with the ROOT context — verify no "Looking up deactivated element" errors; the existing code already captures root context before pop — keep that pattern).

## ISSUE 3 — Chat notification arrives while user is INSIDE that chat

`ChatService.sendMessage` (~lines 502-561) calls `NotificationService.notify(...)` unconditionally for `otherUserId`, even when the recipient currently has that conversation open → in-app banner/notification pops over the chat they're reading.

Fix: suppress the notification when the recipient is actively viewing that conversation. Implement a lightweight "active conversation" tracker: e.g. a static `String? activeConversationId` + `String? activeUserId` set by `ChatScreen` in `initState`/`dispose` (and cleared on dispose). In `sendMessage`/`sendImageMessage`/`sendVoiceMessage` (~lines 502, 611, 676) skip `NotificationService.notify` when `otherUserId == activeUserId && conversationId == activeConversationId`. Put the tracker in a small service (e.g. `lib/services/active_chat_tracker.dart` or inside `chat_service.dart`) — do NOT break the existing notification for when the user is elsewhere. Also check `NotificationService.notify` itself — if it already has an "is app in foreground / route" concept, reuse it instead of duplicating.

## ISSUE 4 — Message notifications missing from the Notifications page

User reports: they get a "new message" heads-up/banner, but opening the Notifications screen shows nothing about messages — only posts etc.

Investigate `lib/screens/notification_screen.dart` + `lib/services/notification_service.dart`: the `type: 'message'` notifications ARE written (chat_service calls notify with type 'message'). Possible causes: the notifications screen filters out `type == 'message'`, OR message notifications are stored under a different collection/field the screen doesn't query, OR `notify()` routes 'message' type somewhere else (check `_notifyFields`/category mapping in notification_service and `AppPrefs.notificationCategories`). Fix so message notifications appear in the notifications list with sender name + preview, tapping opens the conversation (`ChatScreen`), and the Settings → Notifications category toggles keep working. Also verify unread badge counts include them.

## ISSUE 5 — Governorate + blood-group search returns wrong blood groups

Symptom: searching with governorate = Giza AND blood group = B+ returns results containing OTHER groups (+AB etc.).

Investigate `lib/services/blood_data_service.dart` — `searchRequestsIn`, `searchAllIn`, `donorResultsFrom`, and `BloodDataProvider.searchAll` (`blood_data_provider.dart`). Also check `lib/screens/donor_search_results_screen.dart` (bloodGroup param ~line 53) and the filter bar in `search_screen.dart` `_RequestList` (~lines 419-434, uses `r.bloodType == group` exact match) and `_pickGroup`/`_pickGovernorate`.

Likely causes to check: (a) blood-type matching uses `contains`/compatibility logic instead of equality somewhere; (b) donor entries converted via `_donorToResult` get `bloodType` from `d.bloodGroup` but requests matched loosely; (c) the combined filter applies group to requests but not donors or vice versa; (d) `searchAll` ignores one of the params. Fix so group+gov filters are BOTH applied with exact semantics (donor blood group exact match; request `bloodType`/`neededGroup` exact match — check `BloodRequestModel` field names). Write down which code path produced the bug in your report.

## ISSUE 6 — Rating submission fails ("cannot submit rating")

Flow: request fulfilled → owner opens rating dialog for the donor → submits → error "cannot submit rating" (find the exact string in `app_strings.dart` / `post_details_screen.dart` `_ratePledger` ~lines 595-735 and `lib/services/rating_service.dart` `submitRating` ~46-90).

Investigate: `RatingService.submitRating` writes doc `${requestId}_${donorUid}` under `ratings` — comment says "rules allow create only". Check `firestore.rules` `ratings` section: does it require the request to be `fulfilled` AND `markedByUid`/`ownerId == auth.uid` AND that a pledge/donation exists for that donor? Does it validate fields (`stars`/`comment` types/ranges)? The client may send field names that don't match rules (e.g. `rating` vs `stars`, `review` vs `comment`, or a `donorUid` vs `pledgerId` mismatch). Also check the UI: does it pass the right ids (pledge doc id vs user id)? Fix whichever side is wrong — client field names, rules validation, or id mismatch — so a legitimate owner CAN rate a fulfilled donor exactly once (and re-rating overwrites per the doc-id design, if rules permit update or the client deletes+creates).

## ISSUE 7 — Search keyboard closes on every keystroke + search not live

Two symptoms in `lib/screens/search_results_screen.dart` (and possibly `search_screen.dart`):

a) Typing one character closes the keyboard; user must tap the field again per letter.
b) Results don't update live — user must type the full word and press enter.

Root cause (high confidence): the `BlSearchBar` is rendered INSIDE the conditional list branches — `_searchBar(c)` appears inside the empty-state `ListView`, the no-results `ListView`, AND `PagedListView.itemBuilder` index 0 (~lines 146-248). When `_query` changes, `trimmed.isEmpty`/`entries.isEmpty` flips → the whole subtree is swapped to a DIFFERENT widget type at the same position → the `TextField` element is destroyed → focus + keyboard lost. Also `entries` recomputed per keystroke via `data.searchAll(_query)` after `_debouncer` — check `Debouncer` delay (`lib/core/utils/debouncer.dart`) isn't too long, and that `setState` actually triggers rebuild (it does).

Fix:
- Hoist the search bar OUT of the conditional branches: put it once in the `Column` above `Expanded(...)` (or as a fixed header inside each branch is NOT acceptable — it must be a single stable instance). Keep the clear button behavior.
- Ensure live search: keep the debouncer (short, ~300ms) but verify results update as you type WITHOUT pressing enter. `onSubmitted` may remain for explicit submit.
- Do the same check on `SearchScreen`'s `BlSearchBar` (it has no onChanged — typing there does nothing until submit; that's probably intended "type then submit opens results", but if the same focus-loss exists there, fix it too).
- Also apply the SAME fix pattern to `health_tips_screen.dart` and `announcements_screen.dart` search fields IF they share the swapped-subtree pattern.

## ISSUE 8 — Blood Banks screen: first card is stuck/wrong

`lib/screens/blood_banks_screen.dart` + `lib/services/directory_service.dart` `bloodBanksFor` (~line 297): for EVERY governorate, the list starts with `_mohBank(g.gov, ...)` — a generated "Ministry of Health blood bank — {Governorate}" entry with FIXED/closed hours that doesn't correspond to a real bank, always shows "Closed now", and doesn't update. Real per-governorate banks render below it. User sees a fake static card on top of every governorate.

Fix: either (a) remove the synthetic `_mohBank` entries entirely so only real `_hospitalBanks`/real listings show, or (b) if the MoH entry is intentional, give it real per-governorate data and correct open hours. Check `_mohBank`, `_hospitalBanks`, `_governorates` data in `directory_service.dart` first — decide based on what the data actually contains. Also verify `isOpenNow` computes correctly for entries WITH hours. Do not break `Open in Maps`/`Call Now`/booking for real entries.

## ISSUE 9 — Health Tips screen is empty; add posts

`lib/screens/health_tips_screen.dart` reads the `health_tips` Firestore collection (`title`, `titleAr`, `body`, `bodyAr`, `category`, `createdAt`). It's empty because the collection has no docs.

Task: seed the collection with ~5 health-tip articles (blood-donation related, Egypt context, e.g. eligibility, what to eat before donating, myths, post-donation care, emergency first aid for bleeding). BOTH languages required. Implementation: create `scripts/seed_health_tips.js` (Node, uses the same Firebase project as `server/` — check `firebase.json`/`server` setup; if admin SDK isn't available, write a Dart seed script `tool/seed_health_tips.dart` using the app's `firebase_options.dart`, OR provide Firestore REST calls — pick the simplest that works with the project's existing Firebase setup and document exact run steps). Each doc: `{title, titleAr, body, bodyAr, category, createdAt: serverTimestamp}`. Bodies should be real useful content, ~150-300 words each, bilingual. Do NOT invent medical claims beyond standard donation guidance; include the "not a substitute for medical advice" style where appropriate. Report exactly how the user runs the seed.

## ISSUE 10 — Announcements screen: who posts? Needs admin/backend

`lib/screens/announcements_screen.dart` + `AnnouncementService.stream()` reads the `announcements` collection (`title`, `body`, `createdAt`), ordered desc, limit 50. Comment says "written by admins" but there's NO admin write path — `firestore.rules` likely allows create only for admins or nobody.

Decide and implement the simplest correct solution consistent with the project (NO backend exists beyond `server/index.js`; Firebase Auth only):
- Check `firestore.rules` `announcements` section first.
- Recommended minimal approach: allow `create`/`update`/`delete` on `announcements` for signed-in users whose `users/{uid}` doc has `isAdmin == true` (or a custom claim — pick `isAdmin` field since custom claims need Admin SDK). Provide a tiny admin path: e.g. an admin-only "New announcement" dialog/button visible only when `user.isAdmin` (check `UserModel` for such a field; if absent add `isAdmin` to the model + rules + document that an admin must set `isAdmin: true` on their user doc manually in Firestore console). Do NOT build a full admin panel.
- Announcement model may need `titleAr`/`bodyAr` for Arabic — check `Announcement.fromDoc` (currently only `title`/`body`); if the app is bilingual, add the Ar fields the same way `HealthTip` does and localize display.
- Write the exact steps the user must follow (set isAdmin, deploy rules) in your report.

## ISSUE 11 — "My Donations" 90-day countdown must decrease daily

`lib/screens/my_donations_screen.dart` `daysUntilEligible` (~lines 29-35): `90 - DateTime.now().difference(lastDonation).inDays`. Verify: does the countdown actually decrement each day, or is it computed once and cached? Check where `daysLeft` is computed (~line 104, 158+) — if it's inside a `StreamBuilder`/provider that only rebuilds on Firestore events, the number stays stale until a refresh. ALSO: `inDays` truncates — donation at 23:59 vs now 00:01 next day = 1 day even though 2 minutes passed; that's probably acceptable, but check whether they want calendar-day or 24h-based (24h is fine). Fix: ensure the countdown recomputes on app resume/each day — e.g. wrap in a widget that rebuilds daily (Timer/Stream.periodic or recompute in build with `DateTime.now()` — build already calls it, so main risk is the screen not rebuilding). If `lastDonation` comes from a stream that doesn't re-emit daily, the displayed value only updates on rebuild — acceptable IF the screen rebuilds on resume; verify `WidgetsBindingObserver`/didChangeAppLifecycleState isn't needed. Simplest robust fix: compute in `build` (already done) + ensure pull-to-refresh/retry recreates the stream. Report what you found and what you changed.

## ISSUE 12+13 — Push notifications OUTSIDE the app (the big task)

Goal: ALL notifications the app currently sends in-app must ALSO arrive as system push notifications when the app is closed/backgrounded — SAME rules: same categories (Settings → Notifications toggles), same block/mute logic, same recipient targeting. Message notifications to a user currently chatting must still be suppressed per ISSUE 3.

**DECISION ALREADY MADE — do NOT use Cloud Functions / Blaze.** The project owner will NOT enable billing/credit card on Firebase. Implement the sender inside the EXISTING `server/index.js` (deployed on Render). FCM itself is free on Spark — only Cloud Functions require Blaze.

### Architecture (follow this)

The key insight: `NotificationService.notify` (client-side, `lib/services/notification_service.dart`) ALREADY enforces every rule before writing the Firestore doc — category prefs via `categoryOf`/`AppPrefs` (~lines 110-133), master switch, blocks, and ISSUE 3's active-chat suppression. So the SAME rules apply outside the app for free IF the push is triggered from the same client call site. Do NOT reroute notify() through the server and do NOT re-check prefs server-side (prefs live in local SharedPreferences — the server cannot see them).

1. **Client — FCM token lifecycle** (`firebase_messaging` added to `pubspec.yaml`):
   - Request permission, get token, store it on the user's Firestore doc — use `users/{uid}.fcmTokens` as a map `{token: platform}` or array (pick one, document it). Update on `onTokenRefresh`. Remove token on sign-out (`AuthService.signOut` path) and when permission revoked.
   - `AndroidManifest.xml`: add the FCM service meta-data block that `firebase_messaging` requires, plus a notification channel (Android 8+). Verify `google-services.json` exists.
   - iOS: document APNs steps in the report; do not break the iOS build.

2. **Server — `POST /push` endpoint in `server/index.js`**:
   - Add `firebase-admin` to `server/package.json`. Initialize with a service-account key provided via env var `FIREBASE_SERVICE_ACCOUNT` (JSON string) or `GOOGLE_APPLICATION_CREDENTIALS` file path — NEVER commit the key; document that the user downloads it from Firebase Console → Project Settings → Service Accounts → Generate new private key.
   - Endpoint accepts `{ userId, type, title, body, data }` where `data` carries routing ids (`conversationId`, `requestId`, `senderId`, etc.). Server reads `users/{userId}.fcmTokens`, sends to each via FCM (`admin.messaging().sendEachForMulticast`), prunes tokens that come back `registration-token-not-registered`/`invalid-argument` by removing them from the user doc.
   - **Auth**: require header `X-App-Key` matching env `APP_API_KEY` — a random shared secret embedded in `lib/core/constants/assistant_config.dart` (or a new `app_config.dart`) and set on Render. Reject missing/wrong key with 401. This prevents strangers spamming pushes through our server.
   - Validate inputs (userId string, title/body length caps, data values strings only, cap tokens per call).
   - Keep it best-effort: log failures, never crash.

3. **Client — trigger**: in `NotificationService.notify`, AFTER the Firestore doc write succeeds (and after all existing pref/block checks pass — i.e., exactly where the doc is currently written), ALSO call `POST $assistantBaseUrl/push` (note: the constant is now the app backend URL, not just the assistant — consider renaming it or adding `appBackendUrl`) with the payload, `unawaited`, failure silent. Message-type notifications must respect ISSUE 3's suppression BEFORE this call too.
   - IMPORTANT: only ONE place should trigger push — inside `NotificationService.notify` so every caller (chat, pledges, bookings, watch matches, ratings, etc.) pushes automatically with identical rules.

4. **Client — receive & route**:
   - `onMessage` (foreground): route through the EXISTING `InAppNotifier`/`in_app_banner` so it looks identical to today's in-app banner — do NOT show a duplicate system notification in foreground.
   - `onMessageOpenedApp` + `getInitialMessage` (background/killed tap): navigate via `AppNavigator` to the right screen using `data.type` + ids — message → `ChatScreen(conversationId:...)`, request-related → `PostDetailsScreen`/`BloodRequestScreen`, notification → `NotificationScreen`, fallback → `NotificationScreen`. Build a small `PushRouter` mapping type→screen; verify every constructor.
   - Payload `data` must be string:string (FCM requirement) — encode ids accordingly.

5. **Testing & docs**: write `scripts/test_push.js` (uses firebase-admin + service account to send a test push to a given token/userId) OR document Firebase Console → Messaging test steps. Write `docs/PUSH_NOTIFICATIONS.md` with EXACT steps: (a) Firebase Console → Service Accounts → generate key → put JSON into Render env `FIREBASE_SERVICE_ACCOUNT` + generate `APP_API_KEY` and put it in BOTH Render env and the app constant; (b) rebuild APK; (c) how to test foreground/background/killed.

Deliverables for 12+13: `firebase_messaging` client + token storage/cleanup + foreground banner routing + tap routing + `POST /push` endpoint + firebase-admin setup + `docs/PUSH_NOTIFICATIONS.md` + updated `server/README-server.md`. **No Cloud Functions, no Blaze, no credit card anywhere.**

---

## Rules
- Fix issues in order. `flutter analyze` clean after each.
- Every user-facing string through `t()` with EN+AR.
- Do not break existing flows; check callers before changing signatures.
- If an issue turns out to be already-fixed or intentional, say so in the report instead of changing code.
- Final report per issue: FIXED / PARTIAL / BLOCKED (why) + exact manual steps the user must do (API keys, deploys, Firestore console changes).
