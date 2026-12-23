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
import 'package:lvyu/features/settings/settings_learning_page.dart';
import 'package:lvyu/features/settings/settings_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// v0.9.15：三语各 3 个字体选项，短而少 → 每组直接平铺为紧凑分段
/// （选项用各自字体渲染，一点即换）；窄屏 / 长英文 / 马来文 / 特大字号
/// 下放不下时自动换成可换行的胶囊平铺。选中即持久化并全局生效，
/// 预览与「我的」/ 设置子页同步。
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
  // 新信息架构：字体在「设置 → 学习与外观」子页里，不再堆在设置首页。
  await tester.tap(find.byKey(const Key('settings.entry.learning')));
  await tester.pumpAndSettle();
  expect(find.byType(SettingsLearningPage), findsOneWidget);
  await tester.scrollUntilVisible(
    find.byType(FontPicker),
    260,
    scrollable: find
        .descendant(
          of: find.byType(SettingsLearningPage),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.pumpAndSettle();
}

ThemeData _theme(WidgetTester tester) {
  return Theme.of(tester.element(find.byType(FontPicker)));
}

Future<void> _pickFont(
  WidgetTester tester,
  AppLanguage lang,
  String fontId,
) async {
  final Finder option = find.byKey(Key('font.option.${lang.code}.$fontId'));
  expect(option, findsOneWidget, reason: '${lang.code}.$fontId 应直接可见');
  await tester.ensureVisible(option);
  await tester.pumpAndSettle();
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

  testWidgets('设置子页三语字体各用一组紧凑分段：三款直接可见，选中即换肤并全局生效，预览随之更新', (
    WidgetTester tester,
  ) async {
    await _pumpAtSettings(tester);
    final SettingsController settings =
        AppScope.of(tester.element(find.byType(FontPicker))).settings;
    expect(find.byType(FontPicker), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNothing);
    expect(
      find.descendant(
        of: find.byType(FontPicker),
        matching: find.byType(DropdownButton<String>),
      ),
      findsNothing,
      reason: '每种语言只有 3 款，不再藏进下拉',
    );
    for (final AppLanguage lang in AppLanguage.values) {
      expect(find.byKey(Key('font.select.${lang.code}')), findsOneWidget,
          reason: '${lang.code} 有一组分段控件');
      for (final AppFontOption option in AppFonts.forLanguage(lang)) {
        final Finder key = find.byKey(Key('font.option.${lang.code}.${option.id}'));
        expect(key, findsOneWidget,
            reason: '${lang.code} · ${option.id} 直接可见');
        expect(tester.getSize(key).height, greaterThanOrEqualTo(44),
            reason: '${lang.code}.${option.id} 可点热区 ≥44px');
      }
    }
    expect(find.byKey(const Key('font.preview.zh')), findsOneWidget);
    expect(find.byKey(const Key('font.preview.en')), findsOneWidget);
    expect(find.byKey(const Key('font.preview.ms')), findsOneWidget);
    expect(find.byKey(const Key('font.current.zh')), findsOneWidget);
    expect(find.byKey(const Key('font.current.en')), findsNothing);
    expect(settings.fontIdFor(AppLanguage.zh), AppFonts.systemId);
    expect(settings.activeFontFamily, isNull);
    expect(
      _theme(tester).textTheme.bodyMedium?.fontFamily,
      anyOf(isNull, 'Roboto'),
      reason: '系统默认不应指定任何随包字体族（测试环境平台字体为 Roboto）',
    );

    // 中文：思源宋体。标题、正文、标签等整套字阶统一换族，预览随之更新。
    await _pickFont(tester, AppLanguage.zh, 'noto-serif-sc');
    expect(settings.fontIdFor(AppLanguage.zh), 'noto-serif-sc');
    expect(_theme(tester).textTheme.bodyMedium?.fontFamily, 'NotoSerifSC');
    expect(_theme(tester).textTheme.displayLarge?.fontFamily, 'NotoSerifSC');
    expect(_theme(tester).textTheme.labelSmall?.fontFamily, 'NotoSerifSC');
    final Text preview = tester.widget<Text>(
      find.byKey(const Key('font.previewText.zh')),
    );
    expect(preview.style?.fontFamily, 'NotoSerifSC');
    expect(preview.data, contains('旅语'));

    // 英文：Merriweather；马来文：Andika。各自的字体预览立即回显。
    await _pickFont(tester, AppLanguage.en, 'merriweather');
    expect(settings.fontIdFor(AppLanguage.en), 'merriweather');
    await _pickFont(tester, AppLanguage.ms, 'andika');
    expect(settings.fontIdFor(AppLanguage.ms), 'andika');
    expect(
      tester
          .widget<Text>(find.byKey(const Key('font.previewText.ms')))
          .style
          ?.fontFamily,
      'Andika',
    );

    await tester.ensureVisible(find.byKey(const Key('font.select.ms')));
    await tester.pumpAndSettle();
    settings.setLanguage(AppLanguage.en);
    await tester.pumpAndSettle();
    final Object? debugOverflow = tester.takeException();
    if (debugOverflow != null) {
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

  testWidgets('窄屏 + 马来文 + 特大字号：三组字体自动换行平铺、全部可见可点，预览完整显示不溢出', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(280, 900);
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
              size: Size(280, 900),
              textScaler: TextScaler.linear(1.25),
            ),
            child: const Scaffold(
              body: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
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
    expect(find.text('Sistem'), findsNWidgets(3),
        reason: '三组各自直接显示当前字体「系统默认」');

    for (final AppLanguage lang in AppLanguage.values) {
      final Set<double> tops = <double>{};
      for (final AppFontOption option in AppFonts.forLanguage(lang)) {
        final Finder finder = find.byKey(Key('font.option.${lang.code}.${option.id}'));
        expect(finder, findsOneWidget,
            reason: '${lang.code}.${option.id} 直接可见，不藏在菜单里');
        final Rect rect = tester.getRect(finder);
        tops.add(rect.top);
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(rect.right, lessThanOrEqualTo(281));
        expect(rect.height, greaterThanOrEqualTo(44));
      }
      expect(tops.length, greaterThan(1),
          reason: '${lang.code} 在 280 宽 + 1.25 倍字号下一行放不下，自动换行');
    }
    expect(tester.takeException(), isNull);

    final Finder option = find.byKey(const Key('font.option.ms.noto-sans'));
    await tester.ensureVisible(option);
    await tester.pumpAndSettle();
    await tester.tap(option);
    await tester.pumpAndSettle();
    expect(settings.fontIdFor(AppLanguage.ms), 'noto-sans');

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
