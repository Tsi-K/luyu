import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/app.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/design/widgets/app_chrome.dart';
import 'package:lvyu/design/widgets/app_side_rail.dart';
import 'package:lvyu/design/widgets/app_segmented_select.dart';
import 'package:lvyu/design/widgets/font_picker.dart';
import 'package:lvyu/design/widgets/language_select.dart';
import 'package:lvyu/design/widgets/text_scale_picker.dart';
import 'package:lvyu/features/profile/profile_page.dart';
import 'package:lvyu/features/settings/ayou_appearance_panel.dart';
import 'package:lvyu/features/settings/ayou_model_panel.dart';
import 'package:lvyu/features/settings/settings_data_page.dart';
import 'package:lvyu/features/settings/settings_learning_page.dart';
import 'package:lvyu/features/settings/settings_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 设置导航与字号/字体偏好（v0.6.4 起；v0.9.15 信息架构重整）：
///   - 「我的」偏好设置卡片不再重复「设置」入口，改为「字号与字体」快捷面板；
///     右上角齿轮进入设置首页。
///   - 设置首页只保留四个紧凑分组入口与摘要（学习与外观 / 阿游 / 语音与模型 /
///     数据与关于），重型面板全部移到各自专属子页。
///   - 每个子页左上角返回设置首页，设置首页返回「我的」；底部不再有「返回“我的”」。
///   - 字号 / 字体共用分段控件，面板点选即时生效，并与设置子页同步；
///     手机与桌面宽屏走同一组交互，且不出现布局异常。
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
  double delta = 220,
}) async {
  await tester.scrollUntilVisible(
    target,
    delta,
    scrollable: find
        .descendant(of: find.byType(page), matching: find.byType(Scrollable))
        .first,
  );
  await tester.pumpAndSettle();
}

SettingsController _settingsOf(WidgetTester tester) {
  return AppScope.of(tester.element(find.byType(ProfilePage))).settings;
}

double _effectiveScale(WidgetTester tester, Key key) {
  final TextScaler scaler =
      MediaQuery.textScalerOf(tester.element(find.byKey(key)));
  return scaler.scale(100) / 100;
}

double _scaleValue(WidgetTester tester) {
  return tester
      .widget<AppSegmentedSelect<double>>(
        find.byKey(const Key('textScale.select')),
      )
      .value;
}

Future<void> _pickTextScale(WidgetTester tester, String name) async {
  final Finder option = find.byKey(Key('textScale.option.$name'));
  await tester.ensureVisible(option);
  await tester.pumpAndSettle();
  await tester.tap(option);
  await tester.pumpAndSettle();
}

Finder _inTile(Key tile, String text) {
  return find.descendant(of: find.byKey(tile), matching: find.text(text));
}

