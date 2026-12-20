# Luyu (旅语) v0.9.5

Released: 2026-12-20 · Version `0.9.5+41` (Android versionCode 41) · Data/content schema remains 1

This release does two things: Ayou's floating assistant now has a quieter default and no longer covers bottom-left text, and all four course modules now open as independent module pages, with a redesigned, single full-page scenario dialogue browser. No course content, audio or images were added or changed, and learning-record structure is unchanged.

## 1. Ayou floating assistant: highlight off by default, docked bottom-right

- **Quiet default**: on a fresh install, empty store, missing field or invalid value, `floatHighlight=false`. The default keeps the warm sun-gold accent outline, a 1px neutral outer contour and an opaque name badge, with no halo or coloured glow. Outline and label retain clear contrast in light and dark themes.
- **One-time migration for old stores**: the assistant store version becomes 2. A v1 store already wrote the old default `true`; upgrading converges it to off once (old versions could not distinguish a default write from an explicit opt-in). Migration keeps chat, mute, size, opacity and palette; any later opt-in is saved in v2 and survives restart. `resetFloatAppearance()` also returns highlight to off.
- **Settings copy matches behaviour**: intro, live preview summary (now includes Highlight off / on) and the highlight switch explanation now describe the real default. English and Malay are updated; old claims of a glowing/default solid badge are removed.
- **Default anchor moved to bottom-right**: without any drag the normalised position is `(1.0, 1.0)`. On a `1280×800` desktop the default rect is `(1208,714)–(1272,788)`, fully clear of the sidebar's bottom note and tagline; on a narrow shell it sits 12px above the bottom navigation.
- **Insets and obstacle avoidance**: the bottom navigation's real height is 63px; horizontal safe areas, keyboard avoidance, the 96px top reserve for back bars and re-clamping after scale changes remain. The fixed Retry / Done bar on stage result pages is registered as a 76px bottom obstacle so the dock never covers the primary action.
- **Saved positions preserved**: only dragging or arrow keys write back to the academy store; paired saved coordinates continue to work, half or corrupt coordinates fall back to the default, and `clearAll()` returns to bottom-right.
- **Bottom scroll clearance**: `AppLayout.assistantDockClearance = 121` is used by the shared `AppScrollView`, academy pages, Course overview and scenario browser so the last item or footer can scroll clear of the dock.

## 2. Courses redesign: all four steps open independent module pages

- **Lighter Course overview**: `CoursesPage` now holds only the four-step learning route and up to six single-scene Recommended cards. Inline search, filters, scene list, anchor scrolling and the old All scene lessons / Work scenarios entry are removed.
- **One navigation contract**: Everyday Expressions, Guided Narration, Situational Dialogues and Speaking Practice all call `Routes.openBoard`, push their own module page with a back bar, and return to the same overview scroll offset. `Routes.openBoard` is the single dispatcher.
- **Uniform route rows**: every step has a 44×44 number tile, step eyebrow, module name, kicker / count / progress, a 3px pill progress bar and the same chevron. The whole row is one semantic button with 1.008 hover / .994 press scale; completed modules remain enterable.
- **Shared Next step**: `CourseNextStepCard` gives one loop: Expressions → Guide → Situational Dialogues → Speaking → Expressions. The duplicate old next-step implementation is gone.

## 3. The single Situational Dialogues page: `ScenarioBrowserPage`

- **Independent page on the shared module skeleton**: it reuses `CourseModuleHero`, `courseModulePurpose` and `CourseNextStepCard`; hero counts are computed live from the content bundle (28 sets / 264 lines, 48 scripts / 258 sentences, 24 scenes / 120 turns, 126 tasks across 3 practice types), correcting stale copy such as nine sets / twenty-four scripts / twelve scenes.
- **One browser, two views**: All scenes orders the 24 scenes General → My role → Other roles → Other → original order. By role reuses `ScenarioGroupedList` in the same page and filters the same results under Guide / Tour leader, Hotel / Homestay, Restaurant / Retail and Emergencies / daily needs; empty groups are hidden and there is no second page.
- **Explicit three-dimensional filters**: visible Topic / Audience / Level labels, plus All topics and All levels. Search matches Chinese, English and Malay titles and topic names, ignoring case and surrounding whitespace; the clear-search control is a 44px IconButton with a tooltip.
- **Combining and clearing**: search and all three filters combine as AND; each dimension can be deselected back to All; switching views preserves query and filters. The result count is a live region. Empty results show the shared empty state; Clear filters clears search and filters but preserves the active All scenes / By role view.
- **Redesigned scene cards**: height follows content instead of a fixed 124px crop; cards show topic, level, learned state, up-to-two-line title, audience, turns and audio hint, keep real photos and hover scale, and preserve query / filters / mode / scroll after returning from detail. Leaving the module starts a fresh session next time.
- **Legacy presentation closed**: `BoardPage` only renders Expressions, Guide and Speaking; if old code constructs it with `dialogue`, it defensively redirects to `ScenarioBrowserPage`. The old `ScenarioPage` is deleted, and `Routes.openScenarios` redirects to By role on the unified browser, so no second scene list exists.
- **Controls and accessibility**: `AppChoiceChip` now has at least a 44px hit area and button + selected + label semantics. Mode switch, clear search, level guide, clear filters and cards are explicit focusable controls.

## 4. Compatibility, release and verification

- Version: `pubspec.yaml` is `0.9.5+41`, `AppMeta.version = 0.9.5`, Android `versionCode = 41`. Content, audio, image and learning-record schemas are unchanged; v0.9.4 progress carries over.
- Release CI uploads versioned assets (`luyu-android-0.9.5.apk`, `luyu-web-0.9.5.zip`, `luyu-windows-0.9.5.zip`, `luyu-windows-setup-0.9.5.exe`) plus the `luyu-windows-setup.exe` compatibility alias; Release notes automatically merge English → 简体中文 → Bahasa Melayu.
- `flutter analyze --no-pub --no-fatal-infos`: No issues found.
- `flutter test --no-pub`: **543 passed / 1 skipped / 0 failed** (the skipped case is the opt-in online-model live test). Added tests for the assistant migration/default appearance, bottom-right docking, safe areas, scaling, bottom-bar avoidance and partial saved coordinates; added `scenario_browser_test.dart` for 24-scene ordering, trilingual search, three filters, view switching, empty-state clearing, detail round-trip state and legacy redirects; updated course overview / four-step navigation / next-step loop / hover clipping / responsive / level-guide tests.
- `flutter build web --release` succeeds; Windows and Android artifacts are built and validated by tag CI, with final device feel confirmed on real hardware.
