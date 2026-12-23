import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/app.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/design/tokens.dart';
import 'package:lvyu/design/widgets/app_side_rail.dart';
import 'package:lvyu/design/widgets/keyboard_focus_region.dart';
import 'package:lvyu/features/profile/profile_page.dart';
import 'package:lvyu/features/settings/settings_data_page.dart';
import 'package:lvyu/features/settings/settings_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _account =
    '{"name":"阿明","city":"吉隆坡","level":"A1","createdAt":"2026-01-01T00:00:00.000"}';

Future<void> _pumpApp(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    'lvyu.account.v1': _account,
    'lvyu.onboarded.v1': true,
      'lvyu.guide.home.v1.seen': true,
  });
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(1280, 900);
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
  testWidgets('纯键盘焦点框只在按下 Tab 后出现，焦点移动跟随，鼠标使用后移除', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester);
    final Finder ring =
        find.byKey(const ValueKey<String>('app.keyboardFocusRing'));
    expect(ring, findsNothing, reason: '默认键鼠模式不显示任何焦点框');

    // 修饰键不会开启键盘模式。
    await tester.sendKeyEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.altLeft);
    await tester.pump();
    expect(ring, findsNothing, reason: 'Ctrl / Alt 不应触发焦点框');

    // 首次 Tab：进入纯键盘模式并显示品牌色焦点框。
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(ring, findsOneWidget);
    final FocusNode firstFocus = FocusManager.instance.primaryFocus!;
    KeyboardFocusRingPainter painter() =>
        tester.widget<CustomPaint>(ring).painter! as KeyboardFocusRingPainter;
    final Rect? firstRect = painter().focusRect();
    expect(firstRect, isNotNull, reason: '焦点控件应有可绘制的矩形');
    expect(firstRect!.width, greaterThan(8));
    expect(firstRect.height, greaterThan(8));
    expect(
      firstRect.left,
      greaterThanOrEqualTo(-3),
      reason: '焦点框应在窗口可见范围内',
    );
    expect(
      painter().color,
      tester.element(ring).palette.primary,
      reason: '焦点框使用当前主题品牌主色描边',
    );

    // 继续 Tab：系统焦点遍历移动，焦点框跟随新的焦点控件。
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(ring, findsOneWidget);
    expect(
      painter().focusNode,
      FocusManager.instance.primaryFocus,
      reason: '焦点框必须跟随当前主焦点节点',
    );
    expect(
      FocusManager.instance.primaryFocus,
      isNot(same(firstFocus)),
      reason: 'Tab 应把焦点移动到下一个可聚焦控件',
    );
    expect(painter().focusRect(), isNotNull);

    // 鼠标移动即退出纯键盘模式，移除焦点框，恢复正常键鼠模式。
    final TestGesture mouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
    );
    await mouse.addPointer(location: const Offset(620, 420));
    await mouse.moveTo(const Offset(680, 460));
    await tester.pumpAndSettle();
    expect(ring, findsNothing, reason: '鼠标移动后应立即隐藏焦点框');
    await mouse.removePointer();

    // 再按 Tab 可重新开启；指针按下同样退出并隐藏。
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(ring, findsOneWidget);
    final TestGesture click = await tester.startGesture(
      const Offset(700, 520),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pump();
    expect(ring, findsNothing, reason: '使用鼠标点击后回到正常键鼠模式');
    await click.cancel();
    await tester.pumpAndSettle();
  });

  testWidgets('设置页在不显眼处提供三语键盘导航提示', (WidgetTester tester) async {
    await _pumpApp(tester);
    expect(
      find.byKey(const ValueKey<String>('app.keyboardFocusRing')),
      findsNothing,
    );
    await tester.tap(
      find.descendant(
        of: find.byType(AppSideRail),
        matching: find.text('我的'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ProfilePage), findsOneWidget);
    await tester.tap(find.byKey(const Key('profile.settingsAction')));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    // v0.9.15：键盘提示移到「数据与关于」子页底部，不在设置首页堆叠。
    await tester.tap(find.byKey(const Key('settings.entry.data')));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsDataPage), findsOneWidget);
    final Finder hint = find.byKey(const Key('settings.keyboardHint'));
    await tester.scrollUntilVisible(
      hint,
      300,
      scrollable: find
          .descendant(
            of: find.byType(SettingsDataPage),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(hint, findsOneWidget);
    final Text hintText = tester.widget<Text>(hint);
    expect(hintText.data, contains('Tab'));
    expect(hintText.data, contains('鼠标'));
    expect(
      hintText.style?.fontSize ?? 12,
      lessThanOrEqualTo(11.5),
      reason: '提示应低调小号，不影响主要设置内容',
    );
    expect(tester.takeException(), isNull);
  });
}
