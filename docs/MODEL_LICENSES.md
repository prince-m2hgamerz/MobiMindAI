# Model and third-party licenses

MobiMind AI itself is proprietary software by M2H Web Solution. It includes open-source components and downloads model weights that carry their own licenses. This page is a disclosure summary and is not legal advice; always verify the upstream license text for a model before redistributing it.

## Bundled engine and libraries

| Component | Version / commit | License |
| --- | --- | --- |
| llama.cpp / ggml | `b580dc116e822c85138c7dfcfc396ec60645cb23` (vendored in `third_party/llama.cpp`) | MIT |
| Flutter SDK | 3.50.3 | BSD-3-Clause |
| material_ui | 1.14.x | Apache-2.0 (community split of Material widgets) |
| flutter_riverpod / riverpod | 3.5.x | MIT |
| go_router | 18.x | BSD-3-Clause |
| drift / drift_flutter | 2.36 / 0.3.x | MIT |
| sqlite3 (Dart FFI) + bundled SQLite | 3.9.x / SQLite | MIT / Public domain |
| dio | 5.11.1 | MIT |
| crypto | 3.x | BSD-3-Clause |
| ffi, path, path_provider, package_info_plus, url_launcher, share_plus, connectivity_plus, package_info_plus | current pubspec.lock versions | MIT / BSD-3-Clause |
| cloud_firestore, firebase_auth, firebase_core, google_sign_in | current pubspec.lock versions | BSD-3-Clause (Google) |
| flutter_markdown_plus / markdown / highlight (syntax highlighting) | current pubspec.lock versions | BSD-3-Clause / MIT |
| flutter_secure_storage, shared_preferences | current pubspec.lock versions | BSD-3-Clause |
| Inter font | bundled `assets/fonts/Inter-*.ttf` | SIL Open Font License 1.1 |
| Lora font | bundled `assets/fonts/Lora-*.ttf` | SIL Open Font License 1.1 |
| JetBrains Mono font | bundled `assets/fonts/JetBrainsMono-*.ttf` | SIL Open Font License 1.1 |

The in-app **About → Open-source licenses** page uses Flutter's `showLicensePage`, which lists the license texts of all Dart/Flutter packages captured by `LicenseRegistry`.

## Model weights (downloaded separately — not bundled in the APK/AAB)

MobiMind AI does not ship model weights inside the app package. The user downloads GGUF files directly from Hugging Face repositories listed in `assets/catalog/models_catalog.json`. Each model carries its own upstream license, surfaced in the app on the model detail screen (`licenseName`, `licenseUrl`) before download.

Current catalog (39 entries) by license family:

| License | Count | Families |
| --- | --- | --- |
| Apache License 2.0 | 26 | SmolLM2, SmolLM3, Qwen2.5, Qwen3, TinyLlama |
| Gemma Terms of Use | 8 | Gemma 2, Gemma 3 |
| Llama 3.2 Community License | 5 | Llama 3.2 |

### Family notes

- **SmolLM2 / SmolLM3** (Hugging Face): Apache-2.0.
- **Qwen2.5 / Qwen3** (Alibaba Qwen): Apache-2.0 for the listed open-weight models.
- **TinyLlama** (TinyLlama project): Apache-2.0.
- **Gemma 2 / Gemma 3** (Google): Gemma Terms of Use; using or distributing Gemma models or derivatives requires passing through Google's use restrictions and including the Gemma notice when redistributing.
- **Llama 3.2** (Meta): Llama 3.2 Community License; distribution limits and acceptable-use terms apply.

Each catalog entry includes `license`, `licenseName`, `licenseUrl` and `repoUrl` verified against the Hugging Face model card when the catalog was generated. When adding a new model, fill these fields accurately and disclose any non-commercial or use-restricted terms on the model detail page.

## Attribution shown in-app

- About screen lists the inference engine (llama.cpp, MIT), model format (GGUF), compute mode (CPU-only) and optional account services (Firebase).
- Model detail screen shows the model developer, license name, source repository link and license link.
- `showLicensePage` is reachable from About and covers bundled package licenses.

## Trademarks

Model family names (Llama, Gemma, Qwen, SmolLM, TinyLlama) and Hugging Face are trademarks of their respective owners and are used only to identify the models. MobiMind AI is not affiliated with or endorsed by any model provider.
