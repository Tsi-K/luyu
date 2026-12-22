import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/app.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/core/app_language.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/design/tokens.dart';
import 'package:lvyu/design/widgets/app_chrome.dart';
import 'package:lvyu/design/widgets/app_side_rail.dart';
import 'package:lvyu/features/home/home_page.dart';
import 'package:lvyu/features/profile/profile_page.dart';
import 'package:lvyu/features/settings/settings_page.dart';
import 'package:lvyu/features/shell/app_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _account =
    '{"name":"阿明","city":"吉隆坡","level":"A1","createdAt":"2026-01-01T00:00:00.000"}';

Future<void> _pumpDesktop(
  WidgetTester tester, {
  Size size = const Size(1280, 900),
}) async {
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
  testWidgets('侧栏收起与展开经过中间宽度过渡，而不是瞬间跳变', (
    WidgetTester tester,
  ) async {
    await _pumpDesktop(tester);
    final Finder rail = find.byType(AppSideRail);
    await tester.tap(find.byKey(const Key('sideRail.toggle')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 45));
    final double midCollapse = tester.getSize(rail).width;
    expect(midCollapse, lessThan(AppLayout.sideRailWidth));
    expect(midCollapse, greaterThan(AppLayout.sideRailCollapsedWidth));
    await tester.pumpAndSettle();
    expect(tester.getSize(rail).width,
        closeTo(AppLayout.sideRailCollapsedWidth, 0.01));

    await tester.tap(find.byKey(const Key('sideRail.toggle')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 45));
    final double midExpand = tester.getSize(rail).width;
    expect(midExpand, greaterThan(AppLayout.sideRailCollapsedWidth));
    expect(midExpand, lessThan(AppLayout.sideRailWidth));
    await tester.pumpAndSettle();
    expect(tester.getSize(rail).width,
        closeTo(AppLayout.sideRailWidth, 0.01));
    expect(tester.takeException(), isNull);
  });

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
    final Finder railLabel = find.text('学习空间');
    final TextStyle mergedLabelStyle = DefaultTextStyle.of(
      tester.element(railLabel),
    ).style.merge(tester.widget<Text>(railLabel).style);
    expect(
      mergedLabelStyle.decoration,
      isNot(TextDecoration.underline),
      reason: '侧栏分组标题不应继承 Flutter 缺失 Material 祖先的红黄双下划线',
    );
    expect(mergedLabelStyle.decorationStyle, isNot(TextDecorationStyle.double));
    expect(
      Theme.of(tester.element(rail)).focusColor,
      Colors.transparent,
      reason: '按住 Ctrl / Alt 进入键盘高亮模式时不能叠出默认白色焦点块',
    );
    final List<InkWell> railInkWells = tester
        .widgetList<InkWell>(
          find.descendant(of: rail, matching: find.byType(InkWell)),
        )
        .toList(growable: false);
    final List<InkWell> explicitFocus = railInkWells
        .where((InkWell ink) => ink.focusColor != null)
        .toList(growable: false);
    expect(explicitFocus.length, greaterThanOrEqualTo(4));
    for (final InkWell ink in explicitFocus) {
      expect(ink.focusColor, Colors.transparent);
    }
    expect(find.byTooltip('收起侧栏'), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const Key('sideRail.toggle'))).width,
      lessThanOrEqualTo(34),
      reason: '收起按钮保持小号低存在感，不占一个显眼的大方框',
    );
    expect(
      tester.getSize(find.byKey(const Key('sideRail.toggle'))).height,
      lessThanOrEqualTo(34),
    );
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

  testWidgets('进入设置等二级页面后侧栏常驻，返回按钮可见可点且不被阿游遮挡', (
    WidgetTester tester,
  ) async {
    await _pumpDesktop(tester);
    final Finder rail = find.byType(AppSideRail);
    await tester.tap(find.descendant(of: rail, matching: find.text('我的')));
    await tester.pumpAndSettle();
    expect(find.byType(ProfilePage), findsOneWidget);
    await tester.tap(find.byKey(const Key('profile.settingsAction')));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    expect(rail, findsOneWidget, reason: '设置作为二级页面推入后，宽屏侧栏仍保留');
    expect(tester.getSize(rail).width, closeTo(AppLayout.sideRailWidth, 0.01));
    expect(tester.getTopLeft(rail).dx, 0);
    expect(
      tester.getTopLeft(find.byType(AppTopBar)).dx,
      closeTo(AppLayout.sideRailWidth, 0.01),
      reason: '设置页正文顶栏从侧栏右侧开始，不被侧栏覆盖',
    );
    expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
    expect(find.byTooltip('返回'), findsOneWidget);

    // 在二级页里收起侧栏：仍在当前设置页，不重置路由；顶栏随正文左移。
    await tester.tap(find.byKey(const Key('sideRail.toggle')));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    expect(
      tester.getSize(rail).width,
      closeTo(AppLayout.sideRailCollapsedWidth, 0.01),
    );
    expect(
      tester.getTopLeft(find.byType(AppTopBar)).dx,
      closeTo(AppLayout.sideRailCollapsedWidth, 0.01),
    );
    expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
    await tester.tap(find.byKey(const Key('sideRail.toggle')));
    await tester.pumpAndSettle();

    // 切换语言与特大字号后，顶栏/返回按钮仍在；代码里返回键不依赖 canPop。
    final SettingsController settings =
        AppScope.of(tester.element(find.byType(SettingsPage))).settings;
    settings.setLanguage(AppLanguage.en);
    settings.setTextScale(AppTextScales.xlarge);
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
    expect(find.byTooltip('Back'), findsOneWidget);

    // 把阿游浮标拖到最左上：二级页头部安全区会把它拦在顶栏下方，
    // 避免“返回按钮偶尔消失”其实是浮窗压住了左上角。
    final Finder dock = find.byKey(const ValueKey<String>('ayou.dock'));
    expect(dock, findsOneWidget);
    await tester.drag(dock, const Offset(-5000, -5000));
    await tester.pumpAndSettle();
    final Rect header = tester.getRect(find.byType(AppTopBar));
    final Rect dockRect = tester.getRect(dock);
    expect(
      dockRect.top,
      greaterThanOrEqualTo(header.bottom),
      reason: '二级页阿游浮标不能遮挡顶栏返回按钮',
    );
    expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
    expect(tester.takeException(), isNull);

    // 返回按钮真实可点：回到进入设置前的「我的」。
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsNothing);
    expect(find.byType(ProfilePage), findsOneWidget);
    expect(rail, findsOneWidget);

    // 再从设置页点侧栏「Home」：回到主框架首页，而不是在设置上叠新页。
    await tester.tap(find.byKey(const Key('profile.settingsAction')));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    await tester.tap(find.descendant(of: rail, matching: find.text('Home')));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsNothing);
    expect(rail, findsOneWidget);
    final IndexedStack stack = tester.widget<IndexedStack>(
      find.descendant(
        of: find.byType(AppShell),
        matching: find.byType(IndexedStack),
      ),
    );
    expect(stack.index, 0, reason: '侧栏点首页应切回主框架第 0 个标签');
    expect(tester.takeException(), isNull);
  });

  testWidgets('宽屏首页头像直接切换到侧栏「我的」标签，不推入新路由', (
    WidgetTester tester,
  ) async {
    await _pumpDesktop(tester);
    final Finder rail = find.byType(AppSideRail);
    final Finder avatar = find.byKey(const ValueKey<String>('home.avatar'));
    final Finder stackFinder = find.descendant(
      of: find.byType(AppShell),
      matching: find.byType(IndexedStack),
    );
    expect(avatar, findsOneWidget);
    expect(tester.widget<IndexedStack>(stackFinder).index, 0);
    await tester.tap(avatar);
    await tester.pumpAndSettle();
    expect(find.byType(ProfilePage), findsOneWidget);
    expect(
      tester.widget<IndexedStack>(stackFinder).index,
      4,
      reason: '头像应切换到主框架「我的」标签',
    );
    expect(find.byIcon(Icons.arrow_back_rounded), findsNothing,
        reason: '一级标签由常驻侧栏导航，不出现二级返回箭头');
    expect(
      tester.state<NavigatorState>(find.byType(Navigator)).canPop(),
      isFalse,
      reason: '不再推入独立页面，避免出现返回路径不一致',
    );
    expect(rail, findsOneWidget);

    // 侧栏点首页即可切回；头像入口与侧栏标签行为完全一致。
    await tester.tap(find.descendant(of: rail, matching: find.text('首页')));
    await tester.pumpAndSettle();
    expect(tester.widget<IndexedStack>(stackFinder).index, 0);
    expect(avatar, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('手机首页头像切换到「我的」底部标签，可回首页且不压入路由', (
    WidgetTester tester,
  ) async {
    await _pumpDesktop(tester, size: const Size(414, 896));
    final Finder avatar = find.byKey(const ValueKey<String>('home.avatar'));
    final Finder stackFinder = find.descendant(
      of: find.byType(AppShell),
      matching: find.byType(IndexedStack),
    );
    expect(avatar, findsOneWidget);
    await tester.tap(avatar);
    await tester.pumpAndSettle();
    expect(find.byType(ProfilePage), findsOneWidget);
    expect(tester.widget<IndexedStack>(stackFinder).index, 4);
    expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);
    expect(
      tester.state<NavigatorState>(find.byType(Navigator)).canPop(),
      isFalse,
    );
    final Finder bottomNav = find.byType(AppBottomNav);
    expect(bottomNav, findsOneWidget);
    await tester.tap(find.descendant(of: bottomNav, matching: find.text('首页')));
    await tester.pumpAndSettle();
    expect(tester.widget<IndexedStack>(stackFinder).index, 0);
    expect(avatar, findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
