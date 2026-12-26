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
import 'package:lvyu/design/widgets/app_chrome.dart';
import 'package:lvyu/design/widgets/app_side_rail.dart';
import 'package:lvyu/features/academy/academy_home_page.dart';
import 'package:lvyu/features/courses/courses_page.dart';
import 'package:lvyu/features/progress/progress_page.dart';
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
    'lvyu.upgrade.lastAnnouncedVersion.v1': '0.11.0',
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

  for (final Size viewport in const <Size>[
    Size(360, 640),
    Size(390, 844),
    Size(412, 915),
    Size(414, 896),
  ]) {
    testWidgets(
      'Android ${viewport.width.toInt()}×${viewport.height.toInt()}：11 站目标与自适应说明卡不重叠且都在视口内',
      (WidgetTester tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = viewport;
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
        final Rect viewportRect = Offset.zero & viewport;
        const double tolerance = 0.5;
        for (int i = 0; i < 11; i++) {
          final String step =
              '${viewport.width.toInt()}×${viewport.height.toInt()} 第 ${i + 1} 站';
          expect(find.byKey(const ValueKey<String>('guide.tour.overlay')),
              findsOneWidget,
              reason: step);
          expect(find.byKey(const ValueKey<String>('guide.tour.arrow')),
              findsOneWidget,
              reason: '$step：箭头必须在');
          expect(find.byKey(const ValueKey<String>('guide.tour.card')),
              findsOneWidget,
              reason: step);
          expect(find.text(_titlesAt(i)), findsOneWidget, reason: '$step 标题');
          expect(find.text('第 ${i + 1} / 11 站'), findsOneWidget,
              reason: '$step 步骤号');
          expect(find.byKey(const ValueKey<String>('guide.tour.next')),
              findsOneWidget,
              reason: '$step 下一步按钮');

          final Rect? target = TourTargets.globalRect(targets[i]);
          expect(target, isNotNull, reason: '$step 目标锚点应已挂载');
          final Rect card = tester
              .getRect(find.byKey(const ValueKey<String>('guide.tour.card')));
          expect(
              target!.left, greaterThanOrEqualTo(viewportRect.left - tolerance),
              reason: '$step 目标左侧应在视口内：$target');
          expect(target.top, greaterThanOrEqualTo(viewportRect.top - tolerance),
              reason: '$step 目标顶部应在视口内：$target');
          expect(
              target.right, lessThanOrEqualTo(viewportRect.right + tolerance),
              reason: '$step 目标右侧应在视口内：$target');
          expect(
              target.bottom, lessThanOrEqualTo(viewportRect.bottom + tolerance),
              reason: '$step 目标底部应在视口内：$target');
          expect(target.width, greaterThan(2), reason: step);
          expect(target.height, greaterThan(2), reason: step);
          expect(card.left, greaterThanOrEqualTo(viewportRect.left - tolerance),
              reason: '$step 卡片左侧越界：$card');
          expect(card.top, greaterThanOrEqualTo(viewportRect.top - tolerance),
              reason: '$step 卡片顶部越界：$card');
          expect(card.right, lessThanOrEqualTo(viewportRect.right + tolerance),
              reason: '$step 卡片右侧越界：$card');
          expect(
              card.bottom, lessThanOrEqualTo(viewportRect.bottom + tolerance),
              reason: '$step 卡片底部越界：$card');
          expect(card.overlaps(target), isFalse,
              reason: '$step 说明卡 $card 不得遮住目标 $target');
          expect(tester.takeException(), isNull, reason: '$step 不应溢出或报错');

          // 短屏上大目标会退到迷你说明条；它仍能打开完整文字说明。
          if (viewport.width == 360 && i == 4) {
            expect(card.height, lessThanOrEqualTo(90),
                reason: '360×640 的第 5 站大目标应使用迷你说明条');
            expect(
                find.byKey(const ValueKey<String>('guide.tour.detailsButton')),
                findsOneWidget);
            await tester.tap(
                find.byKey(const ValueKey<String>('guide.tour.detailsButton')));
            await tester.pumpAndSettle();
            expect(find.byKey(const ValueKey<String>('guide.tour.details')),
                findsOneWidget);
            expect(find.text('第 5 / 11 站'), findsWidgets);
            await tester.tap(
                find.byKey(const ValueKey<String>('guide.tour.detailsClose')));
            await tester.pumpAndSettle();
          }

          await tester
              .tap(find.byKey(const ValueKey<String>('guide.tour.next')));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 700));
          await tester.pumpAndSettle();
        }
        await tour;
        expect(find.byKey(const ValueKey<String>('guide.tour.overlay')),
            findsNothing,
            reason: '11 站走完后导览关闭');
        expect(tester.takeException(), isNull);
      },
    );
  }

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
    await tester.tap(find.byKey(const ValueKey<String>('sideRail.item.4')));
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

  // ---- 回归：保留深滚动偏移 / 从「我的」关于底部重开时第 8 站及全部 11 站仍对齐 ----

  testWidgets('回归：桌面 1280×800「我的」滚到底部后从关于底部重开，第 8 站与全部 11 站高亮、箭头一致', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 800);
    addTearDown(tester.view.reset);
    _seed();
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await _openMainTab(tester, '我的');
    final ScrollableState profileScroll =
        _verticalScrollOf(tester, find.byType(ProfilePage));
    await _jumpToDeepBottom(tester, profileScroll);
    expect(profileScroll.position.pixels, greaterThan(600),
        reason: '应停在「我的」较深的滚动偏移');
    expect(TourTargets.profileIdentity.currentContext, isNull,
        reason: '复现前提：停在底部时顶部身份卡已被懒加载列表回收');

    final Finder reopen =
        find.byKey(const Key('profile.about.reopenSpotlight'));
    expect(reopen, findsOneWidget);
    await tester.tap(reopen);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 650));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('guide.tour.overlay')),
        findsOneWidget);

    await _walkTourAndExpectAligned(
      tester,
      viewport: const Size(1280, 800),
      label: '桌面从关于底部重开',
    );
    expect(
        find.byKey(const ValueKey<String>('guide.tour.overlay')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final Size viewport in const <Size>[
    Size(360, 640),
    Size(390, 844),
  ]) {
    testWidgets(
      '回归：Android ${viewport.width.toInt()}×${viewport.height.toInt()} 从「我的」关于底部重开，全部 11 站高亮、箭头一致',
      (WidgetTester tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = viewport;
        addTearDown(tester.view.reset);
        _seed();
        await tester.pumpWidget(_app());
        await tester.pumpAndSettle();
        await _openMainTab(tester, '我的');
        final ScrollableState profileScroll =
            _verticalScrollOf(tester, find.byType(ProfilePage));
        await _jumpToDeepBottom(tester, profileScroll);
        expect(TourTargets.profileIdentity.currentContext, isNull,
            reason: '复现前提：停在底部时顶部身份卡已被回收');
        await tester
            .tap(find.byKey(const Key('profile.about.reopenSpotlight')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 650));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey<String>('guide.tour.overlay')),
            findsOneWidget);
        await _walkTourAndExpectAligned(
          tester,
          viewport: viewport,
          label:
              'Android ${viewport.width.toInt()}×${viewport.height.toInt()} 从关于底部重开',
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final Size viewport in const <Size>[
    Size(1280, 800),
    Size(360, 640),
    Size(390, 844),
  ]) {
    testWidgets(
      '回归：${viewport.width.toInt()}×${viewport.height.toInt()} 各标签保留深滚动偏移后从首页重开导览，11 站均对齐',
      (WidgetTester tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = viewport;
        addTearDown(tester.view.reset);
        _seed();
        await tester.pumpWidget(_app());
        await tester.pumpAndSettle();
        // 依次进入五个一级标签并滚到各自底部，模拟用户在上面浏览很久后重开导览。
        for (final (String label, Type page) in <(String, Type)>[
          ('首页', HomePage),
          ('课程', CoursesPage),
          ('闯关', AcademyHomePage),
          ('进度', ProgressPage),
          ('我的', ProfilePage),
        ]) {
          await _openMainTab(tester, label);
          final ScrollableState scroll =
              _verticalScrollOf(tester, find.byType(page));
          await _jumpToDeepBottom(tester, scroll);
        }
        expect(TourTargets.profileIdentity.currentContext, isNull,
            reason: '复现前提：「我的」保留深滚动偏移，顶部身份卡未挂载');
        await _openMainTab(tester, '首页');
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
        expect(find.byKey(const ValueKey<String>('guide.tour.overlay')),
            findsOneWidget);
        await _walkTourAndExpectAligned(
          tester,
          viewport: viewport,
          label:
              '${viewport.width.toInt()}×${viewport.height.toInt()} 深滚动偏移后重开',
        );
        await tour;
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('过渡：点下一步后的首帧不把新卡片画在无目标固定坐标，卡片/高亮/箭头在测量完成后一起出现', (
    WidgetTester tester,
  ) async {
    const Size viewport = Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = viewport;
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
    expect(find.text(_titlesAt(0)), findsOneWidget);
    final Rect step1Card =
        tester.getRect(find.byKey(const ValueKey<String>('guide.tour.card')));
    expect(step1Card.overlaps(const Rect.fromLTWH(0, 0, 1280, 800)), isTrue);

    // 无目标时旧实现会把整卡放在屏幕底部居中的固定坐标。
    const Rect noTargetCard = Rect.fromLTWH(445, 464, 390, 320);
    final Finder frame = find.byKey(const ValueKey<String>('guide.tour.frame'));
    final Finder scrim = find.byKey(const ValueKey<String>('guide.tour.scrim'));
    final Finder arrow = find.byKey(const ValueKey<String>('guide.tour.arrow'));
    final Finder card = find.byKey(const ValueKey<String>('guide.tour.card'));

    await tester.tap(find.byKey(const ValueKey<String>('guide.tour.next')));
    await tester.pump();

    // 切步首帧：新步骤卡片绝不出现；旧帧目标透明度已切到 0（开始淡出）。
    expect(find.text(_titlesAt(1)), findsNothing, reason: '切步首帧不能先渲染新步骤卡片');
    expect(frame, findsOneWidget);
    expect(tester.widget<AnimatedOpacity>(frame).opacity, 0,
        reason: '切步后旧帧开始淡出，新帧等待目标测量');
    final dynamic firstScrim = tester.widget<CustomPaint>(scrim).painter;
    expect(firstScrim.hole, isNull, reason: '等待新目标时遮罩不应提前开出高亮孔');
    expect(tester.getRect(card), isNot(_rectClose(noTargetCard, 1)),
        reason: '仍在淡出的只是上一步旧卡，不是新卡停在无目标固定位置');

    // 逐帧观察整个过渡：新卡片第一次出现时，必须已经贴着最终目标布局，
    // 并且同一帧已经有配套的高亮孔与箭头。
    bool appeared = false;
    Rect? firstNewCardRect;
    for (int frameNo = 0; frameNo < 120; frameNo++) {
      await tester.pump(const Duration(milliseconds: 16));
      final Finder newTitle = find.text(_titlesAt(1));
      final dynamic paintedScrim = tester.widget<CustomPaint>(scrim).painter;
      if (newTitle.evaluate().isEmpty) {
        expect(paintedScrim.hole, isNull,
            reason: '新步骤尚未量准前，不应提前显示它的高亮孔（第 $frameNo 帧）');
        expect(tester.getRect(card), isNot(_rectClose(noTargetCard, 1)),
            reason: '过渡中途不能出现无目标固定位置的卡片（第 $frameNo 帧）');
        continue;
      }
      appeared = true;
      firstNewCardRect = tester.getRect(card);
      expect(firstNewCardRect, isNot(_rectClose(noTargetCard, 1)),
          reason: '新卡片首次出现就必须在目标旁边，而不是无目标固定坐标');
      expect(paintedScrim.hole, isNotNull, reason: '新卡片出现的同一帧应已有高亮孔');
      expect(arrow, findsOneWidget, reason: '新卡片出现的同一帧应已有箭头');
      final dynamic paintedArrow = tester.widget<CustomPaint>(arrow).painter;
      expect(paintedArrow.target, _rectClose(paintedScrim.hole as Rect, 0.6),
          reason: '同一帧里箭头目标与高亮孔必须一致');
      expect(paintedArrow.card, _rectClose(firstNewCardRect, 0.6),
          reason: '同一帧里箭头起点必须贴着新卡片');
      break;
    }
    expect(appeared, isTrue, reason: '目标测量完成后应出现第 2 站的新卡片');
    await tester.pumpAndSettle();
    expect(tester.widget<AnimatedOpacity>(frame).opacity, 1);
    expect(find.text(_titlesAt(1)), findsOneWidget);
    final Rect settled =
        tester.getRect(find.byKey(const ValueKey<String>('guide.tour.card')));
    expect(settled, _rectClose(firstNewCardRect!, 1),
        reason: '新卡片首次出现即最终位置，不再从固定位置滑动/跳到目标旁');

    // 后续站点保持同样行为：切到「课程」仍先隐藏，再在最终位置一起出现。
    await tester.tap(find.byKey(const ValueKey<String>('guide.tour.next')));
    await tester.pump();
    expect(find.text(_titlesAt(2)), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text(_titlesAt(2)), findsOneWidget);
    expect(arrow, findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('guide.tour.skip')));
    await tester.pumpAndSettle();
    await tour;
    expect(tester.takeException(), isNull);
  });
}

Future<void> _openMainTab(WidgetTester tester, String label) async {
  final Finder bottom = find.byType(AppBottomNav);
  final bool narrow = bottom.evaluate().isNotEmpty;
  final List<AppNavItem> items = narrow
      ? tester.widget<AppBottomNav>(bottom).items
      : tester.widget<AppSideRail>(find.byType(AppSideRail)).items;
  final int index = items.indexWhere((AppNavItem item) => item.label == label);
  expect(index, isNot(-1), reason: '一级入口应存在：$label');
  // 未选中栏目按设计只露图标，真实点击走稳定的导航项槽位；名称同时由语义暴露。
  await tester.tap(find.byKey(
      ValueKey<String>('${narrow ? 'bottomNav' : 'sideRail'}.item.$index')));
  await tester.pumpAndSettle();
}

ScrollableState _verticalScrollOf(WidgetTester tester, Finder page) {
  final Finder scrollables =
      find.descendant(of: page, matching: find.byType(Scrollable));
  for (final Element element in scrollables.evaluate()) {
    final ScrollableState state =
        (element as StatefulElement).state as ScrollableState;
    if (state.position.axis == Axis.vertical &&
        state.position.maxScrollExtent > 20) {
      return state;
    }
  }
  throw StateError('未找到可纵向滚动的区域：$page');
}

/// `ListView` 的 maxScrollExtent 是随懒加载子项逐步修正的估值：一次 jumpTo
/// 到当时的末尾后，更多子项构建出来会让末尾继续变长，所以反复跳到末尾直到稳定。
Future<void> _jumpToDeepBottom(
  WidgetTester tester,
  ScrollableState scroll,
) async {
  double previousMax = -1;
  for (int round = 0; round < 12; round++) {
    final ScrollPosition position = scroll.position;
    position.jumpTo(position.maxScrollExtent);
    await tester.pumpAndSettle();
    if ((position.maxScrollExtent - previousMax).abs() < 0.5 &&
        (position.pixels - position.maxScrollExtent).abs() < 0.5) {
      return;
    }
    previousMax = position.maxScrollExtent;
  }
}

final List<GlobalKey> _regressionTargets = <GlobalKey>[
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

/// 逐站检查「真实目标矩形 → 高亮孔 → 箭头目标 → 说明卡」四者一致。
Future<void> _walkTourAndExpectAligned(
  WidgetTester tester, {
  required Size viewport,
  required String label,
}) async {
  final Rect viewportRect = Offset.zero & viewport;
  const double tolerance = 0.6;
  for (int i = 0; i < 11; i++) {
    final String step = '$label 第 ${i + 1} 站';
    expect(find.text(_titlesAt(i)), findsOneWidget, reason: '$step 标题');
    expect(find.text('第 ${i + 1} / 11 站'), findsOneWidget, reason: '$step 步骤号');
    final Finder arrowFinder =
        find.byKey(const ValueKey<String>('guide.tour.arrow'));
    final Finder cardFinder =
        find.byKey(const ValueKey<String>('guide.tour.card'));
    expect(arrowFinder, findsOneWidget, reason: '$step 必须绘制箭头（有高亮目标）');
    expect(cardFinder, findsOneWidget, reason: '$step 说明卡');
    final Rect? raw = TourTargets.globalRect(_regressionTargets[i]);
    expect(raw, isNotNull, reason: '$step 目标锚点必须已挂载');
    // 目标整体进入视口：桌面宽屏与 Android 小屏、首屏与深滚动后都成立。
    expect(raw!.left, greaterThanOrEqualTo(viewportRect.left - tolerance),
        reason: '$step 目标左侧应在视口内：$raw');
    expect(raw.top, greaterThanOrEqualTo(viewportRect.top - tolerance),
        reason: '$step 目标顶部应在视口内：$raw');
    expect(raw.right, lessThanOrEqualTo(viewportRect.right + tolerance),
        reason: '$step 目标右侧应在视口内：$raw');
    expect(raw.bottom, lessThanOrEqualTo(viewportRect.bottom + tolerance),
        reason: '$step 目标底部应在视口内：$raw');
    expect(raw.width, greaterThan(2), reason: step);
    expect(raw.height, greaterThan(2), reason: step);

    final Rect expectedHole = raw.inflate(6).intersect(viewportRect);
    final dynamic scrim = tester
        .widget<CustomPaint>(
            find.byKey(const ValueKey<String>('guide.tour.scrim')))
        .painter;
    final dynamic arrow = tester.widget<CustomPaint>(arrowFinder).painter;
    final Rect hole = scrim.hole as Rect;
    final Rect arrowTarget = arrow.target as Rect;
    final Rect arrowCard = arrow.card as Rect;
    final Rect cardRect = tester.getRect(cardFinder);
    expect(hole, _rectClose(expectedHole, tolerance),
        reason: '$step 高亮孔应正好套住真实目标（外扩 6px 并裁到视口）');
    expect(arrowTarget, _rectClose(expectedHole, tolerance),
        reason: '$step 箭头指向的区域必须与高亮孔一致');
    expect(arrowCard, _rectClose(cardRect, tolerance),
        reason: '$step 箭头起点必须贴着说明卡边缘');
    // 箭头从卡片边缘指向高亮区域中心：两者之间的连线方向应朝向目标。
    final Offset delta = arrowTarget.center - arrowCard.center;
    expect(delta.distance, greaterThan(8), reason: '$step 箭头应有实际长度');
    // 说明卡不遮住真实目标；且整张卡在视口内。
    expect(cardRect.overlaps(raw), isFalse,
        reason: '$step 说明卡 $cardRect 不得遮住目标 $raw');
    expect(cardRect.left, greaterThanOrEqualTo(viewportRect.left - tolerance),
        reason: '$step 卡片左侧越界：$cardRect');
    expect(cardRect.top, greaterThanOrEqualTo(viewportRect.top - tolerance),
        reason: '$step 卡片顶部越界：$cardRect');
    expect(cardRect.right, lessThanOrEqualTo(viewportRect.right + tolerance),
        reason: '$step 卡片右侧越界：$cardRect');
    expect(cardRect.bottom, lessThanOrEqualTo(viewportRect.bottom + tolerance),
        reason: '$step 卡片底部越界：$cardRect');
    if (i == 7) {
      // 第 8 站「我的：头像与学习档案」是本次用户反馈的焦点，必须完整可见。
      expect(find.text('我的：头像与学习档案'), findsOneWidget, reason: step);
      expect(raw.height, greaterThan(40), reason: '$step 身份卡高度应可辨认');
    }
    expect(tester.takeException(), isNull, reason: '$step 不应溢出或报错');

    final bool last = i == 10;
    if (last) {
      expect(find.text('开始体验'), findsOneWidget);
    }
    await tester.tap(find.byKey(const ValueKey<String>('guide.tour.next')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();
  }
  expect(find.byKey(const ValueKey<String>('guide.tour.overlay')), findsNothing,
      reason: '$label：11 站走完后导览关闭');
}

Matcher _rectClose(Rect expected, double epsilon) {
  return isA<Rect>()
      .having((Rect r) => r.left, 'left', closeTo(expected.left, epsilon))
      .having((Rect r) => r.top, 'top', closeTo(expected.top, epsilon))
      .having((Rect r) => r.right, 'right', closeTo(expected.right, epsilon))
      .having(
          (Rect r) => r.bottom, 'bottom', closeTo(expected.bottom, epsilon));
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
