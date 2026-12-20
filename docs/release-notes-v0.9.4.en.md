# Luyu (旅语) v0.9.4

Released: 2026-12-20 · Version `0.9.4+40` (Android versionCode 40) · Data/content schema remains 1

This release focuses on four experience fixes: English and Malay UI coverage for More ways to practise and the role-scenario views, clipped card borders during hover scale, role-based ordering in Courses, and merging the duplicated scene-dialogue entry points. No course content, audio or images were added or changed, and saved learning progress is unaffected.

## 1. More ways to practise now adapts to English and Malay

- All four modules under **Challenges → More ways to practise** now have English and Malay interface copy: page headings, explanations, filters, card states, buttons, feedback headings, empty states and notices.
- **Visitors are here · Role play**: visitor types, incidents, scene tags, mission titles and summaries, guest names and round labels are localised. The list, filters, three reply rounds, result panel, five scoring dimensions, **Copy phrase card** action and copy confirmation follow the current language. The copied Chinese practice phrases stay as learning material; the card header and metadata are localised.
- **Culture bridge**: the five topic tags, three question-type tags, **All topics** filter, correct / think-again headings, reference phrase and spaced-review note are localised.
- **Review queue**: header, rules, due / queued counts, weakest category, related stop, filter buttons, question counter, interval tag, review feedback and next-round buttons follow the active language; next-review dates use the language’s date order.
- **Foundations camp**: camp header, progress, completion message, model / replay controls, continue / check / undo / reset / finish buttons, feedback headings and recording notice are trilingual.
- **Work scenarios / By role**: the four role group names, descriptions, intro note and UI labels are localised; scene titles follow the interface language and fall back through available translations.
- **Chinese learning material stays Chinese**: target sentences, pinyin, dialogue replies, culture scenarios, explanations and lesson bodies remain in the original language rather than being replaced in English or Malay mode.
- `AppTag` now wraps long English / Malay labels to up to two lines with ellipsis inside width-constrained containers, eliminating right-edge overflow on narrow screens while staying single-line when width is unbounded.

## 2. Hover-scaled cards keep their borders inside the viewport

- Root cause: `AppHoverScale` changes painting only, not layout. When a scroll viewport clipped cards exactly at its edge, the slightly enlarged border crossed that clip line and vanished.
- **Courses vertical scene list**: the 20 px horizontal page inset now lives inside the `ListView` viewport, leaving enough room around cards so the 1.2% hover scale remains entirely inside the clip rect.
- **Recommended scene horizontal list**: `Clip.hardEdge` is retained so cards never paint over neighbouring sections, while a 4 px inner buffer is added on all sides and the height is raised to 256 px so two-line English / Malay titles fit at extra-large text scale.
- **Grouped role list**: rows inside a rounded, clipped card no longer nest a second scale; they use a rounded ripple / hover fill instead, avoiding edge clipping.
- New geometry regression: a real mouse hovers both a vertical course scene card and a horizontal recommended card, verifying the scaled rectangle stays fully inside the scroll viewport.

## 3. Courses ordered General → My role → Other roles → Other

- `contentAudienceRank` is now **General (0) → My role (1) → Other roles (2) → Other (3)**.
- Both the **All scenes** list and **Recommended scene lessons** use this order, then familiar topics / original order within each group; expression groups and other pages sharing the rank function update together.
- Filter labels and helper text now read **All / General / My role / Other / Extensions** with the new ordering explanation. Users without a role still see all content and are invited to complete their profile; nothing is hidden.

## 4. Duplicate scene-dialogue entry points merged

- Removed the repeated **All scene lessons** heading and the standalone **Work scenarios** card. Courses keeps one scene entry: step 3, **Situational Dialogues**, in the learning path.
- Tapping step 3 no longer opens another board page that regroups the same 24 scenes; it scrolls to the single scene browser further down the same Courses page, so there is no redundant navigation layer.
- The browser keeps search, topic, audience and level filters and adds an **All scenes / By role** switch. The role view shares `ScenarioGroupedList` with the legacy scenario page and shows the same dialogues grouped under guide, hotel, restaurant and daily/emergency needs on the same page.
- Progress, audio, detail pages and content sources remain single-copy; no course data was duplicated.

## 5. Compatibility and release

- Version: `pubspec.yaml` is `0.9.4+40`, `AppMeta.version = 0.9.4`, Android `versionCode = 40`.
- Content, audio, image and learning-record schemas are unchanged; progress from `0.9.3` carries over directly.
- Starting with v0.9.4 the release workflow uploads versioned assets: `luyu-android-0.9.4.apk`, `luyu-web-0.9.4.zip`, `luyu-windows-0.9.4.zip`, `luyu-windows-setup-0.9.4.exe`, plus the compatibility alias `luyu-windows-setup.exe` read by Windows in-app updaters from v0.9.3 and earlier.
- The GitHub Release body is still combined by `tools/build_release_notes.py` in the order English → 简体中文 → Bahasa Melayu with top language links.

## 6. Verification

- `flutter analyze --no-pub --no-fatal-infos`: No issues found.
- `flutter test --no-pub`: **532 passed / 1 skipped / 0 failed** (the skipped test is the opt-in online-model live case).
- Added `practice_i18n_test.dart`: covers role-play list and mission, Culture bridge, Review queue and feedback, and Foundations camp prompts in English and Malay, including preserved Chinese learning material and translated taxonomy labels.
- Added `course_experience_test.dart`: covers rank ordering, actual render order of all 24 scenes, single entry with in-page scrolling / role switch, and hover-scaled bounds for vertical and horizontal cards.
- Updated `scenario_page_test.dart`: role grouping is now verified inside the single Courses browser.
- `flutter build web --release` is verified by main and tag CI; Windows / Android artifacts are built and validated by tag CI, with final device feel confirmed on real hardware.
