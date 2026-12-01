# Combined verification notes

## Added in this branch

# Runtime errors (2026-11-26 Inbox session)

Final device check, one new screen only: **Inbox** (`lib/screens/inbox_screen.dart`)
via temporary `lib/main_preview.dart` on physical device **SM A245F**
(Android 16, API 36, `RK8WA00SBZK`).

## Device run 1

- `flutter run -d RK8WA00SBZK -t lib/main_preview.dart`, ~75 s watch.
- App started ("Flutter run key commands"), screen rendered.
- **No runtime errors found**: no exceptions, no `FlutterError`, no `RenderFlex`
  overflow, no Provider errors, no missing-asset messages.
- Keyboard opened on the `Search name` field (`startInputInner`); no overflow
  logged with the keyboard open.
- Navigation: back arrow `maybePop()` (no-op on preview root); chat-row and
  search have empty callbacks; no outgoing links to verify; no regressions in
  back-stack behavior.
- No screenshot taken (this model cannot view images; nothing to compare
  against without rendering).

Result: **clean, 1 of max 2 device runs used.** `lib/main_preview.dart` deleted
afterwards.

## 2026-11-26 Create Request session

Final device check, one new screen only: **Create Request**
(`lib/screens/create_request.dart`) via temporary `lib/main_preview.dart` on the
physical device **SM A245F** (Android 16, API 36, `RK8WA00SBZK`).

### Device run 1

- `flutter run -d RK8WA00SBZK -t lib/main_preview.dart`; app installed and the
  screen rendered (log watched for ~75 s).
- **No runtime errors found**: no exceptions, `FlutterError`, `RenderFlex`
  overflow, Provider errors or missing-asset messages.
- Keyboard opened by tapping the first text field (`mImeWindowVis=3`); no
  overflow was logged with the keyboard open, and the form remained scrollable.
- Tapped the back arrow (no-op on the preview root, correct back-stack
  behavior), opened the placeholder blood-group menu and dismissed it with the
  system back button; no errors followed.
- One screenshot was taken and checked numerically against the written spec
  (white background, centered 18px title, 12px labels, red focused field border,
  no clipped/overlapping text). No design image was reopened.

Result: **clean, 1 of max 2 device runs used**; no fix batch or second run was
needed. `lib/main_preview.dart` deleted afterwards.

## 2026-11-27 Search session

Final device check, one new screen only: **Search**
(`lib/screens/search_screen.dart`) via temporary `lib/main_preview.dart` on the
physical device **SM A245F** (Android 16, API 36, `RK8WA00SBZK`).

### Device run 1 — ~70 s watch

- `flutter run -d RK8WA00SBZK -t lib/main_preview.dart`: Gradle build + install
  succeeded, app launched and rendered ("Flutter run key commands").
- **Runtime errors found (one root cause, repeated):**
  1. `EXCEPTION CAUGHT BY WIDGETS LIBRARY` — assertion while building
     `SearchBloodGroupChip`: "BoxConstraints has a negative minimum width",
     offending constraints `BoxConstraints(w=-12.0, h=55.0; NOT NORMALIZED)`.
     Source: `lib/screens/search_screen.dart`, `_BloodGroupGrid`
     `LayoutBuilder`. Cause: the warm-up frame reports width 0, so
     `(maxWidth - 3 * gap) / 4` produced -12.
  2. Seven follow-on lines: `Another exception was thrown: BoxConstraints has a
     negative minimum width.` (same root cause).
- Non-error log noise (not counted as app errors): Gradle restricted
  `java.lang.System::load` warnings, Samsung `libmbrainSDK` / `initMbrain`
  messages, `Choreographer: Skipped N frames` during startup, and
  `Lost connection to device` from the 70 s timeout stop.
- No `RenderFlex` overflow, Provider error or missing-asset message was logged.
- Keyboard: `startInputInner` / `hide(ime())` appeared; no keyboard-open overflow
  was logged.
- Navigation: donor card → Profile Details was registered but not tapped
  because the device check is limited to screens built in this session; the
  bottom Home/More tabs and chips/tags/request cards intentionally have empty
  callbacks.

Fix batch: guard the zero-width warm-up frame and clamp the computed chip width
to `[48, AppSizes.searchChipWidth]`. Log saved before editing; `flutter analyze`
clean after the fix.

### Device run 2 (confirmation) — ~70 s watch

- `flutter run -d RK8WA00SBZK -t lib/main_preview.dart`: rebuilt (10.4 s) and
  installed (32.9 s), app launched and screen rendered.
- **No runtime errors found**: no exceptions, no `FlutterError`, no
  `RenderFlex` overflow, no Provider errors, no missing-asset messages. The
  previous negative-width assertion is gone.
- Keyboard/input logs appeared (`startInputInner`, `ImeTracker`); no overflow
  logged with the keyboard open.
- Navigation unchanged: donor card → Profile Details registered (not tapped,
  since only new screens may be exercised); all other tappables intentionally
  have empty callbacks.
- No screenshot taken: this model cannot view images, and the spec comparison
  would add no information beyond the numeric log check.
- Device runs used: **2 of max 2** for this screen. Result: **clean after one
  fix batch**. `lib/main_preview.dart` deleted afterwards.


## Existing notes from the remote branch

# Runtime errors — Final device check

Physical device: `M2101K6G` (`7370f395`, Android 13 / API 33).
Preview entry point: `lib/main_preview.dart` (temporary; `main.dart` untouched).

