plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "www.chamnet.co.tz.hodi_app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        // Keeps JVM 17 target compatibility intact
        jvmTarget = "17"
    }

    defaultConfig {
        applicationId = "www.chamnet.co.tz.hodi_app"

        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion

        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
        }
    }

    // Fixed for Kotlin DSL type safety
    applicationVariants.all {
        val variant = this
        variant.outputs.configureEach {
            val outputImpl = this as? com.android.build.gradle.internal.api.BaseVariantOutputImpl

            // Safely extracts the version string from Flutter's compiler bridge
            val flutterVersionName = project.findProperty("flutter-version-name") ?: "1.0.0"

            outputImpl?.outputFileName = "HodiApp-v${flutterVersionName}.apk"
        }
    }
}

flutter {
    source = "../.."
}