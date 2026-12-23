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
  final Finder nav = find.byType(AppBottomNav);
  await tester.tap(find.descendant(of: nav, matching: find.text('我的')));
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

    final Finder nagaTile =
        find.byKey(const ValueKey<String>('theme.preset.naga'));
    await _scrollTo(tester, nagaTile, page: SettingsPage);
    expect(find.text('配色主题'), findsOneWidget);
    expect(find.text('手帖经典'), findsOneWidget);
    expect(find.text('南洋汽水'), findsOneWidget);
    for (final String name in <String>[
      '芒果汽水',
      '蝶豆紫蓝',
      '斑兰薄荷',
      '火龙粉紫',
    ]) {
      expect(find.text(name), findsOneWidget, reason: name);
    }

    final SettingsController settings =
        AppScope.of(tester.element(find.byType(SettingsPage))).settings;
    expect(settings.themePreset, AppThemePresets.defaultId);
    expect(
      Theme.of(tester.element(find.byType(SettingsPage)))
          .extension<AppPaletteTheme>()!
          .palette
          .canvas,
      AppPalette.light.canvas,
    );

    await tester.tap(nagaTile);
    await tester.pumpAndSettle();
    expect(settings.themePreset, 'naga');
    // 整个 MaterialApp 的主题跟随新预设：设置页自身立即换上火龙粉紫的粉底。
    final AppPalette themed =
        Theme.of(tester.element(find.byType(SettingsPage)))
            .extension<AppPaletteTheme>()!
            .palette;
    expect(themed.primary, AppThemePresets.byId('naga').light.primary);
    expect(themed.canvas, AppThemePresets.byId('naga').light.canvas);
    expect(find.byType(SettingsPage), findsOneWidget, reason: '切换主题不跳页');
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
    expect(find.text('南洋汽水'), findsOneWidget);
    expect(find.text('火龙粉紫'), findsOneWidget);
    expect(tester.takeException(), isNull);

    final SettingsController settings =
        AppScope.of(tester.element(find.byType(ProfilePage))).settings;
    final Finder nagaTile =
        find.byKey(const ValueKey<String>('theme.preset.naga'));
    await tester.ensureVisible(nagaTile);
    await tester.pumpAndSettle();
    await tester.tap(nagaTile);
    await tester.pumpAndSettle();
    expect(settings.themePreset, 'naga');
    expect(tester.takeException(), isNull);
  });
}
