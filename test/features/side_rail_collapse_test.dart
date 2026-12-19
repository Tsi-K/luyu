import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/app.dart';
import 'package:luyu/content/content_repository.dart';
import 'package:luyu/design/tokens.dart';
import 'package:luyu/design/widgets/app_side_rail.dart';
import 'package:luyu/features/home/home_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _account =
    '{"name":"阿明","city":"吉隆坡","level":"A1","createdAt":"2026-01-01T00:00:00.000"}';

Future<void> _pumpDesktop(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    'luyu.account.v1': _account,
    'luyu.onboarded.v1': true,
  });
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(1280, 900);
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
  testWidgets('桌面侧栏没有常驻滚动条；可收起为图标栏并再次展开', (
    WidgetTester tester,
  ) async {
    await _pumpDesktop(tester);
    final Finder rail = find.byType(AppSideRail);
    expect(rail, findsOneWidget);
    expect(
      tester.getSize(rail).width,
      closeTo(AppLayout.sideRailWidth, 0.01),
    );
    expect(
      find.descendant(of: rail, matching: find.byType(Scrollbar)),
      findsNothing,
      reason: '桌面侧栏内容恰好铺满视口，不应出现贯穿整条侧栏的滑条',
    );
    expect(
      find.descendant(of: rail, matching: find.text('首页')),
      findsOneWidget,
    );
    expect(find.byTooltip('收起侧栏'), findsOneWidget);
    final double expandedHomeWidth =
        tester.getSize(find.byType(HomePage)).width;

    await tester.tap(find.byKey(const Key('sideRail.toggle')));
    await tester.pumpAndSettle();
    expect(
      tester.getSize(rail).width,
      closeTo(AppLayout.sideRailCollapsedWidth, 0.01),
    );
    expect(
      find.descendant(of: rail, matching: find.text('首页')),
      findsNothing,
      reason: '收起后只保留图标、品牌和提示入口，按钮名称走 Tooltip / 语义',
    );
    expect(find.byTooltip('展开侧栏'), findsOneWidget);
    expect(
      find.descendant(of: rail, matching: find.byType(Scrollbar)),
      findsNothing,
    );
    expect(
      tester.getSize(find.byType(HomePage)).width,
      greaterThan(expandedHomeWidth),
      reason: '收起后正文应得到更多可用宽度',
    );
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const Key('sideRail.toggle')));
    await tester.pumpAndSettle();
    expect(
      tester.getSize(rail).width,
      closeTo(AppLayout.sideRailWidth, 0.01),
    );
    expect(
      find.descendant(of: rail, matching: find.text('首页')),
      findsOneWidget,
    );
    expect(find.byTooltip('收起侧栏'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
