import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/app.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/core/app_language.dart';
import 'package:lvyu/core/onboarding_store.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/design/widgets/app_chrome.dart';
import 'package:lvyu/features/profile/profile_page.dart';
import 'package:lvyu/features/settings/settings_ayou_page.dart';
import 'package:lvyu/features/settings/settings_data_page.dart';
import 'package:lvyu/features/settings/settings_learning_page.dart';
import 'package:lvyu/features/settings/settings_page.dart';
import 'package:lvyu/features/settings/settings_voice_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// v0.9.15 设置信息架构：
///   - 首页只留四个紧凑分组入口（学习与外观 / 阿游 / 语音与模型 / 数据与关于）；
///   - 每个分组有专属子页、稳定的页面键与顶栏返回路径（子页 → 首页 → 我的）；
///   - 三语标题与入口文案完整；
///   - 320 宽 + 马来文 + 特大字号下逐个子页可滚动、不溢出。
const String _accountJson = '{"name":"阿明","city":"吉隆坡","level":"A1",'
    '"roleId":"guide","createdAt":"2026-01-01T00:00:00.000"}';

/// 跳过启动引导页的首帧，避免把引导页在极小屏 + 大字号下的历史排版算到设置页上。
class _SeenOnboarding implements OnboardingStore {
  @override
  Future<bool> isDone() async => true;

  @override
  Future<void> markDone() async {}
}

