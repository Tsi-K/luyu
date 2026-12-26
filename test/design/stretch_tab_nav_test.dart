import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/app.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/design/app_theme.dart';
import 'package:lvyu/design/theme_presets.dart';
import 'package:lvyu/design/tokens.dart';
import 'package:lvyu/design/widgets/app_chrome.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _account =
    '{"name":"阿明","city":"吉隆坡","level":"A1","createdAt":"2026-01-01T00:00:00.000"}';

const List<AppNavItem> _latinItems = <AppNavItem>[
  AppNavItem(
      icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: 'Home'),
  AppNavItem(
      icon: Icons.menu_book_outlined,
      activeIcon: Icons.menu_book_rounded,
      label: 'Courses'),
  AppNavItem(
      icon: Icons.explore_outlined,
      activeIcon: Icons.explore_rounded,
      label: 'Challenges'),
  AppNavItem(
      icon: Icons.insights_outlined,
      activeIcon: Icons.insights_rounded,
      label: 'Progress'),
  AppNavItem(
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
      label: 'Me'),
];

/// 与真实外壳相同的主题与交互回调；不借助页面正文，只观察导航材质本身。
class _BottomNavHarness extends StatefulWidget {
  const _BottomNavHarness({
    this.preset = 'santai',
    this.brightness = Brightness.light,
    this.reduceMotion = false,
  });

  final String preset;
  final Brightness brightness;
  final bool reduceMotion;

  @override
  State<_BottomNavHarness> createState() => _BottomNavHarnessState();
}

class _BottomNavHarnessState extends State<_BottomNavHarness> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.forPreset(widget.preset, widget.brightness),
      builder: (BuildContext context, Widget? child) {
        if (!widget.reduceMotion) {
          return child!;
        }
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        );
      },
      home: Scaffold(
        bottomNavigationBar: AppBottomNav(
          items: _latinItems,
          currentIndex: _index,
          onSelect: (int i) => setState(() => _index = i),
        ),
      ),
    );
  }
}

