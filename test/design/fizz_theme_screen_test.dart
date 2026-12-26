import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/app.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/design/theme_presets.dart';
import 'package:lvyu/design/tokens.dart';
import 'package:lvyu/design/widgets/app_card.dart';
import 'package:lvyu/design/widgets/app_chrome.dart';
import 'package:lvyu/design/widgets/app_side_rail.dart';
import 'package:lvyu/design/widgets/fizz_decor.dart';
import 'package:lvyu/features/profile/profile_page.dart';
import 'package:lvyu/features/settings/settings_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _accountJson = '{"name":"阿明","city":"吉隆坡","level":"A1",'
    '"roleId":"guide","createdAt":"2026-01-01T00:00:00.000"}';

const List<Size> _viewports = <Size>[
  Size(372, 820),
  Size(390, 844),
  Size(414, 896),
  Size(1280, 800),
];

Future<void> _pumpFizz(
  WidgetTester tester, {
  required String presetId,
  required String mode,
  required Size size,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  SharedPreferences.setMockInitialValues(<String, Object>{
    'lvyu.account.v1': _accountJson,
    'lvyu.onboarded.v1': true,
    'lvyu.guide.home.v1.seen': true,
    'lvyu.guide.coachmark.v1.seen': true,
    'lvyu.upgrade.lastAnnouncedVersion.v1': '0.11.1',
    'lvyu.settings.v1': jsonEncode(<String, Object>{
      'themeMode': mode,
      'themePreset': presetId,
    }),
  });
  await tester.pumpWidget(LvyuApp(
    key: UniqueKey(),
    askProfile: false,
    repository: ContentRepository(
      loader: (String path) async => File(path).readAsStringSync(),
    ),
  ));
  await tester.pumpAndSettle();
}

Finder _navItem(int index, bool narrow) => find.byKey(
    ValueKey<String>('${narrow ? 'bottomNav' : 'sideRail'}.item.$index'));

void main() {
  for (final String presetId in <String>['mango', 'telang', 'pandan', 'naga']) {
    for (final Brightness brightness in Brightness.values) {
      final String mode = brightness == Brightness.dark ? 'dark' : 'light';
      testWidgets('$presetId $mode：372/390/414/桌面 × 五个一级页都可渲染且首页同屏多色', (
        WidgetTester tester,
      ) async {
        addTearDown(tester.view.reset);
        final AppPalette palette =
            AppThemePresets.paletteFor(presetId, brightness);
        final AppFizzTheme fizz = palette.fizz!;
        for (final Size size in _viewports) {
          final bool narrow = size.width < AppLayout.sidebarBreakpoint;
          final String tag = '$presetId/$mode/${size.width.toInt()}';
          await _pumpFizz(tester, presetId: presetId, mode: mode, size: size);
          expect(tester.takeException(), isNull, reason: '$tag 首屏无溢出');

          // 1) 首页：多色氛围背景 + 三张不同底色的对比色块 + 多色渐变焦点卡。
          expect(find.byType(FizzBackdrop), findsWidgets,
              reason: '$tag 汽水主题应铺设多色氛围背景');
          final List<Color> cardBlocks = <Color>[];
          for (final String cardKey in <String>[
            'home.module.courses',
            'home.module.academy',
            'home.module.progress',
          ]) {
            final Finder cardFinder = find.descendant(
              of: find.byKey(ValueKey<String>(cardKey)),
              matching: find.byType(AppCard),
            );
            expect(cardFinder, findsOneWidget, reason: '$tag $cardKey');
            final AppCard card = tester.widget<AppCard>(cardFinder);
            expect(card.backgroundColor, isNotNull, reason: '$tag $cardKey');
            cardBlocks.add(card.backgroundColor!);
          }
          expect(cardBlocks.toSet().length, 3, reason: '$tag 三张主线卡应是三种不同的色块底');
          for (final Color block in cardBlocks) {
            expect(fizz.washes, contains(block), reason: '$tag 色块底应来自汽水色板');
          }
          final Finder hero =
              find.byKey(const ValueKey<String>('home.todayCard'));
          final Finder gradientBox = find.descendant(
            of: hero,
            matching: find.byWidgetPredicate((Widget widget) {
              if (widget is! DecoratedBox) {
                return false;
              }
              final Decoration? d = widget.decoration;
              if (d is! BoxDecoration || d.gradient is! LinearGradient) {
                return false;
              }
              return (d.gradient! as LinearGradient).colors.length >= 3;
            }),
          );
          expect(gradientBox, findsWidgets, reason: '$tag 今日一句焦点卡应使用多色渐变');
          final DecoratedBox heroBox =
              tester.widget<DecoratedBox>(gradientBox.first);
          final LinearGradient heroGradient =
              (heroBox.decoration as BoxDecoration).gradient! as LinearGradient;
          expect(heroGradient.colors.toSet().length, greaterThanOrEqualTo(3),
              reason: '$tag 焦点卡应包含至少三个渐变色阶');

          // 2) 底部 / 侧栏导航：伸缩胶囊用该栏目的实色汽水色，切换后换色，
          //    同屏未选中图标仍保留各自不同的汽水位。
          final Finder highlight = find.byKey(ValueKey<String>(
              '${narrow ? 'bottomNav' : 'sideRail'}.highlight'));
          for (int tab = 0; tab < 5; tab++) {
            if (tab > 0) {
              await tester.tap(_navItem(tab, narrow));
              await tester.pumpAndSettle();
            }
            expect(tester.takeException(), isNull,
                reason: '$tag 第 ${tab + 1} 个一级页不应溢出');
            final DecoratedBox box = tester.widget<DecoratedBox>(highlight);
            final BoxDecoration decoration = box.decoration as BoxDecoration;
            expect(decoration.color, fizz.pop(tab),
                reason: '$tag 第 ${tab + 1} 项实色胶囊应使用第 ${tab + 1} 枚汽水色');
            if (tab == 0) {
              // 同一屏同时可见四种未选中汽水色与选中项配好的 onPop 前景。
              final Set<int> navColors = tester
                  .widgetList<Icon>(
                    find.descendant(
                      of: find.byType(AppBottomNav).evaluate().isNotEmpty
                          ? find.byType(AppBottomNav)
                          : find.byType(AppSideRail),
                      matching: find.byType(Icon),
                    ),
                  )
                  .map((Icon icon) => icon.color?.toARGB32() ?? 0)
                  .where((int c) => c != 0)
                  .toSet();
              expect(navColors.length, greaterThanOrEqualTo(3),
                  reason: '$tag 导航图标应呈现多种汽水色');
            }
          }
          // 3) 从「我的」进入设置页：分组选择器与多色图标可正常渲染。
          if (!narrow) {
            await tester.tap(_navItem(4, false));
            await tester.pumpAndSettle();
          }
          final Finder settingsAction =
              find.byKey(const Key('profile.settingsAction'));
          expect(find.byType(ProfilePage), findsOneWidget);
          await tester.tap(settingsAction);
          await tester.pumpAndSettle();
          expect(find.byType(SettingsPage), findsOneWidget, reason: tag);
          expect(tester.takeException(), isNull, reason: '$tag 设置页无溢出');
          // v0.9.15：重型面板移到专属子页；进入「学习与外观」检查主题下拉。
          await tester.tap(find.byKey(const Key('settings.entry.learning')));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$tag 学习与外观子页无溢出');
          // 主题配色是下拉菜单：收起时只显示当前值，不把八套主题铺成网格。
          expect(find.byKey(const Key('theme.preset.select')), findsOneWidget,
              reason: '$tag 学习与外观子页应显示当前汽水主题的下拉选择器');
          expect(find.byKey(ValueKey<String>('theme.preset.$presetId')),
              findsNothing,
              reason: '$tag 主题选项应收起在下拉菜单里');
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        }
      });
    }
  }
}
