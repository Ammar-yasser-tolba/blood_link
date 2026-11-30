# Combined verification notes

## Added in this branch

# Build errors (2026-11-26 Inbox session)

## Round 1 — `flutter build apk --debug`

Result: **success**. No compile errors. Only Gradle/Java `WARNING` lines about
restricted `java.lang.System::load` access (toolchain noise, not project errors).

Built: `build/app/outputs/flutter-apk/app-debug.apk`.

Rounds used: 1 of 4. Nothing to fix.

## 2026-11-26 Create Request session — round 1

`flutter analyze` clean; `flutter build apk --debug` succeeded in one round.
No compile errors; only the same Gradle/Java native-access warnings (toolchain
noise). Built: `build/app/outputs/flutter-apk/app-debug.apk`. No fix batch was
needed and no rebuild was performed.

## 2026-11-27 Search session — round 1

`flutter analyze` clean; `flutter build apk --debug` succeeded in one round
(17.3 s Gradle task). No compile errors; only the same Gradle/Java native-access
warnings (toolchain noise). Built: `build/app/outputs/flutter-apk/app-debug.apk`.
Rounds used: 1 of 4. No fix batch or rebuild was needed.


## Existing notes from the remote branch

# Build errors and fixes

Command: `flutter build apk --debug`

## Round 1 — failed
- `Android sdkmanager did not install NDK 28.2.13676358`.
- Cause: Flutter's default NDK is not installed; the local SDK Manager cannot fetch it (`Package ndk not found`).
- Fix: pinned `ndkVersion = "30.0.16248370"` in `android/app/build.gradle.kts` (the only NDK installed on this machine). No Dart code was involved.

## Round 2 — succeeded
- APK produced: `build/app/outputs/flutter-apk/app-debug.apk`.
- Non-fatal warnings: Kotlin daemon connection retries (fallback succeeded) and an SDK XML version mismatch between Android Studio / command-line tools.

## Round 3 — verification
- Exit code `0`; `√ Built build\app\outputs\flutter-apk\app-debug.apk`.

## Round 4 — after the 48 px search-field tap-target tweak
- Exit code `0`; `√ Built build\app\outputs\flutter-apk\app-debug.apk`.

## Round 5 — after auth + navigation fixes
- Exit code `0`; `√ Built build\app\outputs\flutter-apk\app-debug.apk`.
- Non-fatal warning: Kotlin daemon failed to connect after 4 retries; Gradle fell back to an in-process compile and succeeded. No Dart errors, no dependency errors.
- No code fix required.

## Round 6 — screen 37 (Work as volunteer)
- Exit code `0`; `√ Built build\app\outputs\flutter-apk\app-debug.apk`.
- Non-fatal warning: `Failed connecting to the daemon in 4 retries` (Kotlin daemon; Gradle fell back to in-process compile). No Dart errors, no asset errors, no dependency errors.
- No code fix required; warning is environmental and already documented above.

## Round 7 — verification after screen 37
- Exit code `0`; `√ Built build\app\outputs\flutter-apk\app-debug.apk` in 20.6 s.
- No warnings or errors. The Kotlin daemon warning from round 6 did not recur.

## Round 8 — screens 36/38/39/40/41/42
- Exit code `0`; `√ Built build\app\outputs\flutter-apk\app-debug.apk`.
- Error captured: `e: Failed connecting to the daemon in 4 retries` (`java.lang.RuntimeException`), followed by Gradle's successful in-process fallback. No Dart errors, no asset errors, no dependency errors.
- Fix applied in one batch: added `kotlin.compiler.execution.strategy=in-process` to `android/gradle.properties` to avoid the Kotlin daemon connection attempt.

## Round 9 — verification after Kotlin daemon fix
- Exit code `0`; `√ Built build\app\outputs\flutter-apk\app-debug.apk` in 19.3 s.
- No errors or warnings. Kotlin daemon fix confirmed.

## Round 10 — ordered all-screens flow
- Exit code `0`; `√ Built build\app\outputs\flutter-apk\app-debug.apk` in 26.9 s.
- No errors or warnings.

## Round 11 — imperative navigation conversion
- `flutter pub get`: success (dependency update notices only).
- `flutter analyze`: one pre-existing info in `lib\splash_screen.dart:21:9` (`use_build_context_synchronously`); no errors from this task.
- Exit code `0`; `√ Built build\app\outputs\flutter-apk\app-debug.apk` in 18.8 s.
- No build errors or warnings.

## Result
Build passes. APK generated.

## 2026-11 mega-round (upgrade branch)

`flutter analyze` clean; `flutter build apk --debug` succeeded in one
round. No compile errors; only Gradle/Java native-access warnings
(toolchain noise). Built: build/app/outputs/flutter-apk/app-debug.apk.

## Fix round — flutter build apk --debug

Success, one round. Only Gradle/Java native-access warnings (toolchain
noise). Built: build/app/outputs/flutter-apk/app-debug.apk.

## 2026-11-30 Assistant round — round 1

`flutter build apk --debug`: first Gradle run failed downloading
`kotlin-gradle-plugin-idea-proto-2.2.20.jar` — TLS handshake terminated
by repo.maven.apache.org (transient network error, not a code error).
Gradle's own retry (#1) re-ran `assembleDebug` and succeeded:
`build/app/outputs/flutter-apk/app-debug.apk`. No fix batch needed.

## Full-project fix round — round 1

`flutter build apk --debug`: PASSED first try, no errors. Only toolchain
warnings (Gradle/Kotlin native-access noise + flutter_tts KGP notice).
Built: build/app/outputs/flutter-apk/app-debug.apk.
