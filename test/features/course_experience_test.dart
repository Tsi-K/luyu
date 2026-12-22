import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/app.dart';
import 'package:lvyu/content/content_models.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/content/content_schema.dart';
import 'package:lvyu/content/content_scope.dart';
import 'package:lvyu/content/content_taxonomy.dart';
import 'package:lvyu/design/widgets/app_hover_scale.dart';
import 'package:lvyu/design/widgets/app_side_rail.dart';
import 'package:lvyu/design/widgets/content_audience_tag.dart';
import 'package:lvyu/features/board/board_page.dart';
import 'package:lvyu/features/courses/courses_page.dart';
import 'package:lvyu/features/courses/scenario_browser_page.dart';
import 'package:lvyu/features/home/home_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _account =
    '{"name":"阿明","city":"吉隆坡","level":"A1","roleId":"guide",'
    '"createdAt":"2026-01-01T00:00:00.000"}';

Future<BuildContext> _pumpCourses(
  WidgetTester tester, {
  Size size = const Size(1280, 1000),
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    'lvyu.account.v1': _account,
    'lvyu.onboarded.v1': true,
      'lvyu.guide.home.v1.seen': true,
  });
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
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
      of: find.byType(AppSideRail),
      matching: find.text('课程'),
    ),
  );
  await tester.pumpAndSettle();
  return tester.element(find.byType(HomePage, skipOffstage: false));
}

Finder _courseScroll() => find
    .descendant(
      of: find.byKey(const ValueKey<String>('courses.scroll')),
      matching: find.byType(Scrollable),
    )
    .first;

Finder _pageScroll(Type page) => find
    .descendant(of: find.byType(page), matching: find.byType(Scrollable))
    .first;

Future<void> _popPage(WidgetTester tester) async {
  Navigator.of(tester.element(find.byType(Scaffold).last)).pop();
  await tester.pumpAndSettle();
}

