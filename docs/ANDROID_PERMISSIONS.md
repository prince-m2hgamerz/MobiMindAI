# Android permissions and privacy posture

Manifest: `android/app/src/main/AndroidManifest.xml`

## Permissions declared by the app

| Permission | Purpose |
| --- | --- |
| `android.permission.INTERNET` | User-initiated model downloads from `huggingface.co` over HTTPS; optional Firebase Auth and Firestore sync. No other network use. |
| `android.permission.ACCESS_NETWORK_STATE` | Lets connectivity-aware UI and download retries know whether a network exists. |

No `READ_EXTERNAL_STORAGE`, `WRITE_EXTERNAL_STORAGE`, `READ_MEDIA_*`, camera, microphone, location, contacts, SMS, call log, `AD_ID`, `POST_NOTIFICATIONS` or `WAKE_LOCK` permission is requested. Models and the SQLite database are stored in the app's private internal storage (`getApplicationSupportDirectory`), so no runtime storage permission is needed.

## Library-merged permissions (not written by app code)

APK manifest inspection (`aapt2 dump badging`) shows these additional entries merged from dependencies:

| Merged permission | Source | Notes |
| --- | --- | --- |
| `android.permission.USE_BIOMETRIC` | `google_sign_in_android` / androidx | Declared by the library; the app does not prompt for biometrics. |
| `android.permission.USE_FINGERPRINT` | same dependency chain | Legacy alias declared by the library; no fingerprint prompt exists in app code. |
| `com.google.android.providers.gsf.permission.READ_GSERVICES` | Firebase / Google Play services libraries | Standard Google services permission used by Firebase Auth / Firestore. |
| `in.m2hwebsolution.mobimind.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` | androidx.core | Signature-level self permission for dynamically registered receivers. |

If Play review asks you to minimize these further, remove `USE_BIOMETRIC`/`USE_FINGERPRINT` with `tools:node="remove"` only after verifying that the Google Sign-In version in use still works; document the result in the release notes. Do not remove permissions required by Firebase if accounts are enabled.

## Application settings

- `android:allowBackup="false"` and `android:dataExtractionRules="@xml/data_extraction_rules"` — disables automatic cloud backup and device-to-device transfer of private chats, settings, and downloaded models across Android 6–16.
- `android:fullBackupContent="false"` — no cloud backup claims on Android 6–11.
- `android:usesCleartextTraffic="false"` — all network traffic is HTTPS.
- `android:enableOnBackInvokedCallback="true"` — predictive back on Android 13+.
- Edge-to-edge system UI (`SystemUiMode.edgeToEdge`) for Android 15/16 (`targetSdk = 36`).
- 16 KB ELF page-size compliance verified on `arm64-v8a/libmobimind_llama.so` (`LOAD` segments aligned to `0x4000`).
- `android:hardwareAccelerated="true"`.
- `minSdk = 24`, `targetSdk = 36`, `compileSdk = 36`.
- `abiFilters`: `arm64-v8a`, `x86_64` (native inference library is CPU-only).
- `android:label="MobiMind AI"`.

## Queries (Android 11+ package visibility)

The manifest declares `<queries>` only for `PROCESS_TEXT` (Flutter text processing) and `VIEW` intents with `https`/`http` schemes (opening model repository/license/policy links via `url_launcher`).

## What data leaves the device

- **Model downloads:** HTTPS GET to `huggingface.co` allowlisted catalog paths; the host sees the device IP and model requested, as with any download. No personal data is attached.
- **Optional Firebase account / sync:** only if the user signs in and enables sync under the new `mobimind-ai` project. Data written by the app: display name, email, optional photo URL, timestamps and chat conversations/messages. Rules restrict every document to the owning user. Data is stored in the `(default)` database in `asia-south1`.
- **No analytics, ads, crash reporting, telemetry or cloud AI calls.**
- **Background downloads:** not implemented. Downloads stop when the process is killed and resume from the partial file next launch.

## iOS notes

`ios/Runner/Info.plist` currently has no third-party permission prompts; the Firebase plist is scoped to `mobimind-ai`. Native inference is not built for iOS in this repository (see `docs/MODEL_INTEGRATION.md`). Add `NSAppTransportSecurity` exceptions only if a required endpoint is not HTTPS (none should be).
