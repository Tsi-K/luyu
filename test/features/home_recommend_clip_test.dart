import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/app.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/features/courses/courses_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _account =
    '{"name":"阿明","city":"吉隆坡","level":"A1","createdAt":"2026-01-01T00:00:00.000"}';

Future<void> _pumpAt(WidgetTester tester, Size size) async {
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
}

void main() {
  for (final Size viewport in const <Size>[
    Size(1280, 1100),
    Size(1000, 750),
  ]) {
    testWidgets(
        '${viewport.width.toInt()}×${viewport.height.toInt()}：课程页推荐卡横向列表裁切在自身栏内，不越界绘制',
        (
      WidgetTester tester,
    ) async {
      await _pumpAt(tester, viewport);
      await tester.tap(find.byKey(const ValueKey<String>('sideRail.item.1')));
      await tester.pumpAndSettle();
      expect(find.byType(CoursesPage), findsOneWidget);
      final Finder list = find.byKey(
        const ValueKey<String>('courses.recommendList'),
      );
      final Finder courseScroll = find
          .descendant(
            of: find.byType(CoursesPage),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        list,
        240,
        scrollable: courseScroll,
      );
      await tester.pumpAndSettle();

      final ListView view = tester.widget<ListView>(list);
      expect(
        view.clipBehavior,
        Clip.hardEdge,
        reason: '推荐卡列表禁止 Clip.none 把卡片画到栏外或相邻内容上',
      );
      final Rect listRect = tester.getRect(list);
      final Viewport viewportWidget = tester.widget<Viewport>(
        find.descendant(of: list, matching: find.byType(Viewport)).first,
      );
      expect(
        viewportWidget.clipBehavior,
        Clip.hardEdge,
        reason: 'Viewport 渲染层必须真正裁切超出列表边界的卡片',
      );
      expect(listRect.width, greaterThan(0));
      expect(listRect.right, lessThanOrEqualTo(viewport.width + 0.01));
      expect(tester.takeException(), isNull);
    });
  }

  test('源码契约：首页与课程页等横向列表不再使用 Clip.none', () {
    for (final String path in <String>[
      'lib/features/home/home_page.dart',
      'lib/features/courses/courses_page.dart',
      'lib/features/practice/guide_practice_page.dart',
    ]) {
      expect(
        File(path).readAsStringSync(),
        isNot(contains('clipBehavior: Clip.none')),
        reason: '$path 不应重新引入 Clip.none',
      );
    }
  });
}
