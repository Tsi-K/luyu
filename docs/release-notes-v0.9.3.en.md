# Luyu (旅语) v0.9.3

Released: 2026-12-20 · Version `0.9.3+39` (Android versionCode 39) · Data/content schema remains 1

This release fixes model status labels and download reminders, makes Ayou's bubble mute reversible, animates sidebar collapse, adds immersive visuals, doubles the course content, introduces audience tags and purpose notes, and fills every guided script and scenario topic with a licensed photo. Full notes on package composition and speech models are in [Package composition and speech models](https://github.com/Tsi-K/luyu/blob/main/docs/PACKAGE_AND_VOICE.md).

## 1. Model status and download reminders

- **“Not downloaded but in use” was a label bug**: `OnDeviceAsrModelPanel` previously showed “In use” whenever `selectedModelId == spec.id`. Now **In use** appears only when the model is **installed and selected**; a selected but missing model shows **Selected · not downloaded**. Models were never bundled with the installer.
- The model panel now permanently explains that weights are not shipped with the installer, selection only stores a preference, and recognition starts only after download and verification. Sources are `hf-mirror.com` → `huggingface.co` (compile-time `LUYU_ASR_MIRROR` is supported).
- Added `AsrModelReminder`: when the selected model is missing and recognition is enabled, shadowing, speaking tasks, presentation practice and academy speaking stages show **“Offline recognition model not downloaded yet”**. It explains that listening, playback and self-rating still work but no reference score is produced, and provides a **Get recognition model** button.
- Added a **Speech models** page (`Routes.openAsrModels`) that opens download, switch and delete controls in one step instead of scrolling through Settings.

## 2. Ayou bubble mute can be turned off again

- Bubble data now includes `muted`. After choosing **Mute reminders**, tapping Ayou manually shows the **Turn bubble reminders back on** bell action; it toggles back off or on rather than being one-way.
- **Me → Settings → Ayou's floating appearance** now includes a **Proactive bubble reminders** switch. Turning it off mutes proactive bubbles only and never blocks manual chat. State remains persisted in `luyu.assistant.v1`.

## 3. Animated sidebar collapse / expand

- `AppSideRail` now uses `TweenAnimationBuilder`: width animates between 232 px and 76 px, expanded labels fade out while the icon rail fades in, each layout keeps its own fixed width so titles do not reflow, and motion respects the system's reduce-motion setting.
- New regression: 45 ms after tapping, width lies between both endpoints; after `pumpAndSettle` it reaches the exact target.

## 4. Immersive visuals and licensed images

