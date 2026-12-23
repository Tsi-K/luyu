import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/app.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/core/json_store.dart';
import 'package:lvyu/core/router.dart';
import 'package:lvyu/design/widgets/app_side_rail.dart';
import 'package:lvyu/design/widgets/app_chrome.dart';
import 'package:lvyu/features/academy/academy_controller.dart';
import 'package:lvyu/features/assistant/ayou_assistant_controller.dart';
import 'package:lvyu/features/assistant/ayou_assistant_scope.dart';
import 'package:lvyu/features/assistant/ayou_float_badge.dart';
import 'package:lvyu/features/home/home_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _account =
    '{"name":"阿明","city":"吉隆坡","level":"A1","roleId":"guide",'
    '"createdAt":"2026-01-01T00:00:00.000"}';

Future<BuildContext> _pump(
  WidgetTester tester, {
  required Size size,
  FakeViewPadding padding = FakeViewPadding.zero,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    'lvyu.account.v1': _account,
    'lvyu.onboarded.v1': true,
      'lvyu.guide.home.v1.seen': true,
  });
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.view.padding = padding;
  tester.view.viewPadding = padding;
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
  return tester.element(find.byType(HomePage, skipOffstage: false));
}

const ValueKey<String> _dockKey = ValueKey<String>('ayou.dock');

