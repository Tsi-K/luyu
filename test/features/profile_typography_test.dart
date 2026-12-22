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

/// 0.8.2「我的 → 字号与字体」：
///   - 一个入口同时回显字号和当前界面语言的字体，图标也同时体现两者；
///   - 同一个面板里既有 TextScalePicker，又有只列当前语言三款字体的 FontPicker；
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

ChoiceChip _chip(WidgetTester tester, Key key) {
  return tester.widget<ChoiceChip>(find.byKey(key));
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
  testWidgets('手机端：一个入口同时回显字号与字体，面板内两者都能改且即时预览', (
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
    // 中文界面只列中文的三款字体：系统默认 + 2 款随包字体。
    for (final AppFontOption option in AppFonts.chinese) {
      expect(
        find.byKey(Key('font.option.zh.${option.id}')),
        findsOneWidget,
      );
    }
    expect(find.byKey(const Key('font.option.en.system')), findsNothing);
    expect(find.byKey(const Key('font.option.ms.system')), findsNothing);
    expect(find.byType(ChoiceChip), findsNWidgets(7));
    expect(
        _chip(tester, const Key('textScale.option.standard')).selected, isTrue);
    expect(_chip(tester, const Key('font.option.zh.system')).selected, isTrue);
    expect(_effectiveScale(tester, const Key('textScale.previewBox')),
        closeTo(AppTextScales.standard, 0.001));
    expect(_effectiveScale(tester, const Key('font.preview.zh')),
        closeTo(AppTextScales.standard, 0.001));

    // 同一个面板先改字号：两处预览都随全局字号放大。
    await _tapVisible(tester, find.byKey(const Key('textScale.option.large')));
    expect(settings.textScale, AppTextScales.large);
    expect(_chip(tester, const Key('textScale.option.large')).selected, isTrue);
    expect(_effectiveScale(tester, const Key('textScale.previewBox')),
        closeTo(AppTextScales.large, 0.001));
    expect(_effectiveScale(tester, const Key('font.preview.zh')),
        closeTo(AppTextScales.large, 0.001));

    // 不关闭面板，继续改字体：主题、字体预览和字号预览一起更新。
    await _tapVisible(
      tester,
      find.byKey(const Key('font.option.zh.noto-serif-sc')),
    );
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
    expect(_chip(tester, const Key('font.option.zh.noto-serif-sc')).selected,
        isTrue);
    expect(_chip(tester, const Key('textScale.option.large')).selected, isTrue);

    // 再改到特大：仍是同一个面板，字号与字体同时保留。
    await _tapVisible(
      tester,
      find.byKey(const Key('textScale.option.xlarge')),
    );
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

    // 「完成」只收起面板；卡片同时回显新的字号和字体。
    await _tapVisible(tester, find.byKey(const Key('profile.textSizeDone')));
    expect(find.byType(TextScalePicker), findsNothing);
    expect(find.byType(FontPicker), findsNothing);
    expect(find.byType(SettingsPage), findsNothing);
    expect(_inTile(const Key('profile.textSizeTile'), '特大 · 思源宋体'),
        findsOneWidget);
    expect(_inTile(const Key('profile.textSizeTile'), '标准'), findsNothing);

    // 再打开仍是两项已选状态；设置页的两个原控件也同步。
    await _openTypography(tester);
    expect(
        _chip(tester, const Key('textScale.option.xlarge')).selected, isTrue);
    expect(_chip(tester, const Key('font.option.zh.noto-serif-sc')).selected,
        isTrue);
    await _tapVisible(tester, find.byKey(const Key('profile.textSizeDone')));

    await tester.tap(find.byKey(const Key('profile.settingsAction')));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    final Finder settingsFont =
        find.byKey(const Key('font.option.zh.noto-serif-sc'));
    await tester.scrollUntilVisible(
      settingsFont,
      260,
      scrollable: find
          .descendant(
            of: find.byType(SettingsPage),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(_chip(tester, const Key('font.option.zh.noto-serif-sc')).selected,
        isTrue);
    await tester.scrollUntilVisible(
      find.byKey(const Key('textScale.option.xlarge')),
      -260,
      scrollable: find
          .descendant(
            of: find.byType(SettingsPage),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(
        _chip(tester, const Key('textScale.option.xlarge')).selected, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('字体选项跟随当前界面语言切换：中文 / English / Bahasa Melayu', (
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
    for (final AppFontOption option in AppFonts.english) {
      expect(
        find.byKey(Key('font.option.en.${option.id}')),
        findsOneWidget,
      );
    }
    expect(find.byKey(const Key('font.option.zh.system')), findsNothing);
    expect(find.byKey(const Key('font.option.ms.system')), findsNothing);
    expect(find.byType(ChoiceChip), findsNWidgets(7));
    expect(find.text('Text size & font'), findsWidgets);
    await _tapVisible(
      tester,
      find.byKey(const Key('font.option.en.merriweather')),
    );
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
    await _tapVisible(tester, find.byKey(const Key('profile.textSizeDone')));
    expect(
        _inTile(const Key('profile.textSizeTile'), 'Standard · Merriweather'),
        findsOneWidget);

    // Bahasa Melayu：只列马来文三款；字号和字体可一起改，入口回显马来文。
    settings.setLanguage(AppLanguage.ms);
    await tester.pumpAndSettle();
    await _openTypography(tester);
    for (final AppFontOption option in AppFonts.malay) {
      expect(
        find.byKey(Key('font.option.ms.${option.id}')),
        findsOneWidget,
      );
    }
    expect(find.byKey(const Key('font.option.zh.system')), findsNothing);
    expect(find.byKey(const Key('font.option.en.system')), findsNothing);
    expect(find.byType(ChoiceChip), findsNWidgets(7));
    await _tapVisible(tester, find.byKey(const Key('textScale.option.large')));
    await _tapVisible(tester, find.byKey(const Key('font.option.ms.andika')));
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
    await _tapVisible(tester, find.byKey(const Key('profile.textSizeDone')));
    expect(_inTile(const Key('profile.textSizeTile'), 'Saiz teks & fon'),
        findsOneWidget);
    expect(_inTile(const Key('profile.textSizeTile'), 'Besar · Andika'),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('320 宽 + 马来文 + 特大字号：合并面板所有内容可滚动且不溢出', (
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
    expect(find.byType(ChoiceChip), findsNWidgets(7));
    expect(find.text('Saiz teks & fon'), findsOneWidget);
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
