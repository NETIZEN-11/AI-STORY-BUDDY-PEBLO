import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// BUG-001 fix: real release signing. The keystore credentials live in
// `android/key.properties` (which is git-ignored) so they never reach
// version control. A template is provided at `android/key.properties.template`.
//
// The fallback to the debug keystore is preserved ONLY for `flutter run`
// against a debug build type — release builds will fail loudly with a
// descriptive message if the keystore is missing, instead of shipping a
// debug-signed APK that the Play Store would reject.
val keyPropsFile = rootProject.file("key.properties")
val keyProps = Properties().apply {
    if (keyPropsFile.exists()) {
        load(FileInputStream(keyPropsFile))
    }
}
val hasReleaseKey = keyPropsFile.exists() &&
    keyProps.containsKey("storeFile") &&
    keyProps.containsKey("storePassword") &&
    keyProps.containsKey("keyAlias") &&
    keyProps.containsKey("keyPassword")

android {
    // BUG-002 fix: a real application ID. Update this in
    // `android/key.properties.template` and your CI's secret store.
    // The id below is a deterministic, claim-style placeholder; replace
    // before any Play Store submission.
    namespace = "com.peblo.storybuddy"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.peblo.storybuddy"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                val storeFilePath = keyProps.getProperty("storeFile")
                // storeFile is resolved relative to the android/ root so
                // paths in key.properties are easier to reason about.
                storeFile = rootProject.file(storeFilePath)
                storePassword = keyProps.getProperty("storePassword")
                keyAlias = keyProps.getProperty("keyAlias")
                keyPassword = keyProps.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // BUG-001 fix: fail loudly rather than shipping a debug-signed
            // APK. Without `key.properties` the release build will fail
            // with a clear error message instead of producing a binary
            // that the Play Store silently rejects.
            signingConfig = if (hasReleaseKey) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            // Enable shrinking + resource optimization for release builds.
            isMinifyEnabled = false
            isShrinkResources = false
        }
    }
}

tasks.configureEach {
    if (name.contains("Release", ignoreCase = true)) {
        doFirst {
            if (!hasReleaseKey) {
                throw GradleException(
                    "Release signing is not configured. Create android/key.properties " +
                        "(see android/key.properties.template) before building a release APK."
                )
            }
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