Future<void> _pumpNav(
  WidgetTester tester, {
  String preset = 'santai',
  Brightness brightness = Brightness.light,
  bool reduceMotion = false,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    _BottomNavHarness(
      preset: preset,
      brightness: brightness,
      reduceMotion: reduceMotion,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _pumpDesk(
  WidgetTester tester, {
  String settingsJson = '{"language":"en"}',
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    'lvyu.account.v1': _account,
    'lvyu.onboarded.v1': true,
    'lvyu.guide.home.v1.seen': true,
    'lvyu.guide.coachmark.v1.seen': true,
    'lvyu.settings.v1': settingsJson,
  });
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(1280, 900);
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
}

Color _highlightColor(WidgetTester tester, String key) {
  final DecoratedBox box = tester.widget<DecoratedBox>(
    find.byKey(ValueKey<String>(key)),
  );
  return (box.decoration as BoxDecoration).color!;
}

void main() {
  testWidgets('手机伸缩标签：选中胶囊从图标扩成带字药丸，切换时移动并随字宽伸缩', (
    WidgetTester tester,
  ) async {
    await _pumpNav(tester);
    final Finder highlight =
        find.byKey(const ValueKey<String>('bottomNav.highlight'));
    expect(
      find.byKey(const ValueKey<String>('bottomNav.tray')),
      findsOneWidget,
      reason: '底栏应有独立的圆角托盘，而不是旧的全宽直线栏',
    );
    expect(highlight, findsOneWidget);
    final Rect homeCapsule = tester.getRect(highlight);
    expect(homeCapsule.width, greaterThan(88), reason: '首页胶囊需要容纳图标和 Home 标签');
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Courses'), findsNothing, reason: '未选中的栏目只露图标，不铺满文字');
    expect(find.text('Challenges'), findsNothing);

    await tester.tap(find.byKey(const ValueKey<String>('bottomNav.item.3')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final Rect mid = tester.getRect(highlight);
    expect(mid.left, greaterThan(homeCapsule.left + 0.1),
        reason: '胶囊应在移向新栏目的途中');
    expect(mid.width, greaterThan(homeCapsule.width + 0.1),
        reason: 'Progress 比 Home 长，途中应看到胶囊正在变宽');
    expect(find.text('Progress'), findsOneWidget, reason: '新选中项的标签在伸展时出现');

    await tester.pumpAndSettle();
    final Rect settled = tester.getRect(highlight);
    expect(settled.width, greaterThan(homeCapsule.width + 5),
        reason: '落位后胶囊宽度跟上 Progress 的文字长度');
    final Rect activeItem = tester.getRect(
      find.byKey(const ValueKey<String>('bottomNav.item.3')),
    );
    expect(settled.left, closeTo(activeItem.left, 0.6),
        reason: '高亮与第三个可点槽位左边界重合');
    expect(settled.right, closeTo(activeItem.right, 0.6),
        reason: '高亮与第三个可点槽位右边界重合');
    expect(
        tester.getCenter(highlight).dx,
        closeTo(
            tester
                .getCenter(
                    find.byKey(const ValueKey<String>('bottomNav.item.3')))
                .dx,
            0.6));
    expect(find.text('Progress'), findsOneWidget);
    expect(find.text('Home'), findsNothing, reason: '旧选中项缩回后只剩图标');
    expect(tester.takeException(), isNull);
  });

  testWidgets('伸缩标签用主题实色配高对比前景：经典与汽水、亮暗各有自己的配色', (
    WidgetTester tester,
  ) async {
    for (final Brightness brightness in Brightness.values) {
      await _pumpNav(tester, preset: 'santai', brightness: brightness);
      final AppPalette palette =
          AppThemePresets.paletteFor('santai', brightness);
      expect(_highlightColor(tester, 'bottomNav.highlight'), palette.primary,
          reason: '经典主题选中胶囊使用品牌主色而不是黑色');
      final Icon on = tester.widget<Icon>(
        find.byKey(const ValueKey<String>('bottomNav.icon.0.on')),
      );
      expect(on.color, palette.onPrimary, reason: '主色胶囊上的图标使用配对前景色');
      final DecoratedBox tray = tester.widget<DecoratedBox>(
        find.byKey(const ValueKey<String>('bottomNav.tray')),
      );
      expect((tray.decoration as BoxDecoration).color, palette.surfaceRaised);
    }

    await _pumpNav(tester, preset: 'mango');
    final AppPalette mango =
        AppThemePresets.paletteFor('mango', Brightness.light);
    final AppFizzTheme fizz = mango.fizz!;
    expect(_highlightColor(tester, 'bottomNav.highlight'), fizz.pop(0),
        reason: '汽水主题的实色选中胶囊直接取该栏目自己的汽水色');
    expect(
      tester
          .widget<Icon>(
              find.byKey(const ValueKey<String>('bottomNav.icon.0.on')))
          .color,
      fizz.onPop(0),
    );
    expect(
      tester
          .widget<Icon>(
              find.byKey(const ValueKey<String>('bottomNav.icon.1.off')))
          .color,
      fizz.pop(1),
      reason: '未选中图标仍保留汽水多色身份',
    );

    await tester.tap(find.byKey(const ValueKey<String>('bottomNav.item.1')));
    await tester.pumpAndSettle();
    expect(_highlightColor(tester, 'bottomNav.highlight'), fizz.pop(1));
    expect(
      tester
          .widget<Icon>(
              find.byKey(const ValueKey<String>('bottomNav.icon.1.on')))
          .color,
      fizz.onPop(1),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('系统减弱动态效果时，伸缩标签直接落位、不经过中间宽度', (
    WidgetTester tester,
  ) async {
    await _pumpNav(tester, reduceMotion: true);
    final Finder highlight =
        find.byKey(const ValueKey<String>('bottomNav.highlight'));
    final Rect start = tester.getRect(highlight);
    await tester.tap(find.byKey(const ValueKey<String>('bottomNav.item.3')));
    await tester.pump();
    final Rect end = tester.getRect(highlight);
    expect(end.left, greaterThan(start.left + 20));
    expect(end.width, greaterThan(start.width + 5));
    expect(
        end.left,
        closeTo(
          tester
              .getRect(find.byKey(const ValueKey<String>('bottomNav.item.3')))
              .left,
          0.6,
        ));
    expect(tester.takeException(), isNull);
  });

  testWidgets('桌面侧栏沿用同一压力：选中项横向抽成主题胶囊，英文长标签让宽度真正变化', (
    WidgetTester tester,
  ) async {
    await _pumpDesk(tester);
    expect(find.byKey(const ValueKey<String>('sideRail.tray')), findsOneWidget,
        reason: '侧栏也有统一材质的圆角托盘');
    final Finder highlight =
        find.byKey(const ValueKey<String>('sideRail.highlight'));
    expect(highlight, findsOneWidget);
    final Rect start = tester.getRect(highlight);
    expect(start.width, greaterThan(135));
    final Finder home = find.descendant(
      of: find.byKey(const ValueKey<String>('sideRail.item.0')),
      matching: find.text('Home'),
    );
    expect(home, findsOneWidget, reason: '展开的主导航当前项带文字');
    expect(find.text('Challenges'), findsNothing,
        reason: '未选中栏目收起为图标，不把整列文字都亮出来');

    await tester.tap(find.byKey(const ValueKey<String>('sideRail.item.2')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final Rect mid = tester.getRect(highlight);
    expect(mid.top, greaterThan(start.top + 0.1),
        reason: '胶囊沿纵向滑到 Challenge 所在行');
    expect(mid.width, greaterThan(start.width + 0.1),
        reason: 'Challenges 较长，抽出的宽度应超出 Home 的胶囊');
    expect(
      find.descendant(
        of: find.byKey(const ValueKey<String>('sideRail.item.2')),
        matching: find.text('Challenges'),
      ),
      findsOneWidget,
    );

    await tester.pumpAndSettle();
    final Rect end = tester.getRect(highlight);
    expect(end.top, greaterThan(start.top + 100));
    expect(end.width, greaterThan(start.width + 20));
    final Finder active = find.byKey(const ValueKey<String>('sideRail.item.2'));
    expect(end.left, closeTo(tester.getRect(active).left, 0.6));
    expect(end.right, closeTo(tester.getRect(active).right, 0.6));
    expect(
      find.descendant(of: active, matching: find.text('Challenges')),
      findsOneWidget,
    );
    expect(find.text('Home'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