void main() {
  testWidgets('手机端：齿轮进入紧凑的设置首页（只留分组摘要），重型面板在专属子页，逐级返回', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester, const Size(414, 896));
    await _openProfile(tester, wide: false);

    final Finder gear = find.byKey(const Key('profile.settingsAction'));
    final Finder textSizeTile = find.byKey(const Key('profile.textSizeTile'));
    expect(gear, findsOneWidget);
    expect(find.textContaining('重置学习记录 →'), findsNothing);

    await _scrollTo(tester, textSizeTile, page: ProfilePage, delta: 240);
    expect(textSizeTile, findsOneWidget);
    expect(_inTile(const Key('profile.textSizeTile'), '字号与字体'), findsOneWidget);
    expect(_inTile(const Key('profile.textSizeTile'), '标准 · 系统默认'),
        findsOneWidget);
    expect(find.byKey(const Key('profile.settingsTile')), findsNothing);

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

    // 设置首页：四个紧凑分组入口都在，且全部能在首屏（不滚动）看到。
    for (final String entry in <String>['learning', 'ayou', 'voice', 'data']) {
      final Finder row = find.byKey(Key('settings.entry.$entry'));
      expect(row, findsOneWidget, reason: '设置首页缺少分组入口 $entry');
      expect(tester.getRect(row).bottom, lessThanOrEqualTo(896),
          reason: '$entry 入口应在设置首页首屏可见');
    }
    // 重型面板不再堆在首页。
    expect(find.byType(AyouAppearanceSettingsPanel), findsNothing);
    expect(find.byType(AyouModelSettingsPanel), findsNothing);
    expect(find.byType(LanguageSelect), findsNothing);
    expect(find.byType(TextScalePicker), findsNothing);
    expect(find.byType(FontPicker), findsNothing);
    expect(find.byKey(const Key('settings.resetAction')), findsNothing,
        reason: '重置学习记录已移到「数据与关于」子页');

    // 进入「数据与关于」：重置按钮在子页底部，仍只有顶栏返回箭头。
    await tester.tap(find.byKey(const Key('settings.entry.data')));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsDataPage), findsOneWidget);
    expect(find.byKey(const Key('settings.page.data')), findsOneWidget);
    final Finder reset = find.byKey(const Key('settings.resetAction'));
    await _scrollTo(tester, reset, page: SettingsDataPage, delta: 200);
    expect(reset, findsOneWidget);
    expect(find.byKey(const Key('settings.backToProfile')), findsNothing);
    expect(find.text('返回“我的”'), findsNothing);
    expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget,
        reason: '当前子页只保留左上角一个返回图标');

    // 子页返回 → 设置首页；再返回 → 我的。
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsDataPage), findsNothing);
    expect(find.byType(SettingsPage), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsNothing);
    expect(find.byType(ProfilePage), findsOneWidget);
    expect(gear, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('手机端：字号与字体分段面板一点即改、完成回显，并与「设置 → 学习与外观」子页同步', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester, const Size(414, 896));
    await _openProfile(tester, wide: false);
    final SettingsController settings = _settingsOf(tester);
    final Finder textSizeTile = find.byKey(const Key('profile.textSizeTile'));
    await _scrollTo(tester, textSizeTile, page: ProfilePage, delta: 240);
    expect(settings.textScale, AppTextScales.standard);

    await tester.tap(textSizeTile);
    await tester.pumpAndSettle();
    expect(find.byType(TextScalePicker), findsOneWidget);
    expect(find.byType(FontPicker), findsOneWidget);
    expect(find.text('字号与字体'), findsWidgets);
    expect(find.text('正文字号'), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNothing);
    final Finder scaleGroup = find.byKey(const Key('textScale.select'));
    final Finder fontGroup = find.byKey(const Key('font.select.zh'));
    expect(scaleGroup, findsOneWidget);
    expect(fontGroup, findsOneWidget);
    // 四档字号与中文三款字体都直接可见，不再藏进下拉。
    for (final String name in <String>[
      'small',
      'standard',
      'large',
      'xlarge'
    ]) {
      expect(find.byKey(Key('textScale.option.$name')), findsOneWidget,
          reason: '字号选项 $name 直接可见');
    }
    expect(find.byKey(const Key('font.option.zh.noto-serif-sc')), findsOneWidget,
        reason: '字体选项直接可见');
    expect(_scaleValue(tester), AppTextScales.standard);
    bool optionSelected(Key key) => tester
        .getSemantics(find.byKey(key))
        .getSemanticsData()
        .hasFlag(SemanticsFlag.isSelected);
    expect(optionSelected(const Key('textScale.option.standard')), isTrue);
    expect(
      _effectiveScale(tester, const Key('textScale.previewBox')),
      closeTo(AppTextScales.standard, 0.001),
    );

    // 一点「大」：即写入偏好，示意文字随全局字号一起放大。
    await _pickTextScale(tester, 'large');
    expect(settings.textScale, AppTextScales.large);
    expect(_scaleValue(tester), AppTextScales.large);
    expect(optionSelected(const Key('textScale.option.large')), isTrue);
    expect(optionSelected(const Key('textScale.option.standard')), isFalse);
    expect(
      _effectiveScale(tester, const Key('textScale.previewBox')),
      closeTo(AppTextScales.large, 0.001),
    );

    // 再一点「特大」：仍在同一个面板里，可继续切换。
    await _pickTextScale(tester, 'xlarge');
    expect(settings.textScale, AppTextScales.xlarge);
    expect(_scaleValue(tester), AppTextScales.xlarge);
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
    expect(_inTile(const Key('profile.textSizeTile'), '标准 · 系统默认'),
        findsNothing);
    expect(find.byKey(const Key('profile.settingsAction')), findsOneWidget);

    // 齿轮 → 设置首页 → 「学习与外观」子页：同一个分段控件已选中「特大」。
    await tester.tap(find.byKey(const Key('profile.settingsAction')));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    await tester.tap(find.byKey(const Key('settings.entry.learning')));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsLearningPage), findsOneWidget);
    expect(find.byKey(const Key('settings.page.learning')), findsOneWidget);
    final Finder settingsScale = find.byKey(const Key('textScale.select'));
    await _scrollTo(tester, settingsScale,
        page: SettingsLearningPage, delta: 180);
    expect(find.byType(TextScalePicker), findsOneWidget);
    expect(_scaleValue(tester), AppTextScales.xlarge);
    expect(_inTile(const Key('textScale.option.xlarge'), '特大'), findsOneWidget);
    expect(settings.textScale, AppTextScales.xlarge);
    expect(tester.takeException(), isNull);
  });

  testWidgets('桌面端宽屏：偏好卡片改字号与字体快捷设置，设置首页与子页逐级返回', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester, const Size(1280, 800));
    await _openProfile(tester, wide: true);
    final SettingsController settings = _settingsOf(tester);
    final Finder gear = find.byKey(const Key('profile.settingsAction'));
    final Finder textSizeTile = find.byKey(const Key('profile.textSizeTile'));
    expect(gear, findsOneWidget);

    await _scrollTo(tester, textSizeTile, page: ProfilePage, delta: 260);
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
    await tester.tap(find.byKey(const Key('settings.entry.learning')));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsLearningPage), findsOneWidget);
    final Finder settingsScale = find.byKey(const Key('textScale.select'));
    await _scrollTo(tester, settingsScale,
        page: SettingsLearningPage, delta: 200);
    expect(_scaleValue(tester), AppTextScales.large);

    // 返回设置首页，再进「数据与关于」检查重置入口与返回链。
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    await tester.tap(find.byKey(const Key('settings.entry.data')));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsDataPage), findsOneWidget);
    final Finder reset = find.byKey(const Key('settings.resetAction'));
    await _scrollTo(tester, reset, page: SettingsDataPage, delta: 220);
    expect(reset, findsOneWidget);
    expect(find.byKey(const Key('settings.backToProfile')), findsNothing);
    expect(find.text('返回“我的”'), findsNothing);
    expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsDataPage), findsNothing);
    expect(find.byType(SettingsPage), findsOneWidget);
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
