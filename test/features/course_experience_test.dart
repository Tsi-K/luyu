import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/app.dart';
import 'package:luyu/content/content_models.dart';
import 'package:luyu/content/content_repository.dart';
import 'package:luyu/content/content_scope.dart';
import 'package:luyu/content/content_taxonomy.dart';
import 'package:luyu/design/widgets/app_hover_scale.dart';
import 'package:luyu/design/widgets/app_side_rail.dart';
import 'package:luyu/design/widgets/content_audience_tag.dart';
import 'package:luyu/features/board/board_page.dart';
import 'package:luyu/features/courses/courses_page.dart';
import 'package:luyu/features/home/home_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _account =
    '{"name":"阿明","city":"吉隆坡","level":"A1","roleId":"guide",'
    '"createdAt":"2026-01-01T00:00:00.000"}';

Future<BuildContext> _pumpCourses(
  WidgetTester tester, {
  Size size = const Size(1280, 1000),
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    'luyu.account.v1': _account,
    'luyu.onboarded.v1': true,
  });
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    LuyuApp(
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

Finder _sceneCard(String id) =>
    find.byKey(ValueKey<String>('course.scene.$id'));

Finder _courseScroll() => find
    .descendant(
      of: find.byKey(const ValueKey<String>('courses.scroll')),
      matching: find.byType(Scrollable),
    )
    .first;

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

  testWidgets('课程页只有一个情景对话入口：第三步滚到页内同一份列表，按岗位切换也在同一页', (
    WidgetTester tester,
  ) async {
    final BuildContext home = await _pumpCourses(
      tester,
      size: const Size(1280, 6000),
    );

    // 旧的「全部情景课」大标题和「岗位场景」独立入口已合并。
    expect(find.text('全部情景课'), findsNothing);
    expect(find.text('岗位场景'), findsNothing);
    expect(find.text('情景对话'), findsOneWidget);
    expect(find.text('第三步 · 进场景'), findsOneWidget);

    // 列表顺序：通用 → 我的职业 → 其他职业 → 其他（再按原始顺序）。
    final ContentBundle bundle = ContentScope.of(home).bundle;
    final List<DialogueScene> expected =
        bundle.dialogue.scenes.toList(growable: false)
          ..sort((DialogueScene a, DialogueScene b) {
            final int ra = contentAudienceRank(a.audience, a.roleId, 'guide');
            final int rb = contentAudienceRank(b.audience, b.roleId, 'guide');
            return ra != rb ? ra - rb : a.order - b.order;
          });
    final Finder sceneCards = find.byWidgetPredicate((Widget widget) {
      final Key? key = widget.key;
      return key is ValueKey<String> && key.value.startsWith('course.scene.');
    });
    final List<String> renderedIds = sceneCards
        .evaluate()
        .map((Element e) => (e.widget.key! as ValueKey<String>)
            .value
            .substring('course.scene.'.length))
        .toList(growable: false);
    expect(renderedIds.length, 24);
    expect(renderedIds, expected.map((DialogueScene s) => s.id).toList());
    expect(expected.first.audience, ContentAudience.general);
    expect(
      expected
          .where((DialogueScene s) => s.audience == ContentAudience.general),
      isNotEmpty,
    );
    expect(
      expected.where((DialogueScene s) =>
          s.audience == ContentAudience.role && s.roleId == 'guide'),
      isNotEmpty,
    );
    expect(
      expected.where((DialogueScene s) =>
          s.audience == ContentAudience.role && s.roleId != 'guide'),
      isNotEmpty,
    );

    // 第三步不再打开另一个板块页，而是在本页滚到同一份情景列表。
    await tester.tap(find.text('第三步 · 进场景'));
    await tester.pumpAndSettle();
    expect(find.byType(CoursesPage), findsOneWidget);
    expect(find.byType(BoardPage), findsNothing);
    final Finder listMode =
        find.byKey(const ValueKey<String>('courses.sceneMode.list'));
    final Finder roleMode =
        find.byKey(const ValueKey<String>('courses.sceneMode.role'));
    expect(listMode, findsOneWidget);
    expect(roleMode, findsOneWidget);
    expect(tester.getRect(roleMode).top, lessThan(1000),
        reason: '点第三步后应直接滚到页内情景浏览器');

    // 按岗位视图复用同一份列表，不再跳到独立页面。
    await tester.tap(roleMode);
    await tester.pumpAndSettle();
    expect(find.byType(CoursesPage), findsOneWidget);
    expect(find.text('导游 / 领队'), findsWidgets);
    expect(find.text('酒店 / 民宿'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('悬停放大时，课程页纵向情景卡与横向推荐卡的边框都留在滚动视口内', (
    WidgetTester tester,
  ) async {
    final BuildContext home = await _pumpCourses(tester);
    final List<DialogueScene> orderedScenes =
        ContentScope.of(home).bundle.dialogue.scenes.toList(growable: false)
          ..sort((DialogueScene a, DialogueScene b) {
            final int ra = contentAudienceRank(a.audience, a.roleId, 'guide');
            final int rb = contentAudienceRank(b.audience, b.roleId, 'guide');
            return ra != rb ? ra - rb : a.order - b.order;
          });
    final Finder scroll = _courseScroll();

    // 纵向列表：卡片与列表视口左右各留出 20px 页边距作为悬停缓冲。
    final ListView scrollView = tester
        .widget<ListView>(find.byKey(const ValueKey<String>('courses.scroll')));
    expect(scrollView.padding, isNot(EdgeInsets.zero));
    final Finder firstScene = _sceneCard(orderedScenes.first.id);
    await tester.scrollUntilVisible(
      firstScene,
      280,
      scrollable: scroll,
    );
    await Scrollable.ensureVisible(
      tester.element(firstScene),
      alignment: 0.5,
      duration: Duration.zero,
    );
    await tester.pumpAndSettle();

    final Rect viewportRect = tester.getRect(scroll);
    final Rect sceneBefore = tester.getRect(firstScene);
    expect(sceneBefore.left, greaterThan(viewportRect.left));
    expect(sceneBefore.right, lessThan(viewportRect.right));
    final Finder sceneScale =
        find.descendant(of: firstScene, matching: find.byType(AppHoverScale));
    final TestGesture mouse =
        await tester.createGesture(kind: PointerDeviceKind.mouse);
    final Offset sceneCenter = tester.getCenter(firstScene);
    await mouse.addPointer(location: sceneCenter);
    await mouse.moveTo(sceneCenter);
    await tester.pumpAndSettle();
    final double sceneScaleValue = _activeScale(tester, sceneScale);
    expect(sceneScaleValue, greaterThan(1.0));
    final Rect sceneScaled = Rect.fromCenter(
      center: sceneBefore.center,
      width: sceneBefore.width * sceneScaleValue,
      height: sceneBefore.height * sceneScaleValue,
    );
    expect(sceneScaled.left, greaterThanOrEqualTo(viewportRect.left),
        reason: '纵向卡片放大后左边框不能被列表视口裁掉');
    expect(sceneScaled.right, lessThanOrEqualTo(viewportRect.right),
        reason: '纵向卡片放大后右边框不能被列表视口裁掉');
    expect(sceneScaled.top, greaterThanOrEqualTo(viewportRect.top));
    expect(sceneScaled.bottom, lessThanOrEqualTo(viewportRect.bottom));
    await mouse.moveTo(const Offset(10, 10));
    await mouse.removePointer();
    await tester.pumpAndSettle();

    // 横向推荐列表：列表自身仍硬裁切，但视口内预留 4px，放大后仍在边界内。
    final Finder recommendList =
        find.byKey(const ValueKey<String>('courses.recommendList'));
    await tester.scrollUntilVisible(
      recommendList,
      -360,
      scrollable: scroll,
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
    final TestGesture recommendMouse =
        await tester.createGesture(kind: PointerDeviceKind.mouse);
    final Offset recommendCenter = tester.getCenter(firstRecommended);
    await recommendMouse.addPointer(location: recommendCenter);
    await recommendMouse.moveTo(recommendCenter);
    await tester.pumpAndSettle();
    final double recommendScaleValue = _activeScale(tester, recommendScale);
    expect(recommendScaleValue, greaterThan(1.0));
    final Rect recommendScaled = Rect.fromCenter(
      center: recommendBefore.center,
      width: recommendBefore.width * recommendScaleValue,
      height: recommendBefore.height * recommendScaleValue,
    );
    expect(recommendScaled.left, greaterThanOrEqualTo(listRect.left),
        reason: '横向卡片放大后左边框不能被视口裁掉');
    expect(recommendScaled.right, lessThanOrEqualTo(listRect.right));
    expect(recommendScaled.top, greaterThanOrEqualTo(listRect.top),
        reason: '横向卡片放大后上边框不能被视口裁掉');
    expect(recommendScaled.bottom, lessThanOrEqualTo(listRect.bottom));
    await recommendMouse.moveTo(const Offset(10, 10));
    await recommendMouse.removePointer();
    expect(tester.takeException(), isNull);
  });
}

double _activeScale(WidgetTester tester, Finder hoverScale) {
  final Finder animated = find.descendant(
    of: hoverScale,
    matching: find.byType(AnimatedScale),
  );
  return tester.widget<AnimatedScale>(animated).scale;
}
