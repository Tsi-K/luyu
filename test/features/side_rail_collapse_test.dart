import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/app.dart';
import 'package:luyu/content/content_repository.dart';
import 'package:luyu/core/app_language.dart';
import 'package:luyu/core/app_scope.dart';
import 'package:luyu/design/tokens.dart';
import 'package:luyu/design/widgets/app_chrome.dart';
import 'package:luyu/design/widgets/app_side_rail.dart';
import 'package:luyu/features/home/home_page.dart';
import 'package:luyu/features/profile/profile_page.dart';
import 'package:luyu/features/settings/settings_page.dart';
import 'package:luyu/features/shell/app_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _account =
    '{"name":"阿明","city":"吉隆坡","level":"A1","createdAt":"2026-01-01T00:00:00.000"}';

Future<void> _pumpDesktop(
  WidgetTester tester, {
  Size size = const Size(1280, 900),
}) async {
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

  testWidgets('宽屏首页头像进入独立「我的」页带返回键，可逐级返回首页', (
    WidgetTester tester,
  ) async {
    await _pumpDesktop(tester);
    final Finder rail = find.byType(AppSideRail);
    final Finder avatar = find.byKey(const ValueKey<String>('home.avatar'));
    expect(avatar, findsOneWidget);
    await tester.tap(avatar);
    await tester.pumpAndSettle();
    expect(find.byType(ProfilePage), findsOneWidget);
    expect(
      find.byIcon(Icons.arrow_back_rounded),
      findsOneWidget,
      reason: '独立推入的「我的」页不能沿用主框架 embedded 的隐藏返回设置',
    );
    expect(find.byTooltip('返回'), findsOneWidget);
    expect(rail, findsOneWidget);

    // 从首页头像进入的「我的」再进设置，设置返回应回到带返回键的「我的」。
    await tester.tap(find.byKey(const Key('profile.settingsAction')));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsNothing);
    expect(find.byType(ProfilePage), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(ProfilePage), findsNothing);
    expect(avatar, findsOneWidget);
    expect(rail, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('手机首页头像进入独立「我的」页有返回键且能返回首页', (
    WidgetTester tester,
  ) async {
    await _pumpDesktop(tester, size: const Size(414, 896));
    final Finder avatar = find.byKey(const ValueKey<String>('home.avatar'));
    expect(avatar, findsOneWidget);
    await tester.tap(avatar);
    await tester.pumpAndSettle();
    expect(find.byType(ProfilePage), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
    expect(find.byTooltip('返回'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(ProfilePage), findsNothing);
    expect(avatar, findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
