# Platform pre-flight (read-only)

Collected for the later Firebase wiring task. Nothing was changed.

## Flutter / Dart
- Flutter: 3.47.7 (stable, framework revision abaf9c5237, 2026-10-08)
- Dart: 3.13.5
- `pubspec.yaml` SDK constraint: `^3.13.1`
- State management package: none (plain `StatefulWidget` + `setState`)

## Android
- `applicationId`: `com.yourname.blood_link`
- `namespace`: `com.yourname.blood_link`
- `minSdk`: 24 (Flutter default `flutter.minSdkVersion`)
- `compileSdk`: 36 (Flutter default `flutter.compileSdkVersion`)
- `targetSdk`: 36 (Flutter default `flutter.targetSdkVersion`)
- NDK: `30.0.16248370` — pinned in `android/app/build.gradle.kts`. Flutter's default `28.2.13676358` is not installed and the local SDK Manager could not install it (`Package ndk not found`).
- Java source/target compatibility: 17
- Kotlin JVM target: 17
- AGP: 9.1.0
- Kotlin plugin: 2.4.0
- Gradle wrapper: 9.3.1
- Android app label: `blood_link`
- Gradle flags: `android.useAndroidX=true`, `android.newDsl=false`, `android.builtInKotlin=false`
- Manifest: `android/app/src/main/AndroidManifest.xml` (single `MainActivity`, `singleTop`, `adjustResize`)

## iOS
- Deployment target (`IPHONEOS_DEPLOYMENT_TARGET`): 15.0
- Bundle identifier: `com.yourname.bloodLink`
- Test bundle identifier: `com.yourname.bloodLink.RunnerTests`
- `ios/Flutter/AppFrameworkInfo.plist` has no `MinimumOSVersion` key (modern Flutter template; target comes from the Xcode project above).

## Final device check (screen 37)
- Physical device used: `M2101K6G` (`7370f395`, Android 13 / API 33).
- Preview entry point: `lib/main_preview.dart`; `main.dart` was not edited.
- Result: build/install succeeded, no Dart/runtime errors observed, but the new screen was not kept in the foreground long enough for visual confirmation (system back events were logged). Details: `docs/runtime_errors.md`.

## Notes for the Firebase task
- Application ID / bundle ID still use the `com.yourname.*` placeholder; Firebase registration must use these exact values or they must be changed consistently first.
- Minimum Android 24 and iOS 15 satisfy current Firebase SDK minimums.
- No `google-services.json`, `GoogleService-Info.plist`, or `firebase_options.dart` exists yet (expected).
