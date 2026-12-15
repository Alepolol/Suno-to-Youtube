plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.optimistcreative.suno_to_youtube"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.optimistcreative.suno_to_youtube"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 24 // FFmpeg plugin needs Android 7.0+
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // The upload key is locked with a password that lives only in
    // GitHub Secrets (UPLOAD_KEY_PASSWORD). Without it (e.g. building on a
    // laptop), the build falls back to Android's throwaway debug key.
    val uploadPassword: String? = System.getenv("UPLOAD_KEY_PASSWORD")

    signingConfigs {
        if (uploadPassword != null) {
            create("upload") {
                storeFile = file("upload.jks")
                storeType = "PKCS12"
                storePassword = uploadPassword
                keyAlias = "upload"
                keyPassword = uploadPassword
            }
        }
    }

    // Android's release-time code checker ("lint") crashes on the billing
    // plugin's own source code. It only checks code, never changes the app,
    // so skipping it is safe.
    lint {
        checkReleaseBuilds = false
        abortOnError = false
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName(
                if (uploadPassword != null) "upload" else "debug"
            )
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

dependencies {
    // FileProvider, for sharing finished videos (VideoShare.kt).
    implementation("androidx.core:core-ktx:1.13.1")
}
