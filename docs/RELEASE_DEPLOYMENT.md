# Release deployment

## Artifacts produced by this repository

| Artifact | Path | Size |
| --- | --- | --- |
| Signed release APK (universal, arm64-v8a + x86_64) | `build/app/outputs/flutter-apk/app-release.apk` | ~84.3 MB |
| Signed release Android App Bundle | `build/app/outputs/bundle/release/app-release.aab` | ~77.4 MB |
| Debug APK (emulator/smoke testing) | `build/app/outputs/flutter-apk/app-debug.apk` | ~193 MB |

`app-release.apk` is signed with the upload key (`CN=MobiMind AI, O=M2H Web Solution`), certificate SHA-1 `53:A6:36:C8:53:F2:8F:EE:F0:27:C3:6B:FC:D4:B4:0B:1A:1B:7F:00`, SHA-256 `A7:AF:9A:D3:93:65:D3:C2:E8:12:35:49:35:27:22:CF:17:76:29:13:8D:3E:C1:FE:F4:45:BF:01:15:67:F4:53`. Verify with:

```powershell
$apksigner = Get-ChildItem "$env:LOCALAPPDATA\Android\Sdk\build-tools" -Directory | Sort-Object Name -Descending | Select-Object -First 1 | ForEach-Object { Join-Path $_.FullName "apksigner.bat" }
& $apksigner verify --print-certs build\app\outputs\flutter-apk\app-release.apk
```

## Signing configuration

- Keystore: `android/app/upload-keystore.jks` — alias `mobimind-upload`, RSA upload key owned by `CN=MobiMind AI, OU=MobiMind, O=M2H Web Solution, L=Surat, ST=Gujarat, C=IN`.
- Credentials: `android/key.properties` (`storePassword`, `keyPassword`, `keyAlias`, `storeFile=upload-keystore.jks`). `storeFile` is resolved by Gradle relative to `android/app`.
- Both `android/key.properties` and `android/app/upload-keystore.jks` are git-ignored. **Back them up in a secure vault.** If the upload key is lost, use Play App Signing key reset.

`android/app/build.gradle.kts`:

- `applicationId = "in.m2hwebsolution.mobimind"`, `compileSdk = 36`, `targetSdk = 36`, `minSdk = 24`, `ndkVersion = "28.2.13676358"`.
- `release` build type uses the upload signing config, `isMinifyEnabled = true`, `isShrinkResources = true`, `proguard-rules.pro`.
- `abiFilters += listOf("arm64-v8a", "x86_64")` in `defaultConfig`.
- Kotlin/AGP: AGP 9.3.1 with built-in Kotlin (Kotlin 2.4.20), `jvmTarget = JVM_17`. Do **not** add the `kotlin-android` plugin; `gradle.properties` keeps `android.builtInKotlin=false` / `android.newDsl=false` for template compatibility.
- `google-services` plugin 4.6.0 reads `android/app/google-services.json` (new `mobimind-ai` project, see `docs/FIREBASE_SETUP.md`).

## R8 / ProGuard notes

`android/app/proguard-rules.pro` keeps Flutter embedding, Firebase/Play Services, Tink, sqlite3 and JNI callback classes. It includes:

```
-dontwarn com.google.android.play.core.**
```

The Flutter embedding references Play Core split-install classes, but MobiMind does not use Play Feature Delivery / deferred components, so Play Core is intentionally not bundled and R8 warnings about it are benign. Without this rule `minifyReleaseWithR8` fails with missing `com.google.android.play.core.splitcompat.SplitCompatApplication` / `splitinstall.*` classes.

## Android Lint note (JDK 17 vs AGP 9.3.1)

AGP 9.3.1's bundled lint crashes on JDK 17 with:

```
java.lang.NoSuchMethodError: 'java.lang.Object java.util.List.removeLast()'
```

because lint calls a Java 21 `SequencedCollection` API. This machine has Temurin JDK 17.0.21 and no JDK 21 / Android Studio JBR installed. Release builds are still compiled, R8-shrunk and packaged normally; only `lintVital*` is disabled:

