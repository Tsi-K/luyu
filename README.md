# Luyu (旅语)

[简体中文](README.zh-CN.md) | **English** | [Bahasa Melayu](README.ms.md)

> A vocational Mandarin learning app for Malaysia's tourism and hospitality front line.

[![Flutter CI](https://github.com/Tsi-K/luyu/actions/workflows/flutter.yml/badge.svg)](https://github.com/Tsi-K/luyu/actions/workflows/flutter.yml)
[![GitHub Release](https://img.shields.io/github/v/release/Tsi-K/luyu?label=release)](https://github.com/Tsi-K/luyu/releases)
[![License: MIT](https://img.shields.io/badge/license-MIT-2F6F66)](LICENSE)

[Try online](https://tsi-k.github.io/luyu/) · [Download page](https://tsi-k.github.io/luyu/download.html) · [All releases](https://github.com/Tsi-K/luyu/releases) · [Version history](CHANGELOG.md)

![Luyu desktop home: sidebar navigation, today's speaking line and three learning tracks](web/product-home.png)

## Overview

Luyu helps people working in Malaysia's tourism and hospitality services practise the Mandarin they need on the job. The curriculum links **learn a line → explain a topic → enter a scenario → speak in a challenge** into one vocational speaking pathway. It covers seven front-line roles: guide / tour leader, hotel reception, housekeeping, homestay host, site interpreter, food & beverage service, and duty-free retail.

Built with Flutter, Luyu runs on Windows, Android and the Web. Lessons, demo audio and images are bundled with the app. No account is required, and learning records and settings stay on the local device.

> **Project origin:** Course project for *Chinese Teaching Materials and Learning Resources* at **Huazhong University of Science and Technology**.

## Core features

### A complete vocational speaking pathway

- **Everyday expressions**: 264 high-frequency lines, from greetings and service phrases to role-specific expressions. Every group is labelled *General / My role / Other role / Other*, ordered **General → My role → Other roles → Other**, with role-aware sorting and filtering.
- **Guided presentations**: 48 scripts with 258 sentences covering attractions, food, crafts and transport services. Each script includes photos, sentence-level pinyin, English and Malay references, demo audio and a presentation practice task.
- **Scenario dialogues**: 24 real-world settings and 120 exchanges. Many questions offer alternative replies to switch between. Topics include luggage storage, ticketing, itinerary changes, hotel facilities, laundry, maintenance, dish recommendations, allergies, bargaining, refunds, lost property and weather. In Courses, all four tracks open their own module page; step 3 opens the dedicated **Situational Dialogues** page with search, topic / audience / level filters and **All scenes / By role** views.
- **Speaking practice**: 126 tasks for quick Q&A, presentation practice and itinerary planning, with recording, playback and an on-device reference score based on key points and rhythm.
- **Challenges**: a dual-track route map with 8 job stations and 5 city stations. Each stage adds *advanced listening* and *consolidation speaking* practice beyond its core steps. Role-play, Culture Bridge, spaced review and a zero-beginner foundation camp are included; their interfaces under *More ways to practise* are localised in English and Malay while Chinese target material stays Chinese.

### Listening, recording and speaking

- **1,239 bundled demo audio clips** cover expressions, dialogues, presentations, speaking prompts and academy stages, with pause, resume and line-by-line playback.
- Follow-reading, speaking and presentation practice support recording, playback and an on-device reference score based on recognised text coverage and rhythm. Voice activity is measured from raw PCM energy, so quiet but real speech still scores; if text is recognised but the signal is too weak for reliable rhythm analysis, the card explains the volume issue instead of claiming no speech was detected.
- Optional offline recognition models download on demand: lightweight Paraformer-small (about 82 MB) and higher-accuracy SenseVoice (about 240 MB). Models are not bundled with the installer; after one download and checksum verification they work offline. Without a model, you can still listen, record, play back and self-rate.
- Demo audio consists of pre-generated MP3 files rather than runtime speech synthesis. System TTS is only a fallback when a bundled clip is unavailable.

### Personalised for your role and level

- The first-run guide asks for your name, city, role and current level (CEFR A1 / A2 / B1). In **Me**, learners can also pick from eight built-in avatars (shown on Home too), add a personal note, and tune the daily goal, pinyin display, demo audio speed and Ayou reminders with immediate effect. Update checks and **Me → What’s new** render the bundled Chinese release notes as scrollable Markdown. README stays trilingual; release notes do not.
- The Home tab focuses on **today's speaking line**, **continue your last lesson**, and three primary tracks: **Courses / Challenges / Progress**. Each entry explains its purpose.
- Course sections and lesson pages include short purpose notes so learners know what each part practises and when to use it.

### Ayou companion and on-device AI

- **Ayou** is a global floating companion that helps with page hints, daily tasks, mistake reviews and stage challenges. It docks at the bottom-right by default, clear of the sidebar's bottom text, and starts without a glow; the highlight halo is opt-in in Settings. The bubble can be dragged, dismissed or muted, and proactive reminders can be re-enabled in Settings.
- Activities include *Quiz me*, *Scenario practice*, *Say it another way* and *Cheer me on*. Built-in question banks and rule-based fallbacks work without any model.
- Optional on-device small language models (MNN-Pocket 0.3B, about 192 MB; Qwen2.5 0.5B, about 491 MB) support open-ended questions and teaching hints and download only when requested. Exact progress questions use deterministic rules; model output is supplementary and may contain mistakes.
- Neither recognition nor language-model weights are bundled with the installer—only the native runtimes needed to execute them.

### Trilingual interface and comfortable reading

- Interface languages: **简体中文 / English / Bahasa Melayu**, with Mandarin learning content, pinyin, and English / Malay reference translations. Navigation, buttons, tips, feedback and accessibility labels follow the active interface language; Chinese examples, target sentences, pinyin, chunks and scripts stay in Chinese for practice. That includes Foundations camp, role-play, Culture Bridge, Review queue, the extra listening/speaking steps and settings. Open **Me → What’s new** for the full bundled release notes (strict UTF-8, scrollable, no network needed).
- Light, dark and system-following themes, multiple accent palettes, several text sizes and a choice of bundled offline fonts.
- Switch interface language at any time without restarting the app.

### Local-first and private

- No login, user accounts, ads, analytics or cloud sync. Learning profiles, progress, vocabulary and settings stay on the current device.
- Recordings and recognition run locally and are never uploaded. Model downloads access public model hosts only.
- Optional models are fetched and verified with SHA-256 when first used. See [Package composition and speech models](docs/PACKAGE_AND_VOICE.md) for details.

## Download and install

Open the **[product download page](https://tsi-k.github.io/luyu/download.html)**. It detects your current device and shows the latest version, file names and package sizes. You can also choose files directly from [GitHub Releases](https://github.com/Tsi-K/luyu/releases).

The download page is available in **简体中文 / English / Bahasa Melayu**; use the language switch in the header or append `?lang=zh`, `?lang=en` or `?lang=ms`.

| Platform | How to get it | Notes |
| --- | --- | --- |
| **Windows 10 / 11 (64-bit)** | Choose the installer or portable ZIP on the [download page](https://tsi-k.github.io/luyu/download.html) | The installer installs under the current user and creates a Start menu entry; a desktop shortcut is optional. For the portable ZIP, extract everything and run `luyu.exe` with `data/` and the DLLs alongside it. |
| **Android** | Download the APK from the [download page](https://tsi-k.github.io/luyu/download.html) | Allow installation from an unknown source when prompted. |
| **Web** | Open the [online app](https://tsi-k.github.io/luyu/) or download the offline Web bundle from Releases | Recent Chrome or Edge is recommended. Microphone recording requires HTTPS or localhost. |

- Release assets use versioned names from v0.9.4 onward, such as `luyu-android-<version>.apk`, `luyu-windows-setup-<version>.exe`, `luyu-windows-<version>.zip` and `luyu-web-<version>.zip`. The download page and built-in updater resolve them automatically.
- The Windows installer also keeps the compatibility alias `luyu-windows-setup.exe` for older in-app updaters. Existing Android updaters match any `.apk` asset and can read versioned file names directly.
- Installers are not commercially code-signed yet. If SmartScreen warns on first launch, confirm the file came from this project's GitHub Release before continuing.

To self-host the Web build, extract the offline Web archive into a static directory and serve it over HTTP:

```bash
python -m http.server 8080
```

Then open `http://localhost:8080`. Do not open `index.html` via `file://`: browsers restrict assets and microphone access there.

## Content at a glance

| Module | Size | Details |
| --- | --- | --- |
| Everyday expressions | 264 lines | 19 general groups, 7 role groups (12 lines each) and 2 "Other" groups |
| Guided presentations | 48 scripts / 258 sentences | Every script has a photo, pinyin, translations and demo audio |
| Scenario dialogues | 24 scenarios / 120 exchanges | Topic photos, hand-drawn character avatars and alternative replies |
| Speaking practice | 126 tasks | 80 quick Q&A, 40 presentation tasks, 6 itinerary tasks |
| Vocabulary | 300 words | Vocabulary notebook and spaced review |

The four learning modules contain 768 items, or 1,068 including the vocabulary list. The app also bundles 1,239 demo audio clips, 72 licensed photos and 13 challenge nodes (99 practice steps including boosters). Content can be maintained through `content/source/luyu_content.xlsx` and `content/source/v093_*.json`, then generated into `assets/content/*.json` with `tools/content_build.py`. See [Content guide](docs/CONTENT.md) for fields and validation rules.

## Local development

Flutter is required. The validated toolchain is **Flutter 3.50.1 / Dart 3.14.0**.

```bash
git clone https://github.com/Tsi-K/luyu.git
cd luyu
flutter pub get

# Optional: fetch on-device inference runtimes for native builds
python tools/fetch_ai_runtime.py
python tools/fetch_ai_android_runtime.py

flutter run -d chrome     # Web
flutter run -d windows    # Windows desktop
flutter run -d android    # Android device or emulator
```

- Windows desktop builds require Visual Studio 2022 with the **Desktop development with C++** workload.
- Android builds require the Android SDK; CI uses Java 17.
- After editing content, run `python tools/content_build.py` to rebuild JSON, or `--check` to validate only. Python 3 with `openpyxl` and `pypinyin` is required.
- See the [publishing guide](docs/PUBLISH.md) for the release process.

## Architecture

| Layer | Choice |
| --- | --- |
| App framework | Flutter / Dart, one codebase for Windows, Android and Web |
| State and UI | Built-in `InheritedNotifier`, `ChangeNotifier` and Material widgets; no third-party state-management or UI framework |
| Content pipeline | Python generates JSON from curated sources; Dart parses, validates and derives cross-module relations in `lib/content/` |
| Audio and scoring | Native playback and recording via `audioplayers` and `record`; Web uses `web/luyu_audio.js`; scores use pinyin alignment, key-point coverage and pause/speed signals from on-device transcripts |
| On-device speech recognition | `sherpa_onnx` runs Paraformer / SenseVoice offline models locally; models download and verify on demand |
| On-device language model | Thin in-house FFI binding to `llama.cpp` (MIT); CPU runtimes ship with Windows x64 and Android arm64-v8a builds, weights download on demand |
| Persistence | `shared_preferences`: native local preferences, browser local storage on the Web |
| Updates | GitHub Releases API and safe download logic in Dart; Android uses the system installer, Windows uses Inno Setup with `WinVerifyTrust` |

Further reading: [Design](docs/DESIGN.md), [Assets](docs/ASSETS.md), [Scoring](docs/scoring.md), [On-device AI](docs/AI.md), [ASR](docs/ASR.md), and [Information architecture](docs/INFORMATION_ARCHITECTURE.md).

## Testing

```bash
flutter analyze --no-fatal-infos
flutter test --no-pub
python tools/content_build.py --check
```

Current snapshot: static analysis reports no issues; the full test suite reports **571 passed / 1 skipped / 0 failed** (the skipped test requires an explicit online-model flag); content validation reports 0 errors and 2 legacy currency-wording warnings. Tests cover content and validation, courses and challenges, audio scoring, model states, updates, trilingual UI, responsive layouts and key interactions.

## Repository layout

```text
.
├── lib/                    # Flutter source (audio / content / core / design / features)
├── assets/                 # Course JSON, demo audio, images and offline fonts
├── content/                # Content sources, add-ons and validation reports
├── tools/                  # Content, audio, image and runtime build/check scripts
├── test/                   # Unit, widget, layout and content tests
├── web/                    # Web entry, download page, audio bridge and product screenshots
├── android/ · windows/     # Platform projects and packaging configuration
├── docs/                   # Design, content, asset and publishing docs, release notes
├── .github/workflows/      # CI, GitHub Pages and Release pipeline
├── CHANGELOG.md            # Version history
└── LICENSE
```

## Contributing and feedback

- **Content issues**: include content IDs such as `gd.klcc` or `dlg.room` and your suggested correction.
- **UI, recording or scoring issues**: include platform, version, device or browser, reproduction steps, expected result and actual result.
- **Code and documentation**: fork from `main`, and run analysis, tests and content validation before submitting.

Feedback is welcome via [GitHub Issues](https://github.com/Tsi-K/luyu/issues). For version history, see [CHANGELOG](CHANGELOG.md) and the release notes under [docs/](docs/). The release process is described in the [publishing guide](docs/PUBLISH.md).

## License and credits

- Source code is released under the [MIT License](LICENSE).
- 72 course photos come from Wikimedia Commons (CC0 / CC BY / CC BY-SA). See [Image credits](docs/IMAGE_CREDITS.md) and [v0.9.3 image credits](docs/IMAGE_CREDITS_V093.md).
- Demo audio is synthetic material for demonstration; third-party assets and runtimes remain under their respective licenses.
- **Project origin:** Course project for *Chinese Teaching Materials and Learning Resources* at **Huazhong University of Science and Technology**.
