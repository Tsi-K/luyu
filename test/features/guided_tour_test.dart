import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/app.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/core/guided_tour_store.dart';
import 'package:lvyu/features/guide/guided_tour.dart';
import 'package:lvyu/features/guide/tour_targets.dart';
import 'package:lvyu/features/home/home_page.dart';
import 'package:lvyu/features/profile/profile_page.dart';
import 'package:lvyu/features/shell/app_shell_navigation.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _accountJson = '{"name":"阿明","city":"吉隆坡","level":"A1",'
    '"roleId":"guide","createdAt":"2026-01-01T00:00:00.000"}';

Widget _app({bool askProfile = false}) => LvyuApp(
      askProfile: askProfile,
      repository: ContentRepository(
        loader: (String path) async => File(path).readAsStringSync(),
      ),
    );

void _seed([Map<String, Object> extra = const <String, Object>{}]) {
  SharedPreferences.setMockInitialValues(<String, Object>{
    'lvyu.account.v1': _accountJson,
    'lvyu.onboarded.v1': true,
    'lvyu.upgrade.lastAnnouncedVersion.v1': '0.9.10',
    ...extra,
  });
}

void main() {
  testWidgets('高亮导览 11 站：真实矩形高亮+箭头，自动切换栏目，重点模块均有目标', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 800);
    addTearDown(tester.view.reset);
    _seed();
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    final BuildContext homeContext = tester.element(find.byType(HomePage));
    final ShellNavigationController navigation =
        ShellNavigationScope.maybeOf(homeContext)!;

    final List<GlobalKey> targets = <GlobalKey>[
      TourTargets.homeToday,
      TourTargets.homeCourses,
      TourTargets.coursesRoutes,
      TourTargets.coursesRecommend,
      TourTargets.academyDaily,
      TourTargets.academyMap,
      TourTargets.progressMetrics,
      TourTargets.profileIdentity,
      TourTargets.profileSettings,
      TourTargets.profileAboutNotes,
      TourTargets.ayouDock,
    ];
    final List<int> expectedTabs = <int>[0, 0, 1, 1, 2, 2, 3, 4, 4, 4, 0];

    final Future<void> tour = showGuidedTour(
      homeContext,
      onSelectTab: navigation.select,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 650));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('guide.tour.overlay')),
        findsOneWidget);

    for (int i = 0; i < 11; i++) {
      expect(find.text(_titlesAt(i)), findsOneWidget, reason: '站点 ${i + 1} 标题');
      expect(find.byKey(const ValueKey<String>('guide.tour.next')),
          findsOneWidget);
      expect(find.byKey(const ValueKey<String>('guide.tour.arrow')),
          findsOneWidget,
          reason: '站点 ${i + 1} 必须量到真实目标并绘制箭头');
      expect(navigation.index, expectedTabs[i],
          reason: '站点 ${i + 1} 应切到对应一级栏目');
      final Rect? targetRect = TourTargets.globalRect(targets[i]);
      expect(targetRect, isNotNull, reason: '站点 ${i + 1} 的锚点应已挂载');
      final Rect visible =
          targetRect!.intersect(const Rect.fromLTWH(0, 0, 1280, 800));
      expect(visible.height, greaterThanOrEqualTo(targetRect.height * 0.95),
          reason: '站点 ${i + 1} 目标应完整进入视口（长页需滚动到可见）');
      if (i < 10) {
        expect(find.byKey(const ValueKey<String>('ayou.dock')), findsNothing,
            reason: '非最后一站暂时隐藏阿游，避免穿过高亮遮罩');
      } else {
        expect(find.byKey(const ValueKey<String>('ayou.dock')), findsOneWidget);
        expect(find.text('开始体验'), findsOneWidget);
      }
      await tester.tap(find.byKey(const ValueKey<String>('guide.tour.next')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();
    }
    expect(find.text('开始体验'), findsNothing, reason: '点击末站按钮已关闭导览');
    await tour;
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(PrefsGuidedTourStore.key), isTrue);
    expect(navigation.index, 0);
    expect(find.byKey(const ValueKey<String>('ayou.dock')), findsOneWidget,
        reason: '导览结束恢复阿游');
    expect(tester.takeException(), isNull);
  });

  testWidgets('手机 414×896 全 11 站同样有高亮与箭头、无溢出；跳过会持久化关闭', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(414, 896);
    addTearDown(tester.view.reset);
    _seed();
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    final BuildContext homeContext = tester.element(find.byType(HomePage));
    final ShellNavigationController navigation =
        ShellNavigationScope.maybeOf(homeContext)!;
    final Future<void> tour = showGuidedTour(
      homeContext,
      onSelectTab: navigation.select,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 650));
    await tester.pumpAndSettle();
    final List<GlobalKey> targets = <GlobalKey>[
      TourTargets.homeToday,
      TourTargets.homeCourses,
      TourTargets.coursesRoutes,
      TourTargets.coursesRecommend,
      TourTargets.academyDaily,
      TourTargets.academyMap,
      TourTargets.progressMetrics,
      TourTargets.profileIdentity,
      TourTargets.profileSettings,
      TourTargets.profileAboutNotes,
      TourTargets.ayouDock,
    ];
    for (int i = 0; i < 11; i++) {
      expect(find.byKey(const ValueKey<String>('guide.tour.arrow')),
          findsOneWidget,
          reason: '窄屏第 ${i + 1} 站箭头也在');
      expect(find.text('第 ${i + 1} / 11 站'), findsOneWidget);
      final Rect? targetRect = TourTargets.globalRect(targets[i]);
      expect(targetRect, isNotNull);
      final Rect visible =
          targetRect!.intersect(const Rect.fromLTWH(0, 0, 414, 896));
      expect(visible.height, greaterThanOrEqualTo(targetRect.height * 0.95),
          reason: '窄屏第 ${i + 1} 站高亮目标也完整可见');
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const ValueKey<String>('guide.tour.next')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();
    }
    await tour;
    expect(
        find.byKey(const ValueKey<String>('guide.tour.overlay')), findsNothing);
    expect(
        (await SharedPreferences.getInstance())
            .getBool(PrefsGuidedTourStore.key),
        isTrue);
  });

  testWidgets('自动首开：档案存在且无上层弹窗时启动一次；已看不再弹；X 可关闭并记录', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 800);
    addTearDown(tester.view.reset);
    _seed();
    await tester.pumpWidget(_app(askProfile: true));
    for (int i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('guide.tour.overlay')),
        findsOneWidget,
        reason: '首次进入且未看过时自动打开');
    expect(find.text('先开口：今日一句'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('guide.tour.close')));
    await tester.pumpAndSettle();
    expect(
        find.byKey(const ValueKey<String>('guide.tour.overlay')), findsNothing);
    expect(
        (await SharedPreferences.getInstance())
            .getBool(PrefsGuidedTourStore.key),
        isTrue);

    // 同一储存再次启动：不重复弹，首页其它内容可交互。
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pumpWidget(_app(askProfile: true));
    for (int i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
    expect(
        find.byKey(const ValueKey<String>('guide.tour.overlay')), findsNothing);
    expect(find.byKey(const ValueKey<String>('home.guide.card')), findsNothing,
        reason: '旧的内联四步卡不再出现在首页');
    expect(tester.takeException(), isNull);
  });

  testWidgets('关于保留四步图文并新增界面导览重开；重看不改已看状态，关闭后回到我的', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 1100);
    addTearDown(tester.view.reset);
    _seed(<String, Object>{
      'lvyu.guide.coachmark.v1.seen': true,
      'lvyu.guide.home.v1.seen': true,
    });
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('我的'));
    await tester.pumpAndSettle();
    final Finder scrollable = find
        .descendant(
          of: find.byType(ProfilePage),
          matching: find.byType(Scrollable),
        )
        .first;
    final Finder recap = find.byKey(const Key('profile.about.reopenGuide'));
    await tester.scrollUntilVisible(recap, 280, scrollable: scrollable);
    await tester.pumpAndSettle();
    await tester.tap(recap);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('home.guide.sheetClose')),
        findsOneWidget);
    expect(find.text('初到旅语 · 四步会客'), findsOneWidget);
    await tester
        .tap(find.byKey(const ValueKey<String>('home.guide.sheetClose')));
    await tester.pumpAndSettle();

    final Finder spotlight =
        find.byKey(const Key('profile.about.reopenSpotlight'));
    await tester.scrollUntilVisible(spotlight, 220, scrollable: scrollable);
    await tester.pumpAndSettle();
    await tester.tap(spotlight);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 650));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('guide.tour.overlay')),
        findsOneWidget);
    expect(find.text('先开口：今日一句'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('guide.tour.skip')));
    await tester.pumpAndSettle();
    expect(
        find.byKey(const ValueKey<String>('guide.tour.overlay')), findsNothing);
    expect(find.byType(ProfilePage), findsOneWidget,
        reason: '从关于进入的回看结束后回到「我的」');
    expect(
        (await SharedPreferences.getInstance())
            .getBool(PrefsGuidedTourStore.key),
        isTrue);
    expect(tester.takeException(), isNull);
  });
}

String _titlesAt(int i) {
  const List<String> expected = <String>[
    '先开口：今日一句',
    '从首页看三条主线',
    '课程：四条路线，从一句到开口',
    '课程：按岗位推荐情景课',
    '闯关：先接今日任务',
    '闯关：两条线路，多种练法',
    '进度：只看成长记录',
    '我的：头像与学习档案',
    '设置：语言、外观与字号',
    '关于：更新说明与图文指引',
    '阿游：现在就在左下角',
  ];
  return expected[i];
}
