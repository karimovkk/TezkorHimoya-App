plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "uz.tezkorhimoya.tezkor_himoya_app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "uz.tezkorhimoya.tezkor_himoya_app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 24 // flutter_secure_storage, livekit_client
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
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
    // Ilova qulfi (local_auth): LaunchTheme/NormalTheme ota-mavzusi Theme.AppCompat.
    implementation("androidx.appcompat:appcompat:1.6.1")
    // Ilova qulfi: faqat kuchli (Class 3) biometrika oynasi (AppLockPlugin.kt) — local_auth bilan bir xil versiya.
    implementation("androidx.biometric:biometric:1.1.0")
    // "Mijozdan hujjat so'rash": hujjat skaneri (docscan/DocScannerPlugin.kt) — Google ML Kit
    // (Play xizmatlari oynasi, KAMERA ruxsatisiz); 16.0.0 — Google Maven'dagi oxirgi barqaror versiya.
    implementation("com.google.android.gms:play-services-mlkit-document-scanner:16.0.0")
    // Skaner — "Matn" (2026-11-24): sahifadagi yozuvni telefonning o'zida o'qish (lotin yozuvi;
    // model Play xizmatlari orqali bir marta yuklanadi, ilova hajmi o'smaydi) — DocScannerPlugin.kt.
    implementation("com.google.android.gms:play-services-mlkit-text-recognition:19.0.1")
}
