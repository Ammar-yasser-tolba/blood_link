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
