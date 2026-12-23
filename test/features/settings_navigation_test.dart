import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/app.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/design/widgets/app_chrome.dart';
import 'package:lvyu/design/widgets/app_side_rail.dart';
import 'package:lvyu/design/widgets/font_picker.dart';
import 'package:lvyu/design/widgets/text_scale_picker.dart';
import 'package:lvyu/features/profile/profile_page.dart';
import 'package:lvyu/features/settings/settings_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 设置导航与字号/字体偏好（v0.6.4 起，v0.8.2 合并字号与字体）：
///   - 「我的」偏好设置卡片不再重复「设置」入口，改为「字号与字体」快捷面板；
///     右上角齿轮仍是进入设置页的入口。
///   - 字号与字体面板与设置页共用同一套控件和持久化偏好，点选即时生效；
///   - 设置页只保留左上角返回，底部不再有「返回“我的”」。
///   - 手机与桌面宽屏走同一组交互，且不出现布局异常。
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

Future<void> _openProfile(WidgetTester tester, {required bool wide}) async {
  final Finder nav =
      wide ? find.byType(AppSideRail) : find.byType(AppBottomNav);
  await tester.tap(find.descendant(of: nav, matching: find.text('我的')));
  await tester.pumpAndSettle();
}

/// 在指定页面的纵向列表里滚动，直到 [target] 露出并可点击。
Future<void> _scrollTo(
  WidgetTester tester,
  Finder target, {
  required Type page,
}) async {
  await tester.scrollUntilVisible(
    target,
    260,
    scrollable: find
        .descendant(of: find.byType(page), matching: find.byType(Scrollable))
        .first,
  );
  await tester.pumpAndSettle();
}

SettingsController _settingsOf(WidgetTester tester) {
  return AppScope.of(tester.element(find.byType(ProfilePage))).settings;
}

/// 取某个节点实际继承到的文字缩放倍率（由全局 MediaQuery 的 textScaler 决定）。
double _effectiveScale(WidgetTester tester, Key key) {
  final TextScaler scaler =
      MediaQuery.textScalerOf(tester.element(find.byKey(key)));
  return scaler.scale(100) / 100;
}

DropdownButton<double> _textScaleField(WidgetTester tester) {
  return tester.widget<DropdownButton<double>>(
    find.byKey(const Key('textScale.select')),
  );
}

/// 打开字号下拉并选中某一档（下拉收起时选项不在树里）。
Future<void> _pickTextScale(WidgetTester tester, String name) async {
  final Finder field = find.byKey(const Key('textScale.select'));
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.tap(field);
  await tester.pumpAndSettle();
  final Finder option = find.byKey(Key('textScale.option.$name'));
  expect(option, findsOneWidget);
  await tester.tap(option);
  await tester.pumpAndSettle();
}

Finder _inTile(Key tile, String text) {
  return find.descendant(of: find.byKey(tile), matching: find.text(text));
}

