import java.util.Properties

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Upload keystore for release builds. android/key.properties +
// *.jks are gitignored — see android/.gitignore. Falls back to the
// debug key only when key.properties is absent (CI / fresh clone).
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val hasReleaseKeystore = keystorePropertiesFile.exists()
if (hasReleaseKeystore) {
    keystoreProperties.load(keystorePropertiesFile.inputStream())
}

android {
    namespace = "com.yourname.blood_link"
    // permission_handler_android 14.x compiles against SDK 37.
    compileSdk = 37
    // Pinned to the NDK installed on this machine. Flutter's default
    // (28.2.13676358) is not installed and the local SDK Manager cannot
    // fetch it. Revert to flutter.ndkVersion when that NDK is available.
    ndkVersion = "30.0.16248370"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.yourname.blood_link"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            if (hasReleaseKeystore) {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            // A release build WITHOUT key.properties used to silently
            // fall back to the debug key — shipping a debug-signed APK
            // to users is a security/release mistake, so fail loudly
            // instead. Only enforce when a release task is actually
            // requested: this block is evaluated during configuration
            // for EVERY build (including `flutter build apk --debug`),
            // so an unconditional throw here would break debug builds
            // on machines without the upload keystore.
            val wantsRelease = gradle.startParameter.taskNames.any {
                it.contains("release", ignoreCase = true)
            }
            if (wantsRelease && !hasReleaseKeystore) {
                throw GradleException(
                    "Release build requires android/key.properties " +
                        "(upload keystore). Debug-signed release APKs are " +
                        "not allowed — create the keystore first."
                )
            }
            signingConfig = signingConfigs.getByName("release")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
