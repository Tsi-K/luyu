import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/app.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/design/widgets/app_hover_scale.dart';
import 'package:lvyu/design/widgets/app_list_tile.dart';
import 'package:lvyu/design/widgets/app_side_rail.dart';
import 'package:lvyu/features/courses/courses_page.dart';
import 'package:lvyu/features/detail/content_detail_page.dart';
import 'package:lvyu/features/profile/profile_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _account =
    '{"name":"阿明","city":"吉隆坡","level":"A1","createdAt":"2026-01-01T00:00:00.000"}';

Future<void> _pumpHome(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    'lvyu.account.v1': _account,
    'lvyu.onboarded.v1': true,
      'lvyu.guide.home.v1.seen': true,
  });
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(1280, 1100);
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
}

Future<void> _pop(WidgetTester tester) async {
  tester.state<NavigatorState>(find.byType(Navigator).first).pop();
  await tester.pumpAndSettle();
}

double _scaleOf(WidgetTester tester, Finder hoverScale) {
  final Finder animated = find.descendant(
    of: hoverScale,
    matching: find.byType(AnimatedScale),
  );
  return tester.widget<AnimatedScale>(animated).scale;
}

void main() {
  testWidgets('今日卡与可点击卡片悬停微放大、按下缩回；列表行不再叠直角高亮', (
    WidgetTester tester,
  ) async {
    await _pumpHome(tester);

    // 今日卡：右上角箭头/整卡悬停放大，按下缩回，松开进入表达详情。
    final Finder today = find.byKey(const ValueKey<String>('home.todayCard'));
    expect(today, findsOneWidget);
    final InkWell todayInk = tester.widget<InkWell>(
      find.descendant(of: today, matching: find.byType(InkWell)).first,
    );
    expect(todayInk.onTap, isNotNull);
    expect(todayInk.focusColor, Colors.transparent);
    expect(todayInk.splashColor?.a ?? 0, greaterThan(0.1));

    final Finder todayArrow = find.descendant(
      of: today,
      matching: find.byIcon(Icons.arrow_forward_rounded),
    );
    final Offset todayArrowCenter = tester.getCenter(todayArrow);
    final TestGesture mouse =
        await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: todayArrowCenter);
    await mouse.moveTo(todayArrowCenter);
    await tester.pumpAndSettle();
    AnimatedScale todayScale() => tester.widget<AnimatedScale>(today);
    expect(todayScale().scale, greaterThan(1.0), reason: '悬停应轻微放大');
    await mouse.down(todayArrowCenter);
    await tester.pump();
    expect(todayScale().scale, lessThan(1.0), reason: '按下必须立刻缩回可感知');
    await mouse.up();
    await tester.pumpAndSettle();
    expect(find.byType(ContentDetailPage), findsOneWidget);
    await _pop(tester);
    await mouse.removePointer();

    // 可点击的「课程」主线卡：同样悬停微放大，按下缩回，松开切换标签。
    final Finder courseCard =
        find.byKey(const ValueKey<String>('home.module.courses'));
    final Finder courseHover = find.descendant(
      of: courseCard,
      matching: find.byType(AppHoverScale),
    );
    expect(courseHover, findsOneWidget);
    final Offset courseCenter = tester.getCenter(courseCard);
    final TestGesture cardMouse =
        await tester.createGesture(kind: PointerDeviceKind.mouse);
    await cardMouse.addPointer(location: courseCenter);
    await cardMouse.moveTo(courseCenter);
    await tester.pumpAndSettle();
    expect(_scaleOf(tester, courseHover), greaterThan(1.005),
        reason: '每个可点击卡片鼠标悬停时应微微放大');
    await cardMouse.down(courseCenter);
    await tester.pump();
    expect(_scaleOf(tester, courseHover), lessThan(1.0));
    await cardMouse.up();
    await tester.pumpAndSettle();
    expect(find.byType(CoursesPage), findsOneWidget, reason: '松开后应进入课程标签');
    await cardMouse.removePointer();

    // 回到首页，从侧栏进「我的」，检查列表行：不再有直角悬停块，只有轻微放大。
    await tester.tap(
      find.descendant(
        of: find.byType(AppSideRail),
        matching: find.text('首页'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AppSideRail),
        matching: find.text('我的'),
      ),
    );
    await tester.pumpAndSettle();
    final Finder listTile = find.widgetWithText(AppListTile, '岗位短句');
    await tester.scrollUntilVisible(
      listTile,
      260,
      scrollable: find
          .descendant(
            of: find.byType(ProfilePage),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    final Finder tileHover = find.descendant(
      of: listTile,
      matching: find.byType(AppHoverScale),
    );
    final InkWell tileInk = tester.widget<InkWell>(
      find.descendant(of: listTile, matching: find.byType(InkWell)).first,
    );
    expect(tileInk.hoverColor, Colors.transparent, reason: '列表行不再叠默认直角悬停底色');
    final Offset tileCenter = tester.getCenter(listTile);
    final TestGesture tileMouse =
        await tester.createGesture(kind: PointerDeviceKind.mouse);
    await tileMouse.addPointer(location: tileCenter);
    await tileMouse.moveTo(tileCenter);
    await tester.pumpAndSettle();
    expect(_scaleOf(tester, tileHover), greaterThan(1.003),
        reason: '鼠标停在可点击列表行上时也应微微放大');
    await tileMouse.moveTo(const Offset(700, 200));
    await tester.pumpAndSettle();
    expect(_scaleOf(tester, tileHover), closeTo(1.0, 0.0001));
    await tileMouse.removePointer();
    expect(tester.takeException(), isNull);
  });
}
