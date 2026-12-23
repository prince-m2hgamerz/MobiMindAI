# MobiMind AI — Launch Checklist & Roadmap

Tracks the 37 pre-launch and post-launch review items across **Done in Code**, **External / Console Actions**, and **Planned Releases**.

## Done in Code

| # | Item | Status |
|---|---|---|
| 1 | In-app **Report response** on every AI reply (reason picker, optional note, snippet opt-in, local queue + Firestore write-only `/content_reports` inbox + share fallback) | Done |
| 2 | On-device safety filter screening severe restricted prompts (CSAM, self-harm + crisis helplines, explosives/CBRN, malware/cyberattack, violent crime) and outputs | Done |
| 3 | RAM tier thresholds fixed so 6 GB phones reporting ~5.1–5.5 GiB display `6 – 8 GB` instead of `3 – 4 GB` | Done |
| 4 | Consistent privacy wording across Settings, Account, Privacy Policy, and docs (distinguishes local-only vs optional cloud sync & reports) | Done |
| 5 | Standalone account-deletion web page ready to host (`docs/web/delete-account.html` + `docs/web/README.md`) | Done (needs hosting URL) |
| 7 | Thermal throttling protection: caps inference threads at 2 and pauses glass blur when `thermalStatus >= 2`, with warning banners | Done |
| 8 | Real measured decode speed (`tokens/sec`) recorded from chat replies and displayed on Device Compatibility | Done |
| 9 | KV-cache prefix reuse verified in `native/mobimind_llama/mobimind_llama.cpp` (`cached_tokens` + `llama_memory_seq_rm`) | Done |
| 10 | Context-trimming notice (`trimmedTurns`) shown in reply stats when older turns are dropped on 2K/8K models | Done |
| 11 | Prefill batch bumped (`nBatch = 512` on devices with >= 2 GiB safe budget when cool) + Arm KleidiAI `v1.32.0` compiled into `arm64-v8a/libmobimind_llama.so` (5.3 MB, `0x4000` 16 KB aligned, runtime-dispatched) | Done |
| 12 | Automatic model unload on `WidgetsBindingObserver.didHaveMemoryPressure()` when idle | Done |
| 13 | Quality-weighted model recommendation (`modelQualityScore`) prefers capable models (e.g. Qwen2.5 1.5B / Gemma 3 1B / Llama 3.2 1B) over SmolLM2 135M when RAM allows | Done |
| 14 | Grouped model cards in AI Models (`Smaller`, `Balanced`, `Better` variant chips under one card per base model) | Done |
| 16 | **Wi-Fi-only downloads** toggle in Settings & Downloads (checked via `connectivity_plus`) | Done |
| 19 | Direct **Download recommended model** action on the final onboarding slide | Done |
| 20 | Plain-language labels (`Smaller`, `Balanced`, `Better`); raw `Q4_K_M`, KV cache, repo, and SHA-256 tucked under **Advanced technical details** | Done |
| 21 | Terracotta accent (`#C65D3B` / `#E07E5C`) preserved across the Liquid Glass UI | Done |
| 22 | **Reduce transparency** toggle in Settings → Appearance; blur also disables automatically when overheating | Done |
| 24 | Hindi & multilingual badges/search + explicit guidance on Model details for non-English models | Done |
| 33 | Explicit disclosure that cloud-synced chats are encrypted in transit/at rest by Google Cloud, **not end-to-end encrypted** | Done |

## External / Play Console / Hardware Actions

| # | Item | Action needed |
|---|---|---|
| 5 | Host `PRIVACY_POLICY.md` and `docs/web/delete-account.html` | Replace placeholder support email, deploy over HTTPS (Firebase Hosting / GitHub Pages / `m2hwebsolution.in`), add URLs in Play Console |
| 6 | 12-tester, 14-day closed test | Required in Play Console for newer personal developer accounts |
| 23 | Contrast, large font, & TalkBack QA | Run manual TalkBack + Accessibility Scanner pass on physical Android devices (note: `textScaler` clamped up to `1.6x`) |
| 31 | Firebase App Check & API key restrictions | Enable Play Integrity App Check in Firebase Console & restrict Android/Web API keys in Google Cloud Console |
| 35 | Physical 4 / 6 / 8 GB device QA | Test long chats, low-memory unload, thermal throttling, and interrupted downloads on real phones |
| 36 | Re-enable release lint | Install JDK 21 on the build machine and remove `checkReleaseBuilds = false` in `android/app/build.gradle.kts` |
| 37 | Finish iOS build + Sign in with Apple | Build & verify on macOS/Xcode; add Sign in with Apple alongside Google Sign-In for App Store compliance |

## Planned Post-Launch Features

- **#15** Background downloads with Android Foreground Service + progress notification
- **#17** Signed remote catalog updates (Ed25519 signature verification over bundled public key)
- **#18** User-imported local `.gguf` files via Storage Access Framework
- **#25** Offline voice input & read-aloud (TTS)
- **#26** Chat with PDFs & plain-text files (local chunking / RAG)
- **#27** Export & import chats (JSON)
- **#28** Pinned chats, folders, and full-text search inside messages
- **#29** Custom personas and saved prompt templates
- **#30** Android Share Sheet intent ("Share to MobiMind")
- **#32** Optional app lock (biometric/PIN) & SQLCipher database encryption
- **#34** Regular pinned `llama.cpp` updates after shim ABI verification
