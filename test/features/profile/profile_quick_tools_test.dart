import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/app.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/core/app_language.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/core/background_update_manager.dart';
import 'package:lvyu/core/update_availability.dart';
import 'package:lvyu/core/update_checker.dart';
import 'package:lvyu/design/app_theme.dart';
import 'package:lvyu/design/tokens.dart';
import 'package:lvyu/design/widgets/app_chrome.dart';
import 'package:lvyu/design/widgets/app_empty_state.dart';
import 'package:lvyu/design/widgets/purpose_note.dart';
import 'package:lvyu/design/widgets/app_side_rail.dart';
import 'package:lvyu/design/widgets/keyboard_focus_region.dart';
import 'package:lvyu/design/widgets/typography_settings_panel.dart';
import 'package:lvyu/features/profile/profile_page.dart';
import 'package:lvyu/features/profile/profile_quick_tools.dart';
import 'package:lvyu/features/profile/update_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _accountJson = '{"name":"阿明","city":"吉隆坡","level":"A1",'
    '"roleId":"guide","createdAt":"2026-01-01T00:00:00.000"}';

final ValueKey<String> _kAppearance =
    const ValueKey<String>('profile.quick.appearance');
final ValueKey<String> _kLanguage =
    const ValueKey<String>('profile.quick.language');
final ValueKey<String> _kGoal = const ValueKey<String>('profile.quick.goal');
final ValueKey<String> _kUpdate =
    const ValueKey<String>('profile.quick.update');
final ValueKey<String> _kMore = const ValueKey<String>('profile.quick.more');
final ValueKey<String> _kDivider =
    const ValueKey<String>('profile.quick.divider');
final ValueKey<String> _kBar = const ValueKey<String>('profile.quick.bar');
final ValueKey<String> _kProgress =
    const ValueKey<String>('profile.quick.update.progress');
final ValueKey<String> _kBadge =
    const ValueKey<String>('profile.quick.update.badge');
const Key _kGear = Key('profile.settingsAction');

/// 可控的版本检查替身：记录调用次数并返回固定 Release。
class _FakeChecker extends UpdateChecker {
  _FakeChecker({this.release});

  final ReleaseInfo? release;
  int calls = 0;

  @override
  Future<ReleaseInfo?> latest() async {
    calls++;
    return release;
  }
}

/// 可控阶段变化的后台更新管理器替身：只驱动浮窗/工具条，不触网也不碰平台通道。
class _FakeUpdateManager extends BackgroundUpdateManager {
  _FakeUpdateManager(
      [BackgroundUpdateState initial = const BackgroundUpdateState()])
      : _state = initial;

  BackgroundUpdateState _state;
  int pauseCalls = 0;
  int resumeCalls = 0;
  int cancelCalls = 0;
  int retryCalls = 0;
  int installCalls = 0;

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
  Future<void> cancel() async => cancelCalls++;

  @override
  Future<void> retry() async => retryCalls++;

  @override
  Future<void> install() async => installCalls++;
}

BackgroundUpdateState _downloadState(
  BackgroundUpdatePhase phase, {
  int received = 38000,
  int total = 100000,
}) {
  return BackgroundUpdateState(
    phase: phase,
    version: '0.10.0',
    tag: 'v0.10.0',
    assetUrl: 'https://example.com/lvyu-android-0.10.0.apk',
    totalBytes: total,
    receivedBytes: received,
  );
}

ReleaseInfo _release(String version) => ReleaseInfo(
      tag: 'v$version',
      pageUrl: 'https://example.com/releases',
      notes: '更新说明',
      assets: const <String, String>{},
    );

void _seed(Map<String, Object> extra) {
  SharedPreferences.setMockInitialValues(<String, Object>{
    'lvyu.account.v1': _accountJson,
    'lvyu.onboarded.v1': true,
    'lvyu.upgrade.lastAnnouncedVersion.v1': '0.9.13',
    'lvyu.guide.coachmark.v1.seen': true,
    'lvyu.guide.home.v1.seen': true,
    ...extra,
  });
}

Widget _app({
  BackgroundUpdateManager? manager,
  UpdateAvailabilityController? availability,
}) {
  return LvyuApp(
    askProfile: false,
    updateManager: manager,
    updateAvailability: availability,
    repository: ContentRepository(
      loader: (String path) async => File(path).readAsStringSync(),
    ),
  );
}

Future<void> _openProfile(WidgetTester tester, Size size) async {
  final Finder nav = size.width >= AppLayout.sidebarBreakpoint
      ? find.byType(AppSideRail)
      : find.byType(AppBottomNav);
  await tester.tap(
    find.descendant(of: nav, matching: find.text('我的')).first,
  );
  await tester.pumpAndSettle();
}

Future<UpdateAvailabilityController> _pumpProfile(
  WidgetTester tester, {
  Size size = const Size(1280, 800),
  BackgroundUpdateManager? manager,
  UpdateAvailabilityController? availability,
  _FakeChecker? checker,
  Map<String, Object> extraSeed = const <String, Object>{},
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  _seed(extraSeed);
  final UpdateAvailabilityController avail = availability ??
      UpdateAvailabilityController(checker: checker ?? _FakeChecker());
  if (availability == null) {
    addTearDown(avail.dispose);
  }
  await tester.pumpWidget(_app(manager: manager, availability: avail));
  await tester.pumpAndSettle();
  await _openProfile(tester, size);
  await tester.pumpAndSettle();
  return avail;
}

void _expectHeatArea(WidgetTester tester, Key key, {String? reason}) {
  final Size size = tester.getSize(find.byKey(key));
  expect(size.width, inInclusiveRange(44, 48), reason: reason ?? '$key 热区宽');
  expect(size.height, inInclusiveRange(44, 48), reason: reason ?? '$key 热区高');
}

/// 读取一枚快捷邮票内部 36×36 圆角方块的底色与图标色。
(BoxDecoration, Color?) _stampColors(WidgetTester tester, Key key) {
  final Iterable<AnimatedContainer> containers =
      tester.widgetList<AnimatedContainer>(
    find.descendant(
        of: find.byKey(key), matching: find.byType(AnimatedContainer)),
  );
  final AnimatedContainer inner = containers.firstWhere(
    (AnimatedContainer c) => c.constraints?.maxWidth == 36,
  );
  final Icon icon = tester.widget<Icon>(
    find.descendant(of: find.byKey(key), matching: find.byType(Icon)).first,
  );
  return (inner.decoration! as BoxDecoration, icon.color);
}

ScrollableState _profileScroll(WidgetTester tester) {
  final Finder scrollables = find.descendant(
    of: find.byType(ProfilePage),
    matching: find.byType(Scrollable),
  );
  for (final Element element in scrollables.evaluate()) {
    final ScrollableState state =
        (element as StatefulElement).state as ScrollableState;
    if (state.position.axis == Axis.vertical &&
        state.position.maxScrollExtent > 20) {
      return state;
    }
  }
  throw StateError('未找到「我的」纵向滚动区域');
}

Future<void> _jumpProfileToBottom(WidgetTester tester) async {
  final ScrollableState scroll = _profileScroll(tester);
  double previousMax = -1;
  for (int round = 0; round < 12; round++) {
    final ScrollPosition position = scroll.position;
    position.jumpTo(position.maxScrollExtent);
    await tester.pumpAndSettle();
    if ((position.maxScrollExtent - previousMax).abs() < 0.5 &&
        (position.pixels - position.maxScrollExtent).abs() < 0.5) {
      return;
    }
    previousMax = position.maxScrollExtent;
  }
}

Widget _barHost({
  required SettingsController settings,
  required LearningController learning,
  required ProfileQuickBar bar,
}) {
  return AppScope(
    settings: settings,
    learning: learning,
    child: MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: Center(child: bar),
      ),
      builder: (BuildContext context, Widget? child) =>
          AppKeyboardFocusRegion(child: child ?? const SizedBox.shrink()),
    ),
  );
}

