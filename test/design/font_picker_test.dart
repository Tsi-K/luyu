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

/// 0.8.1 三语离线字体：每种语言 3 个选项（系统默认 + 2 款 OFL 字体），
/// 选择即持久化并全局生效；旧存档/损坏值安全回退。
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

  testWidgets('设置页三语各 3 项；点选即预览、写入设置并全局改变主题', (
    WidgetTester tester,
  ) async {
    await _pumpAtSettings(tester);
    final SettingsController settings =
        AppScope.of(tester.element(find.byType(SettingsPage))).settings;
    expect(find.byType(FontPicker), findsOneWidget);
    for (final AppLanguage lang in AppLanguage.values) {
      for (final AppFontOption option in AppFonts.forLanguage(lang)) {
        expect(
          find.byKey(Key('font.option.${lang.code}.${option.id}')),
          findsOneWidget,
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

    // 中文：思源宋体。标题、正文、标签等整套字阶统一换族。
    await tester.tap(
      find.byKey(const Key('font.option.zh.noto-serif-sc')),
    );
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
          .widget<ChoiceChip>(
            find.byKey(const Key('font.option.zh.noto-serif-sc')),
          )
          .selected,
      isTrue,
    );

    // 英文：Merriweather；切到英文界面后全局主题立即切到英文所选字体。
    await tester.tap(find.byKey(const Key('font.option.en.merriweather')));
    await tester.pumpAndSettle();
    expect(settings.fontIdFor(AppLanguage.en), 'merriweather');
    await tester.tap(find.byKey(const Key('font.option.ms.andika')));
    await tester.pumpAndSettle();
    expect(settings.fontIdFor(AppLanguage.ms), 'andika');
    expect(
      tester
          .widget<Text>(find.byKey(const Key('font.previewText.ms')))
          .style
          ?.fontFamily,
      'Andika',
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

    // 切回系统默认：全局主题不再指定字族。
    settings.setLanguage(AppLanguage.zh);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('font.option.zh.system')));
    await tester.pumpAndSettle();
    expect(settings.fontIdFor(AppLanguage.zh), AppFonts.systemId);
    expect(settings.activeFontFamily, isNull);
    expect(
      _theme(tester).textTheme.bodyMedium?.fontFamily,
      anyOf(isNull, 'Roboto'),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('窄屏 + 特大字号：三语选项自动换行，预览完整显示不溢出', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 800);
    addTearDown(tester.view.reset);
    final SettingsController settings = SettingsController(
      language: AppLanguage.ms,
      textScale: AppTextScales.xlarge,
    );
    await tester.pumpWidget(
      AppScope(
        settings: settings,
        learning: LearningController(),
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
    for (final AppLanguage lang in AppLanguage.values) {
      for (final AppFontOption option in AppFonts.forLanguage(lang)) {
        expect(
          find.byKey(Key('font.option.${lang.code}.${option.id}')),
          findsOneWidget,
        );
      }
    }
    // 马来文是当前界面语言：只有它的组显示「当前界面」标识。
    expect(find.byKey(const Key('font.current.ms')), findsOneWidget);
    expect(find.byKey(const Key('font.current.zh')), findsNothing);
    expect(find.byKey(const Key('font.current.en')), findsNothing);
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
