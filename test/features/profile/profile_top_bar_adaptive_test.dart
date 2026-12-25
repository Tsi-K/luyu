import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/app.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/core/update_availability.dart';
import 'package:lvyu/core/update_checker.dart';
import 'package:lvyu/design/widgets/app_chrome.dart';
import 'package:lvyu/design/widgets/app_side_rail.dart';
import 'package:lvyu/features/profile/profile_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// v0.9.14：顶栏工具条不再按宽度断点预先收起，而是用「姓名实际占用的宽度」
/// 与「扣掉姓名后真正可用的空间」动态决定显示多少枚快捷入口。
const List<String> _optionalSlots = <String>[
  'appearance',
  'language',
  'goal',
  'update',
];

ValueKey<String> _keyOf(String slot) => ValueKey<String>('profile.quick.$slot');

class _UpToDateChecker extends UpdateChecker {
  @override
  Future<ReleaseInfo?> latest() async => null;
}

String _accountJson(String name) => jsonEncode(<String, Object?>{
      'name': name,
      'city': '吉隆坡',
      'level': 'A1',
      'roleId': 'guide',
      'createdAt': '2026-01-01T00:00:00.000',
    });

Future<UpdateAvailabilityController> _pumpProfile(
  WidgetTester tester, {
  required Size size,
  required String name,
  Map<String, Object> extraSeed = const <String, Object>{},
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues(<String, Object>{
    'lvyu.account.v1': _accountJson(name),
    'lvyu.onboarded.v1': true,
    'lvyu.guide.home.v1.seen': true,
    'lvyu.upgrade.lastAnnouncedVersion.v1': '0.10.2',
    ...extraSeed,
  });
  final UpdateAvailabilityController availability =
      UpdateAvailabilityController(checker: _UpToDateChecker());
  addTearDown(availability.dispose);
  await tester.pumpWidget(
    LvyuApp(
      askProfile: false,
      updateAvailability: availability,
      repository: ContentRepository(
        loader: (String path) async => File(path).readAsStringSync(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  if (size.width >= 900) {
    expect(find.byType(AppSideRail), findsOneWidget);
    // 直接激活侧栏「我的」项的回调，避免受其他全局浮层遮挡的干扰。
    final InkWell profileItem = tester.widget<InkWell>(
      find.byKey(const ValueKey<String>('sideRail.item.4')),
    );
    profileItem.onTap!();
  } else {
    await tester.tap(
      find.descendant(
        of: find.byType(AppBottomNav),
        matching: find.text('我的'),
      ),
    );
  }
  await tester.pumpAndSettle();
  expect(find.byType(ProfilePage), findsOneWidget);
  return availability;
}

List<String> _visibleOptionalSlots(WidgetTester tester) {
  return <String>[
    for (final String slot in _optionalSlots)
      if (find.byKey(_keyOf(slot)).evaluate().isNotEmpty) slot,
  ];
}

/// 与顶栏同一套几何规则（仅用于独立核对实际渲染结果）：
/// 手机内容宽 = 视口 - 左右各 20；工具条内最左 4px + 每枚 46px +
/// 分隔线 11px + 齿轮 46px。
int _expectedVisibleCount({
  required double viewportWidth,
  required double measuredTitleWidth,
}) {
  const double leading = 4;
  const double stamp = 46;
  const double divider = 11;
  const double gap = 8;
  // v0.9.15：手机紧凑密度下顶栏左右内边距 16（原 20），桌面保持 20。
  final double innerWidth = viewportWidth - (viewportWidth < 600 ? 32 : 40);
  final double available = innerWidth - measuredTitleWidth.ceilToDouble() - gap;
  if (available >= leading + stamp * 4 + divider + stamp) {
    return 4;
  }
  for (int k = 2; k >= 0; k--) {
    final double needed = leading + stamp * k + stamp + divider + stamp;
    if (available >= needed) {
      return k;
    }
  }
  return -1;
}

/// 断言当前顶栏布局符合动态测量规则，并且不遮挡姓名。
void _expectFitsName(
  WidgetTester tester, {
  required Size size,
  int? expectedCount,
}) {
  final Finder titleFinder =
      find.byKey(const ValueKey<String>('appTopBar.title'));
  expect(titleFinder, findsOneWidget);
  final RenderParagraph title =
      tester.renderObject<RenderParagraph>(titleFinder);
  expect(title.didExceedMaxLines, isFalse, reason: '姓名必须完整显示，不被工具条挤成省略号');
  final Rect titleRect = tester.getRect(titleFinder);
  final int count = expectedCount ??
      _expectedVisibleCount(
        viewportWidth: size.width,
        measuredTitleWidth: titleRect.width,
      );
  final List<String> visible = _visibleOptionalSlots(tester);
  expect(
    visible,
    _optionalSlots.take(count < 0 ? 0 : count).toList(),
    reason: '可见入口必须是从高优先级开始能放下的前缀',
  );
  final bool hasMore = find
      .byKey(const ValueKey<String>('profile.quick.more'))
      .evaluate()
      .isNotEmpty;
  expect(hasMore, count >= 0 && count < 4,
      reason: '只有没全部放下时才出现「更多」；至少能放下一枚时由更多收纳其余入口');
  expect(find.byKey(const Key('profile.settingsAction')), findsOneWidget,
      reason: '齿轮锚点始终保留');
  expect(find.byKey(const ValueKey<String>('profile.quick.divider')),
      findsOneWidget);
  final List<Rect> actionRects = <Rect>[
    for (final String slot in _optionalSlots)
      if (visible.contains(slot)) tester.getRect(find.byKey(_keyOf(slot))),
    if (hasMore)
      tester.getRect(find.byKey(const ValueKey<String>('profile.quick.more'))),
    tester.getRect(find.byKey(const Key('profile.settingsAction'))),
  ];
  final double firstActionLeft = actionRects
      .map((Rect rect) => rect.left)
      .reduce((double a, double b) => a < b ? a : b);
  expect(
    firstActionLeft,
    greaterThanOrEqualTo(titleRect.right + 4),
    reason: '第一个动作必须完全位于姓名右侧，不重叠、不遮挡',
  );
  final Rect gear =
      tester.getRect(find.byKey(const Key('profile.settingsAction')));
  expect(gear.right, lessThanOrEqualTo(size.width), reason: '齿轮不越出屏幕，顶栏无横向溢出');
  expect(find.byType(AppTopBar), findsOneWidget);
}

void main() {
  testWidgets('900 宽侧栏桌面：空间充足，四枚快捷入口 + 分隔线 + 齿轮全部显示', (
    WidgetTester tester,
  ) async {
    await _pumpProfile(
      tester,
      size: const Size(900, 700),
      name: '阿明',
    );
    expect(find.byType(AppSideRail), findsOneWidget);
    expect(_visibleOptionalSlots(tester), _optionalSlots);
    expect(
        find.byKey(const ValueKey<String>('profile.quick.more')), findsNothing);
    for (final String slot in _optionalSlots) {
      expect(find.byKey(_keyOf(slot)), findsOneWidget, reason: slot);
    }
    expect(find.byKey(const Key('profile.settingsAction')), findsOneWidget);
    final RenderParagraph title = tester.renderObject<RenderParagraph>(
      find.byKey(const ValueKey<String>('appTopBar.title')),
    );
    expect(title.didExceedMaxLines, isFalse);
    expect(tester.takeException(), isNull);
  });

  for (final (String label, Size size, List<String> expectedVisible)
      in <(String, Size, List<String>)>[
    (
      '320×640 极窄屏',
      const Size(320, 640),
      _optionalSlots,
    ),
    ('360×640 手机', const Size(360, 640), _optionalSlots),
    ('390×844 手机', const Size(390, 844), _optionalSlots),
  ]) {
    testWidgets('$label：短姓名按实际空间能放多少放多少，不遮挡姓名', (
      WidgetTester tester,
    ) async {
      await _pumpProfile(tester, size: size, name: '阿明');
      final List<String> visible = _visibleOptionalSlots(tester);
      expect(visible, expectedVisible);
      final bool hasMore = find
          .byKey(const ValueKey<String>('profile.quick.more'))
          .evaluate()
          .isNotEmpty;
      expect(hasMore, expectedVisible.length < 4);
      _expectFitsName(tester,
          size: size, expectedCount: expectedVisible.length);
      if (expectedVisible.length == 4) {
        expect(find.byKey(const ValueKey<String>('profile.quick.goal')),
            findsOneWidget,
            reason: '$label 紧凑密度下短姓名放得下学习目标，不再按 900 断点预先收起');
        expect(find.byKey(const ValueKey<String>('profile.quick.update')),
            findsOneWidget);
      } else {
        expect(find.byKey(const ValueKey<String>('profile.quick.more')),
            findsOneWidget,
            reason: '放不下全部四枚时由更多收纳学习目标与更新');
      }
      expect(tester.takeException(), isNull);
    });
  }

  for (final (String name, int expectedCount) in <(String, int)>[
    ('阿明', 4),
    // 紧凑密度：6 字姓名仍放得下全部四枚；8 字放得下外观 + 语言。
    ('阿明阿明阿明', 4),
    // v0.9.15 紧凑密度：顶栏边距 20→16、姓名 17→16，8 字姓名也能放下外观+语言两枚。
    ('阿明阿明阿明阿明', 2),
    ('阿明阿明阿明阿明阿明阿明', 0),
  ]) {
    testWidgets(
      '同一 390 宽视口动态测量：姓名「$name」(${name.length} 字) 实际露出 $expectedCount 枚快捷入口，其余收进更多',
      (WidgetTester tester) async {
        const Size size = Size(390, 844);
        await _pumpProfile(tester, size: size, name: name);
        _expectFitsName(tester, size: size, expectedCount: expectedCount);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('同一姓名与 360 宽：标准字号露出外观+语言+更多，特大字号进一步只留外观+更多', (
    WidgetTester tester,
  ) async {
    const Size size = Size(360, 640);
    const String name = '阿明阿明阿明';
    // 标准字号：6 个字约占 110px，仍能放下两枚入口 + 更多 + 齿轮。
    await _pumpProfile(tester, size: size, name: name);
    expect(_visibleOptionalSlots(tester), <String>['appearance', 'language']);
    _expectFitsName(tester, size: size, expectedCount: 2);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();

    // 特大字号（1.25×）：同一姓名变宽，语言也收进更多，但不把姓名挤成省略号。
    await _pumpProfile(
      tester,
      size: size,
      name: name,
      extraSeed: const <String, Object>{
        'lvyu.settings.v1': '{"textScale":1.25}',
      },
    );
    expect(_visibleOptionalSlots(tester), <String>['appearance']);
    _expectFitsName(tester, size: size, expectedCount: 1);
    final SemanticsNode more = tester
        .getSemantics(find.byKey(const ValueKey<String>('profile.quick.more')));
    expect(more.hint, contains('语言、学习目标、检查更新'),
        reason: '被收起的语言、目标与更新都在更多的读屏提示里说明');
    expect(tester.takeException(), isNull);
  });
}