void main() {
  testWidgets('桌面默认：浮标停左下角小字上方、不压侧栏底部提示/标语，高亮默认关闭', (
    WidgetTester tester,
  ) async {
    await _pump(tester, size: const Size(1280, 800));
    final Finder dock = find.byKey(_dockKey);
    expect(dock, findsOneWidget);
    final Rect dockRect = tester.getRect(dock);
    expect(dockRect.left, moreOrLessEquals(8, epsilon: 0.6));
    // v0.9.16 的 100% 标准体量就是 76.8×88.8（比旧版标准整体放大20%），仍停在左下角小字上方。
    expect(dockRect.top, moreOrLessEquals(589.2, epsilon: 0.6));
    expect(dockRect.size.width, moreOrLessEquals(76.8, epsilon: 0.5));
    expect(dockRect.size.height, moreOrLessEquals(88.8, epsilon: 0.5));

    final Rect railRect = tester.getRect(find.byType(AppSideRail));
    expect(dockRect.right, lessThanOrEqualTo(railRect.right - 8),
        reason: '默认浮标留在 232px 侧栏的左下方，不进入正文内容区');
    final Rect noteRect = tester.getRect(
      find.byKey(const ValueKey<String>('sideRail.note')),
    );
    final Rect taglineRect = tester.getRect(
      find.byKey(const ValueKey<String>('sideRail.tagline')),
    );
    expect(dockRect.bottom, lessThanOrEqualTo(noteRect.top - 8),
        reason: '默认浮标必须在左下角提示条/小字上方，不能遮挡');
    expect(dockRect.bottom, lessThanOrEqualTo(taglineRect.top - 8),
        reason: '默认浮标不能遮挡左下角标语');

    final AyouAssistantController controller =
        AyouAssistantScope.read(tester.element(dock))!;
    expect(controller.floatHighlight, isFalse);
    final AyouFloatBadge badge = tester.widget<AyouFloatBadge>(
      find.byKey(const ValueKey<String>('ayou.floatBadge')),
    );
    expect(badge.highlight, isFalse);
    expect(badge.scale, 1.0);
    expect(badge.opacity, 1.0);

    // 默认位置不写回学院存档：仍是“从未定位”的空值，后续默认可继续演进。
    final BuildContext home = tester.element(find.byType(HomePage));
    expect(home.academy.mascotDx, isNull);
    expect(home.academy.mascotDy, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('手机默认：浮标在底栏上方 12px、停在左侧；安全区与字号缩放后不越界', (
    WidgetTester tester,
  ) async {
    await _pump(tester, size: const Size(414, 896));
    final Finder dock = find.byKey(_dockKey);
    final Finder nav = find.byType(AppBottomNav);
    expect(find.byType(AppBottomNav), findsOneWidget);
    Rect dockRect = tester.getRect(dock);
    final Rect navRect = tester.getRect(nav);
    expect(dockRect.left, moreOrLessEquals(8, epsilon: 0.6));
    expect(dockRect.right, moreOrLessEquals(84.8, epsilon: 0.6));
    expect(dockRect.bottom, lessThanOrEqualTo(navRect.top - 11.5),
        reason: '手机默认浮标应位于底栏上方并留 12px 间距');

    final AyouAssistantController controller =
        AyouAssistantScope.read(tester.element(dock))!;
    controller.setFloatScale(1.25);
    await tester.pumpAndSettle();
    dockRect = tester.getRect(dock);
    expect(dockRect.width, moreOrLessEquals(96, epsilon: 0.6));
    expect(dockRect.height, moreOrLessEquals(111, epsilon: 0.6));
    expect(dockRect.left, moreOrLessEquals(8, epsilon: 0.6));
    expect(dockRect.right, moreOrLessEquals(104, epsilon: 0.6));
    expect(dockRect.bottom, lessThanOrEqualTo(navRect.top - 11.5),
        reason: '放大到 125%（实际体量为旧版150%）后仍保持底栏上方 12px');

    // 再模拟底部手势安全区：浮标底边仍高于底栏顶 12px。
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await _pump(
      tester,
      size: const Size(390, 844),
      padding: const FakeViewPadding(bottom: 34),
    );
    final Rect safeDock = tester.getRect(find.byKey(_dockKey));
    final Rect safeNav = tester.getRect(find.byType(AppBottomNav));
    expect(safeDock.left, moreOrLessEquals(8, epsilon: 0.6));
    expect(safeDock.right, moreOrLessEquals(84.8, epsilon: 0.6));
    expect(safeDock.bottom, lessThanOrEqualTo(safeNav.top - 11.5));
    expect(tester.takeException(), isNull);
  });

  testWidgets('宽屏最窄 900×700 时，默认浮标仍在左下角小字上方安全区', (
    WidgetTester tester,
  ) async {
    await _pump(tester, size: const Size(900, 700));
    final Rect rail = tester.getRect(find.byType(AppSideRail));
    final Rect dock = tester.getRect(find.byKey(_dockKey));
    expect(dock.left, moreOrLessEquals(8, epsilon: 0.6));
    expect(dock.right, moreOrLessEquals(84.8, epsilon: 0.6));
    expect(dock.right, lessThanOrEqualTo(rail.right - 8));
    final Rect noteRect = tester.getRect(
      find.byKey(const ValueKey<String>('sideRail.note')),
    );
    final Rect taglineRect = tester.getRect(
      find.byKey(const ValueKey<String>('sideRail.tagline')),
    );
    expect(dock.bottom, lessThanOrEqualTo(noteRect.top - 8));
    expect(dock.bottom, lessThanOrEqualTo(taglineRect.top - 8));
    expect(tester.takeException(), isNull);
  });

  testWidgets('宽屏二级页（设置/课程目录等）默认同样在侧栏小字上方，不因 push 掉回底部', (
    WidgetTester tester,
  ) async {
    await _pump(tester, size: const Size(1280, 800));
    final BuildContext home = tester.element(find.byType(HomePage));
    Routes.openSettings(home);
    await tester.pumpAndSettle();
    expect(find.byType(AppSideRail), findsOneWidget, reason: '二级页仍显示常驻侧栏');
    final Rect dock = tester.getRect(find.byKey(_dockKey));
    final Rect note = tester.getRect(
      find.byKey(const ValueKey<String>('sideRail.note')),
    );
    final Rect tagline = tester.getRect(
      find.byKey(const ValueKey<String>('sideRail.tagline')),
    );
    expect(dock.left, moreOrLessEquals(8, epsilon: 0.6));
    expect(dock.bottom, lessThanOrEqualTo(note.top - 8),
        reason: '二级页默认阿游不能盖住「今天也练一句」提示');
    expect(dock.bottom, lessThanOrEqualTo(tagline.top - 8),
        reason: '二级页默认阿游不能盖住左下角标语');
    expect(tester.takeException(), isNull);
  });

  test('学院存档只接受成对有效坐标，缺失/损坏一边回退默认', () async {
    final AcademyController partial = AcademyController(
      store: MemoryJsonStore('{"mascotDx":0.25}'),
    );
    await partial.load();
    expect(partial.mascotDx, isNull);
    expect(partial.mascotDy, isNull);
    partial.dispose();

    final AcademyController broken = AcademyController(
      store: MemoryJsonStore('{"mascotDx":"left","mascotDy":0.4}'),
    );
    await broken.load();
    expect(broken.mascotDx, isNull);
    expect(broken.mascotDy, isNull);
    broken.dispose();

    final AcademyController valid = AcademyController(
      store: MemoryJsonStore('{"mascotDx":0.3,"mascotDy":0.6}'),
    );
    await valid.load();
    expect(valid.mascotDx, 0.3);
    expect(valid.mascotDy, 0.6);
    valid.dispose();
  });
}
