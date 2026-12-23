import 'dart:convert';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/core/background_update_manager.dart';
import 'package:lvyu/design/app_theme.dart';
import 'package:lvyu/features/profile/update_status_pill.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 可控阶段变化的后台更新管理器替身：只驱动浮层，不触网也不碰平台通道。
class _FakeUpdateManager extends BackgroundUpdateManager {
  _FakeUpdateManager(BackgroundUpdateState initial) : _state = initial;

  BackgroundUpdateState _state;
  int pauseCalls = 0;
  int resumeCalls = 0;
  int retryCalls = 0;
  int installCalls = 0;
  int dismissCalls = 0;
  int cancelCalls = 0;

  @override
  BackgroundUpdateState get state => _state;

  void emit(BackgroundUpdateState next) {
    _state = next;
    notifyListeners();
  }

  @override
  Future<void> pause() async => pauseCalls++;

  @override
  Future<void> resume() async => resumeCalls++;

  @override
  Future<void> retry() async => retryCalls++;

  @override
  Future<void> install() async => installCalls++;

  @override
  Future<void> dismiss() async => dismissCalls++;

  @override
  Future<void> cancel() async => cancelCalls++;
}

BackgroundUpdateState _state(
  BackgroundUpdatePhase phase, {
  int received = 38000,
  int total = 100000,
}) {
  return BackgroundUpdateState(
    phase: phase,
    version: '0.10.1',
    tag: 'v0.10.1',
    assetUrl: 'https://example.com/lvyu-android-0.10.1.apk',
    totalBytes: total,
    receivedBytes: received,
  );
}

Widget _host(_FakeUpdateManager manager, GlobalKey<NavigatorState> navKey) {
  final SettingsController settings = SettingsController();
  final LearningController learning = LearningController();
  addTearDown(() {
    settings.dispose();
    learning.dispose();
  });
  return AppScope(
    settings: settings,
    learning: learning,
    child: MaterialApp(
      theme: AppTheme.light,
      navigatorKey: navKey,
      home: const Scaffold(
        body: Center(child: Text('LESSON CONTENT')),
      ),
      builder: (BuildContext context, Widget? child) => UpdateStatusOverlay(
        manager: manager,
        navigatorKey: navKey,
        child: child ?? const SizedBox.shrink(),
      ),
    ),
  );
}

void _useViewport(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
}

