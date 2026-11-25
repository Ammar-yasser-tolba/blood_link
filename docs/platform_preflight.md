# Combined verification notes

## Added in this branch

# Platform pre-flight (read-only)

Collected on 2026-11-26 for the later Firebase/backend wiring task.
No project file was changed while collecting this information.
Re-verified on 2026-11-26 during the Blood Donar UI task; values are unchanged.
Re-verified again on 2026-11-26 at the start of the continuation task (read-only);
all values below are unchanged.
Re-verified once more on 2026-11-26 for the Notification screen task (`flutter --version`
and platform config files only); all values below are unchanged.

## Flutter / Dart SDK

| Item | Value |
|---|---|
| Flutter version | 3.47.1 (stable, revision 6655482ec0) |
| Dart version | 3.13.1 |
| `environment.sdk` in `pubspec.yaml` | `^3.13.1` |
| Project dependencies | `flutter`, `cupertino_icons ^1.0.8`, `flutter_svg ^2.3.0`, `provider ^6.1.5` |
| Dev dependencies | `flutter_test`, `flutter_lints ^6.0.0` |

## Android

| Item | Value | Source |
|---|---|---|
| `namespace` | `com.yourname.blood_link` | `android/app/build.gradle.kts` |
| `applicationId` | `com.yourname.blood_link` | `android/app/build.gradle.kts` |
| `minSdk` | 24 (Flutter default) | `flutter.minSdkVersion` |
| `compileSdk` | 36 (Flutter default) | `flutter.compileSdkVersion` |
| `targetSdk` | 36 (Flutter default) | `flutter.targetSdkVersion` |
| NDK | 28.2.13676358 (Flutter default) | `flutter.ndkVersion` |
| Java source/target | 17 | `android/app/build.gradle.kts` |
| Kotlin JVM target | 17 | `android/app/build.gradle.kts` |
| Gradle wrapper | 9.3.1 | `android/gradle/wrapper/gradle-wrapper.properties` |
| Android Gradle Plugin | 9.1.0 | `android/settings.gradle.kts` |
| Kotlin plugin | 2.4.0 | `android/settings.gradle.kts` |
| AndroidX | enabled | `android/gradle.properties` |
| `android.newDsl` | `false` | `android/gradle.properties` |
| `android.builtInKotlin` | `false` | `android/gradle.properties` |

Notes for the Firebase task:
- The application ID is still the template placeholder (`com.yourname.blood_link`).
  `google-services.json` must match this ID unless the ID is changed first.
- The `google-services` Gradle plugin is not present yet.
- `minSdk` 24 is compatible with current Firebase Android SDKs.

## iOS

| Item | Value | Source |
|---|---|---|
| Deployment target | 15.0 | `ios/Runner.xcodeproj/project.pbxproj` |
| Bundle identifier | `com.yourname.bloodLink` | `ios/Runner.xcodeproj/project.pbxproj` |
| Bundle identifier (tests) | `com.yourname.bloodLink.RunnerTests` | `ios/Runner.xcodeproj/project.pbxproj` |
| Podfile | not present yet | `ios/` |
| `GoogleService-Info.plist` | not present | `ios/Runner/` |

Notes for the Firebase task:
- `GoogleService-Info.plist` must match `com.yourname.bloodLink` unless the
  bundle identifier is changed first.
- iOS 15.0 is compatible with current Firebase iOS SDKs.
- The first CocoaPods run will create `ios/Podfile`; it does not exist yet.

## Other platforms

- `android/`, `ios/`, `web/`, `windows/`, `linux/`, `macos/` folders exist from
  the Flutter template. The current UI work targets Android/iOS phones.
- No Firebase, Google Sign-In, `firebase_options.dart`, `google-services.json`
  or `GoogleService-Info.plist` is present in the project.

- Re-verified read-only on 2026-11-26 during the Inbox task (`flutter --version`, `android/app/build.gradle.kts`, `android/settings.gradle.kts`, `android/gradle/wrapper/gradle-wrapper.properties`, `android/gradle.properties`, `ios/Runner.xcodeproj/project.pbxproj`); all values above are unchanged. Nothing was modified.
- Re-verified read-only on 2026-11-26 at the start of the Create Request task (`flutter --version` and the same Android/iOS config files); all values above are unchanged. Nothing was modified.
- Re-verified read-only on 2026-11-26 at the start of the Search screen task (`flutter --version`, `android/app/build.gradle.kts`, `android/settings.gradle.kts`, `android/gradle/wrapper/gradle-wrapper.properties`, `ios/Runner.xcodeproj/project.pbxproj`); all values above are unchanged. Nothing was modified.
- Re-verified read-only on 2026-11-27 at task start (`git status`, `pubspec.yaml`, Android/iOS config files, `Screen/` contents). All values above unchanged; no project config modified.


## Existing notes from the remote branch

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
