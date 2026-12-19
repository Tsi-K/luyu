import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/app.dart';
import 'package:luyu/content/content_repository.dart';
import 'package:luyu/features/home/home_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _account =
    '{"name":"阿明","city":"吉隆坡","level":"A1","createdAt":"2026-01-01T00:00:00.000"}';

Future<void> _pumpAt(WidgetTester tester, Size size) async {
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
}

void main() {
  for (final Size viewport in const <Size>[
    Size(1280, 1100),
    Size(1000, 750),
  ]) {
    testWidgets(
        '${viewport.width.toInt()}×${viewport.height.toInt()}：推荐卡横向列表裁切在自身栏内，不越界绘制',
        (
      WidgetTester tester,
    ) async {
      await _pumpAt(tester, viewport);
      final Finder list = find.byKey(
        const ValueKey<String>('home.recommendList'),
      );
      expect(list, findsOneWidget);
      final ListView view = tester.widget<ListView>(list);
      expect(
        view.clipBehavior,
        Clip.hardEdge,
        reason: '推荐卡列表禁止 Clip.none 把卡片画到栏外或相邻内容上',
      );
      await tester.scrollUntilVisible(
        find.text('为你推荐'),
        300,
        scrollable: find
            .descendant(
              of: find.byType(HomePage),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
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

  test('源码契约：主页与讲解练习的横向列表不再使用 Clip.none', () {
    expect(
      File('lib/features/home/home_page.dart').readAsStringSync(),
      isNot(contains('clipBehavior: Clip.none')),
    );
    expect(
      File('lib/features/practice/guide_practice_page.dart').readAsStringSync(),
      isNot(contains('clipBehavior: Clip.none')),
    );
  });
}
