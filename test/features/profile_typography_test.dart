import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/app.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/content/content_scope.dart';
import 'package:lvyu/core/app_language.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/design/app_fonts.dart';
import 'package:lvyu/design/app_theme.dart';
import 'package:lvyu/design/widgets/app_chrome.dart';
import 'package:lvyu/design/widgets/font_picker.dart';
import 'package:lvyu/design/widgets/text_scale_picker.dart';
import 'package:lvyu/design/widgets/typography_settings_panel.dart';
import 'package:lvyu/features/profile/profile_page.dart';
import 'package:lvyu/features/settings/settings_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 0.8.2「我的 → 字号与字体」+ v0.9.14 统一下拉：
///   - 一个入口同时回显字号和当前界面语言的字体，图标也同时体现两者；
///   - 同一个面板里既有 TextScalePicker，又有只列当前语言三款字体的 FontPicker；
///   - 两个控件都是统一下拉：收起只回显当前值，展开后才出现选项，不再平铺 ChoiceChip；
///   - 修改字号或字体都即时生效、即时预览，收起后与设置页保持同步；
///   - 320 宽 + 马来文 + 特大字号下可滚动且不溢出。
const String _accountJson = '{"name":"阿明","city":"吉隆坡","level":"A1",'
    '"createdAt":"2026-01-01T00:00:00.000"}';

Widget _app() {
  return LvyuApp(
    askProfile: false,
    repository: ContentRepository(
      loader: (String path) async => File(path).readAsStringSync(),
    ),
  );
}

Future<void> _pumpApp(
  WidgetTester tester, {
  Size size = const Size(414, 896),
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    'lvyu.account.v1': _accountJson,
    'lvyu.onboarded.v1': true,
    'lvyu.guide.home.v1.seen': true,
  });
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_app());
  await tester.pumpAndSettle();
}

Future<void> _openProfile(WidgetTester tester) async {
  await tester.tap(
    find.descendant(
      of: find.byType(AppBottomNav),
      matching: find.text('我的'),
    ),
  );
  await tester.pumpAndSettle();
}

SettingsController _settingsOf(WidgetTester tester) {
  return AppScope.of(tester.element(find.byType(ProfilePage))).settings;
}