- `android/app/build.gradle.kts`: `android { lint { checkReleaseBuilds = false } }`
- `android/build.gradle.kts`: `subprojects { plugins.withId("com.android.library") { extensions.configure<LibraryExtension>("android") { lint { checkReleaseBuilds = false } } } }`

To run Android lint yourself, install JDK 21+ and either put it on `JAVA_HOME` / `org.gradle.java.home` or run `./gradlew lint` with it, then optionally remove those two exclusions.

## Build commands

```powershell
flutter pub get
flutter build apk --release         # build\app\outputs\flutter-apk\app-release.apk
flutter build appbundle --release   # build\app\outputs\bundle\release\app-release.aab
```

With Google Sign-In configured on `mobimind-ai` (see `docs/FIREBASE_SETUP.md`; `151263336461-jns1ukumdiuqluhv5bp13antk3a6k215.apps.googleusercontent.com` is also the built-in default):

```powershell
flutter build apk --release --dart-define=GOOGLE_SERVER_CLIENT_ID=151263336461-jns1ukumdiuqluhv5bp13antk3a6k215.apps.googleusercontent.com
flutter build appbundle --release --dart-define=GOOGLE_SERVER_CLIENT_ID=151263336461-jns1ukumdiuqluhv5bp13antk3a6k215.apps.googleusercontent.com
```

### `--split-per-abi` caveat

`flutter build apk --release --split-per-abi` fails because Gradle's `ndk.abiFilters` (`arm64-v8a`, `x86_64`) conflicts with Flutter's injected ABI splits. Build the universal APK (`flutter build apk --release`) or publish the AAB and let Play split by ABI. If per-ABI APKs are required for direct distribution, move `abiFilters` out of `defaultConfig` into flavor/build-type dimensions and mirror the same set in the split configuration.

## Play Console upload checklist

1. Create the app in Play Console with package `in.m2hwebsolution.mobimind`, default language English, app name **MobiMind AI**, free, category **Tools** (or Productivity).
2. Enroll in Play App Signing; upload `app-release.aab`.
3. Add the Play app-signing SHA-1 (and SHA-256) to Firebase `mobimind-ai` → Project settings → Android app (in addition to the upload/debug SHA-1s already added). Google Sign-In and Firebase Auth rely on this fingerprint.
4. Complete **App content**: privacy policy URL (host `PRIVACY_POLICY.md` publicly — a URL must be supplied by the owner; no external URL is hardcoded in the app), Data safety (`docs/DATA_SAFETY.md`), content rating questionnaire (no user-generated public content sharing; chat is local/optional sync), target audience, ads declaration (**no ads**), news declaration (**not a news app**), government app, financial features, health features — all "No".
5. Store listing: use copy and assets from `docs/PLAY_STORE_LISTING.md`; upload the icon (`docs/store_assets/play_store_icon_512.png`, 512×512), feature graphic (`docs/store_assets/play_store_feature_graphic.png`, 1024×500), and at least 2 phone screenshots you capture from a device/emulator (none are fabricated in this repository).
6. Android 15/16 compliance verified: edge-to-edge UI, `data_extraction_rules.xml`, predictive back callback, `targetSdk 36`, and 16 KB ELF page-size alignment (`0x4000`) on `arm64-v8a/libmobimind_llama.so`.
6. **Data safety** summary: collects account info (email/name/photo if user signs in) and app activity (chat content if sync enabled); data is encrypted in transit; user can request deletion (in-app Delete account wipes cloud data + Auth user and local chat data, models stay local); no data sold, no ads/analytics SDKs.
7. Create an internal testing release first, install from Play, verify onboarding → offline chat → account screen.

## Release hygiene

- Version is `1.0.0+1` in `pubspec.yaml`; bump both for each upload.
- Do not commit `android/key.properties`, `android/app/upload-keystore.jks`, or generated build outputs.
- `firebase/firestore.rules` deployed to `mobimind-ai` `(default)`; redeploy only with `--project mobimind-ai` (see `docs/FIREBASE_SETUP.md`).
