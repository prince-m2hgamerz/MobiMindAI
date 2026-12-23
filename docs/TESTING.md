# Testing notes

## Automated tests (`flutter test`)

Run everything with:

```powershell
flutter test --reporter expanded --timeout 60s
```

Current result: **100 tests passed** (0 skipped).

| File | Tests | Covers |
| --- | --- | --- |
| `test/download_manager_test.dart` | 20 | Catalog-only enqueue and URL allowlist; pause/resume with `Range` + `206`; restart from zero when the server ignores Range (`200`); cancel while downloading (handle closed before deleting `.part`, including on Windows); retry after failure; SHA-256 mismatch deletes the file and reports the failure; truncated stream handling; free-space margin; max-2 concurrent queue; throttled progress; interrupted-task recovery to paused on `initialize()`; persistence to Drift. Uses a local `HttpServer` fake (`FakeModelServer`) so no internet is needed. |
| `test/app_settings_test.dart` | — | `AppSettings` JSON round-trip, defaults, hardening of malformed maps (`stringOf`, trimmed system prompt). |
| `test/memory_estimator_test.dart` | — | Estimation formula (weights + KV + scratch), context fallbacks `[8192, 4096, 2048, 1024, 512]`, fit levels, device RAM tiers. |
| `test/model_catalog_test.dart` | — | Bundled 39-model catalog schema, unique IDs, quantizations, categories, SHA-256 format, allowlisted download URLs, license metadata, `isSafeCatalogUrl`. |
| `test/prompt_builder_test.dart` | — | Prompt formatting, history trimming that drops oldest complete turns, persisted error rows excluded, Qwen3 `/no_think`. |
| `test/app_database_test.dart` | — | Drift schema: conversations, messages, installed models, download tasks, settings, cascade deletes, tombstone/LWW fields. |
| `test/widget_test.dart` | 5 | Real `MobiMindApp` with in-memory DB, temp directory, bundled catalog and no Firebase: first-run splash → onboarding → sign-in → Continue offline → home tabs; returning user lands on chat tab; bottom navigation across the five tabs; model details with real catalog data, missing model, missing chat, every static route and unknown route fallback; light/dark theme switch persisted to `app_settings_v1`. |

`test/helpers/fixtures.dart` provides `testModel`, `testDevice`, `waitUntil`, `waitForPartBytes`, `deleteTempDirectory`, `kGiB`, `kMiB`.

### Notes and gotchas

- Widget tests must run real async setup (opening the in-memory database, temp dir, asset file read, queue init) inside `tester.runAsync`; otherwise the first `await` hangs in the fake-async zone.
- Text in widget tests uses the Ahem fallback font, which is wider/taller than Inter/Lora. Layouts are expected to stay overflow-free under Ahem too; the first test run caught and fixed overflows in onboarding artwork (`FittedBox` + adaptive header row) and the shared `EmptyState` (now scrollable on short screens).
- `go_router` 18 `go()`/`push()` return `void`; do not `await` them.
- Drift `NativeDatabase.memory()` works on the host VM without any platform channel.
- If `flutter test` appears to hang with a piped reporter, re-run with `--reporter expanded --timeout 60s` and terminate stray `flutter_tester` processes.

## Static analysis

```powershell
flutter analyze lib test
```

Clean (0 issues).

## Manual device / emulator checklist

Verified in this workspace:

- Release APK signature (`apksigner verify --print-certs`), package name, version, target/compile SDK 36, label "MobiMind AI", and permissions via `aapt2 dump badging`.
- Release APK and AAB build successfully (R8 minified + resource shrunk).
- Native libraries `libmobimind_llama.so` packaged for `arm64-v8a` and `x86_64`.
- Firebase config files contain only the `mobimind-ai` project (`151263336461`), and rules/indexes deployed to its `(default)` database.

Not yet verified on a physical device or emulator (time-boxed; emulator in this environment is fragile):

1. Install `build/app/outputs/flutter-apk/app-release.apk` (or the debug APK) on a device with ≥ 3 GB RAM.
2. Cold start → splash → onboarding (all three pages) → Sign-in → **Continue offline** → empty home shows "Start with your first model".
3. Open **Models**, pick `smollm2-135m-instruct-q4-k-m` (~100.6 MB), view details, download, confirm SHA-256 verification succeeds and status becomes Installed.
4. New Chat → type a prompt → confirm real tokens stream from the on-device engine and **Stop** halts generation while keeping partial output; regenerate, edit-and-resend, copy.
5. Kill and relaunch the app: conversation and installed model persist; interrupted download is listed as paused and **Resume** continues with `Range`.
6. Turn on airplane mode after installing a model: chat still generates; downloads fail with a readable network error.
7. Settings: light/dark/system theme persists; context length and system prompt affect generation.
8. Optional (needs Auth enabled in Firebase Console): email sign-up/in, Google sign-in, enable sync, delete account.

## Known limitations

- **Background downloads are not implemented.** Downloads pause when the process is killed/suspended and resume from the partial file on next launch (persisted as paused).
- **iOS native inference is not built or verified.** No macOS/Xcode toolchain is available on Windows; the iOS target lacks a llama.cpp static library/xcframework and shows the engine as unavailable rather than faking responses.
- **GPU offload is disabled** by design; inference is CPU-only.
- **Firebase Auth providers on `mobimind-ai`** require one manual Console step (see `docs/FIREBASE_SETUP.md`). Google Sign-In needs the Web client ID passed with `--dart-define=GOOGLE_SERVER_CLIENT_ID=...`; until then email attempts surface a friendly configuration message and Google reports "not configured".
- **Android lint** is disabled for release builds because AGP 9.3.1's lint crashes on JDK 17; compilation, R8 and packaging are unaffected. Use JDK 21+ to run lint.
- **ABI coverage:** only `arm64-v8a` and `x86_64`; 32-bit ARM devices are not supported.
- **Model quality:** responses depend on the downloaded GGUF model and run on CPU; speed varies widely by device. Memory estimates are guidance, not guarantees.
- **Real network download of a model** was exercised against a local HTTP server in tests (Range/206, restarts, checksum mismatch, cancel/retry); the live Hugging Face URLs and SHA-256 values were verified when generating the catalog (`tool/build_catalog.mjs`). A full 100 MB download + on-device generation run remains for the manual checklist above.