Future<void> _tapRoute(
  WidgetTester tester,
  String label,
) async {
  final Finder target = find.text(label);
  await tester.scrollUntilVisible(
    target,
    180,
    scrollable: _courseScroll(),
    maxScrolls: 40,
  );
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

List<DialogueScene> _orderedScenes(ContentBundle bundle) =>
    bundle.dialogue.scenes.toList(growable: false)
      ..sort((DialogueScene a, DialogueScene b) {
        final int ra = contentAudienceRank(a.audience, a.roleId, 'guide');
        final int rb = contentAudienceRank(b.audience, b.roleId, 'guide');
        return ra != rb ? ra - rb : a.order - b.order;
      });

double _activeScale(WidgetTester tester, Finder hoverScale) {
  final Finder animated = find.descendant(
    of: hoverScale,
    matching: find.byType(AnimatedScale),
  );
  return tester.widget<AnimatedScale>(animated).scale;
}

void main() {
  test('内容排序常量为「通用 → 我的职业 → 其他职业 → 其他」', () {
    expect(contentAudienceRank(ContentAudience.general, null, 'guide'), 0);
    expect(
      contentAudienceRank(ContentAudience.role, 'guide', 'guide'),
      1,
    );
    expect(
      contentAudienceRank(ContentAudience.role, 'frontdesk', 'guide'),
      2,
    );
    expect(contentAudienceRank(ContentAudience.other, null, 'guide'), 3);
  });

  testWidgets('课程总览只保留四步路线与推荐；四步一致 push 独立模块页，返回保留位置', (
    WidgetTester tester,
  ) async {
    await _pumpCourses(tester);
    expect(find.byType(CoursesPage), findsOneWidget);
    // 课程总览不再内联浏览器、搜索筛选或重复目录入口。
    expect(find.text('全部情景课'), findsNothing);
    expect(find.text('岗位场景'), findsNothing);
    expect(find.byKey(const ValueKey<String>('courses.sceneMode.list')),
        findsNothing);
    expect(find.byKey(const ValueKey<String>('courses.sceneMode.role')),
        findsNothing);
    expect(find.byKey(const ValueKey<String>('scenario.searchField')),
        findsNothing);
    expect(find.byWidgetPredicate((Widget w) {
      final Key? key = w.key;
      return key is ValueKey<String> &&
          (key.value.startsWith('scenario.scene.') ||
              key.value.startsWith('course.scene.'));
    }), findsNothing);
    expect(find.text('情景对话'), findsOneWidget,
        reason: '课程总览只出现学习路线第三步这一个情景对话目录入口');

    final List<(String, Type, BoardId?)> steps = <(String, Type, BoardId?)>[
      ('第一步 · 学表达', BoardPage, BoardId.expressions),
      ('第二步 · 讲一段', BoardPage, BoardId.guide),
      ('第三步 · 进场景', ScenarioBrowserPage, BoardId.dialogue),
      ('第四步 · 开口说', BoardPage, BoardId.oral),
    ];
    for (final (String label, Type pageType, BoardId? board) in steps) {
      final Finder target = find.text(label);
      await tester.scrollUntilVisible(
        target,
        180,
        scrollable: _courseScroll(),
        maxScrolls: 30,
      );
      await tester.pumpAndSettle();
      final double before =
          tester.state<ScrollableState>(_courseScroll()).position.pixels;
      await tester.tap(target);
      await tester.pumpAndSettle();
      expect(find.byType(pageType), findsOneWidget, reason: '$label 应进入独立页');
      if (board == BoardId.dialogue) {
        expect(find.byKey(const ValueKey<String>('scenario.searchField')),
            findsOneWidget);
        expect(find.byType(BoardPage), findsNothing,
            reason: '情景对话不再渲染旧 BoardPage 情景分支');
      } else {
        expect(tester.widget<BoardPage>(find.byType(BoardPage)).board, board);
      }
      await _popPage(tester);
      expect(find.byType(CoursesPage), findsOneWidget);
      expect(find.byType(pageType), findsNothing);
      final double after =
          tester.state<ScrollableState>(_courseScroll()).position.pixels;
      expect(after, closeTo(before, 0.5), reason: '$label 返回课程总览后应保留滚动位置');
    }
  });

  testWidgets('四模块「接下来」闭环：导览讲解 → 情景对话 → 口语训练 → 常用表达', (
    WidgetTester tester,
  ) async {
    await _pumpCourses(tester);
    await _tapRoute(tester, '第二步 · 讲一段');
    expect(find.byType(BoardPage), findsOneWidget);
    final Finder guideNext =
        find.byKey(const ValueKey<String>('course.next.dialogue'));
    await tester.scrollUntilVisible(
      guideNext,
      320,
      scrollable: _pageScroll(BoardPage),
      maxScrolls: 120,
    );
    await tester.pumpAndSettle();
    await tester.tap(guideNext);
    await tester.pumpAndSettle();
    expect(find.byType(ScenarioBrowserPage), findsOneWidget);

    final Finder dialogueNext =
        find.byKey(const ValueKey<String>('course.next.oral'));
    await tester.scrollUntilVisible(
      dialogueNext,
      320,
      scrollable: _pageScroll(ScenarioBrowserPage),
      maxScrolls: 100,
    );
    await tester.pumpAndSettle();
    await tester.tap(dialogueNext);
    await tester.pumpAndSettle();
    expect(
      tester.widget<BoardPage>(find.byType(BoardPage)).board,
      BoardId.oral,
    );

    final Finder oralNext =
        find.byKey(const ValueKey<String>('course.next.expressions'));
    await tester.scrollUntilVisible(
      oralNext,
      320,
      scrollable: _pageScroll(BoardPage),
      maxScrolls: 100,
    );
    await tester.pumpAndSettle();
    await tester.tap(oralNext);
    await tester.pumpAndSettle();
    expect(
      tester.widget<BoardPage>(find.byType(BoardPage)).board,
      BoardId.expressions,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('悬停放大：推荐横滑卡与情景浏览器纵向卡的边框都留在滚动视口内', (
    WidgetTester tester,
  ) async {
    final BuildContext home = await _pumpCourses(tester);
    final ContentBundle bundle = ContentScope.of(home).bundle;
    final List<DialogueScene> ordered = _orderedScenes(bundle);
    final Finder scroll = _courseScroll();

    // 推荐列表：保留 Clip.hardEdge + 视口内 4px 缓冲。
    final Finder recommendList =
        find.byKey(const ValueKey<String>('courses.recommendList'));
    await tester.scrollUntilVisible(
      recommendList,
      280,
      scrollable: scroll,
      maxScrolls: 30,
    );
    await tester.pumpAndSettle();
    final ListView horizontal = tester.widget<ListView>(recommendList);
    expect(horizontal.clipBehavior, Clip.hardEdge);
    expect(horizontal.padding, const EdgeInsets.all(4));
    final Finder firstRecommended = find
        .descendant(
          of: recommendList,
          matching: find.byWidgetPredicate((Widget widget) {
            final Key? key = widget.key;
            return key is ValueKey<String> &&
                key.value.startsWith('course.recommend.');
          }),
        )
        .first;
    final Rect listRect = tester.getRect(recommendList);
    final Rect recommendBefore = tester.getRect(firstRecommended);
    final Finder recommendScale = find.descendant(
      of: firstRecommended,
      matching: find.byType(AppHoverScale),
    );
    final TestGesture mouse =
        await tester.createGesture(kind: PointerDeviceKind.mouse);
    final Offset recommendCenter = tester.getCenter(firstRecommended);
    await mouse.addPointer(location: recommendCenter);
    await mouse.moveTo(recommendCenter);
    await tester.pumpAndSettle();
    final double recommendScaleValue = _activeScale(tester, recommendScale);
    expect(recommendScaleValue, greaterThan(1.0));
    final Rect recommendScaled = Rect.fromCenter(
      center: recommendBefore.center,
      width: recommendBefore.width * recommendScaleValue,
      height: recommendBefore.height * recommendScaleValue,
    );
    expect(recommendScaled.left, greaterThanOrEqualTo(listRect.left));
    expect(recommendScaled.right, lessThanOrEqualTo(listRect.right));
    expect(recommendScaled.top, greaterThanOrEqualTo(listRect.top));
    expect(recommendScaled.bottom, lessThanOrEqualTo(listRect.bottom));
    await mouse.moveTo(const Offset(10, 10));
    await mouse.removePointer();
    await tester.pumpAndSettle();

    // 第三步进入独立情景浏览器；第一张卡片是通用情景且位于列表首位。
    await _tapRoute(tester, '第三步 · 进场景');
    expect(find.byType(ScenarioBrowserPage), findsOneWidget);
    expect(ordered.first.audience, ContentAudience.general);

    final Finder browserScroll = _pageScroll(ScenarioBrowserPage);
    final Finder firstScene =
        find.byKey(ValueKey<String>('scenario.scene.${ordered.first.id}'));
    await Scrollable.ensureVisible(
      tester.element(firstScene),
      alignment: 0.5,
      duration: Duration.zero,
    );
    await tester.pumpAndSettle();
    final Rect viewportRect = tester.getRect(browserScroll);
    final Rect sceneBefore = tester.getRect(firstScene);
    expect(sceneBefore.left, greaterThan(viewportRect.left));
    expect(sceneBefore.right, lessThan(viewportRect.right));
    final Finder sceneScale =
        find.descendant(of: firstScene, matching: find.byType(AppHoverScale));
    final TestGesture sceneMouse =
        await tester.createGesture(kind: PointerDeviceKind.mouse);
    final Offset sceneCenter = tester.getCenter(firstScene);
    await sceneMouse.addPointer(location: sceneCenter);
    await sceneMouse.moveTo(sceneCenter);
    await tester.pumpAndSettle();
    final double sceneScaleValue = _activeScale(tester, sceneScale);
    expect(sceneScaleValue, greaterThan(1.0));
    final Rect sceneScaled = Rect.fromCenter(
      center: sceneBefore.center,
      width: sceneBefore.width * sceneScaleValue,
      height: sceneBefore.height * sceneScaleValue,
    );
    expect(sceneScaled.left, greaterThanOrEqualTo(viewportRect.left),
        reason: '纵向情景卡放大后左边框不能被列表视口裁掉');
    expect(sceneScaled.right, lessThanOrEqualTo(viewportRect.right),
        reason: '纵向情景卡放大后右边框不能被列表视口裁掉');
    expect(sceneScaled.top, greaterThanOrEqualTo(viewportRect.top));
    expect(sceneScaled.bottom, lessThanOrEqualTo(viewportRect.bottom));
    await sceneMouse.moveTo(const Offset(10, 10));
    await sceneMouse.removePointer();
    expect(tester.takeException(), isNull);
  });
}