Finder _byKey(String key) => find.byKey(ValueKey<String>(key));

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('闲置自动收起成带进度的小状态；点击、悬停与阶段变化按需重新展开', (
    WidgetTester tester,
  ) async {
    _useViewport(tester, const Size(390, 844));
    final _FakeUpdateManager manager =
        _FakeUpdateManager(_state(BackgroundUpdatePhase.downloading));
    final GlobalKey<NavigatorState> navKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_host(manager, navKey));
    await tester.pump();

    expect(_byKey('update.bg.pill'), findsOneWidget);
    expect(_byKey('update.bg.mini'), findsNothing);
    final Rect expanded = tester.getRect(_byKey('update.bg.pill'));

    // 闲置 4.5s 后收成小状态，不再占住整条卡片。
    await tester.pump(
        UpdateStatusOverlay.idleDelay + const Duration(milliseconds: 100));
    await tester.pump();
    expect(_byKey('update.bg.pill'), findsNothing);
    expect(_byKey('update.bg.mini'), findsOneWidget);
    expect(find.text('38%'), findsOneWidget);
    final Rect mini = tester.getRect(_byKey('update.bg.mini'));
    expect(
        mini.width * mini.height, lessThan(expanded.width * expanded.height));
    expect(mini.right, lessThanOrEqualTo(390));
    expect(mini.bottom, lessThanOrEqualTo(844));
    expect(find.text('LESSON CONTENT'), findsOneWidget);

    // 点击小状态展开完整浮窗。
    await tester.tap(_byKey('update.bg.mini'));
    await tester.pump();
    expect(_byKey('update.bg.pill'), findsOneWidget);
    expect(find.text('正在后台下载 v0.10.1 · 38%'), findsOneWidget);

    // 再次闲置收起后，下载阶段变化（暂停 → 继续）会自动展开。
    await tester.pump(
        UpdateStatusOverlay.idleDelay + const Duration(milliseconds: 100));
    await tester.pump();
    expect(_byKey('update.bg.mini'), findsOneWidget);
    manager.emit(_state(BackgroundUpdatePhase.paused, received: 42000));
    await tester.pump();
    expect(_byKey('update.bg.pill'), findsOneWidget);
    expect(find.text('更新下载已暂停 · 42%'), findsOneWidget);

    // 悬停迷你状态也会展开。
    await tester.pump(
        UpdateStatusOverlay.idleDelay + const Duration(milliseconds: 100));
    await tester.pump();
    expect(_byKey('update.bg.mini'), findsOneWidget);
    final TestGesture mouse =
        await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(_byKey('update.bg.mini')));
    await tester.pump();
    expect(_byKey('update.bg.pill'), findsOneWidget);
    await mouse.moveTo(const Offset(4, 4));
    await tester.pump();

    // 轮询进度（阶段不变）不会把用户收起的迷你状态反复弹开。
    await tester.pump(
        UpdateStatusOverlay.idleDelay + const Duration(milliseconds: 100));
    await tester.pump();
    expect(_byKey('update.bg.mini'), findsOneWidget);
    manager.emit(_state(BackgroundUpdatePhase.paused, received: 50000));
    await tester.pump();
    expect(_byKey('update.bg.mini'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('关闭只隐藏浮窗不取消任务；右下角保留进度恢复入口，恢复后暂停/继续/重试/安装照常', (
    WidgetTester tester,
  ) async {
    _useViewport(tester, const Size(390, 844));
    final _FakeUpdateManager manager =
        _FakeUpdateManager(_state(BackgroundUpdatePhase.downloading));
    final GlobalKey<NavigatorState> navKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_host(manager, navKey));
    await tester.pump();

    await tester.tap(_byKey('update.bg.hide'));
    await tester.pumpAndSettle();
    expect(_byKey('update.bg.pill'), findsNothing);
    expect(_byKey('update.bg.mini'), findsNothing);
    expect(_byKey('update.bg.restore'), findsOneWidget);
    expect(manager.cancelCalls, 0, reason: '关闭浮窗不能取消下载');
    expect(manager.dismissCalls, 0, reason: '关闭浮窗不能清掉任务');
    expect(find.text('38%'), findsOneWidget, reason: '恢复入口继续显示进度');
    final Rect restore = tester.getRect(_byKey('update.bg.restore'));
    expect(restore.right, lessThanOrEqualTo(390));
    expect(restore.bottom, lessThanOrEqualTo(844));
    expect(restore.height, lessThan(64), reason: '恢复入口不遮挡内容');

    // 隐藏期间任务阶段变化：恢复入口保留并更新进度，但不强行弹回。
    manager.emit(_state(BackgroundUpdatePhase.downloading, received: 64000));
    await tester.pump();
    expect(_byKey('update.bg.pill'), findsNothing);
    expect(_byKey('update.bg.restore'), findsOneWidget);
    expect(find.text('64%'), findsOneWidget);

    // 重新打开后暂停、继续、重试、安装入口都还在且可用。
    await tester.tap(_byKey('update.bg.restore'));
    await tester.pump();
    expect(_byKey('update.bg.pill'), findsOneWidget);
    expect(find.text('正在后台下载 v0.10.1 · 64%'), findsOneWidget);
    await tester.tap(_byKey('update.bg.action'));
    await tester.pump();
    expect(manager.pauseCalls, 1);

    manager.emit(_state(BackgroundUpdatePhase.paused, received: 64000));
    await tester.pump();
    await tester.tap(_byKey('update.bg.action'));
    await tester.pump();
    expect(manager.resumeCalls, 1);

    manager.emit(_state(BackgroundUpdatePhase.failed, received: 64000));
    await tester.pump();
    await tester.tap(_byKey('update.bg.action'));
    await tester.pump();
    expect(manager.retryCalls, 1);

    manager.emit(_state(BackgroundUpdatePhase.ready, received: 100000));
    await tester.pump();
    await tester.tap(_byKey('update.bg.action'));
    await tester.pump();
    expect(manager.installCalls, 1);

    // 任务结束后恢复入口随之消失。
    manager.emit(const BackgroundUpdateState());
    await tester.pump();
    expect(_byKey('update.bg.restore'), findsNothing);
    expect(_byKey('update.bg.pill'), findsNothing);
    expect(_byKey('update.bg.mini'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('可拖动：位置限制在安全区内、窄屏不越界，收起后仍在屏内，并写入本机记住位置', (
    WidgetTester tester,
  ) async {
    _useViewport(tester, const Size(360, 640));
    final _FakeUpdateManager manager =
        _FakeUpdateManager(_state(BackgroundUpdatePhase.paused));
    final GlobalKey<NavigatorState> navKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_host(manager, navKey));
    await tester.pump();
    final Rect before = tester.getRect(_byKey('update.bg.pill'));
    expect(before.left, greaterThanOrEqualTo(16 - 0.5));
    expect(before.right, lessThanOrEqualTo(360 - 92 + 0.5));

    // 拖到右上方。
    await tester.drag(_byKey('update.bg.pill'), const Offset(60, -260));
    await tester.pumpAndSettle();
    final Rect moved = tester.getRect(_byKey('update.bg.pill'));
    expect(moved.left, greaterThan(before.left + 30));
    expect(moved.top, lessThan(before.top - 100));
    expect(moved.left, greaterThanOrEqualTo(16 - 0.5));
    expect(moved.top, greaterThanOrEqualTo(16 - 0.5));
    expect(moved.right, lessThanOrEqualTo(360 - 16 + 0.5));
    expect(moved.bottom, lessThanOrEqualTo(640 - 16 + 0.5));

    // 尝试拖出屏幕右下角：仍被夹在安全区内。
    await tester.drag(_byKey('update.bg.pill'), const Offset(900, 900));
    await tester.pumpAndSettle();
    final Rect clamped = tester.getRect(_byKey('update.bg.pill'));
    expect(clamped.left, greaterThanOrEqualTo(16 - 0.5));
    expect(clamped.top, greaterThanOrEqualTo(16 - 0.5));
    expect(clamped.right, lessThanOrEqualTo(360 - 16 + 0.5));
    expect(clamped.bottom, lessThanOrEqualTo(640 - 16 + 0.5));

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? saved = prefs.getString(UpdateStatusOverlay.positionKey);
    expect(saved, isNotNull);
    final Map<String, dynamic> stored =
        jsonDecode(saved!) as Map<String, dynamic>;
    expect(stored['fx'], inInclusiveRange(0.0, 1.0));
    expect(stored['fy'], inInclusiveRange(0.0, 1.0));
    expect(stored['fx'] as double, greaterThan(0.99), reason: '拖到右边缘后应记住靠右');

    // 闲置收起后迷你状态也留在屏内。
    await tester.pump(
        UpdateStatusOverlay.idleDelay + const Duration(milliseconds: 100));
    await tester.pump();
    expect(_byKey('update.bg.mini'), findsOneWidget);
    final Rect mini = tester.getRect(_byKey('update.bg.mini'));
    expect(mini.left, greaterThanOrEqualTo(0));
    expect(mini.top, greaterThanOrEqualTo(0));
    expect(mini.right, lessThanOrEqualTo(360));
    expect(mini.bottom, lessThanOrEqualTo(640));

    // 重新挂载浮层：读取同一份位置存档，仍在右侧且不越界。
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pumpWidget(_host(manager, GlobalKey<NavigatorState>()));
    await tester.pumpAndSettle();
    expect(_byKey('update.bg.pill'), findsOneWidget);
    final Rect restored = tester.getRect(_byKey('update.bg.pill'));
    expect(restored.right, greaterThan(300));
    expect(restored.right, lessThanOrEqualTo(360 - 16 + 0.5));
    expect(restored.bottom, lessThanOrEqualTo(640 - 16 + 0.5));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