void main() {
  testWidgets('桌面宽屏：4 个快捷图标 + 分隔线 + 齿轮，46×46 热区且不铺满', (
    WidgetTester tester,
  ) async {
    await _pumpProfile(tester, size: const Size(1280, 800));
    for (final Key key in <Key>[
      _kAppearance,
      _kLanguage,
      _kGoal,
      _kUpdate,
      _kGear,
    ]) {
      expect(find.byKey(key), findsOneWidget, reason: '$key 应常驻桌面工具条');
      _expectHeatArea(tester, key);
    }
    expect(find.byKey(_kMore), findsNothing);
    expect(find.byKey(_kDivider), findsOneWidget);

    final Rect update = tester.getRect(find.byKey(_kUpdate));
    final Rect divider = tester.getRect(find.byKey(_kDivider));
    final Rect gear = tester.getRect(find.byKey(_kGear));
    expect(divider.left, greaterThanOrEqualTo(update.right));
    expect(divider.right, lessThanOrEqualTo(gear.left));
    final Rect bar = tester.getRect(find.byKey(_kBar));
    expect(bar.width, lessThan(280), reason: '工具条只占顶栏右侧一小簇，不铺满整行');
    expect(bar.width, lessThan(1280 * 0.3));

    expect(find.byTooltip('外观与主题'), findsOneWidget);
    expect(find.byTooltip('语言'), findsOneWidget);
    expect(find.byTooltip('学习目标'), findsOneWidget);
    expect(find.byTooltip('检查更新'), findsOneWidget);
    expect(find.byTooltip('设置'), findsOneWidget);
    // 齿轮是稳重的实心主色锚点，不参与彩色轮换。
    final (BoxDecoration gearStamp, Color? gearIcon) =
        _stampColors(tester, _kGear);
    final AppPalette palette = contextPalette(tester);
    expect(gearStamp.color, palette.primary);
    expect(gearIcon, palette.onPrimary);
    expect(tester.takeException(), isNull);
  });

  for (final Size size in const <Size>[Size(360, 640), Size(390, 844)]) {
    testWidgets(
      'Android ${size.width.toInt()}×${size.height.toInt()} 窄屏：常驻外观、语言、更新 + 齿轮，学习目标留桌面',
      (WidgetTester tester) async {
        await _pumpProfile(tester, size: size);
        for (final Key key in <Key>[
          _kAppearance,
          _kLanguage,
          _kUpdate,
          _kGear
        ]) {
          expect(find.byKey(key), findsOneWidget, reason: '$key 窄屏常驻');
          _expectHeatArea(tester, key);
        }
        expect(find.byKey(_kGoal), findsNothing, reason: '窄屏不常驻学习目标');
        expect(find.byKey(_kMore), findsNothing, reason: '360/390 标准字号不降级到更多');
        expect(find.byKey(_kDivider), findsOneWidget);
        final Rect bar = tester.getRect(find.byKey(_kBar));
        expect(bar.right, lessThanOrEqualTo(size.width));
        expect(bar.width, lessThan(230));
        expect(tester.takeException(), isNull, reason: '顶栏和工具条不溢出');
      },
    );
  }

  for (final (String label, Size size, String? settingsJson)
      in <(String, Size, String?)>[
    ('320 极窄屏', const Size(320, 640), null),
    ('360 大字号', const Size(360, 640), '{"textScale":1.12}'),
    ('390 特大字号', const Size(390, 844), '{"textScale":1.25}'),
  ]) {
    testWidgets('$label：降级为外观 + 更多 + 齿轮，不溢出', (
      WidgetTester tester,
    ) async {
      await _pumpProfile(
        tester,
        size: size,
        extraSeed: settingsJson == null
            ? const <String, Object>{}
            : <String, Object>{'lvyu.settings.v1': settingsJson},
      );
      for (final Key key in <Key>[_kAppearance, _kMore, _kGear]) {
        expect(find.byKey(key), findsOneWidget, reason: '$label：$key 应常驻');
        _expectHeatArea(tester, key);
      }
      expect(find.byKey(_kLanguage), findsNothing);
      expect(find.byKey(_kGoal), findsNothing);
      expect(find.byKey(_kUpdate), findsNothing);
      expect(find.byKey(_kDivider), findsOneWidget);
      final Rect bar = tester.getRect(find.byKey(_kBar));
      expect(bar.right, lessThanOrEqualTo(size.width));
      expect(tester.takeException(), isNull, reason: '$label 不溢出');
    });
  }

  testWidgets('更多面板（极窄 + 特大字号）：收纳语言 / 学习目标 / 更新，语言与目标可用', (
    WidgetTester tester,
  ) async {
    const Size size = Size(360, 640);
    await _pumpProfile(
      tester,
      size: size,
      extraSeed: const <String, Object>{
        'lvyu.settings.v1': '{"textScale":1.25}',
      },
    );
    await tester.tap(find.byKey(_kMore));
    await tester.pumpAndSettle();
    expect(
        find.byKey(const Key('profile.quick.more.language')), findsOneWidget);
    expect(find.byKey(const Key('profile.quick.more.goal')), findsOneWidget);
    expect(find.byKey(const Key('profile.quick.more.update')), findsOneWidget);

    // 更多 → 语言：打开现有三语选择并即时生效。
    await tester.tap(find.byKey(const Key('profile.quick.more.language')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile.language.option.en')), findsOneWidget);
    await tester.tap(find.byKey(const Key('profile.language.option.en')));
    await tester.pumpAndSettle();
    final BuildContext profileContext =
        tester.element(find.byType(ProfilePage));
    expect(AppScope.of(profileContext).settings.language, AppLanguage.en);
    expect(find.byTooltip('Appearance & theme'), findsOneWidget);

    // 更多 → 学习目标：直接打开现有每日目标选择面板（不再滚动高亮页面卡片）。
    await tester.tap(find.byKey(_kMore));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile.quick.more.goal')));
    await tester.pumpAndSettle();
    expect(find.text('Daily study goal'), findsOneWidget,
        reason: '更多面板的学习目标也复用现有目标选择面板');
    final Finder goal15 =
        find.byKey(const ValueKey<String>('profile.goalOption.15'));
    await tester.ensureVisible(goal15);
    await tester.pumpAndSettle();
    await tester.tap(goal15);
    await tester.pumpAndSettle();
    expect(AppScope.of(profileContext).settings.dailyGoalMinutes, 15);
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('15 min/day'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('外观面板：亮 / 暗 / 跟随系统即时生效，8 套主题色点预览可切换，可去字号与字体', (
    WidgetTester tester,
  ) async {
    const Size size = Size(390, 844);
    await _pumpProfile(tester, size: size);
    await tester.tap(find.byKey(_kAppearance));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile.appearanceScroll')), findsOneWidget);

    // 8 套配色（经典 4 + 汽水 4）都在同一面板里以色点卡片预览。
    for (final String id in <String>[
      'santai',
      'terracotta',
      'indigo',
      'rose',
      'mango',
      'telang',
      'pandan',
      'naga',
    ]) {
      expect(find.byKey(ValueKey<String>('theme.preset.$id')), findsOneWidget,
          reason: '外观面板应列出主题 $id');
    }

    final BuildContext profileContext =
        tester.element(find.byType(ProfilePage));
    final SettingsController settings = AppScope.of(profileContext).settings;
    final AppPalette classic = contextPalette(tester);
    final (BoxDecoration classicStamp, Color? classicIcon) =
        _stampColors(tester, _kAppearance);
    expect(classic.isFizz, isFalse);
    expect(classicIcon, classic.warning, reason: '手帖经典下外观用克制的暖金语义色');
    expect(classicStamp.color, isNot(equals(classic.surface)));

    // 明暗模式三选一：点选立即切换，面板保持打开。
    await tester.tap(find.byKey(const Key('profile.appearance.mode.dark')));
    await tester.pumpAndSettle();
    expect(settings.themeMode, ThemeMode.dark);
    expect(Theme.of(profileContext).brightness, Brightness.dark);
    expect(find.byKey(const Key('profile.appearanceScroll')), findsOneWidget);
    expect(
      tester
          .widget<ChoiceChip>(
            find.byKey(const Key('profile.appearance.mode.dark')),
          )
          .selected,
      isTrue,
    );
    await tester.tap(find.byKey(const Key('profile.appearance.mode.light')));
    await tester.pumpAndSettle();
    expect(settings.themeMode, ThemeMode.light);
    expect(Theme.of(profileContext).brightness, Brightness.light);
    await tester.tap(find.byKey(const Key('profile.appearance.mode.system')));
    await tester.pumpAndSettle();
    expect(settings.themeMode, ThemeMode.system);
    expect(find.byKey(const Key('profile.appearanceScroll')), findsOneWidget);

    // 主题色点：先切到汽水「芒果夜行」，再切回手帖经典「暖砂陶土」。
    final Finder mango =
        find.byKey(const ValueKey<String>('theme.preset.mango'));
    await tester.ensureVisible(mango);
    await tester.pumpAndSettle();
    await tester.tap(mango);
    await tester.pumpAndSettle();
    expect(settings.themePreset, 'mango');
    expect(contextPalette(tester).isFizz, isTrue,
        reason: '选择汽水主题后立即换成 fizz 色板');
    final AppFizzTheme fizz = contextPalette(tester).fizz!;
    final (BoxDecoration fizzStamp, Color? fizzIcon) =
        _stampColors(tester, _kAppearance);
    expect(fizzStamp.color, fizz.wash(0),
        reason: '汽水主题的快捷邮票底色取 AppFizzTheme.washes');
    expect(fizzIcon, fizz.onWash(0), reason: '汽水主题的快捷邮票图标取配套高对比 onWash');
    expect(find.byKey(const Key('profile.appearanceScroll')), findsOneWidget);
    // 面板自身背景必须跟随新的 sheetContext.palette 重绘，不能停留在打开时
    // 的深色/经典色；否则在面板内换肤会出现「旧底 + 新主题字」错配。
    final Finder sheetMaterials = find.ancestor(
      of: find.byKey(const Key('profile.appearanceScroll')),
      matching: find.byType(Material),
    );
    expect(
      tester
          .widgetList<Material>(sheetMaterials)
          .any((Material m) => m.color == contextPalette(tester).surface),
      isTrue,
      reason: '换肤后外观面板背景应为当前主题的 surface',
    );

    final Finder terracotta =
        find.byKey(const ValueKey<String>('theme.preset.terracotta'));
    await tester.ensureVisible(terracotta);
    await tester.pumpAndSettle();
    await tester.tap(terracotta);
    await tester.pumpAndSettle();
    expect(settings.themePreset, 'terracotta');
    expect(contextPalette(tester).isFizz, isFalse);
    expect(find.byKey(const Key('profile.appearanceScroll')), findsOneWidget);

    // 去字号与字体：关闭外观面板并打开现有排版设置面板。
    final Finder typography =
        find.byKey(const Key('profile.appearance.typography'));
    await tester.ensureVisible(typography);
    await tester.pumpAndSettle();
    await tester.tap(typography);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile.appearanceScroll')), findsNothing);
    expect(find.byType(TypographySettingsPanel), findsOneWidget);
    expect(find.byKey(const Key('profile.typographyScroll')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('语言：顶栏语言入口打开现有三语选择，点选即时生效并更新工具条文案', (
    WidgetTester tester,
  ) async {
    await _pumpProfile(tester, size: const Size(390, 844));
    await tester.tap(find.byKey(_kLanguage));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile.language.option.zh')), findsOneWidget);
    expect(find.byKey(const Key('profile.language.option.en')), findsOneWidget);
    expect(find.byKey(const Key('profile.language.option.ms')), findsOneWidget);

    await tester.tap(find.byKey(const Key('profile.language.option.en')));
    await tester.pumpAndSettle();
    final BuildContext profileContext =
        tester.element(find.byType(ProfilePage));
    expect(AppScope.of(profileContext).settings.language, AppLanguage.en);
    expect(find.byTooltip('Appearance & theme'), findsOneWidget);
    expect(find.byTooltip('Check for updates'), findsOneWidget);
    expect(
      tester.getSemantics(find.byKey(_kAppearance)).label,
      'Appearance & theme',
    );

    await tester.tap(find.byKey(_kLanguage));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile.language.option.ms')));
    await tester.pumpAndSettle();
    expect(AppScope.of(profileContext).settings.language, AppLanguage.ms);
    expect(find.byTooltip('Penampilan & tema'), findsOneWidget);
    expect(
      tester.getSemantics(find.byKey(_kAppearance)).label,
      'Penampilan & tema',
    );
    expect(find.byKey(const Key('profile.languageScroll')), findsNothing,
        reason: '三语选择点选后关闭');
    expect(tester.takeException(), isNull);
  });

  testWidgets('学习目标：顶栏入口直接复用现有每日目标选择并即时生效，页内不再重复入口', (
    WidgetTester tester,
  ) async {
    await _pumpProfile(tester, size: const Size(1280, 800));
    expect(find.byKey(const Key('profile.dailyGoalTile')), findsNothing,
        reason: '每日目标列表行已从页内移除，顶栏快捷入口是唯一快速入口');
    expect(find.text('每日学习目标'), findsNothing);
    final BuildContext profileContext =
        tester.element(find.byType(ProfilePage));
    final SettingsController settings = AppScope.of(profileContext).settings;
    expect(settings.dailyGoalMinutes, 10);

    await tester.tap(find.byKey(_kGoal));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.text('每日学习目标'), findsOneWidget, reason: '复用现有每日目标选择面板，不另造新面板');
    expect(find.byKey(const ValueKey<String>('profile.goalOption.30')),
        findsOneWidget);
    final Finder goal30 =
        find.byKey(const ValueKey<String>('profile.goalOption.30'));
    await tester.ensureVisible(goal30);
    await tester.pumpAndSettle();
    await tester.tap(goal30);
    await tester.pumpAndSettle();
    expect(settings.dailyGoalMinutes, 30);
    expect(find.text('30 分钟/天'), findsWidgets, reason: '身份卡目标标签即时更新');
    expect(find.textContaining('每日目标已设为 30 分钟'), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.byKey(const Key('profile.dailyGoalTile')), findsNothing);

    // 页面向下滚到底后，固定顶栏的学习目标入口仍可再次打开同一面板。
    await _jumpProfileToBottom(tester);
    await tester.tap(find.byKey(_kGoal));
    await tester.pumpAndSettle();
    expect(find.text('每日学习目标'), findsOneWidget);
    final Finder goal15 =
        find.byKey(const ValueKey<String>('profile.goalOption.15'));
    await tester.ensureVisible(goal15);
    await tester.pumpAndSettle();
    await tester.tap(goal15);
    await tester.pumpAndSettle();
    expect(settings.dailyGoalMinutes, 15);
    _profileScroll(tester).position.jumpTo(0);
    await tester.pumpAndSettle();
    expect(find.text('15 分钟/天'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('320×640 特大字号：精简后的「我的」页无溢出，顶栏降级且页内设置仍可达', (
    WidgetTester tester,
  ) async {
    const Size size = Size(320, 640);
    await _pumpProfile(
      tester,
      size: size,
      extraSeed: const <String, Object>{
        'lvyu.settings.v1': '{"textScale":1.25}',
      },
    );
    for (final Key key in <Key>[_kAppearance, _kMore, _kGear]) {
      expect(find.byKey(key), findsOneWidget);
      _expectHeatArea(tester, key);
    }
    expect(find.byKey(_kGoal), findsNothing);
    expect(find.byKey(const Key('profile.dailyGoalTile')), findsNothing);
    expect(find.byType(PurposeNote), findsNothing);
    expect(find.byType(AppEmptyState), findsNothing);
    final Finder scrollable = find
        .descendant(
          of: find.byType(ProfilePage),
          matching: find.byType(Scrollable),
        )
        .first;
    for (final Key key in const <Key>[
      Key('profile.pinyinTile'),
      Key('profile.speechRateTile'),
      Key('profile.ayouReminderTile'),
      Key('profile.textSizeTile'),
      Key('profile.emptyVocabTile'),
      Key('profile.about.reopenSpotlight'),
    ]) {
      await tester.scrollUntilVisible(find.byKey(key), 220,
          scrollable: scrollable, maxScrolls: 60);
      await tester.pumpAndSettle();
      expect(find.byKey(key), findsOneWidget, reason: '320 特大字号下 $key 仍可达');
      expect(tester.takeException(), isNull, reason: '$key 处不应溢出');
    }
    await _jumpProfileToBottom(tester);
    expect(_profileScroll(tester).position.maxScrollExtent,
        lessThanOrEqualTo(2100));
    expect(tester.takeException(), isNull);
  });

  for (final (String label, Size size, double maxContentScroll)
      in <(String, Size, double)>[
    ('320×640 极窄', const Size(320, 640), 1550),
    ('390×844 手机', const Size(390, 844), 1250),
    ('1280×800 桌面', const Size(1280, 800), 1420),
  ]) {
    testWidgets('我的页精简（$label）：去重顶栏入口与冗长小字，保留页内高价值设置', (
      WidgetTester tester,
    ) async {
      await _pumpProfile(tester, size: size);
      final Finder page = find.byType(ProfilePage);

      // 1) 顶栏已有快捷入口，页内不再出现第二套入口。
      expect(find.byKey(const Key('profile.dailyGoalTile')), findsNothing);
      expect(find.text('每日学习目标'), findsNothing);
      expect(find.text('界面与译文语言'), findsNothing);
      expect(find.text('外观'), findsNothing);
      expect(find.text('检查更新'), findsNothing);
      expect(find.text('偏好设置'), findsNothing, reason: '字号与字体并入学习偏好，不再单列偏好设置区');

      // 2) 整段说明性小字与大幅空态插画已删除。
      expect(find.byType(PurposeNote), findsNothing);
      expect(find.byType(AppEmptyState), findsNothing);
      expect(find.textContaining('「我的」用来管理你的学习身份与偏好'), findsNothing);
      expect(find.textContaining('旅语是一个职业中文学习工具'), findsNothing);

      // 3) 身份、岗位短句/学习档案与概览仍保留。
      expect(find.byKey(const Key('profile.identityCard')), findsOneWidget);
      expect(find.byKey(const Key('profile.rolePhrasesTile')), findsOneWidget);
      expect(find.byKey(const Key('profile.accountTile')), findsOneWidget);
      expect(find.byKey(const Key('profile.overviewCard')), findsOneWidget);
      final double visibleBottom = size.width >= AppLayout.sidebarBreakpoint
          ? size.height
          : size.height - 62;
      expect(
        tester.getRect(find.byKey(const Key('profile.overviewCard'))).top,
        lessThan(visibleBottom),
        reason: '$label：精简后第一屏就应露出学习概览卡',
      );

      // 4) 页内高价值设置全部保留，并按阅读顺序可达。
      final Finder scrollable =
          find.descendant(of: page, matching: find.byType(Scrollable)).first;
      Future<void> reveal(Finder target) async {
        await tester.scrollUntilVisible(target, 220,
            scrollable: scrollable, maxScrolls: 60);
        await tester.pumpAndSettle();
        expect(target, findsOneWidget);
      }

      await reveal(find.byKey(const Key('profile.pinyinTile')));
      expect(find.byKey(const Key('profile.pinyinSwitch')), findsOneWidget);
      expect(find.text('在讲解、对话与表达中显示拼音辅助；关闭后仍可听示范。'), findsNothing,
          reason: '拼音开关不再附带整句解释');
      await reveal(find.byKey(const Key('profile.speechRateTile')));
      expect(find.text('0.9× 标准语速'), findsOneWidget);
      await reveal(find.byKey(const Key('profile.ayouReminderTile')));
      expect(
          find.byKey(const Key('profile.ayouReminderSwitch')), findsOneWidget);
      expect(
          find.descendant(
            of: find.byKey(const Key('profile.ayouReminderTile')),
            matching: find.text('已开启'),
          ),
          findsOneWidget);
      await reveal(find.byKey(const Key('profile.textSizeTile')));
      expect(find.byKey(const Key('profile.textSizeTile')), findsOneWidget);
      await reveal(find.byKey(const Key('profile.emptyVocabTile')));
      expect(find.text('还没有收录生词'), findsOneWidget);
      await reveal(find.byKey(const Key('profile.about.whatsNew')));
      expect(find.byKey(const Key('profile.aboutOrigin')), findsOneWidget);
      await reveal(find.byKey(const Key('profile.about.reopenGuide')));
      await reveal(find.byKey(const Key('profile.about.reopenSpotlight')));

      // 5) 页面确实更短：一直滚到底后的最大滚动范围收敛在预期内。
      await _jumpProfileToBottom(tester);
      final ScrollPosition position = _profileScroll(tester).position;
      expect(position.maxScrollExtent, lessThanOrEqualTo(maxContentScroll),
          reason: '$label：精简后页面内容高度应明显收敛');
      expect(tester.takeException(), isNull, reason: '$label：不应溢出');
    });
  }

  testWidgets('更新：后台下载 / 浮窗隐藏时图标显示进度环，点击恢复浮窗且不打断下载', (
    WidgetTester tester,
  ) async {
    const Size size = Size(390, 844);
    final _FakeUpdateManager manager =
        _FakeUpdateManager(_downloadState(BackgroundUpdatePhase.downloading));
    await _pumpProfile(tester, size: size, manager: manager);

    expect(
        find.byKey(const ValueKey<String>('update.bg.pill')), findsOneWidget);
    expect(find.byKey(_kProgress), findsOneWidget);
    CircularProgressIndicator ring() =>
        tester.widget<CircularProgressIndicator>(find.byKey(_kProgress));
    expect(ring().value, closeTo(0.38, 0.001));
    SemanticsNode updateSemantics() =>
        tester.getSemantics(find.byKey(_kUpdate));
    expect(updateSemantics().label, contains('正在后台下载 v0.10.0 · 38%'));
    expect(updateSemantics().hint, contains('恢复更新浮窗'));
    expect(find.byKey(_kBadge), findsNothing,
        reason: '下载进行中显示进度环，而不是「更新可用」小圆点');

    // 关闭浮窗（只隐藏浮层）：恢复入口保留，工具条图标仍显示实时进度环。
    await tester.tap(find.byKey(const ValueKey<String>('update.bg.hide')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('update.bg.pill')), findsNothing);
    expect(find.byKey(const ValueKey<String>('update.bg.restore')),
        findsOneWidget);
    expect(find.byKey(_kProgress), findsOneWidget);
    expect(ring().value, closeTo(0.38, 0.001));
    expect(updateSemantics().label, contains('38%'));

    // 下载继续推进：图标进度环与读屏文案随控制器状态更新。
    manager.emit(
        _downloadState(BackgroundUpdatePhase.downloading, received: 64000));
    await tester.pump();
    expect(ring().value, closeTo(0.64, 0.001));
    expect(updateSemantics().label, contains('64%'));
    expect(manager.pauseCalls, 0);
    expect(manager.cancelCalls, 0);

    // 点工具条更新图标：恢复并展开浮窗，任务仍在原阶段继续。
    await tester.tap(find.byKey(_kUpdate));
    await tester.pumpAndSettle();
    expect(
        find.byKey(const ValueKey<String>('update.bg.restore')), findsNothing);
    expect(
        find.byKey(const ValueKey<String>('update.bg.pill')), findsOneWidget);
    expect(find.text('正在后台下载 v0.10.0 · 64%'), findsWidgets);
    expect(find.byType(UpdateDialog), findsNothing,
        reason: '后台任务进行中点击只恢复浮窗，不弹出检查更新对话框');
    expect(manager.pauseCalls, 0);
    expect(manager.cancelCalls, 0);
    expect(manager.retryCalls, 0);
    expect(manager.installCalls, 0);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('更新：无更新点击检查；预检发现新版本亮小圆点并以读屏文案说明', (
    WidgetTester tester,
  ) async {
    const Size size = Size(390, 844);
    final _FakeChecker checker = _FakeChecker(release: _release('0.10.0'));
    final _FakeUpdateManager manager = _FakeUpdateManager();
    final UpdateAvailabilityController availability =
        UpdateAvailabilityController(checker: checker);
    await _pumpProfile(
      tester,
      size: size,
      manager: manager,
      availability: availability,
      checker: checker,
    );

    expect(checker.calls, 1, reason: '打开「我的」时后台预检一次新版本');
    expect(availability.status, UpdateAvailabilityStatus.available);
    expect(find.byKey(_kBadge), findsOneWidget, reason: '更新可用时图标右上角有小圆点');
    expect(find.byKey(_kProgress), findsNothing);
    final SemanticsNode node = tester.getSemantics(find.byKey(_kUpdate));
    expect(node.label, contains('有可用更新 v0.10.0'), reason: '读屏不依赖颜色，直接读出有可用更新');
    expect(node.hint, contains('点击查看新版本'));
    expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);

    // 点击打开现有检查更新弹窗（真实 UpdateDialog）。
    await tester.tap(find.byKey(_kUpdate));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(UpdateDialog), findsOneWidget);
    // 收起弹窗，避免测试结束时留下网络请求/过渡动画。
    Navigator.of(tester.element(find.byType(UpdateDialog))).pop();
    await tester.pumpAndSettle();
    expect(find.byType(UpdateDialog), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('无更新（空闲）时点击更新图标触发检查回调；未发现更新不亮圆点', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final SettingsController settings =
        SettingsController(language: AppLanguage.zh);
    final LearningController learning = LearningController();
    final _FakeUpdateManager manager = _FakeUpdateManager();
    final _FakeChecker checker = _FakeChecker(release: _release('0.9.13'));
    final UpdateAvailabilityController availability =
        UpdateAvailabilityController(checker: checker);
    addTearDown(() {
      settings.dispose();
      learning.dispose();
      availability.dispose();
      manager.dispose();
    });
    int checkCalls = 0;
    await tester.pumpWidget(
      _barHost(
        settings: settings,
        learning: learning,
        bar: ProfileQuickBar(
          onSettings: () {},
          onStudyGoal: () {},
          onCheckUpdate: () => checkCalls++,
          updateManager: manager,
          availability: availability,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(availability.status, UpdateAvailabilityStatus.upToDate);
    expect(find.byKey(_kBadge), findsNothing, reason: '已是最新版本不亮圆点');
    expect(tester.getSemantics(find.byKey(_kUpdate)).label, '检查更新');
    await tester.tap(find.byKey(_kUpdate));
    await tester.pump();
    expect(checkCalls, 1, reason: '无更新任务时点击应打开现有检查流程');
    expect(find.byKey(_kProgress), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('工具条键盘与语义：Tab 出现焦点环，回车打开外观面板；按压有缩放反馈', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(900, 700);
    addTearDown(tester.view.reset);
    final SettingsController settings =
        SettingsController(language: AppLanguage.zh);
    final LearningController learning = LearningController();
    final _FakeUpdateManager manager = _FakeUpdateManager();
    final UpdateAvailabilityController availability =
        UpdateAvailabilityController(
      checker: _FakeChecker(release: _release('0.9.13')),
    );
    addTearDown(() {
      settings.dispose();
      learning.dispose();
      availability.dispose();
      manager.dispose();
    });
    await tester.pumpWidget(
      _barHost(
        settings: settings,
        learning: learning,
        bar: ProfileQuickBar(
          onSettings: () {},
          onStudyGoal: () {},
          onCheckUpdate: () {},
          updateManager: manager,
          availability: availability,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 语义：每个按钮都有角色、标签、提示；更新图标带操作提示。
    final SemanticsNode appearanceNode =
        tester.getSemantics(find.byKey(_kAppearance));
    expect(appearanceNode.label, '外观与主题');
    expect(appearanceNode.getSemanticsData().hasAction(SemanticsAction.tap),
        isTrue);
    expect(appearanceNode.getSemanticsData().hasFlag(SemanticsFlag.isButton),
        isTrue);
    expect(
        tester.getSemantics(find.byKey(_kGoal)).hint, contains('打开每日学习目标选择'));
    expect(find.byTooltip('外观与主题'), findsOneWidget);
    expect(find.byTooltip('语言'), findsOneWidget);
    expect(find.byTooltip('学习目标'), findsOneWidget);
    expect(find.byTooltip('检查更新'), findsOneWidget);
    expect(find.byTooltip('设置'), findsOneWidget);

    // 按压态：按下时邮票缩到 0.92，松开恢复。
    final Finder scale = find.descendant(
      of: find.byKey(_kAppearance),
      matching: find.byType(AnimatedScale),
    );
    expect(tester.widget<AnimatedScale>(scale).scale, 1.0);
    final TestGesture press =
        await tester.startGesture(tester.getCenter(find.byKey(_kAppearance)));
    await tester.pump(const Duration(milliseconds: 160));
    expect(tester.widget<AnimatedScale>(scale).scale, closeTo(0.92, 0.001));
    // 取消按压（不当作一次点击），否则松手会直接打开外观面板。
    await press.cancel();
    await tester.pump(const Duration(milliseconds: 160));
    expect(tester.widget<AnimatedScale>(scale).scale, closeTo(1.0, 0.001));
    await tester.pumpAndSettle();

    // 键盘：Tab 进入纯键盘模式并聚焦第一个快捷按钮，焦点环套住该按钮。
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    final Finder ring =
        find.byKey(const ValueKey<String>('app.keyboardFocusRing'));
    expect(ring, findsOneWidget);
    final KeyboardFocusRingPainter painter =
        tester.widget<CustomPaint>(ring).painter! as KeyboardFocusRingPainter;
    final Rect? focusRect = painter.focusRect();
    expect(focusRect, isNotNull);
    final Rect appearanceRect = tester.getRect(find.byKey(_kAppearance));
    expect(focusRect!.center.dx, closeTo(appearanceRect.center.dx, 4));
    expect(focusRect.center.dy, closeTo(appearanceRect.center.dy, 4));
    expect(focusRect.width, inInclusiveRange(44, 52));

    // 回车激活当前聚焦的外观按钮，打开外观面板。
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile.appearanceScroll')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

/// 读取当前主题挂在 ThemeData 上的色板（与组件内 `context.palette` 一致）。
AppPalette contextPalette(WidgetTester tester) {
  final ThemeData theme = Theme.of(tester.element(find.byType(ProfilePage)));
  return theme.extension<AppPaletteTheme>()?.palette ?? AppPalette.light;
}