Future<void> _revealTile(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.byKey(const Key('profile.textSizeTile')),
    260,
    scrollable: find
        .descendant(
          of: find.byType(ProfilePage),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.pumpAndSettle();
}

Future<void> _openTypography(WidgetTester tester) async {
  await _revealTile(tester);
  await tester.tap(find.byKey(const Key('profile.textSizeTile')));
  await tester.pumpAndSettle();
  expect(find.byType(TextScalePicker), findsOneWidget);
  expect(find.byType(FontPicker), findsOneWidget);
}

Future<void> _tapVisible(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

DropdownButton<double> _scaleDropdown(WidgetTester tester) {
  return tester.widget<DropdownButton<double>>(
    find.byKey(const Key('textScale.select')),
  );
}

DropdownButton<String> _fontDropdown(WidgetTester tester, String code) {
  return tester.widget<DropdownButton<String>>(
    find.byKey(Key('font.select.$code')),
  );
}

Future<void> _pickScale(WidgetTester tester, String name) async {
  final Finder field = find.byKey(const Key('textScale.select'));
  await _tapVisible(tester, field);
  final Finder option = find.byKey(Key('textScale.option.$name'));
  expect(option, findsOneWidget, reason: '展开的字号下拉应包含 $name');
  await _tapVisible(tester, option);
  expect(find.byKey(Key('textScale.option.$name')), findsNothing,
      reason: '选中后菜单收起');
}

Future<void> _pickFont(
  WidgetTester tester,
  String languageCode,
  String fontId,
) async {
  final Finder field = find.byKey(Key('font.select.$languageCode'));
  await _tapVisible(tester, field);
  final Finder option = find.byKey(Key('font.option.$languageCode.$fontId'));
  expect(option, findsOneWidget, reason: '展开的字体下拉应包含 $languageCode.$fontId');
  await _tapVisible(tester, option);
  expect(find.byKey(Key('font.option.$languageCode.$fontId')), findsNothing,
      reason: '选中后菜单收起');
}

double _effectiveScale(WidgetTester tester, Key key) {
  final TextScaler scaler =
      MediaQuery.textScalerOf(tester.element(find.byKey(key)));
  return scaler.scale(100) / 100;
}

Finder _inTile(Key tile, String text) {
  return find.descendant(of: find.byKey(tile), matching: find.text(text));
}

void main() {
  testWidgets('手机端：一个入口回显字号与字体；面板内两个统一下拉都能改且即时预览', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester);
    await _openProfile(tester);
    final SettingsController settings = _settingsOf(tester);
    const Key tile = Key('profile.textSizeTile');

    await _revealTile(tester);
    expect(_inTile(tile, '字号与字体'), findsOneWidget);
    expect(_inTile(tile, '标准 · 系统默认'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(tile),
        matching: find.byIcon(Icons.font_download_outlined),
      ),
      findsOneWidget,
      reason: '入口图标要表达“字体”',
    );
    expect(
      find.descendant(
        of: find.byKey(tile),
        matching: find.byIcon(Icons.format_size_rounded),
      ),
      findsOneWidget,
      reason: '入口图标同时要表达“字号”',
    );

    await _openTypography(tester);
    expect(find.text('字号与字体'), findsWidgets);
    expect(find.text('正文字号'), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNothing,
        reason: '字号与字体不再铺成一排 ChoiceChip');
    expect(find.byKey(const Key('textScale.select')), findsOneWidget);
    expect(find.byKey(const Key('font.select.zh')), findsOneWidget);
    // 中文界面只列中文的三款字体：只有一个字体下拉，没有英/马的分组下拉。
    expect(find.byKey(const Key('font.select.en')), findsNothing);
    expect(find.byKey(const Key('font.select.ms')), findsNothing);
    for (final AppFontOption option in AppFonts.chinese) {
      expect(find.byKey(Key('font.option.zh.${option.id}')), findsNothing,
          reason: '收起时不铺开字体 ${option.id}');
    }
    for (final String name in <String>[
      'small',
      'standard',
      'large',
      'xlarge'
    ]) {
      expect(find.byKey(Key('textScale.option.$name')), findsNothing,
          reason: '收起时不铺开字号档 $name');
    }
    expect(_scaleDropdown(tester).value, AppTextScales.standard);
    expect(_fontDropdown(tester, 'zh').value, AppFonts.systemId);
    expect(_effectiveScale(tester, const Key('textScale.previewBox')),
        closeTo(AppTextScales.standard, 0.001));
    expect(_effectiveScale(tester, const Key('font.preview.zh')),
        closeTo(AppTextScales.standard, 0.001));

    // 同一个面板先改字号：展开下拉选中「大」，两处预览都随全局字号放大。
    await _pickScale(tester, 'large');
    expect(settings.textScale, AppTextScales.large);
    expect(_scaleDropdown(tester).value, AppTextScales.large);
    expect(_effectiveScale(tester, const Key('textScale.previewBox')),
        closeTo(AppTextScales.large, 0.001));
    expect(_effectiveScale(tester, const Key('font.preview.zh')),
        closeTo(AppTextScales.large, 0.001));

    // 不关闭面板，继续改字体：展开中文字体下拉，选中「思源宋体」。
    await _pickFont(tester, 'zh', 'noto-serif-sc');
    expect(settings.fontIdFor(AppLanguage.zh), 'noto-serif-sc');
    expect(settings.fontIdFor(AppLanguage.en), AppFonts.systemId);
    expect(settings.fontIdFor(AppLanguage.ms), AppFonts.systemId);
    expect(settings.textScale, AppTextScales.large);
    expect(settings.activeFontFamily, 'NotoSerifSC');
    expect(
      Theme.of(tester.element(find.byType(FontPicker)))
          .textTheme
          .bodyMedium
          ?.fontFamily,
      'NotoSerifSC',
    );
    expect(
      tester
          .widget<Text>(find.byKey(const Key('font.previewText.zh')))
          .style
          ?.fontFamily,
      'NotoSerifSC',
    );
    expect(_fontDropdown(tester, 'zh').value, 'noto-serif-sc');
    expect(_scaleDropdown(tester).value, AppTextScales.large);
    expect(
      find.descendant(
        of: find.byKey(const Key('font.select.zh')),
        matching: find.text('思源宋体'),
      ),
      findsOneWidget,
      reason: '收起后的字体字段回显所选字体',
    );

    // 再改到特大：仍是同一个面板，字号与字体同时保留。
    await _pickScale(tester, 'xlarge');
    expect(settings.textScale, AppTextScales.xlarge);
    expect(settings.fontIdFor(AppLanguage.zh), 'noto-serif-sc');
    expect(_effectiveScale(tester, const Key('textScale.previewBox')),
        closeTo(AppTextScales.xlarge, 0.001));
    expect(_effectiveScale(tester, const Key('font.preview.zh')),
        closeTo(AppTextScales.xlarge, 0.001));
    expect(
      tester
          .widget<Text>(find.byKey(const Key('font.previewText.zh')))
          .style
          ?.fontFamily,
      'NotoSerifSC',
    );
    expect(_scaleDropdown(tester).value, AppTextScales.xlarge);

    // 「完成」只收起面板；卡片同时回显新的字号和字体。
    await _tapVisible(tester, find.byKey(const Key('profile.textSizeDone')));
    expect(find.byType(TextScalePicker), findsNothing);
    expect(find.byType(FontPicker), findsNothing);
    expect(find.byType(SettingsPage), findsNothing);
    expect(_inTile(const Key('profile.textSizeTile'), '特大 · 思源宋体'),
        findsOneWidget);
    expect(_inTile(const Key('profile.textSizeTile'), '标准'), findsNothing);

    // 再打开仍是两项已选状态：字段分别回显「特大」「思源宋体」。
    await _openTypography(tester);
    expect(_scaleDropdown(tester).value, AppTextScales.xlarge);
    expect(_fontDropdown(tester, 'zh').value, 'noto-serif-sc');
    await _tapVisible(tester, find.byKey(const Key('profile.textSizeDone')));

    // 设置页的两个共用下拉同样同步为已选值。
    await tester.tap(find.byKey(const Key('profile.settingsAction')));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    final Finder settingsScroll = find
        .descendant(
          of: find.byType(SettingsPage),
          matching: find.byType(Scrollable),
        )
        .first;
    final Finder settingsFont = find.byKey(const Key('font.select.zh'));
    await tester.scrollUntilVisible(
      settingsFont,
      260,
      scrollable: settingsScroll,
    );
    await tester.pumpAndSettle();
    expect(find.byType(FontPicker), findsOneWidget);
    expect(_fontDropdown(tester, 'zh').value, 'noto-serif-sc');
    expect(find.byKey(const Key('font.option.zh.noto-serif-sc')), findsNothing,
        reason: '设置页字体下拉同样默认收起');
    final Finder settingsScale = find.byKey(const Key('textScale.select'));
    await tester.scrollUntilVisible(
      settingsScale,
      -260,
      scrollable: settingsScroll,
    );
    await tester.pumpAndSettle();
    expect(find.byType(TextScalePicker), findsOneWidget);
    expect(_scaleDropdown(tester).value, AppTextScales.xlarge);
    expect(tester.takeException(), isNull);
  });

  testWidgets('字体下拉跟随当前界面语言切换：中文 / English / Bahasa Melayu', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester);
    await _openProfile(tester);
    final SettingsController settings = _settingsOf(tester);
    // 收录一个生词，让偏好设置卡与真实内容流一起展示（同时避开空生词本卡上
    // 既有的长译文按钮与本任务无关的测试字体宽度问题）。
    final BuildContext profile = tester.element(find.byType(ProfilePage));
    final String firstSaved =
        ContentScope.of(profile).bundle.lexicon.entries.first.id;
    profile.learning.toggleSaved(firstSaved);
    await tester.pumpAndSettle();

    // English：入口副标题和面板都切到英文，只列英文三款。
    settings.setLanguage(AppLanguage.en);
    await tester.pumpAndSettle();
    await _revealTile(tester);
    expect(_inTile(const Key('profile.textSizeTile'), 'Text size & font'),
        findsOneWidget);
    expect(_inTile(const Key('profile.textSizeTile'), 'Standard · System'),
        findsOneWidget);
    await _openTypography(tester);
    expect(find.byKey(const Key('font.select.en')), findsOneWidget);
    expect(find.byKey(const Key('font.select.zh')), findsNothing);
    expect(find.byKey(const Key('font.select.ms')), findsNothing);
    for (final AppFontOption option in AppFonts.english) {
      expect(find.byKey(Key('font.option.en.${option.id}')), findsNothing,
          reason: '收起时只显示当前字体，不铺开选项');
    }
    expect(find.byType(ChoiceChip), findsNothing);
    expect(find.text('Text size & font'), findsWidgets);
    await _pickFont(tester, 'en', 'merriweather');
    expect(settings.fontIdFor(AppLanguage.en), 'merriweather');
    expect(settings.fontIdFor(AppLanguage.zh), AppFonts.systemId);
    expect(settings.fontIdFor(AppLanguage.ms), AppFonts.systemId);
    expect(settings.activeFontFamily, 'Merriweather');
    expect(
      Theme.of(tester.element(find.byType(FontPicker)))
          .textTheme
          .bodyMedium
          ?.fontFamily,
      'Merriweather',
    );
    expect(
      tester
          .widget<Text>(find.byKey(const Key('font.previewText.en')))
          .style
          ?.fontFamily,
      'Merriweather',
    );
    expect(_fontDropdown(tester, 'en').value, 'merriweather');
    await _tapVisible(tester, find.byKey(const Key('profile.textSizeDone')));
    expect(
        _inTile(const Key('profile.textSizeTile'), 'Standard · Merriweather'),
        findsOneWidget);

    // Bahasa Melayu：只列马来文三款；字号和字体可一起改，入口回显马来文。
    settings.setLanguage(AppLanguage.ms);
    await tester.pumpAndSettle();
    await _openTypography(tester);
    expect(find.byKey(const Key('font.select.ms')), findsOneWidget);
    expect(find.byKey(const Key('font.select.zh')), findsNothing);
    expect(find.byKey(const Key('font.select.en')), findsNothing);
    for (final AppFontOption option in AppFonts.malay) {
      expect(find.byKey(Key('font.option.ms.${option.id}')), findsNothing,
          reason: '收起时不铺开 ${option.id}');
    }
    await _pickScale(tester, 'large');
    await _pickFont(tester, 'ms', 'andika');
    expect(settings.textScale, AppTextScales.large);
    expect(settings.fontIdFor(AppLanguage.ms), 'andika');
    expect(settings.fontIdFor(AppLanguage.zh), AppFonts.systemId);
    expect(settings.activeFontFamily, 'Andika');
    expect(
      Theme.of(tester.element(find.byType(FontPicker)))
          .textTheme
          .bodyMedium
          ?.fontFamily,
      'Andika',
    );
    expect(
      tester
          .widget<Text>(find.byKey(const Key('font.previewText.ms')))
          .style
          ?.fontFamily,
      'Andika',
    );
    expect(_fontDropdown(tester, 'ms').value, 'andika');
    expect(_scaleDropdown(tester).value, AppTextScales.large);
    await _tapVisible(tester, find.byKey(const Key('profile.textSizeDone')));
    expect(_inTile(const Key('profile.textSizeTile'), 'Saiz teks & fon'),
        findsOneWidget);
    expect(_inTile(const Key('profile.textSizeTile'), 'Besar · Andika'),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('320 宽 + 马来文 + 特大字号：合并面板两个下拉收起时也清爽可滚动、不溢出', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);
    final SettingsController settings = SettingsController(
      language: AppLanguage.ms,
      textScale: AppTextScales.xlarge,
      fonts: const <AppLanguage, String>{AppLanguage.ms: 'andika'},
    );
    final LearningController learning = LearningController();
    addTearDown(() {
      settings.dispose();
      learning.dispose();
    });
    bool closed = false;
    await tester.pumpWidget(
      AppScope(
        settings: settings,
        learning: learning,
        child: MaterialApp(
          theme: AppTheme.forPreset(
            settings.themePreset,
            Brightness.light,
            fontFamily: settings.activeFontFamily,
            fontFamilyFallback: settings.activeFontFallbacks,
          ),
          home: Scaffold(
            body: MediaQuery(
              data: const MediaQueryData(
                size: Size(320, 640),
                textScaler: TextScaler.linear(1.25),
              ),
              child: SingleChildScrollView(
                key: const Key('profile.typographyScroll'),
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                child: StatefulBuilder(
                  builder: (BuildContext context, StateSetter setState) {
                    if (closed) {
                      return const SizedBox.shrink();
                    }
                    return TypographySettingsPanel(
                      onDone: () => setState(() => closed = true),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(TextScalePicker), findsOneWidget);
    expect(find.byType(FontPicker), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNothing);
    expect(find.text('Saiz teks & fon'), findsOneWidget);
    expect(_scaleDropdown(tester).value, AppTextScales.xlarge);
    expect(_fontDropdown(tester, 'ms').value, 'andika');
    expect(find.byKey(const Key('font.select.en')), findsNothing);
    for (final String name in <String>[
      'small',
      'standard',
      'large',
      'xlarge'
    ]) {
      expect(find.byKey(Key('textScale.option.$name')), findsNothing);
    }
    for (final AppFontOption option in AppFonts.malay) {
      expect(find.byKey(Key('font.option.ms.${option.id}')), findsNothing);
    }
    expect(tester.takeException(), isNull);
    final Finder sheetScroll = find
        .descendant(
          of: find.byKey(const Key('profile.typographyScroll')),
          matching: find.byType(Scrollable),
        )
        .first;
    final Finder preview = find.byKey(const Key('font.preview.ms'));
    await tester.scrollUntilVisible(preview, 160, scrollable: sheetScroll);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final Rect previewRect = tester.getRect(preview);
    expect(previewRect.left, greaterThanOrEqualTo(0));
    expect(previewRect.right, lessThanOrEqualTo(320));
    expect(_effectiveScale(tester, const Key('font.preview.ms')),
        closeTo(AppTextScales.xlarge, 0.001));
    await _tapVisible(tester, find.byKey(const Key('profile.textSizeDone')));
    expect(closed, isTrue);
    expect(find.byType(TypographySettingsPanel), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('320 宽 + 中文特大字号：我的页入口与实际弹层均可滚动且不溢出', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester, size: const Size(320, 640));
    await _openProfile(tester);
    final SettingsController settings = _settingsOf(tester);
    settings.setTextScale(AppTextScales.xlarge);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await _revealTile(tester);
    const Key tile = Key('profile.textSizeTile');
    expect(_inTile(tile, '字号与字体'), findsOneWidget);
    expect(_inTile(tile, '特大 · 系统默认'), findsOneWidget);
    final Rect tileRect = tester.getRect(find.byKey(tile));
    expect(tileRect.left, greaterThanOrEqualTo(0));
    expect(tileRect.right, lessThanOrEqualTo(320));
    expect(tester.takeException(), isNull);

    await _openTypography(tester);
    expect(tester.takeException(), isNull);
    expect(_scaleDropdown(tester).value, AppTextScales.xlarge);
    expect(_fontDropdown(tester, 'zh').value, AppFonts.systemId);
    final Finder sheetScroll = find
        .descendant(
          of: find.byKey(const Key('profile.typographyScroll')),
          matching: find.byType(Scrollable),
        )
        .first;
    final Finder preview = find.byKey(const Key('font.preview.zh'));
    await tester.scrollUntilVisible(preview, 160, scrollable: sheetScroll);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final Rect previewRect = tester.getRect(preview);
    expect(previewRect.left, greaterThanOrEqualTo(0));
    expect(previewRect.right, lessThanOrEqualTo(320));
    expect(_effectiveScale(tester, const Key('textScale.previewBox')),
        closeTo(AppTextScales.xlarge, 0.001));
    expect(_effectiveScale(tester, const Key('font.preview.zh')),
        closeTo(AppTextScales.xlarge, 0.001));
    await _tapVisible(tester, find.byKey(const Key('profile.textSizeDone')));
    expect(find.byKey(const Key('profile.typographyScroll')), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
