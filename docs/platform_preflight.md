# Platform pre-flight (read-only)

Captured before any code changes so the later Firebase wiring task has the exact platform values.

## Flutter / Dart
- Flutter: 3.44.4 (stable), framework revision ad70ec4617
- Dart: 3.12.2
- `pubspec.yaml` SDK constraint: `sdk: ^3.12.0`
- No explicit Flutter SDK constraint in `pubspec.yaml`

## Android (`android/app/build.gradle.kts`, `android/settings.gradle.kts`)
- applicationId: `com.yourname.blood_link`
- namespace: `com.yourname.blood_link`
- compileSdk: `flutter.compileSdkVersion` -> 36 (Flutter 3.44.4 default)
- minSdk: `flutter.minSdkVersion` -> 24 (Flutter 3.44.4 default)
- targetSdk: `flutter.targetSdkVersion` (Flutter tool default)
- Java/Kotlin target: JVM 17
- AGP: 9.1.0 (`com.android.application`, applied false at root)
- Kotlin Gradle plugin: 2.4.0
- Flutter plugin loader: 1.0.0
- Gradle wrapper: 9.3.1-all
- NDK: `flutter.ndkVersion` (tool default)
- Release build currently signed with debug keys (Flutter template default)

## iOS (`ios/Runner.xcodeproj/project.pbxproj`)
- IPHONEOS_DEPLOYMENT_TARGET: 15.0
- PRODUCT_BUNDLE_IDENTIFIER (Runner): `com.yourname.bloodLink`
- Test bundle id: `com.yourname.bloodLink.RunnerTests`

## Notes for the later Firebase task
- No firebase packages, options files, or platform service files are present; none were added in this UI/navigation task.
- Firebase setup will need the real applicationId/bundle id substituted for the `com.yourname.*` template values.
- minSdk 24 and iOS 15.0 already satisfy current Firebase minimums; no platform migration appears necessary.

## Verification
- Re-checked read-only on 2026-11-27: Android namespace/applicationId `com.yourname.blood_link`, AGP 9.1.0, Kotlin 2.4.0, compileSdk/minSdk from Flutter defaults, iOS deployment target 15.0 and bundle id `com.yourname.bloodLink`; all values above still apply.
