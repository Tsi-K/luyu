import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/app.dart';
import 'package:luyu/content/content_repository.dart';
import 'package:luyu/design/widgets/app_chrome.dart';
import 'package:luyu/design/widgets/app_side_rail.dart';
import 'package:luyu/features/settings/settings_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 设置页导航：
///   - 「我的」页要有明确的设置入口（顶栏齿轮 + 偏好设置卡片），
///     不能只靠关于卡片里那条红色的「重置学习记录 →」；
///   - 进入设置页后，顶栏返回与底部「返回"我的"」都能回到原页面。
const String _accountJson = '{"name":"阿明","city":"吉隆坡","level":"A1",'
    '"createdAt":"2026-01-01T00:00:00.000"}';

Widget _app() {
  return LuyuApp(
    askProfile: false,
    repository: ContentRepository(
      loader: (String path) async => File(path).readAsStringSync(),
    ),
  );
}

Future<void> _pumpApp(WidgetTester tester, Size size) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    'luyu.account.v1': _accountJson,
    'luyu.onboarded.v1': true,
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

void main() {
  testWidgets('手机端：我的页顶栏齿轮进入设置，顶栏返回回到我的', (WidgetTester tester) async {
    await _pumpApp(tester, const Size(414, 896));
    await _openProfile(tester, wide: false);

    expect(find.byKey(const Key('profile.settingsAction')), findsOneWidget);
    // 原来唯一入口是红的「重置学习记录 →」，现在它不再出现在关于卡里。
    expect(find.textContaining('重置学习记录 →'), findsNothing);

    await tester.tap(find.byKey(const Key('profile.settingsAction')));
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

    await tester.tap(find.byIcon(Icons.arrow_back_rounded).first);
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsNothing);
    expect(find.byKey(const Key('profile.settingsAction')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('桌面端：偏好设置卡片里的设置入口可进入，底部按钮可返回', (WidgetTester tester) async {
    await _pumpApp(tester, const Size(1280, 800));
    await _openProfile(tester, wide: true);

    final Finder tile = find.byKey(const Key('profile.settingsTile'));
    await tester.scrollUntilVisible(
      tile,
      260,
      scrollable: find.descendant(
        of: find.byType(ListView),
        matching: find.byType(Scrollable),
      ).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);

    final Finder backButton = find.byKey(const Key('settings.backToProfile'));
    await tester.scrollUntilVisible(
      backButton,
      300,
      scrollable: find.descendant(
        of: find.byType(SettingsPage),
        matching: find.byType(Scrollable),
      ).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(backButton);
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsNothing);
    expect(find.byKey(const Key('profile.settingsTile')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