- Scenario dialogues now open with `DialogueHero`: a topic photo (`ScenePhoto`) under a gradient with the topic, CEFR level, audience tag and title overlaid.
- Added `CharacterAvatar`, a hand-drawn Canvas illustration: a straw-hat guide (Ayou) and a sun-hat visitor. They appear in the dialogue hero and beside each bubble's Question / Answer label, with no network-image dependency.
- Bubble left/right anchors, alternative-reply switching and playback remain unchanged; avatars live inside the bubble header and do not alter bubble geometry.
- Images grew from 22 to **72**: licensed photos fill the 14 guided scripts that had none, all 24 new scripts and 12 new dialogue topics. The 50 new images in v0.9.3 come from Wikimedia Commons; each records author, licence, source page, dimensions and processing in [IMAGE_CREDITS_V093.md](https://github.com/Tsi-K/luyu/blob/main/docs/IMAGE_CREDITS_V093.md).
- `GuidePhoto` / `ScenePhoto` mappings now cover 48 guided scripts and 24 scenario topics; tests check every mapped file exists and is non-empty.

## 5. Course and challenge content growth

### Courses (all four modules doubled from 0.9.2)

| Module | 0.9.2 | 0.9.3 | Changes |
| --- | ---: | ---: | --- |
| Everyday expressions | 132 | **264** | +2 in each of 9 general groups, +6 in each of 7 role groups, 12 new groups (phone, appointments, payment, complaints, luggage, photos, weather, groups, recommendations, farewells, plus “Other” local slang and cultural know-how) |
| Guided presentations | 24 scripts / 129 sentences | **48 scripts / 258 sentences** | 24 new scripts across attractions, food, crafts and transport services |
| Scenario dialogues | 12 scenarios / 60 exchanges | **24 scenarios / 120 exchanges** | Added storage, ticketing, itinerary changes, facilities, laundry, maintenance, dish recommendations, allergies, bargaining, refunds, lost property and weather |
| Speaking tasks | 63 | **126** | Quick Q&A 40→80, presentation practice 20→40, itineraries 3→6; new tasks derive from new dialogues/scripts plus 3 new itineraries |

Vocabulary remains at 300 words (this growth pass targets the four learning modules and challenge practice, not the lexicon).

### Challenges

- The 13 nodes keep the 8 job stations + 5 city stations and original map layout. Each node adds two booster steps: **Advanced listening** and **Consolidation speaking**.
- Job nodes go from 6→8 steps and city nodes from 5→7; total practice steps go from **73→99**. Completion and unlocking still depend on the original core steps, so boosters do not block progression or re-lock old saves; the maximum star total rises with the added practice.
- Added 26 academy demo audio clips for booster listening / speaking, all generated with Edge TTS and registered.

### Trilingual text, pinyin and audio

- All new content has Mandarin, tone-marked pinyin, English and Malay. Pinyin is generated by the build script with pypinyin and goes through existing validation.
- Added 448 MP3 clips (132 expressions, 121 dialogue lines, 129 guided sentences, 40 Q&A prompts, 26 academy clips). Registered `audio` grows from 791 to **1,239** clips, and `assets/audio` from 14.87 MB to **26.8 MB**. System TTS remains the fallback when no MP3 is registered or present.

## 6. Audience tags and purpose notes

- Content models (expression groups, guided scripts, dialogues, speaking tasks) gained `audience: general | role | other` and optional `roleId`; older JSON without the field infers it from the role.
- New `ContentAudienceTag` displays four states: **General**, **My role** (primary colour + badge icon for the profile role), **Other role** (low contrast, still selectable) and **Other** (sand, extension material).
- The Courses page adds audience filters: **All content / General first / My role / Other / Extension**. Recommendations, all scenarios and oral lists sort **My role → General → Other role → Other** without deleting any content. When no role is set, the page suggests adding one in Me.
- Tags appear on expression group cards, guide/dialogue rows, oral rows, recommended scenario cards, dialogue heroes and oral task pages; `BoardPage` expression groups sort by relevance.
- New `PurposeNote` explains what a section practises and when it is useful:
  - Home, Courses, Challenges, Progress and Me headers;
  - the four Courses tracks, recommended scenarios and role scenarios;
  - the four track pages (expressions / guided scripts / dialogues / speaking);
  - every scenario dialogue and guide detail (`content_purpose.dart` provides trilingual purpose copy for 24 topics, derives guide purpose from the title and speaking purpose from the task type).

## 7. Package size and speech-model questions

See [Package composition and speech models](https://github.com/Tsi-K/luyu/blob/main/docs/PACKAGE_AND_VOICE.md) for details. Summary:

- Neither Android nor Windows bundles model weights. The Android APK is larger because it carries Flutter engine / Dart / sherpa-onnx runtimes for three ABIs plus the arm64 llama.cpp runtime; Windows has one x64 set.
- Measured on v0.9.2, 54.4% of the compressed APK came from three `libflutter.so` files (127.8 MB compressed), 14.5% from three-ABI sherpa/onnxruntime and 11.5% from arm64 llama/ggml. The equivalent Windows ZIP items were 8.9 / 8.8 / 10.7 MB. The broad `keepDebugSymbols += "**/*.so"` rule is a likely main cause of the unusually large Flutter engines and should later be narrowed to AI runtime libraries.
- Demo audio is pre-generated MP3, not runtime model synthesis. The optional ASR model only turns user recordings into text for reference scoring; Ayou's LLM only handles text. Trade-offs for real-time TTS and streaming ASR, including size, latency, memory and licensing, are covered in section 4 of that document; v0.9.3 intentionally adds no TTS model.

## 8. Verification

- `flutter analyze --no-pub --no-fatal-infos`: No issues found.
- `flutter test --no-pub`: **520 passed / 1 skipped / 0 failed** (the skipped test requires an opt-in online-model live flag).
- `flutter build web --release`: see the release CI result; both main and `v0.9.3` tag CI must pass Windows compilation, Android APK build with signing/runtime checks, and the web build.
- New regression coverage includes ASR not-downloaded label + reminder navigation, Ayou mute / restore and the Settings switch, intermediate sidebar width, content counts / trilingual text / audio / 72 images, audience class counts, dialogue hero and avatars, and overflow checks at 320 / 390 / 1280 widths.
- Final smoke checks on real Windows audio output and hover animation, and on-device Android installation and recognition, still need physical devices; CI artifacts are not device testing.
