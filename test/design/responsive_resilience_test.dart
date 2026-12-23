import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/app.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/core/app_language.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/design/widgets/app_side_rail.dart';
import 'package:lvyu/features/courses/courses_page.dart';
import 'package:lvyu/features/courses/scenario_browser_page.dart';
import 'package:lvyu/features/profile/profile_page.dart';
import 'package:lvyu/features/settings/settings_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// v0.6.4 桌面端健壮性回归：
///   - 较长译文 + 大字号下，首页岗位短句卡的底部信息不横向溢出；
///   - 矮窗口 + 大字号下，侧栏整体可滚动且不再纵向溢出；
///   - 自绘顶栏的返回提示随界面语言切换。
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

Future<void> _pumpApp(WidgetTester tester, Size size) async {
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
  // 首次进入首页时阿游的主动气泡可能盖住矮窗口下的侧栏导航；先点气泡上的
  // 关闭按钮（若有），再切换「我的」，模拟用户先收起提醒。
  final Finder closeBubble = find.byKey(const ValueKey<String>('ayou.bubble.close'));
  if (closeBubble.evaluate().isNotEmpty) {
    await tester.tap(closeBubble);
    await tester.pumpAndSettle();
  }
  final Finder rail = find.byType(AppSideRail);
  await tester.tap(find.descendant(of: rail, matching: find.text('我的')));
  await tester.pumpAndSettle();
}

SettingsController _settingsOf(WidgetTester tester) {
  return AppScope.of(tester.element(find.byType(ProfilePage))).settings;
}

void main() {
  testWidgets('宽屏英文/马来文大字号：首页与课程页完整可见且无溢出', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester, const Size(1280, 800));
    await _openProfile(tester);
    final SettingsController settings = _settingsOf(tester);

    for (final AppLanguage language in <AppLanguage>[
      AppLanguage.en,
      AppLanguage.ms,
    ]) {
      settings.setLanguage(language);
      settings.setTextScale(AppTextScales.xlarge);
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(AppSideRail),
          matching:
              find.text(language.nativeLabel == 'English' ? 'Home' : 'Utama'),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull,
          reason: '$language xlarge 首页不应有 RenderFlex 溢出');

      await tester.tap(
        find.descendant(
          of: find.byType(AppSideRail),
          matching:
              find.text(language == AppLanguage.en ? 'Courses' : 'Kursus'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(CoursesPage), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 学习路线位于课程页顶部；滚动确认英文 / 马来文板块标题不溢出。
      final Finder courseTitle = find.text(
        language == AppLanguage.en ? 'Everyday Expressions' : 'Ungkapan Harian',
      );
      await tester.scrollUntilVisible(
        courseTitle,
        260,
        scrollable: find
            .descendant(
              of: find.byType(CoursesPage),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(courseTitle, findsOneWidget);

      // 四步一致进独立模块页：第三步在英 / 马 + 特大字号下也能完整浏览。
      final Finder step3 = find.text(
        language == AppLanguage.en
            ? 'Step 3 · Enter a scene'
            : 'Langkah 3 · Masuk senario',
      );
      await tester.scrollUntilVisible(
        step3,
        220,
        scrollable: find
            .descendant(
              of: find.byType(CoursesPage),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(step3);
      await tester.pumpAndSettle();
      expect(find.byType(ScenarioBrowserPage), findsOneWidget);
      expect(tester.takeException(), isNull,
          reason: '$language xlarge 情景对话页不应有溢出');
      expect(
        find.text(language == AppLanguage.en
            ? 'Search and filters'
            : 'Carian dan penapis'),
        findsOneWidget,
      );
      final Finder firstSceneCard = find.byKey(
        const ValueKey<String>('scenario.scene.dlg.directions'),
      );
      await tester.scrollUntilVisible(
        firstSceneCard,
        220,
        scrollable: find
            .descendant(
              of: find.byType(ScenarioBrowserPage),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      Navigator.of(tester.element(find.byType(ScenarioBrowserPage))).pop();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('1280×560 马来文特大字号：侧栏可滚动，导航仍可用且无溢出', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester, const Size(1280, 560));
    await _openProfile(tester);
    final SettingsController settings = _settingsOf(tester);
    settings.setLanguage(AppLanguage.ms);
    settings.setTextScale(AppTextScales.xlarge);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: '矮窗口下侧栏根布局不应纵向溢出');

    final Finder railScroll = find.byKey(const Key('sideRail.scroll'));
    expect(railScroll, findsOneWidget);
    await tester.drag(railScroll, const Offset(0, 260));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // 底部被滚动出来后仍能切回首页。
    await tester.scrollUntilVisible(
      find.descendant(
          of: find.byType(AppSideRail), matching: find.text('Utama')),
      80,
      scrollable: find.descendant(
        of: find.byType(AppSideRail),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.tap(
      find.descendant(
          of: find.byType(AppSideRail), matching: find.text('Utama')),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('自绘顶栏返回按钮提示使用当前界面语言', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester, const Size(1280, 800));
    await _openProfile(tester);
    await tester.tap(find.byKey(const Key('profile.settingsAction')));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    expect(find.byTooltip('返回'), findsOneWidget);

    final SettingsController settings = AppScope.of(
      tester.element(find.byType(SettingsPage)),
    ).settings;
    settings.setLanguage(AppLanguage.en);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Back'), findsOneWidget);
    expect(find.byTooltip('返回'), findsNothing);

    settings.setLanguage(AppLanguage.ms);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Kembali'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
