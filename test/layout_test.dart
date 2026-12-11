import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/app.dart';
import 'package:luyu/content/content_repository.dart';
import 'package:luyu/data/mock_data.dart';
import 'package:luyu/design/tokens.dart';
import 'package:luyu/design/widgets/app_card.dart';
import 'package:luyu/design/widgets/app_chrome.dart';
import 'package:luyu/design/widgets/app_device_frame.dart';
import 'package:luyu/design/widgets/placeholders.dart';

/// 两档视口的冒烟 + 对齐测试。
///
/// 覆盖用户报告的三个问题：
///   1. 桌面端是否出现「手机框」（≥600 出现、<600 全屏）；
///   2. 九个页面在两种宽度下走一遍，任何 RenderFlex 溢出都会以
///      FlutterError 形式让本测试失败（[WidgetTester.takeException] 断言为 null）；
///   3. 顶栏标题 / 眉标与正文卡片的左边界必须共用同一套 page padding。
void main() {
  const Size desktop = Size(1280, 800);
  const Size phone = Size(414, 896);

  /// 内容从磁盘读，避免依赖资源包与真实异步加载。
  Widget appUnderTest() => LuyuApp(
        repository: ContentRepository(
          loader: (String path) async => File(path).readAsStringSync(),
        ),
      );

  Future<void> setViewport(WidgetTester tester, Size size) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
  }

  double frameLeftFor(Size viewport) {
    final bool framed = viewport.width >= AppLayout.frameBreakpoint;
    return framed ? (viewport.width - AppLayout.frameWidth) / 2 : 0;
  }

  double contentLeftFor(Size viewport) =>
      frameLeftFor(viewport) + AppLayout.pagePadding;

  /// 应用用的是自绘顶栏（AppIconButton），`tester.pageBack()` 认的是
  /// Material/Cupertino 的返回按钮，所以这里直接操作 Navigator。
  Future<void> goBack(WidgetTester tester) async {
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
  }

  Future<void> walkApp(
    WidgetTester tester, {
    required Size viewport,
    required bool expectFrame,
  }) async {
    await setViewport(tester, viewport);
    await tester.pumpWidget(appUnderTest());
    await tester.pumpAndSettle();

    // ---- 外壳：桌面有框、手机全屏 -------------------------------------
    final Finder frame = find.byKey(AppDeviceFrame.frameKey);
    if (expectFrame) {
      expect(frame, findsOneWidget, reason: '${viewport.width} 宽下应出现手机框');
      expect(
        tester.getSize(frame),
        Size(AppLayout.frameWidth, viewport.height - AppLayout.frameInset * 2),
        reason: '手机框尺寸应为 420 ×（视口高 − 2×24）',
      );
    } else {
      expect(frame, findsNothing, reason: '${viewport.width} 宽下应保持全屏');
    }

    // ---- 1. 引导页 ----------------------------------------------------
    await tester.pumpAndSettle();
    expect(find.textContaining('跳过'), findsOneWidget);
    final double pageLeft = contentLeftFor(viewport);
    expect(
      tester.getTopLeft(find.byType(SceneCover).first).dx,
      moreOrLessEquals(pageLeft),
      reason: '引导页横幅应与正文左边界对齐（不再被拉到整屏宽）',
    );

    await tester.tap(find.textContaining('跳过'));
    await tester.pumpAndSettle();

    // ---- 2. 首页（含底栏） --------------------------------------------
    final Finder nav = find.byType(AppBottomNav);
    expect(nav, findsOneWidget);
    final double navWidth = expectFrame ? AppLayout.frameWidth : viewport.width;
    expect(tester.getSize(nav).width, moreOrLessEquals(navWidth),
        reason: '底栏宽度应等于手机屏宽度');

    // ---- 3. 场景课程列表 ----------------------------------------------
    await tester.tap(
      find.descendant(of: nav, matching: find.text('场景课')),
    );
    await tester.pumpAndSettle();
    expect(
        find.descendant(of: find.byType(AppTopBar), matching: find.text('场景课')),
        findsOneWidget);
    expect(
      tester.getTopLeft(find.byType(AppTopBar)).dx,
      moreOrLessEquals(frameLeftFor(viewport)),
      reason: '顶栏应从手机屏左边缘铺到右边缘',
    );
    expect(
      tester
          .getTopLeft(find.descendant(
            of: find.byType(AppTopBar),
            matching: find.text('场景课'),
          ))
          .dx,
      moreOrLessEquals(pageLeft),
      reason: '课程页标题左边界应与正文一致',
    );
    expect(
      tester.getTopLeft(find.byType(AppCard).first).dx,
      moreOrLessEquals(pageLeft),
      reason: '课程卡片（含封面）左边界应与标题一致，不允许出现缺口',
    );

    // ---- 4. 场景对话学习 ----------------------------------------------
    await tester.tap(find.byType(AppCard).first);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);

    // ---- 5. 生词卡 ----------------------------------------------------
    await tester.tap(find.byIcon(Icons.style_outlined).first);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
    await goBack(tester);

    // ---- 6. 小测 ------------------------------------------------------
    await tester.tap(find.byIcon(Icons.check_circle_outline_rounded));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
    await goBack(tester);
    await goBack(tester);

    // ---- 7. 学习进度 --------------------------------------------------
    await tester.tap(find.descendant(of: nav, matching: find.text('进度')));
    await tester.pumpAndSettle();
    expect(find.text('四项能力'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('已掌握')).dx,
      moreOrLessEquals(tester.getTopLeft(find.text('四项能力')).dx),
      reason: '「已掌握」眉标不应被裁切或偏移，必须与区块标题左对齐',
    );

    // ---- 8. 我的 ------------------------------------------------------
    await tester.tap(find.descendant(of: nav, matching: find.text('我的')));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text(MockData.learnerName).first).dx,
      moreOrLessEquals(pageLeft),
      reason: '「我的」页标题左边界应与正文一致',
    );
    expect(
      tester.getTopLeft(find.byType(AppCard).first).dx,
      moreOrLessEquals(pageLeft),
      reason: '「我的」页第一张卡片左边界应与标题一致',
    );

    // ---- 9. 设置 ------------------------------------------------------
    // 「我的」页较长：先滚到设置项再点（ListView 只构建可见子项）。
    await tester.scrollUntilVisible(
      find.byIcon(Icons.language_rounded),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.language_rounded));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);

    // 全程没有 RenderFlex overflow / 其它渲染异常。
    expect(tester.takeException(), isNull);
  }

  testWidgets('1280×800：整个应用收进 420 宽手机框，九个页面无溢出、左右边界一致',
      (WidgetTester tester) async {
    await walkApp(tester, viewport: desktop, expectFrame: true);
  });

  testWidgets('414×896：保持全屏，九个页面无溢出、左右边界一致', (WidgetTester tester) async {
    await walkApp(tester, viewport: phone, expectFrame: false);
  });

  testWidgets('1920×1080：框高封顶 880，居中且不被拉成长条', (WidgetTester tester) async {
    const Size huge = Size(1920, 1080);
    await setViewport(tester, huge);
    await tester.pumpWidget(appUnderTest());
    await tester.pumpAndSettle();

    final Finder frame = find.byKey(AppDeviceFrame.frameKey);
    expect(frame, findsOneWidget);
    final Size size = tester.getSize(frame);
    expect(size.width, AppLayout.frameWidth);
    expect(size.height, 880, reason: '1080p 下框高应封顶，不再等于视口高 − 48');
    expect(size.height, lessThan(huge.height - AppLayout.frameInset * 2));
    expect(tester.getCenter(frame).dx, huge.width / 2, reason: '手机框应水平居中');
    expect(tester.takeException(), isNull);
  });
}
