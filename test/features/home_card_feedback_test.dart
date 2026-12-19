import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/app.dart';
import 'package:luyu/content/content_repository.dart';
import 'package:luyu/features/academy/academy_home_page.dart';
import 'package:luyu/features/academy/stage_player_page.dart';
import 'package:luyu/features/detail/content_detail_page.dart';
import 'package:luyu/features/handover/shift_desk_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _account =
    '{"name":"阿明","city":"吉隆坡","level":"A1","createdAt":"2026-01-01T00:00:00.000"}';

Future<void> _pumpHome(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    'luyu.account.v1': _account,
    'luyu.onboarded.v1': true,
  });
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(1280, 1100);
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

Future<void> _pop(WidgetTester tester) async {
  tester.state<NavigatorState>(find.byType(Navigator).first).pop();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('主页今日卡与通关卡有按压缩放 / 悬停 / 涟漪反馈和正确点击目标', (
    WidgetTester tester,
  ) async {
    await _pumpHome(tester);

    final Finder today = find.byKey(const ValueKey<String>('home.todayCard'));
    final Finder shift = find.byKey(const ValueKey<String>('home.shiftCard'));
    expect(today, findsOneWidget);
    expect(shift, findsOneWidget);

    final InkWell todayInk = tester.widget<InkWell>(
      find.descendant(of: today, matching: find.byType(InkWell)).first,
    );
    expect(todayInk.onTap, isNotNull);
    expect(todayInk.focusColor, Colors.transparent);
    expect(todayInk.splashColor?.a ?? 0, greaterThan(0.1));
    expect(todayInk.hoverColor?.a ?? 0, greaterThan(0));

    // 今日卡右上角箭头：悬停轻微放大，按下缩回并立刻有按压态；松开进入表达详情。
    final Finder todayArrow = find.descendant(
      of: today,
      matching: find.byIcon(Icons.arrow_forward_rounded),
    );
    expect(todayArrow, findsOneWidget);
    final Offset todayArrowCenter = tester.getCenter(todayArrow);
    final TestGesture mouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
    );
    await mouse.addPointer(location: todayArrowCenter);
    await mouse.moveTo(todayArrowCenter);
    await tester.pump();
    AnimatedScale todayScale() => tester.widget<AnimatedScale>(today);
    expect(todayScale().scale, greaterThan(1.0), reason: '悬停应有轻微抬起反馈');
    await mouse.down(todayArrowCenter);
    await tester.pump();
    expect(todayScale().scale, lessThan(1.0), reason: '按下必须立刻缩回可感知');
    await mouse.up();
    await tester.pumpAndSettle();
    expect(find.byType(ContentDetailPage), findsOneWidget);
    await _pop(tester);
    await mouse.removePointer();

    // 通关卡：外层 InkWell 自带按压缩放与涟漪；悬停 / 按下也都有状态变化。
    await tester.ensureVisible(shift);
    await tester.pumpAndSettle();
    final InkWell shiftInk = tester.widget<InkWell>(shift);
    expect(shiftInk.onTap, isNotNull);
    expect(shiftInk.focusColor, Colors.transparent);
    expect(shiftInk.splashColor?.a ?? 0, greaterThan(0.1));
    final Finder shiftArrow = find.descendant(
      of: shift,
      matching: find.byIcon(Icons.arrow_forward_rounded),
    );
    expect(shiftArrow, findsOneWidget);
    final Offset shiftArrowCenter = tester.getCenter(shiftArrow);
    final TestGesture shiftMouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
    );
    await shiftMouse.addPointer(location: shiftArrowCenter);
    await shiftMouse.moveTo(shiftArrowCenter);
    await tester.pump();
    AnimatedScale shiftScale() => tester.widget<AnimatedScale>(
          find.byKey(const ValueKey<String>('home.shiftCardScale')),
        );
    expect(shiftScale().scale, greaterThan(1.0), reason: '通关卡悬停应有抬起反馈');
    await shiftMouse.down(shiftArrowCenter);
    await tester.pump();
    expect(shiftScale().scale, lessThan(1.0), reason: '通关卡按下必须立刻缩回');
    await shiftMouse.up();
    await tester.pumpAndSettle();
    expect(find.byType(StagePlayerPage), findsOneWidget);
    await _pop(tester);
    await shiftMouse.removePointer();

    // 两个胶囊是独立点击目标：各自进入不同页面，并有自己的 InkWell 反馈。
    for (final ({Key key, Type page}) target in <({Key key, Type page})>[
      (
        key: const ValueKey<String>('home.shiftDeskLink'),
        page: ShiftDeskPage,
      ),
      (
        key: const ValueKey<String>('home.academyOverview'),
        page: AcademyHomePage,
      ),
    ]) {
      final Finder chip = find.byKey(target.key);
      await tester.ensureVisible(chip);
      await tester.pumpAndSettle();
      final InkWell chipInk = tester.widget<InkWell>(chip);
      expect(chipInk.onTap, isNotNull);
      expect(chipInk.focusColor, Colors.transparent);
      expect(chipInk.splashColor?.a ?? 0, greaterThan(0.1));
      expect(chipInk.hoverColor?.a ?? 0, greaterThan(0));
      await tester.tap(chip);
      await tester.pumpAndSettle();
      expect(
        find.byType(target.page),
        findsOneWidget,
        reason: '${target.key} 应进入自己的目标页',
      );
      await _pop(tester);
    }
    expect(tester.takeException(), isNull);
  });
}
