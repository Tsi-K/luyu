import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/app.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/core/app_language.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/design/app_fonts.dart';
import 'package:lvyu/design/app_theme.dart';
import 'package:lvyu/design/widgets/app_chrome.dart';
import 'package:lvyu/design/widgets/font_picker.dart';
import 'package:lvyu/features/settings/settings_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// v0.9.14：三语各 3 个字体选项，每种语言收在一个下拉菜单里（不再平铺
/// ChoiceChip）；选中即持久化并全局生效，预览与设置页/「我的」同步。
const String _accountJson = '{"name":"阿明","city":"吉隆坡","level":"A1",'
    '"createdAt":"2026-01-01T00:00:00.000"}';

Future<void> _pumpAtSettings(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    'lvyu.account.v1': _accountJson,
    'lvyu.onboarded.v1': true,
    'lvyu.guide.home.v1.seen': true,
  });
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(414, 896);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    LvyuApp(
      askProfile: false,
      repository: ContentRepository(
        loader: (String path) async => File(path).readAsStringSync(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(
    find.descendant(
      of: find.byType(AppBottomNav),
      matching: find.text('我的'),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('profile.settingsAction')));
  await tester.pumpAndSettle();
  expect(find.byType(SettingsPage), findsOneWidget);
  await tester.scrollUntilVisible(
    find.byType(FontPicker),
    320,
    scrollable: find
        .descendant(
          of: find.byType(SettingsPage),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.pumpAndSettle();
}

ThemeData _theme(WidgetTester tester) {
  return Theme.of(tester.element(find.byType(SettingsPage)));
}

Future<void> _openFontMenu(WidgetTester tester, AppLanguage lang) async {
  final Finder settingsScroll = find
      .descendant(
        of: find.byType(SettingsPage),
        matching: find.byType(Scrollable),
      )
      .first;
  final Finder field = find.byKey(Key('font.select.${lang.code}'));
  await tester.scrollUntilVisible(field, 200, scrollable: settingsScroll);
  await tester.pumpAndSettle();
  await tester.tap(field);
  await tester.pumpAndSettle();
}

Future<void> _pickFont(
  WidgetTester tester,
  AppLanguage lang,
  String fontId,
) async {
  await _openFontMenu(tester, lang);
  final Finder option = find.byKey(Key('font.option.${lang.code}.$fontId'));
  expect(option, findsOneWidget);
  await tester.tap(option);
  await tester.pumpAndSettle();
}

void main() {
  test('字体目录：每种语言 3 项，含系统默认与 2 款随包字体', () {
    for (final AppLanguage lang in AppLanguage.values) {
      final List<AppFontOption> options = AppFonts.forLanguage(lang);
      expect(options, hasLength(3));
      expect(options.map((AppFontOption o) => o.id).toSet(), hasLength(3));
      expect(options.first.family, isNull);
      expect(
          options.where((AppFontOption o) => o.family != null), hasLength(2));
    }
    expect(AppFonts.familyFor(AppLanguage.zh, 'noto-sans-sc'), 'NotoSansSC');
    expect(AppFonts.familyFor(AppLanguage.zh, 'noto-serif-sc'), 'NotoSerifSC');
    expect(AppFonts.familyFor(AppLanguage.en, 'inter'), 'Inter');
    expect(
      AppFonts.familyFor(AppLanguage.en, 'merriweather'),
      'Merriweather',
    );
    expect(AppFonts.familyFor(AppLanguage.ms, 'noto-sans'), 'NotoSans');
    expect(AppFonts.familyFor(AppLanguage.ms, 'andika'), 'Andika');
    for (final AppLanguage lang in AppLanguage.values) {
      expect(AppFonts.normalize(lang, 'not-a-font'), AppFonts.systemId);
      expect(AppFonts.normalize(lang, null), AppFonts.systemId);
    }
  });

  test('所有声明的字重文件与 OFL 授权文本真实存在', () {
    final String pubspec = File('pubspec.yaml').readAsStringSync();
    final String activePubspec = pubspec
        .split('\n')
        .where((String line) => !line.trimLeft().startsWith('#'))
        .join('\n');
    final List<RegExpMatch> assets = RegExp(
      r'asset:\s+(assets/fonts/[^\s]+\.ttf)',
    ).allMatches(activePubspec).toList();
    expect(assets, hasLength(12));
    for (final RegExpMatch match in assets) {
      final File file = File(match.group(1)!);
      expect(file.existsSync(), isTrue, reason: '${file.path} 应随包存在');
      expect(file.lengthSync(), greaterThan(50 * 1024));
    }
    for (final String name in <String>[
      'OFL-notosanssc.txt',
      'OFL-notoserifsc.txt',
      'OFL-inter.txt',
      'OFL-merriweather.txt',
      'OFL-notosans.txt',
      'OFL-andika.txt',
    ]) {
      final File license = File('assets/fonts/licenses/$name');
      expect(license.existsSync(), isTrue, reason: '$name 应随包附带');
      final String text = license.readAsStringSync();
      expect(text, contains('SIL OPEN FONT LICENSE'));
    }
    expect(pubspec, contains('assets/fonts/licenses/'));
  });

  testWidgets('设置页三语字体各用一个下拉：收起不铺选项，选中即换肤并全局生效，预览随之更新', (
    WidgetTester tester,
  ) async {
    await _pumpAtSettings(tester);
    final SettingsController settings =
        AppScope.of(tester.element(find.byType(SettingsPage))).settings;
    expect(find.byType(FontPicker), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNothing,
        reason: '字体选项不再平铺成 ChoiceChip 一排');
    for (final AppLanguage lang in AppLanguage.values) {
      final Finder field = find.byKey(Key('font.select.${lang.code}'));
      expect(field, findsOneWidget, reason: '${lang.code} 有一个统一下拉字段');
      expect(tester.widget<DropdownButton<String>>(field).value,
          AppFonts.systemId);
      expect(find.byKey(Key('font.option.${lang.code}.noto-serif-sc')),
          findsNothing);
      expect(find.byKey(Key('font.option.${lang.code}.andika')), findsNothing);
      for (final AppFontOption option in AppFonts.forLanguage(lang)) {
        expect(
          find.byKey(Key('font.option.${lang.code}.${option.id}')),
          findsNothing,
          reason: '${lang.code} · ${option.id} 只在展开菜单时出现',
        );
      }
    }
    expect(find.byKey(const Key('font.preview.zh')), findsOneWidget);
    expect(find.byKey(const Key('font.preview.en')), findsOneWidget);
    expect(find.byKey(const Key('font.preview.ms')), findsOneWidget);
    expect(settings.fontIdFor(AppLanguage.zh), AppFonts.systemId);
    expect(settings.activeFontFamily, isNull);
    expect(
      _theme(tester).textTheme.bodyMedium?.fontFamily,
      anyOf(isNull, 'Roboto'),
      reason: '系统默认不应指定任何随包字体族（测试环境平台字体为 Roboto）',
    );
    expect(
      _theme(tester).textTheme.displayLarge?.fontFamily,
      anyOf(isNull, 'Roboto'),
    );

    // 展开中文下拉：只列出中文三款（系统默认 + 2 款随包字体）。
    await _openFontMenu(tester, AppLanguage.zh);
    for (final AppFontOption option in AppFonts.chinese) {
      expect(find.byKey(Key('font.option.zh.${option.id}')), findsOneWidget);
    }
    expect(find.byKey(const Key('font.option.en.system')), findsNothing);
    expect(find.byKey(const Key('font.option.ms.system')), findsNothing);

    // 中文：思源宋体。标题、正文、标签等整套字阶统一换族。
    await tester.tap(find.byKey(const Key('font.option.zh.noto-serif-sc')));
    await tester.pumpAndSettle();
    expect(settings.fontIdFor(AppLanguage.zh), 'noto-serif-sc');
    expect(_theme(tester).textTheme.bodyMedium?.fontFamily, 'NotoSerifSC');
    expect(_theme(tester).textTheme.displayLarge?.fontFamily, 'NotoSerifSC');
    expect(_theme(tester).textTheme.labelSmall?.fontFamily, 'NotoSerifSC');
    final Text preview = tester.widget<Text>(
      find.byKey(const Key('font.previewText.zh')),
    );
    expect(preview.style?.fontFamily, 'NotoSerifSC');
    expect(preview.data, contains('旅语'));
    expect(
      tester
          .widget<DropdownButton<String>>(
              find.byKey(const Key('font.select.zh')))
          .value,
      'noto-serif-sc',
    );
    expect(find.byKey(const Key('font.option.zh.noto-serif-sc')), findsNothing,
        reason: '选中后菜单收起');

    // 英文：Merriweather；马来文：Andika。各自的下拉立即回显新字体。
    await _pickFont(tester, AppLanguage.en, 'merriweather');
    expect(settings.fontIdFor(AppLanguage.en), 'merriweather');
    expect(
      tester
          .widget<DropdownButton<String>>(
              find.byKey(const Key('font.select.en')))
          .value,
      'merriweather',
    );
    await _pickFont(tester, AppLanguage.ms, 'andika');
    expect(settings.fontIdFor(AppLanguage.ms), 'andika');
    expect(
      tester
          .widget<Text>(find.byKey(const Key('font.previewText.ms')))
          .style
          ?.fontFamily,
      'Andika',
    );
    expect(
      tester
          .widget<DropdownButton<String>>(
              find.byKey(const Key('font.select.ms')))
          .value,
      'andika',
    );

    settings.setLanguage(AppLanguage.en);
    await tester.pumpAndSettle();
    final Object? debugOverflow = tester.takeException();
    if (debugOverflow != null) {
      debugDumpRenderTree();
      fail('overflow: $debugOverflow');
    }
    expect(_theme(tester).textTheme.bodyMedium?.fontFamily, 'Merriweather');
    expect(
      _theme(tester).textTheme.bodyMedium?.fontFamilyFallback,
      containsAll(<String>['NotoSerifSC', 'Andika']),
      reason: '英文主字体缺字时，应回退到用户选的中文/马来文字体',
    );
    expect(
      tester
          .widget<Text>(find.byKey(const Key('font.previewText.en')))
          .style
          ?.fontFamily,
      'Merriweather',
    );
    expect(find.byKey(const Key('font.current.en')), findsOneWidget);

    settings.setLanguage(AppLanguage.ms);
    await tester.pumpAndSettle();
    expect(_theme(tester).textTheme.bodyMedium?.fontFamily, 'Andika');
    expect(
      tester
          .widget<Text>(find.byKey(const Key('font.previewText.ms')))
          .style
          ?.fontFamily,
      'Andika',
    );
    expect(find.byKey(const Key('font.current.ms')), findsOneWidget);

    // 切回系统默认：全局主题不再指定字族。
    settings.setLanguage(AppLanguage.zh);
    await tester.pumpAndSettle();
    await _pickFont(tester, AppLanguage.zh, AppFonts.systemId);
    expect(settings.fontIdFor(AppLanguage.zh), AppFonts.systemId);
    expect(settings.activeFontFamily, isNull);
    expect(
      _theme(tester).textTheme.bodyMedium?.fontFamily,
      anyOf(isNull, 'Roboto'),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('窄屏 + 特大字号：三个字体下拉各自展开三项，收起只显示当前值，预览完整显示不溢出', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 800);
    addTearDown(tester.view.reset);
    final SettingsController settings = SettingsController(
      language: AppLanguage.ms,
      textScale: AppTextScales.xlarge,
    );
    final LearningController learning = LearningController();
    addTearDown(() {
      settings.dispose();
      learning.dispose();
    });
    await tester.pumpWidget(
      AppScope(
        settings: settings,
        learning: learning,
        child: MaterialApp(
          theme: AppTheme.light,
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 800),
              textScaler: TextScaler.linear(1.25),
            ),
            child: const Scaffold(
              body: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: FontPicker(),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(FontPicker), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNothing);
    // 马来文是当前界面语言：只有它的组显示「当前界面」标识。
    expect(find.byKey(const Key('font.current.ms')), findsOneWidget);
    expect(find.byKey(const Key('font.current.zh')), findsNothing);
    expect(find.byKey(const Key('font.current.en')), findsNothing);
    for (final AppLanguage lang in AppLanguage.values) {
      for (final AppFontOption option in AppFonts.forLanguage(lang)) {
        expect(find.byKey(Key('font.option.${lang.code}.${option.id}')),
            findsNothing,
            reason: '收起时不铺开任何字体选项');
      }
    }
    expect(find.text('Sistem'), findsNWidgets(3),
        reason: '三组字段收起时各自只回显当前值「系统默认」');

    // 逐个展开：每个菜单只出现该语言的三款选项，选中当前项收起。
    for (final AppLanguage lang in AppLanguage.values) {
      final Finder field = find.byKey(Key('font.select.${lang.code}'));
      await tester.ensureVisible(field);
      await tester.pumpAndSettle();
      await tester.tap(field);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull,
          reason: '${lang.code} 下拉在 320 宽 + 特大字号下不溢出');
      for (final AppLanguage other in AppLanguage.values) {
        for (final AppFontOption option in AppFonts.forLanguage(other)) {
          expect(
            find.byKey(Key('font.option.${other.code}.${option.id}')),
            other == lang ? findsOneWidget : findsNothing,
            reason: '${lang.code} 菜单 · ${other.code}.${option.id}',
          );
        }
      }
      final Finder current = find.byKey(Key('font.option.${lang.code}.system'));
      await tester.ensureVisible(current);
      await tester.pumpAndSettle();
      await tester.tap(current);
      await tester.pumpAndSettle();
      expect(find.byKey(Key('font.option.${lang.code}.system')), findsNothing);
      expect(tester.takeException(), isNull);
    }

    final Text preview = tester.widget<Text>(
      find.byKey(const Key('font.previewText.ms')),
    );
    expect(preview.maxLines, isNull);
    expect(preview.overflow, isNot(TextOverflow.ellipsis));
    await tester.scrollUntilVisible(
      find.byKey(const Key('font.preview.ms')),
      160,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
