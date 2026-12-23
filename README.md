<div align="center">

<img src="assets/branding/app_icon.png" alt="MobiMind AI Logo" width="112" height="112" />

# MobiMind AI

**Download your AI once. Chat anywhere. No internet required.**

Offline-first mobile AI chat powered by **Flutter**, **Dart FFI**, and vendored **llama.cpp** — running open-weight GGUF language models **100% on-device** with zero cloud AI fallback and an Apple iOS-inspired **Liquid Glass** interface.

![Platform](https://img.shields.io/badge/Platform-Android%20(arm64--v8a%20%7C%20x86__64)-C65D3B?style=flat-square&logo=android&logoColor=white)
![Flutter](https://img.shields.io/badge/Flutter-3.50.3%20%7C%20Dart%203.14-02569B?style=flat-square&logo=flutter&logoColor=white)
![Engine](https://img.shields.io/badge/Engine-llama.cpp%20(CPU%20GGUF)-19191D?style=flat-square)
![Target SDK](https://img.shields.io/badge/Android%20Target-API%2036%20(16%20KB%20aligned)-2F7A4D?style=flat-square)
![Models](https://img.shields.io/badge/Verified%20Catalog-39%20GGUF%20Models-A64627?style=flat-square)
![Privacy](https://img.shields.io/badge/Inference-100%25%20On--Device-2F7A4D?style=flat-square)

</div>

---

## Table of Contents

- [Overview & Feature Matrix](#overview--feature-matrix)
- [System Architecture](#system-architecture)
- [On-Device Inference & Thinking-Tag Rescue Pipeline](#on-device-inference--thinking-tag-rescue-pipeline)
- [Verified Model Catalog (39 Models / 8 Families)](#verified-model-catalog-39-models--8-families)
- [Model Download & SHA-256 Verification Flow](#model-download--sha-256-verification-flow)
- [RAM Tiers & Memory Estimation Formula](#ram-tiers--memory-estimation-formula)
- [Navigation Map](#navigation-map)
- [Liquid Glass Design System](#liquid-glass-design-system)
- [Firebase Auth & Optional Cloud Sync](#firebase-auth--optional-cloud-sync)
- [Google Play Store Compliance Checklist](#google-play-store-compliance-checklist)
- [Repository Structure](#repository-structure)
- [Build, Test & Release Commands](#build-test--release-commands)
- [Troubleshooting](#troubleshooting)
- [Honest Limitations](#honest-limitations)
- [Documentation Index](#documentation-index)
- [Credits & Licenses](#credits--licenses)

---

## Overview & Feature Matrix

- **Application ID / iOS Bundle ID:** `in.m2hwebsolution.mobimind`
- **Version:** `1.0.0+1` (`minSdk 24`, `targetSdk 36`, `compileSdk 36`)
- **Dedicated Firebase Project:** `mobimind-ai` (project number `151263336461`, Firestore `(default)` in `asia-south1`)
- **Store Artwork:** [`docs/store_assets/play_store_icon_512.png`](docs/store_assets/play_store_icon_512.png) · [`docs/store_assets/play_store_feature_graphic.png`](docs/store_assets/play_store_feature_graphic.png)

| Area | Status | Implementation Details |
| --- | --- | --- |
| **Local LLM Inference** | Implemented (Android CPU) | Vendored `llama.cpp` (`b580dc116e822c85138c7dfcfc396ec60645cb23`), C shim (`native/mobimind_llama/`), Dart FFI isolate, prebuilt `arm64-v8a` & `x86_64` `.so` libs |
| **Reasoning Model Fix (`<think>`)** | Implemented | Live streaming tag parser (`thinking_parser.dart`), Qwen3 & SmolLM3 `/no_think` handling, history stripping, automatic rescue retry, `"Reasoning"` UI badges |
| **Liquid Glass UI/UX** | Implemented | Translucent pearl light & OLED obsidian dark themes, `BackdropFilter` floating chrome, directional specular rims, floating capsule tab dock |
| **Streaming Chat** | Implemented | Live token streaming, stop/cancel, regenerate, edit-and-resend, copy, GFM Markdown + `highlight.js` code blocks, auto-scroll |
| **Model Catalog & Fit Check** | Implemented | 39 verified GGUF models across 8 families, device RAM/storage reader via Kotlin `MethodChannel`, honest memory budget tiers |
| **Resumable Downloader** | Implemented | Dio streaming, HTTP `Range` / `206` resume, pause/retry/cancel, allowlisted `huggingface.co` HTTPS URLs, free-space check, SHA-256 verification |
| **Local Storage** | Implemented | Private SQLite database via Drift (`conversations`, `messages`, `installed_models`, `download_tasks`, `app_settings`) |
| **Optional Auth & Sync** | Live (`mobimind-ai`) | Firebase Auth (Email/Password + Google Sign-In) & Cloud Firestore owner-only LWW sync with tombstones |
| **Play Store Readiness** | Ready for Upload | Signed AAB/APK, R8 shrinking, edge-to-edge UI, `data_extraction_rules.xml`, 16 KB ELF page-size alignment, AI disclosures, store graphics |
| **No Ads / No Trackers / No Cloud AI** | Enforced | Zero analytics SDKs, zero advertising IDs, zero push tokens, zero cloud LLM fallback |

---

## System Architecture

MobiMind AI follows Clean Architecture + MVVM powered by **Riverpod 3**. Native inference runs inside a dedicated Dart `Isolate` so UI rendering stays smooth even during heavy CPU token decoding.

```mermaid
flowchart TB
    subgraph UI["Presentation Layer (Liquid Glass Flutter UI)"]
        Screens["17 Screens + 5-Tab Glass Dock"]
        Router["GoRouter Navigation"]
        Theme["AppTheme + AppGlassTokens"]
    end

    subgraph App["Application Layer (Riverpod 3)"]
        Env["AppEnvironment"]
        ChatCtrl["ChatController"]
        ModelMgmt["ModelManagement"]
        AcctCtrl["AccountController + SyncController"]
    end

    subgraph Domain["Domain Layer (Pure Dart)"]
        Models["ModelInfo · DeviceProfile · AppSettings"]
        MemEst["MemoryEstimator"]
        Prompt["PromptBuilder + ThinkingParser"]
    end

    subgraph Data["Data & Platform Layer"]
        DB["Drift SQLite (Local Private Storage)"]
        DL["DownloadManager (Dio + Range + SHA-256)"]
        DevCh["MethodChannel (MainActivity.kt)"]
        Worker["LlamaWorker Isolate (Dart FFI)"]
        Auth["AuthService (Firebase Auth + Google)"]
        Sync["SyncService (Cloud Firestore LWW)"]
    end

    subgraph Native["Native & External"]
        SO["libmobimind_llama.so (llama.cpp CPU)"]
        HF["huggingface.co (HTTPS Allowlist)"]
        FB["Firebase project: mobimind-ai"]
    end

    Screens --> Router
    Screens --> Theme
    Screens --> ChatCtrl
    Screens --> ModelMgmt
    Screens --> AcctCtrl
    ChatCtrl --> Prompt
    ChatCtrl --> Worker
    ChatCtrl --> DB
    ModelMgmt --> MemEst
    ModelMgmt --> DL
    ModelMgmt --> DB
    Env --> DevCh
    Worker --> SO
    DL --> HF
    AcctCtrl --> Auth
    AcctCtrl --> Sync
    Auth --> FB
    Sync --> FB
```

---

## On-Device Inference & Thinking-Tag Rescue Pipeline

Hybrid reasoning models (**Qwen3** and **SmolLM3**) sometimes emit empty `<think> </think>` blocks or exhaust their token budget inside hidden chain-of-thought tags when served through C++ ChatML templates. MobiMind AI prevents blank replies completely through a multi-stage Dart pipeline:

1. **Family-aware `/no_think` directive:** appends `\n/no_think` to the last user turn for `Qwen3` and prepends `/no_think\n` to the system prompt for `SmolLM3`.
2. **History sanitization:** `prompt_builder.dart` strips prior `<think>...</think>`, `<thought>...</thought>`, and `<|think|>...<|/think|>` blocks before building Turn 2+ prompts.
3. **Non-thinking sampling adjustments:** caps `topP <= 0.85`, `topK <= 20`, and disables `minP` (`0.0`) on suppressed reasoning requests.
4. **Live streaming tag parser:** `thinking_parser.dart` buffers partial tag prefixes and pure leading whitespace before the first visible token, routing reasoning events to a calm `"Reasoning on this device…"` indicator while streaming only clean answer text.
5. **Automatic rescue retry (1 attempt):** if Attempt 1 ends with an empty visible answer (early EOG after `</think>` or token exhaustion inside `<think>`), `llama_worker.dart` removes `/no_think`, adds a plain-text direct-answer system instruction, raises `temperature >= 0.75`, disables `minP` and `repeatPenalty`, picks a fresh seed, and retries automatically.
6. **Honest fallback:** if Attempt 2 still produces no visible text, the app emits `thinking_exhausted` and shows an actionable hint rather than persisting `<think> </think>`.

```mermaid
sequenceDiagram
    actor User
    participant UI as ChatScreen
    participant Ctrl as ChatController
    participant PB as PromptBuilder
    participant W as LlamaWorker Isolate
    participant P as ThinkingParser
    participant CPP as llama.cpp (CPU)

    User->>UI: Send prompt
    UI->>Ctrl: sendMessage(text)
    Ctrl->>PB: buildChatPrompt (strips old think tags)
    PB-->>Ctrl: Clean turn history
    Ctrl->>W: generate(modelFamily, disableThinking)
    W->>W: Inject /no_think + tune topP/topK/minP
    W->>CPP: Decode tokens
    loop Streaming tokens
        CPP-->>W: Raw token piece
        W->>P: parseThinkingResponse(raw, isComplete: false)
        alt Inside think/thought block
            P-->>W: reasoning event
            W-->>Ctrl: GenerationThinkingEvent
            Ctrl-->>UI: Show "Reasoning on this device..."
        else Visible answer text
            P-->>W: clean delta
            W-->>Ctrl: GenerationTokenEvent
            Ctrl-->>UI: Stream Markdown answer
        end
    end
    alt Empty answer after Attempt 1
        W->>W: Rescue retry (remove /no_think, temp >= 0.75, fresh seed)
        W->>CPP: Retry generation
        CPP-->>W: Direct visible response
    end
    W-->>Ctrl: GenerationDoneEvent (finishReason + stats)
    Ctrl-->>UI: Persist clean answer to SQLite
```

---

## Verified Model Catalog (39 Models / 8 Families)

Every model lives in [`assets/catalog/models_catalog.json`](assets/catalog/models_catalog.json) with pinned `huggingface.co` URLs, exact byte counts, and SHA-256 digests (`generatedAt: 2026-12-23T05:57:41.819Z`).

| Family | Developer | Variants | Quantizations | Size Range | Context Window | Mode | License |
| --- | --- | :---: | --- | --- | --- | --- | --- |
| **Gemma 2** | Google | 2 | `Q4_K_M`, `Q5_K_M` | 1.63 – 1.83 GB | 8K | Direct | Gemma Terms of Use |
| **Gemma 3** | Google | 6 | `Q4_0`, `Q4_K_M`, `Q6_K`, `Q8_0` | 688 MB – 3.04 GB | 32K – 128K | Direct | Gemma Terms of Use |
| **Llama 3.2** | Meta | 5 | `Q4_0`, `Q4_K_M`, `Q8_0` | 737 MB – 1.93 GB | 128K | Direct | Llama 3.2 Community |
| **Qwen2.5** | Alibaba Qwen | 6 | `Q4_0`, `Q4_K_M`, `Q8_0` | 409 MB – 1.81 GB | 32K | Direct | Apache-2.0 |
| **Qwen3** | Alibaba Qwen | 6 | `Q2_K`, `Q4_0`, `Q4_K_M` | 283 MB – 2.38 GB | 40K | **Reasoning** (`<think>` handled) | Apache-2.0 |
| **SmolLM2** | Hugging Face | 9 | `Q2_K`, `Q4_0`, `Q4_K_M`, `Q8_0` | 88 MB – 1.01 GB | 8K | Direct | Apache-2.0 |
| **SmolLM3** | Hugging Face | 2 | `Q4_0`, `Q4_K_M` | 1.73 – 1.83 GB | 64K | **Reasoning** (`<think>` handled) | Apache-2.0 |
| **TinyLlama** | TinyLlama | 3 | `Q4_0`, `Q4_K_M`, `Q5_K_M` | 608 – 747 MB | 2K | Direct | Apache-2.0 |

> **Tip:** Models in **Qwen3** and **SmolLM3** display a subtle **Reasoning** pill inside the catalog and family browser, and `ModelDetailsScreen` shows an advisory banner for hybrid reasoning models and extreme `Q2_K` quantization (`qwen3-0-6b-q2-k`). For the fastest, most predictable responses on budget devices, start with **SmolLM2**, **Qwen2.5**, or **Llama 3.2**.

---

## Model Download & SHA-256 Verification Flow

```mermaid
flowchart LR
    Start["User taps Download"] --> Host["Validate HTTPS + allowlisted huggingface.co host"]
    Host --> Space["Check free internal storage"]
    Space --> Queue["Persist DownloadTask in SQLite (max 2 concurrent)"]
    Queue --> Stream["Dio stream to .part file (HTTP Range / 206 resume)"]
    Stream --> Pause{"Paused or app closed?"}
    Pause -- Yes --> Persist["Keep .part offset for later Resume"]
    Pause -- No --> Hash["Compute SHA-256 digest"]
    Hash --> Match{"Matches catalog digest?"}
    Match -- No --> Fail["Delete corrupt file + mark Failed"]
    Match -- Yes --> Move["Atomic move to app support models dir"]
    Move --> Ready["Register InstalledModel (100% offline ready)"]
```

---

## RAM Tiers & Memory Estimation Formula

Device telemetry is read on Android via `MainActivity.kt` (`ActivityManager.MemoryInfo`, `StatFs`, ABI list, CPU cores, thermal status, OpenGL ES). Recommendations are **honest estimates**, never speed or stability guarantees:

```text
requiredRamBytes = weightsBytes + (kvBytesPerToken × contextTokens) + max(64 MB, 0.12 × weightsBytes)
```

| RAM Tier | Typical Device | Recommended Model Class |
| --- | --- | --- |
| **2 GB** | Entry-level / Android Go | Ultra-lightweight (`SmolLM2 135M`, `360M`) |
| **3–4 GB** | Budget phones | Compact `0.5B – 1B` quantized models (`Q4_0` / `Q4_K_M`) |
| **6–8 GB** | Mid-range phones | `1.5B – 3B` models (`Qwen2.5 1.5B`, `Llama 3.2 1B/3B`, `Gemma 3`) |
| **12–16 GB** | Flagship phones | Larger `3B – 4B` models with generous context |
| **24–32 GB** | Tablets / high-RAM flagships | Full catalog at upper automatic context caps |

Fit badges: **Runs well** (fits inside `safeBudgetBytes`), **May run** (fits inside tighter `tightBudgetBytes`), **Not recommended** (exceeds both budgets).

---

## Navigation Map

On phones (`< 900 px` wide), `AppShell` renders a floating **iOS 26 Liquid Glass capsule dock** over `extendBody: true` with `108 px` scroll clearance on every tab. At `>= 900 px` wide, it switches to a frosted translucent sidebar rail.

```mermaid
flowchart TD
    Splash["/  SplashScreen"] --> Check{"Onboarding complete?"}
    Check -- No --> Onboard["/onboarding  OnboardingScreen"]
    Onboard --> SignIn["/sign-in  SignInScreen (optional)"]
    Check -- Yes --> Shell["AppShell (LiquidGlassBackdrop + Glass Dock / Rail)"]
    SignIn --> Shell

    Shell --> T1["/chat  HomeScreen (New Chat)"]
    Shell --> T2["/history  ChatHistoryScreen"]
    Shell --> T3["/models  ModelDiscoveryScreen"]
    Shell --> T4["/discover  DiscoverScreen"]
    Shell --> T5["/settings  SettingsScreen"]

    T1 --> Chat["/chat/:id  ChatScreen"]
    T2 --> Chat
    T3 --> Details["/models/:id  ModelDetailsScreen"]
    T3 --> Installed["/installed  InstalledModelsScreen"]
    T3 --> Downloads["/downloads  DownloadManagerScreen"]
    T3 --> Compat["/compatibility  DeviceCompatibilityScreen"]
    T4 --> T1
    T5 --> Account["/account  AccountScreen"]
    T5 --> About["/about  AboutScreen"]
    T5 --> Privacy["/privacy  PrivacyPolicyScreen"]
    T5 --> Installed
    T5 --> Downloads
    T5 --> Compat
    RouterError["Unknown URI"] --> NotFound["NotFoundScreen"]
```

---

## Liquid Glass Design System

Crafted for optical depth, high readability, and smooth 60–120 fps scrolling:

- **`LiquidGlassBackdrop`**: subtle warm peach, cool sky, and sand radial orbs refracted behind translucent glass chrome.
- **`GlassSurface`**: real `BackdropFilter` optical blur + linear specular sheen + directional `_GlassRimPainter` inner highlight (used for floating tab dock, composer, app bars, icon buttons, dialogs, and CTAs).
- **`GlassCard`**: matching translucent tint, rim highlight, and layered soft shadow *without* per-row GPU blur passes inside long scrolling lists.
- **`GlassSegmentedControl` & `LiquidGlassTabBar`**: sliding frosted pill indicators for theme selection, sign-in/sign-up toggle, and bottom navigation.

| Token | Light (Liquid Glass Pearl) | Dark (OLED Obsidian) | Role |
| --- | --- | --- | --- |
| `background` | `#F4F3EF` | `#0B0B0D` | Canvas beneath ambient orbs |
| `surface` | `#FFFFFF` | `#18181B` | Elevated panels & controls |
| `ink` | `#121214` | `#F8F7F4` | Primary typography |
| `accent` | `#C65D3B` | `#E07E5C` | Brand terracotta & active indicators |
| `codeBackground` | `#19191D` | `#08080A` | Syntax-highlighted fenced code blocks |
| `fontSans` | `Inter` (bundled OFL) | `Inter` (bundled OFL) | UI, controls, body prose |
| `fontSerif` | `Lora` (bundled OFL) | `Lora` (bundled OFL) | Editorial display headings |
| `fontMono` | `JetBrains Mono` (bundled OFL) | `JetBrains Mono` (bundled OFL) | Code blocks, hashes, sampling values |

---

## Firebase Auth & Optional Cloud Sync

MobiMind AI uses a **dedicated Firebase project** (`mobimind-ai`, project number `151263336461`) and never shares a database with any other app. Offline chat works completely without signing in.

```mermaid
flowchart LR
    Local["Local Drift SQLite"] -->|User enables sync| Auth["Firebase Auth (Email / Google)"]
    Auth --> Rules["Owner-only Security Rules (request.auth.uid == userId)"]
    Rules --> FS["Cloud Firestore: (default) in asia-south1"]
    FS --> Path["users/{uid}/conversations/{cid}/messages/{mid}"]
    FS -->|Incremental updatedAt watermark| Pull["LWW Merge + Soft-Delete Tombstones"]
    Pull --> Local
```

- **Android App ID:** `1:151263336461:android:ae3b4a0a0ea75f222e1d44`
- **iOS App ID:** `1:151263336461:ios:a93fcac27c3083362e1d44`
- **Web / Server OAuth Client (`client_type: 3`):** `151263336461-jns1ukumdiuqluhv5bp13antk3a6k215.apps.googleusercontent.com`
- **Android OAuth Clients (`client_type: 1`):** release & debug clients live in `android/app/google-services.json`
- **Registered Fingerprints:** debug SHA-1 (`70:0C:…:E7`), release upload SHA-1 (`53:A6:…:00`), release upload SHA-256 (`A7:AF:…:53`)
- **Security Rules:** deny-by-default owner-only rules deployed via `firebase/firestore.rules`; model weights and app settings are **never** uploaded.

See [`docs/FIREBASE_SETUP.md`](docs/FIREBASE_SETUP.md) for complete setup and rule deployment instructions.

---

## Google Play Store Compliance Checklist

| Requirement | Status | Details |
| --- | --- | --- |
| **Target SDK 36 & Edge-to-Edge** | Ready | `compileSdk = 36`, `targetSdk = 36`, `SystemUiMode.edgeToEdge` in `main.dart` |
| **16 KB ELF Page-Size Alignment** | Verified | `arm64-v8a/libmobimind_llama.so` `LOAD` segments aligned to `0x4000` |
| **Minimal Permissions & HTTPS Only** | Verified | Only `INTERNET` + `ACCESS_NETWORK_STATE`; `usesCleartextTraffic="false"` |
| **Android 12–16 Backup / Transfer Rules** | Ready | `android:allowBackup="false"`, `fullBackupContent="false"`, `data_extraction_rules.xml` |
| **Predictive Back Gesture** | Ready | `android:enableOnBackInvokedCallback="true"` |
| **In-App Account & Data Deletion** | Ready | `Account → Delete account` wipes Firestore docs, Auth user, and local chats |
| **Generative AI Disclosures** | Ready | AI disclaimer beneath chat composer + honest limitations & issue-reporting note on About |
| **Store Listing Graphics** | Ready | `docs/store_assets/play_store_icon_512.png` (512×512) & `play_store_feature_graphic.png` (1024×500) |
| **Play Console Manual Steps** | Owner Action | Add Play App Signing SHA-1/256 to `mobimind-ai`, host `PRIVACY_POLICY.md` at HTTPS URL, capture 2–8 real device screenshots, fill Data Safety / content rating forms |

See [`docs/PLAY_STORE_LISTING.md`](docs/PLAY_STORE_LISTING.md), [`docs/DATA_SAFETY.md`](docs/DATA_SAFETY.md), and [`docs/RELEASE_DEPLOYMENT.md`](docs/RELEASE_DEPLOYMENT.md).

---

## Repository Structure

```text
MobiMindAI/
├── lib/
│   ├── main.dart                     # Edge-to-edge bootstrap & splash launcher
│   ├── application/                  # Riverpod 3 controllers & providers
│   ├── domain/
│   │   ├── chat/                     # prompt_builder.dart, thinking_parser.dart
│   │   └── models/                   # ModelInfo, DeviceProfile, MemoryEstimator, AppSettings
│   ├── data/
│   │   ├── auth/                     # Firebase Auth + google_sign_in 7
│   │   ├── catalog/                  # Verified JSON catalog loader/validator
│   │   ├── device/                   # Android MethodChannel reader
│   │   ├── downloads/                # Dio resumable downloader + SHA-256 verifier
│   │   ├── inference/                # Dart FFI bindings, llama_worker isolate, rescue retry
│   │   ├── local/                    # Drift SQLite AppDatabase & mappers
│   │   └── sync/                     # Firestore LWW sync with tombstones
│   └── presentation/
│       ├── router/                   # GoRouter branches, detail routes, NotFoundScreen
│       ├── theme/                    # AppTheme, AppColors, AppGlassTokens
│       ├── screens/                  # All 17 screens
│       ├── utils/                    # Formatters, links, model UI advisories
│       └── widgets/                  # liquid_glass.dart, app_shell, composer, markdown, brand_mark
├── native/mobimind_llama/            # C shim wrapping vendored llama.cpp
├── third_party/llama.cpp/            # Pinned llama.cpp source tree
├── android/                          # Gradle Kotlin DSL, ProGuard, jniLibs, data_extraction_rules.xml
├── ios/                              # Runner config, Info.plist, GoogleService-Info.plist
├── assets/                           # models_catalog.json, branding PNGs, bundled fonts
├── tool/                             # build_catalog.mjs, render_branding_test.dart, render_store_assets_test.dart
├── test/                             # Unit, thinking parser, download manager & widget tests
├── firebase/                         # firestore.rules & firestore.indexes.json (mobimind-ai)
└── docs/                             # Store assets, Play Store listing, Data safety, Firebase, testing
```

---

## Build, Test & Release Commands

**Requirements:** Flutter `3.50.3` / Dart `3.14.x`, Android SDK 36, NDK `28.2.13676358`, JDK 17 (Gradle / AGP `9.3.1`).

```powershell
# Install packages
flutter pub get

# Static analysis & automated tests
flutter analyze lib test
flutter test --reporter expanded --timeout 60s

# Regenerate branding icons & Play Store graphics
flutter test tool/render_branding_test.dart
flutter test tool/render_store_assets_test.dart

# Build signed release APK & Google Play App Bundle (AAB)
flutter build apk --release --dart-define=GOOGLE_SERVER_CLIENT_ID=151263336461-jns1ukumdiuqluhv5bp13antk3a6k215.apps.googleusercontent.com
flutter build appbundle --release --dart-define=GOOGLE_SERVER_CLIENT_ID=151263336461-jns1ukumdiuqluhv5bp13antk3a6k215.apps.googleusercontent.com
```

> Release signing expects git-ignored `android/key.properties` and `android/app/upload-keystore.jks` — **never commit them**. Avoid `--split-per-abi` because `ndk.abiFilters` (`arm64-v8a`, `x86_64`) conflicts with Flutter's injected ABI splits; publish the universal AAB to Google Play instead.

---

## Troubleshooting

### Models return only `<think> </think>` or empty replies
- **Cause:** Hybrid reasoning models (`Qwen3`, `SmolLM3`) emit hidden chain-of-thought tags inside C++ ChatML templates. Earlier versions saved raw tags and fed them back on Turn 2+, poisoning subsequent replies.
- **Fix:** Fixed automatically in `thinking_parser.dart`, `prompt_builder.dart`, `llama_worker.dart` (live filtering + `/no_think` directive + sampling tuning + automatic rescue retry), and `chat_controller.dart`.
- **Tip:** If an older conversation already contains saved `<think> </think>` messages from a previous build, they are cleanly hidden in the UI and stripped from future prompts — starting a fresh chat gives the cleanest results. Prefer `Q4_0` or `Q4_K_M` over `Q2_K` (`qwen3-0-6b-q2-k`) for coherent answers.

### `Google sign-in failed: [28444] developer console is not set up correctly`
- **Cause:** Android Credential Manager / Google Sign-In requires a matching `client_type: 1` OAuth 2.0 client in `android/app/google-services.json` for `(package_name, signing_SHA-1)`. Google forbids duplicate `(package_name, SHA-1)` bindings across different Firebase/GCP projects.
- **Fix:** Remove any conflicting Android OAuth client from older projects in Google Cloud Console, register your debug, upload, and **Play App Signing** SHA-1/SHA-256 fingerprints on `mobimind-ai`, download a fresh `google-services.json`, and rebuild.

### Android Lint `NoSuchMethodError: List.removeLast()` during release builds
- AGP `9.3.1` lint calls Java 21 `SequencedCollection` APIs while this machine builds on JDK 17. `lint.checkReleaseBuilds = false` is configured intentionally; compilation, R8 shrinking, and packaging run normally. Install JDK 21+ if you want to run `./gradlew lint` locally.

---

## Honest Limitations

- **CPU-only inference:** Vulkan, GPU, OpenCL, and Metal offload are currently disabled; replies are slower on older CPUs and devices may warm up during long answers.
- **Foreground downloads:** Downloads run while the app is open; if Android terminates the process, active tasks pause and resume from the `.part` file next launch.
- **iOS native build pending:** `ios/` project files, `Info.plist`, and Firebase config are included, but `libmobimind_llama` is not yet compiled for iOS.
- **Small model accuracy:** On-device quantized models can hallucinate or make mistakes — always verify important information.

---

## Documentation Index

- [`docs/FIREBASE_SETUP.md`](docs/FIREBASE_SETUP.md) — dedicated `mobimind-ai` project, Firestore rules/indexes, OAuth clients & SHA fingerprints
- [`docs/MODEL_INTEGRATION.md`](docs/MODEL_INTEGRATION.md) — `llama.cpp` FFI architecture, native Android builds, catalog schema
- [`docs/MODEL_LICENSES.md`](docs/MODEL_LICENSES.md) — upstream model licenses and in-app disclosure mapping
- [`docs/ANDROID_PERMISSIONS.md`](docs/ANDROID_PERMISSIONS.md) — manifest & merged permissions, privacy posture, Android 15/16 flags
- [`docs/RELEASE_DEPLOYMENT.md`](docs/RELEASE_DEPLOYMENT.md) — keystore, signing, APK/AAB builds, R8 rules, lint note
- [`PRIVACY_POLICY.md`](PRIVACY_POLICY.md) & [`docs/PRIVACY_POLICY.md`](docs/PRIVACY_POLICY.md) — full privacy policy (also bundled in-app at `/privacy`)
- [`docs/DATA_SAFETY.md`](docs/DATA_SAFETY.md) — Google Play Data safety answer key
- [`docs/PLAY_STORE_LISTING.md`](docs/PLAY_STORE_LISTING.md) — store copy, graphics paths, and Play Console checklist
- [`docs/TESTING.md`](docs/TESTING.md) — automated suite, emulator checklist, and platform notes

---

## Credits & Licenses

- **Inference engine:** [llama.cpp](https://github.com/ggml-org/llama.cpp) (MIT License), pinned at `b580dc116e822c85138c7dfcfc396ec60645cb23`
- **Model weights:** Distributed unmodified from original Hugging Face repositories under their respective licenses (Apache-2.0, Gemma Terms of Use, Llama 3.2 Community License); see [`docs/MODEL_LICENSES.md`](docs/MODEL_LICENSES.md)
- **Typography:** Inter, Lora, and JetBrains Mono (SIL Open Font License 1.1)
- **Built by:** M2H Web Solution · © 2026 MobiMind AI (not affiliated with or endorsed by upstream model publishers)