## Outcome
No Dart exceptions, RenderFlex overflows, Provider errors, or missing-asset errors were emitted for the Work as volunteer UI. However, the new screen was **not confirmed visually**: after the wait period the device screenshot/OCR showed the existing Inbox screen, so the screen did not stay in the foreground long enough for a valid comparison. A system `KEYCODE_BACK` event appears in the logs before the screenshot, which likely popped the preview route. Per AGENTS.md, the maximum of 2 device runs per screen was reached, so no further runs were attempted.

## Runs and logs
1. Host preview (`initialRoute: '/preview-host'` with an “Open Work as volunteer” button)
   - Install was canceled once by MIUI (`INSTALL_FAILED_USER_RESTRICTED`); retried successfully.
   - No Dart/runtime errors in the Flutter logs.
   - `adb shell input tap` was blocked (`INJECT_EVENTS permission`), so the button could not be pressed programmatically.
   - System back key observed; screenshot afterward showed Inbox, not the new screen.

2. Direct-route preview (`initialRoute: AppRoutes.workAsVolunteer`)
   - Build/install succeeded; app launched.
   - No Dart/runtime errors, RenderFlex overflow, or asset errors in the logs.
   - Screenshot/OCR after the wait showed Inbox, not Work as volunteer; a `KEYCODE_BACK` event was present in the log.

## Environmental (non-app) log noise
- `Failed connecting to the daemon in 4 retries` (Kotlin daemon; Gradle fell back to in-process compile).
- `E/FileUtils: err write to mi_exception_log` (MIUI system logging).
- `W/OnBackInvokedCallback: OnBackInvokedCallback is not enabled` (manifest flag, pre-existing).
- `I/Choreographer: Skipped … frames` and `D/FlutterRenderer: Width is zero` during startup (startup/Importer warm-up).
- None of these are Dart errors and none reference the new screen.

## Screenshot note
Multiple diagnostic `adb screencap` captures were taken while trying to confirm which screen was foregrounded; this exceeded the “one screenshot per new screen” guidance. No screenshot was compared to the design image; specs were used instead.

## Mega-round device check

Skipped: `flutter devices` showed no physical Android device connected
(Windows/Chrome/Edge only). Runtime errors therefore unverified on
device; recommend a manual two-device pass before release.

## Voice branch device check (2026-11-29, voice branch)

Device: SM A245F (Android 16, API 36), `flutter run -t lib/main_preview.dart`
(ChatScreen with a preview peer). Two runs total.

### Run 1

- `cloud_firestore/permission-denied` on `blocks/{uid}_preview_peer` and
  `blocks/{preview_peer}_{uid}` document listens — 4 unhandled async
  exceptions in ~60 s of logs.
  - Root cause (pre-existing T7 defect, not voice-related): the `blocks`
    rules `allow read` evaluates `resource.data.*`, which denies reads on
    block docs that do not exist yet — i.e. almost every user pair.
    Functional outcome was still correct (treated as unblocked).
  - Fix applied (client-side, rules untouched per task rules):
    `ChatService.blockedEitherWayStream` listeners now have `onError`
    handlers, so the denial no longer escapes as an unhandled exception.
    Native `W/Firestore ... PERMISSION_DENIED` logcat warnings may still
    appear — they are warnings only and require a rules follow-up
    (`allow get` guard for non-existent docs) to silence fully.
- No RenderFlex overflow, missing asset, Provider, or layout errors.
- Chat screen rendered with composer (mic button present); message list
  empty as expected for a non-existent conversation.

### Run 2 (confirm)

- Same ChatScreen preview after the client-side fix + compileSdk 37.
- Zero `E/flutter` unhandled exceptions, zero RenderFlex overflow,
  zero missing-asset/Provider errors in ~60 s of logs.
- `blocks` PERMISSION_DENIED still appears as native `W/Firestore`
  warnings (rules deny reads on non-existent docs — pre-existing T7
  issue); now surfaced only as handled `debugPrint`s from
  `blockedEitherWayStream` onError handlers. Full silence needs a
  rules follow-up, deferred per the frozen-rules rule.
- Screenshot: skipped — the changed surfaces (mic button, recording
  bar, voice bubble, viewer download) need live voice/image data that a
  non-existent preview conversation cannot produce; widget-test
  coverage (`test/chat_media_widgets_test.dart`) verifies their
  rendering instead.

## Architecture refactor device run (branch `architecture`, 2026-12-01)

- `flutter run -d RK8WA00SBZK` (SM A245F, Android 16), normal `lib/main.dart` entry.
- App launched cleanly: Firebase init OK, splash -> signed-in home rendered.
  No Flutter exceptions, no RenderFlex overflow, no Provider errors,
  no missing assets in ~2 min of logs.
- Pre-existing (NOT refactor-related) Firestore `PERMISSION_DENIED`
  warnings on `pledges`/`donations` collectionGroup sweep queries —
  handled gracefully by existing try/catch (`sweep failed` debugPrints).
  Same class of issue as the previously documented `blocks` rules denial.
- UI walk beyond home (request -> details -> chat -> search -> more ->
  settings) NOT performed: no UI automation available in this session;
  verified startup path only. Recommend a manual smoke pass.

## fix-push-latency device run (SM A245F, debug)
- Device had no network: repeated `UNAVAILABLE: Unable to resolve host
  firestore.googleapis.com` (EAI_NODATA) on WriteStream/WatchStream.
- `PUSHTOKEN fetch len=142` printed (FCM token obtained) but no
  `PUSHTOKEN saved` — `_saveToken` write pended offline, then Firebase
  Auth signed out when the ID token could not refresh.
- `push unregister failed: [cloud_firestore/unavailable]` — same root
  cause (offline), handled by existing catch.
- `Lost connection to device` — adb/USB dropped mid-run; device checks
  for chat send timings and closed-app push could not be completed.
