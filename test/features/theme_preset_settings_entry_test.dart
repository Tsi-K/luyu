import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/app.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/design/theme_presets.dart';
import 'package:lvyu/design/tokens.dart';
import 'package:lvyu/design/widgets/app_chrome.dart';
import 'package:lvyu/features/profile/profile_page.dart';
import 'package:lvyu/features/settings/settings_learning_page.dart';
import 'package:lvyu/features/settings/settings_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// v0.9.10 新主题的真实入口回归：
///   - 设置页「外观 → 配色主题」能选中汽水主题，整个应用立即换肤并写盘；
///   - 「我的 → 外观」底部面板可滚动选择，矮屏不溢出。
const String _accountJson = '{"name":"阿明","city":"吉隆坡","level":"A1",'
    '"createdAt":"2026-01-01T00:00:00.000"}';

Widget _app() {
  return LvyuApp(
    askProfile: false,
    repository: ContentRepository(
      loader: (String path) async => File(path).readAsStringSync(),
    ),
  );
}

Future<void> _pumpApp(WidgetTester tester, Size size) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    'lvyu.account.v1': _accountJson,
    'lvyu.onboarded.v1': true,
    'lvyu.guide.home.v1.seen': true,
  });
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_app());
  await tester.pumpAndSettle();
}

Future<void> _openProfile(WidgetTester tester) async {
  expect(find.byType(AppBottomNav), findsOneWidget);
  await tester.tap(find.byKey(const ValueKey<String>('bottomNav.item.4')));
  await tester.pumpAndSettle();
}

Future<void> _scrollTo(
  WidgetTester tester,
  Finder target, {
  required Type page,
}) async {
  await tester.scrollUntilVisible(
    target,
    240,
    scrollable: find
        .descendant(of: find.byType(page), matching: find.byType(Scrollable))
        .first,
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('设置页外观区可选火龙粉紫，应用立即换肤并写入设置存档', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester, const Size(414, 896));
    await _openProfile(tester);
    await tester.tap(find.byKey(const Key('profile.settingsAction')));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    // v0.9.15：外观与配色在「设置 → 学习与外观」子页里。
    await tester.tap(find.byKey(const Key('settings.entry.learning')));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsLearningPage), findsOneWidget);

    final Finder themeField = find.byKey(const Key('theme.preset.select'));
    await _scrollTo(tester, themeField, page: SettingsLearningPage);
    expect(find.text('配色主题'), findsOneWidget);
    // 8 套主题收在同一个下拉菜单里：收起时只显示当前主题，不把色卡铺成网格。
    expect(tester.widget<DropdownButton<String>>(themeField).value, 'santai');
    expect(find.text('南洋手帖'), findsOneWidget);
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
      expect(find.byKey(ValueKey<String>('theme.preset.$id')), findsNothing,
          reason: '收起时不显示主题 $id');
    }
    await tester.tap(themeField);
    await tester.pumpAndSettle();
    final Finder nagaTile =
        find.byKey(const ValueKey<String>('theme.preset.naga'));
    expect(find.text('手帖经典'), findsNWidgets(4));
    expect(find.text('南洋汽水'), findsNWidgets(4));
    for (final String name in <String>[
      '南洋手帖',
      '暖砂陶土',
      '槟城靛蓝',
      '扶桑玫红',
      '芒果汽水',
      '蝶豆紫蓝',
      '斑兰薄荷',
      '火龙粉紫',
    ]) {
      expect(find.text(name), name == '南洋手帖' ? findsWidgets : findsOneWidget,
          reason: name);
    }
    await tester.ensureVisible(nagaTile);
    await tester.pumpAndSettle();

    final SettingsController settings =
        AppScope.of(tester.element(find.byType(SettingsLearningPage))).settings;
    expect(settings.themePreset, AppThemePresets.defaultId);
    expect(
      Theme.of(tester.element(find.byType(SettingsLearningPage)))
          .extension<AppPaletteTheme>()!
          .palette
          .canvas,
      AppPalette.light.canvas,
    );

    await tester.tap(nagaTile);
    await tester.pumpAndSettle();
    expect(settings.themePreset, 'naga');
    expect(
        find.byKey(const ValueKey<String>('theme.preset.naga')), findsNothing,
        reason: '选中后菜单收起');
    expect(tester.widget<DropdownButton<String>>(themeField).value, 'naga');
    expect(find.text('火龙粉紫'), findsOneWidget, reason: '字段回显新主题');
    // 整个 MaterialApp 的主题跟随新预设：设置页自身立即换上火龙粉紫的粉底。
    final AppPalette themed =
        Theme.of(tester.element(find.byType(SettingsLearningPage)))
            .extension<AppPaletteTheme>()!
            .palette;
    expect(themed.primary, AppThemePresets.byId('naga').light.primary);
    expect(themed.canvas, AppThemePresets.byId('naga').light.canvas);
    expect(find.byType(SettingsLearningPage), findsOneWidget,
        reason: '切换主题不跳页');
    expect(tester.takeException(), isNull);

    // 写盘仍落回原有的 lvyu.settings.v1，不新增键、不影响旧偏好。
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final Map<String, dynamic> saved =
        jsonDecode(prefs.getString('lvyu.settings.v1')!)
            as Map<String, dynamic>;
    expect(saved['themePreset'], 'naga');
    expect(saved['onboardingRoleId'], 'guide');
  });

  testWidgets('矮屏「我的 → 外观」面板可滚动到汽水主题并选中', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester, const Size(360, 600));
    await _openProfile(tester);
    // v0.9.13：页内不再重复「外观」列表行，统一走「我的」顶栏快捷入口。
    final Finder appearance =
        find.byKey(const ValueKey<String>('profile.quick.appearance'));
    expect(appearance, findsOneWidget);
    await tester.tap(appearance);
    await tester.pumpAndSettle();

    expect(find.text('配色主题'), findsOneWidget);
    expect(find.text('火龙粉紫'), findsNothing, reason: '下拉收起时不铺开全部主题');
    expect(tester.takeException(), isNull);

    final SettingsController settings =
        AppScope.of(tester.element(find.byType(ProfilePage))).settings;
    final Finder themeField = find.byKey(const Key('theme.preset.select'));
    await tester.ensureVisible(themeField);
    await tester.pumpAndSettle();
    expect(tester.widget<DropdownButton<String>>(themeField).value, 'santai');
    await tester.tap(themeField);
    await tester.pumpAndSettle();
    expect(find.text('南洋汽水'), findsWidgets);
    final Finder nagaTile =
        find.byKey(const ValueKey<String>('theme.preset.naga'));
    // 矮屏上菜单内部可滚动到最下面的汽水主题。
    final Finder menuScroll = find.byType(Scrollable).last;
    await tester.scrollUntilVisible(
      nagaTile,
      120,
      scrollable: menuScroll,
      maxScrolls: 20,
    );
    await tester.pumpAndSettle();
    await tester.tap(nagaTile);
    await tester.pumpAndSettle();
    expect(settings.themePreset, 'naga');
    expect(find.text('火龙粉紫'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
