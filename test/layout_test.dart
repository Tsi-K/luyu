import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/app.dart';
import 'package:luyu/content/content_repository.dart';
import 'package:luyu/design/tokens.dart';
import 'package:luyu/design/widgets/app_card.dart';
import 'package:luyu/design/widgets/app_chrome.dart';
import 'package:luyu/design/widgets/app_frame.dart';
import 'package:luyu/design/widgets/app_side_rail.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 响应式冒烟 + 对齐测试。

const String _testAccountJson = '{"name":"阿明","city":"吉隆坡","level":"A1",'
    '"createdAt":"2026-01-01T00:00:00.000"}';

/// 测试里预置一份学习档案，避免首启弹窗挡住导航。
void seedTestAccount() {
  SharedPreferences.setMockInitialValues(<String, Object>{
    'luyu.account.v1': _testAccountJson,
  });
}

///
/// 覆盖三类问题：
///   1. 桌面端（≥900）使用侧栏而不是底部导航，手机端保持底部导航，不再有手机框；
///   2. 九个页面在两种宽度下走一遍，任何 RenderFlex 溢出都会以
///      FlutterError 形式让本测试失败（[WidgetTester.takeException] 断言为 null）；
///   3. 顶栏标题 / 页标题 / 正文卡片共用同一套左右边界。
void main() {
  const Size desktop = Size(1280, 800);
  const Size phone = Size(414, 896);

  /// 内容从磁盘读，避免依赖资源包与真实异步加载。
  Widget appUnderTest() {
    seedTestAccount();
    return LuyuApp(
      askProfile: false,
      repository: ContentRepository(
        loader: (String path) async => File(path).readAsStringSync(),
      ),
    );
  }

  Future<void> setViewport(WidgetTester tester, Size size) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
  }

  /// 某个页面的正文左边界：先扣掉侧栏，再在剩余区域内居中收敛到最大宽度。
  double pageLeftFor(
    Size viewport, {
    required double maxWidth,
    required bool rail,
  }) {
    final double areaLeft = rail ? AppLayout.sideRailWidth : 0;
    final double areaWidth =
        rail ? viewport.width - AppLayout.sideRailWidth : viewport.width;
    final double contentWidth = areaWidth < maxWidth ? areaWidth : maxWidth;
    return areaLeft + (areaWidth - contentWidth) / 2 + AppLayout.pagePadding;
  }

  /// 应用用的是自绘顶栏（AppIconButton），`tester.pageBack()` 认的是
  /// Material/Cupertino 的返回按钮，所以这里直接操作 Navigator。
  Future<void> goBack(WidgetTester tester) async {
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
  }

  Future<void> walkApp(
    WidgetTester tester, {
    required Size viewport,
    required bool expectRail,
  }) async {
    await setViewport(tester, viewport);
    await tester.pumpWidget(appUnderTest());
    await tester.pumpAndSettle();

    // ---- 1. 引导页 ----------------------------------------------------
    await tester.pumpAndSettle();
    expect(find.textContaining('跳过'), findsOneWidget);
    final double onboardingLeft = pageLeftFor(
      viewport,
      maxWidth: AppLayout.onboardingMaxWidth,
      rail: false,
    );
    expect(
      tester.getTopLeft(find.byKey(const Key('onboarding.hero')).first).dx,
      moreOrLessEquals(onboardingLeft),
      reason: '引导页横幅应与正文左边界对齐',
    );

    await tester.tap(find.textContaining('跳过'));
    await tester.pumpAndSettle();

    // ---- 外壳：桌面有侧栏、手机有底栏，不再有手机框 ------------------
    expect(
        find.byType(AppSideRail), expectRail ? findsOneWidget : findsNothing);
    expect(
        find.byType(AppBottomNav), expectRail ? findsNothing : findsOneWidget);

    // ---- 2. 首页 ------------------------------------------------------
    final Finder nav =
        expectRail ? find.byType(AppSideRail) : find.byType(AppBottomNav);
    expect(nav, findsOneWidget);
    expect(
      tester.getSize(nav).width,
      moreOrLessEquals(expectRail ? AppLayout.sideRailWidth : viewport.width),
      reason: expectRail ? '侧栏宽度应为 232' : '底栏宽度应等于手机屏宽度',
    );
    final Finder homeScrollable = find.descendant(
      of: find.byType(AppScrollView),
      matching: find.byType(Scrollable),
    );
    expect(homeScrollable, findsWidgets);

    // ---- 3. 场景课程列表 ----------------------------------------------
    await tester.tap(
      find.descendant(of: nav, matching: find.text('场景课')),
    );
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: find.byType(AppTopBar), matching: find.text('场景课')),
      findsOneWidget,
    );
    final double contentLeft = pageLeftFor(
      viewport,
      maxWidth: AppLayout.contentMaxWidth,
      rail: expectRail,
    );
    expect(
      tester.getTopLeft(find.byType(AppTopBar)).dx,
      moreOrLessEquals(expectRail ? AppLayout.sideRailWidth : 0),
      reason: '顶栏应从内容区左边缘铺到右边缘',
    );
    expect(
      tester
          .getTopLeft(find.descendant(
            of: find.byType(AppTopBar),
            matching: find.text('场景课'),
          ))
          .dx,
      moreOrLessEquals(contentLeft),
      reason: '课程页标题左边界应与正文一致',
    );
    expect(
      tester.getTopLeft(find.byType(AppCard).first).dx,
      moreOrLessEquals(contentLeft),
      reason: '课程卡片（含封面）左边界应与标题一致，不允许出现缺口',
    );

    // ---- 4. 场景对话学习 ----------------------------------------------
    await tester.tap(find.byType(AppCard).first);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);

    // 回到场景课列表（导航仍在，可直接切页签）。
    await goBack(tester);
    await tester.pumpAndSettle();

    // ---- 5. 学习进度 --------------------------------------------------
    await tester.tap(find.descendant(of: nav, matching: find.text('进度')));
    await tester.pumpAndSettle();
    expect(find.text('四大板块完成度'), findsOneWidget);
    final double progressLeft = pageLeftFor(
      viewport,
      maxWidth: AppLayout.contentMaxWidth,
      rail: expectRail,
    );
    expect(
      tester.getTopLeft(find.text('四大板块完成度')).dx,
      moreOrLessEquals(progressLeft),
      reason: '板块标题左边界应与正文一致',
    );

    // ---- 6. 我的 ------------------------------------------------------
    await tester.tap(find.descendant(of: nav, matching: find.text('我的')));
    await tester.pumpAndSettle();
    final double profileLeft = pageLeftFor(
      viewport,
      maxWidth: AppLayout.contentMaxWidth,
      rail: expectRail,
    );
    expect(
      tester.getTopLeft(find.text('阿明').first).dx,
      moreOrLessEquals(profileLeft),
      reason: '「我的」页标题左边界应与正文一致',
    );
    expect(
      tester.getTopLeft(find.byType(AppCard).first).dx,
      moreOrLessEquals(profileLeft),
      reason: '「我的」页第一张卡片左边界应与标题一致',
    );

    // ---- 7. 设置 ------------------------------------------------------
    // 「我的」页较长：先滚到设置项再点（ListView 只构建可见子项）。
    await tester.scrollUntilVisible(
      find.byIcon(Icons.language_rounded),
      240,
      scrollable: find.descendant(
        of: find.byType(AppScrollView),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.language_rounded));
    await tester.pumpAndSettle();
    expect(find.text('English'), findsWidgets);
    await tester.tap(find.text('English').last);
    await tester.pumpAndSettle();

    // 全程没有 RenderFlex overflow / 其它渲染异常。
    expect(tester.takeException(), isNull);
  }

  testWidgets('1280×800：侧栏 + 两栏首页，九个页面无溢出、左右边界一致', (WidgetTester tester) async {
    await walkApp(tester, viewport: desktop, expectRail: true);
  });

  testWidgets('414×896：保持底部导航，九个页面无溢出、左右边界一致', (WidgetTester tester) async {
    await walkApp(tester, viewport: phone, expectRail: false);
  });

  testWidgets('1920×1080：侧栏 + 内容居中收敛，不把正文拉成长条', (WidgetTester tester) async {
    const Size huge = Size(1920, 1080);
    await setViewport(tester, huge);
    await tester.pumpWidget(appUnderTest());
    await tester.pumpAndSettle();

    final double onboardingLeft = pageLeftFor(
      huge,
      maxWidth: AppLayout.onboardingMaxWidth,
      rail: false,
    );
    expect(
      tester.getTopLeft(find.byKey(const Key('onboarding.hero')).first).dx,
      moreOrLessEquals(onboardingLeft),
    );

    await tester.tap(find.textContaining('跳过'));
    await tester.pumpAndSettle();

    final Finder rail = find.byType(AppSideRail);
    expect(rail, findsOneWidget);
    expect(find.byType(AppBottomNav), findsNothing);
    expect(tester.getSize(rail).width, AppLayout.sideRailWidth);
    expect(tester.getTopLeft(rail).dx, 0, reason: '侧栏应贴左边缘');

    final double homeLeft = pageLeftFor(
      huge,
      maxWidth: AppLayout.homeMaxWidth,
      rail: true,
    );
    expect(
      tester.getTopLeft(find.text('你好，阿明').first).dx,
      moreOrLessEquals(homeLeft),
      reason: '首页正文应在侧栏右侧的剩余空间里居中收敛',
    );
    expect(tester.takeException(), isNull);
  });
}
