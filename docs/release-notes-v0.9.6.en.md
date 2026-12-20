# Luyu (旅语) v0.9.6

Released: 2026-12-20 · Version `0.9.6+42` (Android versionCode 42) · Data/content schema remains 1

This release fixes three experience issues: the contradictory “no speech detected” reason shown after speech was already transcribed, update checks displaying raw Markdown from the Release page without scrolling, and a redesigned Me page with avatars, a personal note, daily goals and more instant learning preferences. Course content, audio, images and learning-record structure are unchanged.

## 1. Transcribed speech but “no score”: root cause and fix

### How speech detection worked before

1. The recording is decoded to 16 kHz mono PCM and split into 25 ms Hann-windowed frames every 10 ms.
2. **The old implementation** applied pre-emphasis (`current - 0.97 × previous`) before RMS, then took the natural log of the pre-emphasised energy.
3. A frame counted as voiced only when its log RMS exceeded **-5.0** (raw full-scale ratio about 0.0067, roughly -43 dBFS), and at least **5 frames (50 ms)** were required for `hasSpeech=true`. Otherwise the scorer returned `silent` (“almost no speech detected”), could not estimate pauses or pace, and gave no score.
4. However, on-device ASR (`AsrAudio.trimSilence`) gates on **raw PCM peak ≥ 0.016** (about -36 dBFS) and mean absolute value, with **no pre-emphasis**. Pre-emphasis strongly suppresses low frequencies (only about 4% remains at 100 Hz), so quieter or lower-pitched real speech could pass ASR and be transcribed while the scoring gate rejected it as silent. That produced the contradiction between “recognised text” and “almost no speech detected”.

### What changed

- `SpeechEnergy.logFrames` now windows the **raw PCM** samples and computes RMS directly without pre-emphasis, aligning voice-activity evidence with the ASR gate. Quiet but real speech now enters pause/pace analysis and can be scored; a regression uses a quiet tone (peak about 0.02) that the old pre-emphasis logic rejected.
- Added `ScoreStatus.unverifiedSpeech`: when ASR did recognise text but raw energy is still too low to estimate pauses reliably, the result is never labelled `silent`. The card now says “**Text was recognised, but the recording is too quiet or has too little voiced audio to analyse pauses and pace reliably, so no score is given**”, with advice to move closer and re-record at a normal volume.
- `silent` is reserved for genuinely silent recordings that also have no usable transcript. Both statuses have separate trilingual explanations, recording facts and retry guidance in speaking, follow-reading and voice-challenge result cards, and neither shows a fake zero score.

## 2. Update check: trilingual release-notes panel

### Problem

Release bodies are trilingual Markdown combined by `tools/build_release_notes.py`. The old dialog rendered `info.notes` as plain text in a five-line `Text`, exposing `**Language / 语言 / Bahasa:**`, `[English](#english)`, `<a id="english"></a>`, `#` and list markers, while truncating long notes with an ellipsis and blocking scrolling.

### New `ReleaseNotesView`

- **Picks the section for the active language** from `## English`, `## 简体中文`, `## Bahasa Melayu` and their anchors. Single-language legacy releases and ordinary short bodies without section headings fall back to the full text.
- **Instant trilingual preview switch**: `中文 / EN / BM` tabs change only the notes preview language, never the app language or update status; the initial tab follows the current UI language.
- **Lightweight Markdown rendering**: headings, paragraphs, unordered and ordered lists, bold, inline code, fenced code, quotes, table rows and external links become native widgets. Anchor tags and horizontal rules are hidden, and raw `**`, backticks and `[label](url)` syntax no longer leak through. Links stay tappable through the existing external `openUrl` callback.
- **Real scrolling**: notes live in a bounded panel (about 40% of screen height, clamped 180–320 px) with a scrollbar, so long notes can be scrolled without truncation. Android / Windows download progress, verification, install and cancel flows are unchanged.
- Added four tests covering trilingual splitting and cleanup, rendering / tab switching, Malay default plus legacy plain fallback, and internal scrolling without overflow at 420×640.

## 3. Redesigned personalisation on Me

### Identity card and avatar

- Added `ProfileAvatar` / `ProfileAvatarPicker` with **eight** presets built only from Material icons and existing CoverPalette gradients: Explorer (compass), Guide (flag), Coffee break, Book lover, Speaker (microphone), Steady learner, Goal setter and Service heart. No uploads or new image dependencies are needed; old initial-letter avatars fall back to Explorer.
- Tap the identity avatar or pick one in **Edit profile** to change it immediately. The choice is saved as `LocalAccount.avatarId` and shown on both Me and the **Home top-right avatar**; existing habits, themes and roles stay untouched.
- The identity card now also shows a personal note (up to 40 characters), days since joining and the daily-goal tag, with an edit button to open the profile sheet. Legacy accounts without `avatarId` / `bio` fall back to `compass` and an empty string.

### Edit profile additions

- Avatar grid, personal-note field and daily-goal options (5 / 10 / 15 / 20 / 30 minutes), all saved together with the existing profile fields and confirmed by the saved snackbar.
- **First-run onboarding stays compact**: optional enhancements appear only under Me → Edit profile, keeping initial setup short.

### Direct learning preferences

The new **Learning preferences** card on Me applies changes immediately and persists them:

- **Daily study goal**: 5 / 10 / 15 / 20 / 30 / 45 minutes, shown on the identity card and preference row; added `SettingsController.setDailyGoalMinutes`.
- **Show pinyin**: controls `settings.showPinyin`, affecting pinyin support in scripts, dialogues and expressions.
- **Demo audio speed**: 0.8× slow shadowing, 0.9× standard pace or 1.0× natural pace, stored in `speechRate` and used by demo playback.
- **Ayou proactive reminders**: reuses the assistant controller’s `muted` state, staying in sync with Ayou appearance settings; manual chat still works when muted.
- Existing typography, language and theme / palette preferences remain in Preferences, and the gear still opens full Settings. Bottom scroll clearance now uses `AppLayout.assistantDockClearance` so page ends are not hidden behind the bottom-right dock.

## 4. Version, compatibility and verification

- `pubspec.yaml` is `0.9.6+42`, `AppMeta.version = 0.9.6`, Android `versionCode = 42`. Content, audio, image and learning-record schemas are unchanged; v0.9.5 saves and chosen preferences carry over.
- `flutter analyze --no-pub --no-fatal-infos`: No issues found.
- `flutter test --no-pub`: **558 passed / 1 skipped / 0 failed** (the skipped case is the opt-in online-model live test). Added / updated coverage for raw-PCM energy and `unverifiedSpeech` scoring / result cards, update-notes parsing / rendering / trilingual switch / internal scrolling, avatar and profile editing / preference persistence / trilingual labels, and wordbook-entry scrolling.
- `flutter build web --release` succeeds; Windows / Android packages are built and validated by tag CI, with final device feel confirmed on real hardware.
- GitHub Release bodies continue to merge the three language sections automatically; tag CI uploads versioned assets plus the `luyu-windows-setup.exe` compatibility alias.