void main() {
  testWidgets('手机端：偏好卡片不再有设置入口，齿轮进入设置后仅顶栏可返回', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester, const Size(414, 896));
    await _openProfile(tester, wide: false);

    final Finder gear = find.byKey(const Key('profile.settingsAction'));
    final Finder textSizeTile = find.byKey(const Key('profile.textSizeTile'));
    expect(gear, findsOneWidget);
    // 关于卡里早已不是唯一的「重置」入口，这里也不应出现那条旧文案。
    expect(find.textContaining('重置学习记录 →'), findsNothing);

    await _scrollTo(tester, textSizeTile, page: ProfilePage);
    expect(textSizeTile, findsOneWidget);
    expect(_inTile(const Key('profile.textSizeTile'), '字号与字体'), findsOneWidget);
    expect(_inTile(const Key('profile.textSizeTile'), '标准 · 系统默认'),
        findsOneWidget);
    // 原「设置」入口已从偏好设置卡片移除；进入设置只走右上角齿轮。
    expect(find.byKey(const Key('profile.settingsTile')), findsNothing);
    expect(find.text('语言、外观、字号、语音与学习数据'), findsNothing);

    await tester.tap(gear);
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AppTopBar),
        matching: find.text('设置'),
      ),
      findsOneWidget,
      reason: '设置页顶栏应明确显示「设置」，而不是只显示「我的」',
    );

    // 滚到页面最底：重置按钮仍在，旧的底部「返回“我的”」按钮已经移除。
    final Finder reset = find.byKey(const Key('settings.resetAction'));
    await _scrollTo(tester, reset, page: SettingsPage);
    expect(reset, findsOneWidget);
    expect(find.byKey(const Key('settings.backToProfile')), findsNothing);
    expect(find.text('返回“我的”'), findsNothing);
    expect(
      find.byIcon(Icons.arrow_back_rounded),
      findsOneWidget,
      reason: '设置页只保留左上角一个返回图标',
    );

    // 顶栏不随列表滚动，从底部也能直接点左上角回到「我的」。
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsNothing);
    expect(find.byType(ProfilePage), findsOneWidget);
    expect(gear, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('手机端：字号与字体合并面板即时生效、完成回显，并与设置页同步', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester, const Size(414, 896));
    await _openProfile(tester, wide: false);
    final SettingsController settings = _settingsOf(tester);
    final Finder textSizeTile = find.byKey(const Key('profile.textSizeTile'));
    await _scrollTo(tester, textSizeTile, page: ProfilePage);
    expect(settings.textScale, AppTextScales.standard);

    await tester.tap(textSizeTile);
    await tester.pumpAndSettle();
    expect(find.byType(TextScalePicker), findsOneWidget);
    expect(find.byType(FontPicker), findsOneWidget);
    expect(find.text('字号与字体'), findsWidgets, reason: '列表项与面板标题均可出现');
    expect(find.text('正文字号'), findsOneWidget, reason: '面板内的字号分组标题');
    expect(find.byType(ChoiceChip), findsNothing,
        reason: '字号与字体都不再铺成 ChoiceChip');
    final Finder scaleField = find.byKey(const Key('textScale.select'));
    final Finder fontField = find.byKey(const Key('font.select.zh'));
    expect(scaleField, findsOneWidget);
    expect(fontField, findsOneWidget);
    expect(
      find.descendant(of: scaleField, matching: find.text('标准')),
      findsOneWidget,
      reason: '下拉收起时字段只回显当前档位',
    );
    expect(
      find.descendant(of: fontField, matching: find.text('系统默认')),
      findsOneWidget,
    );
    for (final String name in <String>[
      'small',
      'standard',
      'large',
      'xlarge'
    ]) {
      expect(find.byKey(Key('textScale.option.$name')), findsNothing,
          reason: '字号选项 $name 收在下拉菜单里');
    }
    expect(find.byKey(const Key('font.option.zh.noto-serif-sc')), findsNothing,
        reason: '字体选项收在下拉菜单里');
    expect(_textScaleField(tester).value, AppTextScales.standard);
    expect(
      tester.widget<DropdownButton<String>>(fontField).value,
      'system',
    );
    expect(
      _effectiveScale(tester, const Key('textScale.previewBox')),
      closeTo(AppTextScales.standard, 0.001),
    );

    // 第一档：大。展开下拉选中即写入偏好，示意文字随全局字号一起放大。
    await _pickTextScale(tester, 'large');
    expect(settings.textScale, AppTextScales.large);
    expect(_textScaleField(tester).value, AppTextScales.large);
    expect(find.byKey(const Key('textScale.option.large')), findsNothing,
        reason: '选中后菜单收起');
    expect(
      _effectiveScale(tester, const Key('textScale.previewBox')),
      closeTo(AppTextScales.large, 0.001),
    );

    // 第二档：特大。仍在同一个面板里，可继续切换。
    await _pickTextScale(tester, 'xlarge');
    expect(settings.textScale, AppTextScales.xlarge);
    expect(_textScaleField(tester).value, AppTextScales.xlarge);
    expect(
      _effectiveScale(tester, const Key('textScale.previewBox')),
      closeTo(AppTextScales.xlarge, 0.001),
    );

    // 「完成」收起面板，不跳转设置页；偏好卡片副标题回显当前档位。
    await tester.tap(find.byKey(const Key('profile.textSizeDone')));
    await tester.pumpAndSettle();
    expect(find.byType(TextScalePicker), findsNothing);
    expect(find.byType(FontPicker), findsNothing);
    expect(find.byType(SettingsPage), findsNothing);
    expect(_inTile(const Key('profile.textSizeTile'), '特大 · 系统默认'),
        findsOneWidget);
    expect(
        _inTile(const Key('profile.textSizeTile'), '标准 · 系统默认'), findsNothing);
    expect(find.byKey(const Key('profile.settingsAction')), findsOneWidget);

    // 齿轮进入设置页：阅读区的同一个控件已选中「特大」。
    await tester.tap(find.byKey(const Key('profile.settingsAction')));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    final Finder settingsScaleField = find.byKey(const Key('textScale.select'));
    await _scrollTo(tester, settingsScaleField, page: SettingsPage);
    expect(find.byType(TextScalePicker), findsOneWidget);
    expect(_textScaleField(tester).value, AppTextScales.xlarge);
    expect(
      find.descendant(of: settingsScaleField, matching: find.text('特大')),
      findsOneWidget,
    );
    expect(settings.textScale, AppTextScales.xlarge);
    expect(tester.takeException(), isNull);
  });

  testWidgets('桌面端宽屏：偏好卡片改字号与字体快捷设置，设置页仅左上角返回', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester, const Size(1280, 800));
    await _openProfile(tester, wide: true);
    final SettingsController settings = _settingsOf(tester);
    final Finder gear = find.byKey(const Key('profile.settingsAction'));
    final Finder textSizeTile = find.byKey(const Key('profile.textSizeTile'));
    expect(gear, findsOneWidget);

    await _scrollTo(tester, textSizeTile, page: ProfilePage);
    expect(textSizeTile, findsOneWidget);
    expect(_inTile(const Key('profile.textSizeTile'), '字号与字体'), findsOneWidget);
    expect(_inTile(const Key('profile.textSizeTile'), '标准 · 系统默认'),
        findsOneWidget);
    expect(find.byKey(const Key('profile.settingsTile')), findsNothing);
    expect(tester.getSize(textSizeTile).width, greaterThan(320));

    await tester.tap(textSizeTile);
    await tester.pumpAndSettle();
    expect(find.byType(TextScalePicker), findsOneWidget);
    expect(find.byType(FontPicker), findsOneWidget);
    expect(find.byKey(const Key('profile.textSizeDone')), findsOneWidget);
    await _pickTextScale(tester, 'large');
    expect(settings.textScale, AppTextScales.large);
    expect(
      _effectiveScale(tester, const Key('textScale.previewBox')),
      closeTo(AppTextScales.large, 0.001),
    );
    await tester.tap(find.byKey(const Key('profile.textSizeDone')));
    await tester.pumpAndSettle();
    expect(find.byType(TextScalePicker), findsNothing);
    expect(find.byType(FontPicker), findsNothing);
    expect(
        _inTile(const Key('profile.textSizeTile'), '大 · 系统默认'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(gear);
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    final Finder settingsScaleField = find.byKey(const Key('textScale.select'));
    await _scrollTo(tester, settingsScaleField, page: SettingsPage);
    expect(_textScaleField(tester).value, AppTextScales.large);

    final Finder reset = find.byKey(const Key('settings.resetAction'));
    await _scrollTo(tester, reset, page: SettingsPage);
    expect(reset, findsOneWidget);
    expect(find.byKey(const Key('settings.backToProfile')), findsNothing);
    expect(find.text('返回“我的”'), findsNothing);
    expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsNothing);
    expect(find.byType(ProfilePage), findsOneWidget);
    expect(find.byType(AppSideRail), findsOneWidget);
    expect(gear, findsOneWidget);
    expect(settings.textScale, AppTextScales.large);
    expect(tester.takeException(), isNull);
  });
}
