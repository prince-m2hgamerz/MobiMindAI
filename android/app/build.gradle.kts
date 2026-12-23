import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // Processes android/app/google-services.json for Firebase Auth / Firestore.
    id("com.google.gms.google-services")
    // The Flutter Gradle Plugin must be applied after the Android plugin.
    // Kotlin support is provided by the Flutter Gradle plugin (built-in Kotlin).
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing credentials live outside version control (android/key.properties).
// See docs/RELEASE_DEPLOYMENT.md for the expected keys and how to create the keystore.
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val hasReleaseKeystore = keystorePropertiesFile.exists()
if (hasReleaseKeystore) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "in.m2hwebsolution.mobimind"
    compileSdk = 36
    ndkVersion = "28.2.13676358"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "in.m2hwebsolution.mobimind"
        // Android 7.0 (API 24) is the floor for the bundled llama.cpp build and
        // the Firebase SDKs used by optional sync.
        minSdk = 24
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // MobiMind ships native inference for 64-bit ARM phones (arm64-v8a)
        // and x86_64 emulators only. 32-bit ABIs are intentionally excluded.
        ndk {
            abiFilters += listOf("arm64-v8a", "x86_64")
        }
    }

    signingConfigs {
        create("release") {
            if (hasReleaseKeystore) {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            // Never fall back to the debug key for a production artifact: if
            // key.properties is missing the build fails and points to the docs.
            signingConfig = if (hasReleaseKeystore) {
                signingConfigs.getByName("release")
            } else {
                throw GradleException(
                    "Missing android/key.properties. Create a release keystore and " +
                        "key.properties as described in docs/RELEASE_DEPLOYMENT.md before " +
                        "building a release artifact."
                )
            }
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }

    packaging {
        resources {
            excludes += setOf(
                "META-INF/DEPENDENCIES",
                "META-INF/LICENSE",
                "META-INF/LICENSE.txt",
                "META-INF/NOTICE",
                "META-INF/NOTICE.txt",
                "META-INF/AL2.0",
                "META-INF/LGPL2.1"
            )
        }
    }

    lint {
        // See android/build.gradle.kts: AGP 9.3.1 lint cannot run on JDK 17.
        // Use `./gradlew lint` with JDK 21+ when static Android lint is needed.
        checkReleaseBuilds = false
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