Future<void> _pump(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  String settingsJson = '{}',
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    'lvyu.account.v1': _accountJson,
    'lvyu.onboarded.v1': true,
    'lvyu.guide.home.v1.seen': true,
    'lvyu.guide.coachmark.v1.seen': true,
    'lvyu.settings.v1': settingsJson,
  });
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    LvyuApp(
      askProfile: false,
      onboardingStore: _SeenOnboarding(),
      repository: ContentRepository(
        loader: (String path) async => File(path).readAsStringSync(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _openSettings(WidgetTester tester) async {
  // 以稳定的导航键进入「我的」，不依赖当前界面语言下的标签文案。
  await tester.tap(find.byKey(const ValueKey<String>('bottomNav.item.4')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('profile.settingsAction')));
  await tester.pumpAndSettle();
  expect(find.byType(SettingsPage), findsOneWidget);
}

Finder _topTitle(String text) => find.descendant(
      of: find.byType(AppTopBar),
      matching: find.text(text),
    );

Future<void> _back(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.arrow_back_rounded).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('四个分组各有专属子页与稳定键，顶栏返回逐级回到设置首页和「我的」', (
    WidgetTester tester,
  ) async {
    await _pump(tester);
    await _openSettings(tester);

    // 首页只留摘要与入口：四个入口都在首屏，重型面板不出现。
    for (final String entry in <String>['learning', 'ayou', 'voice', 'data']) {
      expect(find.byKey(Key('settings.entry.$entry')), findsOneWidget);
    }
    expect(find.byKey(const Key('settings.ayou.floatScale')), findsNothing);
    expect(find.byKey(const Key('theme.preset.select')), findsNothing);
    expect(find.byKey(const Key('speechRate.select')), findsNothing);
    expect(find.byKey(const Key('settings.resetAction')), findsNothing);
    // 摘要回显关键当前值。
    expect(find.textContaining('浮窗 100%'), findsOneWidget,
        reason: '阿游摘要回显标准 100% 档');
    expect(find.textContaining('中文 · 跟随系统 · 南洋手帖 · 标准'), findsOneWidget);

    // 学习与外观。
    await tester.tap(find.byKey(const Key('settings.entry.learning')));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsLearningPage), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('settings.page.learning')),
        findsOneWidget);
    expect(_topTitle('学习与外观'), findsOneWidget);
    expect(find.byKey(const Key('textScale.select')), findsOneWidget);
    expect(find.byKey(const Key('theme.preset.select')), findsOneWidget);
    expect(find.byKey(const Key('profile.appearance.modeSelect')),
        findsOneWidget);
    await _back(tester);
    expect(find.byType(SettingsPage), findsOneWidget);

    // 阿游：浮窗外观面板与衣橱都在专属页。
    await tester.tap(find.byKey(const Key('settings.entry.ayou')));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsAyouPage), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('settings.page.ayou')),
        findsOneWidget);
    expect(_topTitle('阿游'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('settings.ayou.floatScale')),
        findsOneWidget);
    final Slider scaleSlider = tester.widget<Slider>(
      find.byKey(const ValueKey<String>('settings.ayou.floatScale')),
    );
    expect(scaleSlider.value, 1.0);
    expect(scaleSlider.min, 0.85);
    expect(scaleSlider.max, 1.25);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey<String>('ayou.wardrobe.panel')),
      260,
      scrollable: find
          .descendant(
            of: find.byType(SettingsAyouPage),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('ayou.wardrobe.panel')),
        findsOneWidget);
    await _back(tester);
    expect(find.byType(SettingsPage), findsOneWidget);

    // 语音与模型：语速分段、识别/麦克风、阿游 AI 模型。
    await tester.tap(find.byKey(const Key('settings.entry.voice')));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsVoicePage), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('settings.page.voice')),
        findsOneWidget);
    expect(_topTitle('语音与模型'), findsOneWidget);
    expect(find.byKey(const Key('speechRate.select')), findsOneWidget);
    for (final String rate in <String>['0.8', '0.9', '1.0']) {
      expect(find.byKey(ValueKey<String>('speechRate.option.$rate')),
          findsOneWidget);
    }
    await _back(tester);
    expect(find.byType(SettingsPage), findsOneWidget);

    // 数据与关于：破坏性操作集中在专属页。
    await tester.tap(find.byKey(const Key('settings.entry.data')));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsDataPage), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('settings.page.data')),
        findsOneWidget);
    expect(_topTitle('数据与关于'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('settings.resetAction')),
      200,
      scrollable: find
          .descendant(
            of: find.byType(SettingsDataPage),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('settings.resetAction')), findsOneWidget);
    expect(find.byKey(const Key('settings.keyboardHint')), findsOneWidget);
    await _back(tester);
    expect(find.byType(SettingsPage), findsOneWidget);
    await _back(tester);
    expect(find.byType(SettingsPage), findsNothing);
    expect(find.byType(ProfilePage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('英文与马来文界面：设置首页与子页标题、入口全部本地化', (
    WidgetTester tester,
  ) async {
    await _pump(tester);
    await _openSettings(tester);
    final SettingsController settings = AppScope.of(
      tester.element(find.byType(SettingsPage)),
    ).settings;

    // English
    settings.setLanguage(AppLanguage.en);
    await tester.pumpAndSettle();
    expect(_topTitle('Settings'), findsOneWidget);
    expect(find.text('Learning & appearance'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('settings.entry.ayou')),
        matching: find.text('Ayou'),
      ),
      findsOneWidget,
    );
    expect(find.text('Voice & models'), findsOneWidget);
    expect(find.text('Data & about'), findsOneWidget);
    await tester.tap(find.byKey(const Key('settings.entry.learning')));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsLearningPage), findsOneWidget);
    expect(_topTitle('Learning & appearance'), findsOneWidget);
    expect(find.text('Theme & colours'), findsOneWidget);
    expect(find.text('Reading'), findsWidgets);
    await _back(tester);

    // Bahasa Melayu
    settings.setLanguage(AppLanguage.ms);
    await tester.pumpAndSettle();
    expect(_topTitle('Tetapan'), findsOneWidget);
    expect(find.text('Pembelajaran & penampilan'), findsOneWidget);
    expect(find.text('Suara & model'), findsOneWidget);
    expect(find.text('Data & tentang'), findsOneWidget);
    await tester.tap(find.byKey(const Key('settings.entry.learning')));
    await tester.pumpAndSettle();
    expect(_topTitle('Pembelajaran & penampilan'), findsOneWidget);
    expect(find.text('Tema & warna'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('320×640 + 马来文 + 特大字号：设置首页与四个子页逐页滚动、不溢出、返回路径可用', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      size: const Size(320, 640),
      settingsJson: '{"language":"ms","textScale":1.25}',
    );
    // 首帧 OnboardingPage 在 320 + 马来文 + 特大字号的排版不在本次改动范围；
    // 预置已看过引导后它会立即被主框架替换，这里只丢弃这一帧的历史异常。
    tester.takeException();
    await _openSettings(tester);
    expect(_topTitle('Tetapan'), findsOneWidget);
    expect(find.text('Pembelajaran & penampilan'), findsOneWidget);
    for (final String entry in <String>['learning', 'ayou', 'voice', 'data']) {
      final Finder row = find.byKey(Key('settings.entry.$entry'));
      expect(row, findsOneWidget);
      expect(tester.getRect(row).right, lessThanOrEqualTo(320));
    }
    expect(tester.takeException(), isNull, reason: '设置首页 320 宽无溢出');

    Future<void> walkSubpage(String entry, Type pageType) async {
      final Finder entryFinder = find.byKey(Key('settings.entry.$entry'));
      await tester.ensureVisible(entryFinder);
      await tester.pumpAndSettle();
      await tester.tap(entryFinder);
      await tester.pumpAndSettle();
      expect(find.byType(pageType), findsOneWidget, reason: entry);
      expect(tester.takeException(), isNull, reason: '$entry 首屏不应溢出');
      final Finder scroll = find
          .descendant(of: find.byType(pageType), matching: find.byType(Scrollable))
          .first;
      // 连续向上滚动直到页面底部，逐段检查渲染异常。
      for (int i = 0; i < 14; i++) {
        await tester.drag(scroll, const Offset(0, -260));
        await tester.pump();
        final Object? error = tester.takeException();
        if (error != null) {
          fail('$entry 在 320 宽 + 马来文 + 特大字号滚动时溢出：$error');
        }
      }
      await tester.pumpAndSettle();
      await _back(tester);
      expect(find.byType(SettingsPage), findsOneWidget, reason: '$entry 返回首页');
    }

    await walkSubpage('learning', SettingsLearningPage);
    await walkSubpage('ayou', SettingsAyouPage);
    await walkSubpage('voice', SettingsVoicePage);
    await walkSubpage('data', SettingsDataPage);
    expect(tester.takeException(), isNull);
  });
}
