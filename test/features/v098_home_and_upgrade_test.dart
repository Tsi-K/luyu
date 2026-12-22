import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/app.dart';
import 'package:lvyu/audio/audio_fake.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/core/home_guide_store.dart';
import 'package:lvyu/design/app_theme.dart';
import 'package:lvyu/features/profile/upgrade_announcement.dart';
import 'package:lvyu/features/profile/profile_page.dart';
import 'package:lvyu/features/profile/update_status_pill.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _accountJson = '{"name":"阿明","city":"吉隆坡","level":"A1",'
    '"roleId":"guide","createdAt":"2026-01-01T00:00:00.000"}';

Widget _testApp() {
  return LvyuApp(
    askProfile: false,
    repository: ContentRepository(
      loader: (String path) async => File(path).readAsStringSync(),
    ),
    recorder: FakeRecorder(),
    player: FakeSpeechPlayer(),
  );
}

String _allText(WidgetTester tester) {
  return tester
      .widgetList<RichText>(find.byType(RichText))
      .map((RichText t) => t.text.toPlainText())
      .join('\n');
}

Widget _gateHost(Widget child) {
  final SettingsController settings = SettingsController();
  final LearningController learning = LearningController();
  addTearDown(() {
    settings.dispose();
    learning.dispose();
  });
  return AppScope(
    settings: settings,
    learning: learning,
    child: MaterialApp(theme: AppTheme.light, home: child),
  );
}

void main() {
  testWidgets('首次使用指引：四步解释各区域、可上一步/下一步、走完持久化关闭；已看不再出现', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(430, 932);
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(<String, Object>{
      'lvyu.account.v1': _accountJson,
      'lvyu.onboarded.v1': true,
    });
    await tester.pumpWidget(_testApp());
    await tester.pumpAndSettle();

    expect(
        find.byKey(const ValueKey<String>('home.guide.card')), findsOneWidget);
    expect(_allText(tester), contains('初到旅语 · 四步会客'));
    expect(_allText(tester), contains('今天的第一句，已经替你选好。'));
    expect(_allText(tester), contains('第 1 / 4 步'));

    await tester.tap(find.byKey(const ValueKey<String>('home.guide.next')));
    await tester.pumpAndSettle();
    expect(_allText(tester), contains('四条路线，一步一步来。'));
    expect(_allText(tester), contains('课程 · 四区连成一条路'));

    await tester.tap(find.byKey(const ValueKey<String>('home.guide.next')));
    await tester.pumpAndSettle();
    expect(_allText(tester), contains('带着任务练，看得见成长。'));
    expect(_allText(tester), contains('练过的题、开口时长与掌握的内容'));

    await tester.tap(find.byKey(const ValueKey<String>('home.guide.prev')));
    await tester.pumpAndSettle();
    expect(_allText(tester), contains('四条路线，一步一步来。'));

    await tester.tap(find.byKey(const ValueKey<String>('home.guide.dot.4')));
    await tester.pumpAndSettle();
    expect(_allText(tester), contains('需要时，阿游就在右下角。'));
    expect(_allText(tester), contains('开始今天的练习'));

    await tester.tap(find.byKey(const ValueKey<String>('home.guide.next')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('home.guide.card')), findsNothing);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(PrefsHomeGuideStore.key), isTrue);

    // 模拟再次启动：同一持久化中已看，不再打扰首页，但今日一句等原内容仍在。
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(_testApp());
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('home.guide.card')), findsNothing);
    expect(find.text('今日开口一句'), findsWidgets);
    expect(find.text('马来西亚文旅中文'), findsOneWidget);
    expect(
        find.byKey(const ValueKey<String>('home.hero.place')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('首次使用指引可点右上角关闭，关闭状态写入持久化', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(430, 932);
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(<String, Object>{
      'lvyu.account.v1': _accountJson,
      'lvyu.onboarded.v1': true,
    });
    await tester.pumpWidget(_testApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('home.guide.close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('home.guide.card')), findsNothing);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(PrefsHomeGuideStore.key), isTrue);
  });

  testWidgets('后台更新胶囊：窄屏给阿游留位，显示进度/暂停，可打开明细继续或取消', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(430, 932);
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(<String, Object>{
      'lvyu.account.v1': _accountJson,
      'lvyu.onboarded.v1': true,
      'lvyu.guide.home.v1.seen': true,
      'lvyu.update.task.v1': jsonEncode(<String, Object>{
        'schema': 1,
        'phase': 'paused',
        'version': '0.9.9',
        'tag': 'v0.9.9',
        'assetUrl': 'https://example.com/lvyu-0.9.9.apk',
        'expectedSha256': '',
        'totalBytes': 100000,
        'receivedBytes': 38000,
        'partPath': '',
        'finalPath': '',
        'detail': 'restored-after-restart',
        'updatedAt': 1,
      }),
    });
    // 注入后台更新管理器（真实网络为不可达地址，仅用于恢复后静态展示暂停态）。
    await tester.pumpWidget(_testApp());
    await tester.pumpAndSettle();
    expect(
        find.byKey(const ValueKey<String>('update.bg.pill')), findsOneWidget);
    expect(_allText(tester), contains('应用重新打开后已暂停'));
    final Rect pill =
        tester.getRect(find.byKey(const ValueKey<String>('update.bg.pill')));
    expect(pill.right, lessThanOrEqualTo(430 - 92 + 1), reason: '窄屏右侧留出阿游位置');
    await tester.tap(find.byKey(const ValueKey<String>('update.bg.pill')));
    await tester.pumpAndSettle();
    // 胶囊位于 MaterialApp.builder（Navigator 之外）；必须经根 Navigator 真正插入弹窗路由。
    expect(find.byType(BackgroundUpdateDialog), findsOneWidget);
    expect(
        find.byKey(const ValueKey<String>('update.bg.dialog')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('update.bg.resumeButton')),
        findsOneWidget);
    expect(_allText(tester), contains('支持断点续传；无法续传时会重新下载完整安装包'));
    await tester
        .tap(find.byKey(const ValueKey<String>('update.bg.cancelButton')));
    await tester.pumpAndSettle();
    expect(_allText(tester), contains('更新下载已取消，当前版本不受影响'));
    await tester
        .tap(find.byKey(const ValueKey<String>('update.bg.doneButton')));
    await tester.pumpAndSettle();
    expect(find.byType(BackgroundUpdateDialog), findsNothing);
    expect(find.byKey(const ValueKey<String>('update.bg.pill')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('升级后首次打开弹窗：旧版用户只公告一次，展示本版四项更新并可关闭', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(430, 860);
    addTearDown(tester.view.reset);
    const String oldPrefix = 'lu' 'yu.';
    SharedPreferences.setMockInitialValues(<String, Object>{
      '${oldPrefix}onboarded.v1': true,
    });
    const UpgradeAnnouncementStore store = UpgradeAnnouncementStore();
    await tester.pumpWidget(_gateHost(const UpgradeAnnouncementGate(
      child: Scaffold(body: Center(child: Text('HOME READY'))),
    )));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(
        find.byKey(const ValueKey<String>('upgrade.dialog')), findsOneWidget);
    expect(_allText(tester), contains('欢迎升级到旅语 Lvyu v0.9.8'));
    expect(_allText(tester), contains('更名旅语 Lvyu'));
    expect(_allText(tester), contains('初到旅语 · 四步会客'));
    expect(_allText(tester), contains('南洋手帖般的首页'));
    expect(_allText(tester), contains('更新可以在后台下载'));
    expect(_allText(tester), isNot(contains('v0.9.6 新增内容')));
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    final Finder cta = find.byKey(const ValueKey<String>('upgrade.cta'));
    await tester.scrollUntilVisible(
      cta,
      180,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(cta);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('upgrade.dialog')), findsNothing);
    expect(find.text('HOME READY'), findsOneWidget);
    expect(prefs.getString(UpgradeAnnouncementStore.key), '0.9.8');
    expect(await store.shouldAnnounce(), isFalse);

    // 再次启动同一个版本不再弹窗。
    await tester.pumpWidget(_gateHost(const UpgradeAnnouncementGate(
      child: Scaffold(body: Center(child: Text('HOME AGAIN'))),
    )));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('upgrade.dialog')), findsNothing);
    expect(find.text('HOME AGAIN'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('全新安装不弹公告，但记下当前版本供下一次升级提醒', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'lvyu.onboarded.v1': true,
    });
    await tester.pumpWidget(_gateHost(const UpgradeAnnouncementGate(
      child: Scaffold(body: Center(child: Text('FRESH'))),
    )));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('upgrade.dialog')), findsNothing);
    expect(find.text('FRESH'), findsOneWidget);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(UpgradeAnnouncementStore.key), '0.9.8');
  });

  testWidgets('旧品牌键仍残留时，已公告过本版的存档不会重复弹窗', (
    WidgetTester tester,
  ) async {
    const String oldPrefix = 'lu' 'yu.';
    SharedPreferences.setMockInitialValues(<String, Object>{
      '${oldPrefix}onboarded.v1': true,
      UpgradeAnnouncementStore.key: '0.9.8',
    });
    const UpgradeAnnouncementStore store = UpgradeAnnouncementStore();
    await tester.pumpWidget(_gateHost(const UpgradeAnnouncementGate(
      child: Scaffold(body: Center(child: Text('ALREADY ANNOUNCED'))),
    )));
    await tester.pumpAndSettle();
    expect(await store.shouldAnnounce(), isFalse);
    expect(find.byKey(const ValueKey<String>('upgrade.dialog')), findsNothing);
    expect(find.text('ALREADY ANNOUNCED'), findsOneWidget);
  });

  testWidgets('已记录上一版本时，即使没有旧品牌键也会首开提醒本版更新一次', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      UpgradeAnnouncementStore.key: '0.9.7',
    });
    const UpgradeAnnouncementStore store = UpgradeAnnouncementStore();
    await tester.pumpWidget(_gateHost(const UpgradeAnnouncementGate(
      child: Scaffold(body: Center(child: Text('UPDATED'))),
    )));
    await tester.pumpAndSettle();
    expect(
        find.byKey(const ValueKey<String>('upgrade.dialog')), findsOneWidget);
    expect(_allText(tester), contains('更名旅语 Lvyu'));
    final Finder cta = find.byKey(const ValueKey<String>('upgrade.cta'));
    await tester.scrollUntilVisible(
      cta,
      180,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(cta);
    await tester.pumpAndSettle();
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(UpgradeAnnouncementStore.key), '0.9.8');
    expect(await store.shouldAnnounce(), isFalse);
  });

  testWidgets('升级公告可直达本版完整说明', (WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(430, 860);
    addTearDown(tester.view.reset);
    const String oldPrefix = 'lu' 'yu.';
    SharedPreferences.setMockInitialValues(<String, Object>{
      '${oldPrefix}onboarded.v1': true,
    });
    await tester.pumpWidget(_gateHost(const UpgradeAnnouncementGate(
      child: Scaffold(body: Center(child: Text('HOME READY'))),
    )));
    await tester.pumpAndSettle();
    final Finder viewNotes =
        find.byKey(const ValueKey<String>('upgrade.viewNotes'));
    await tester.scrollUntilVisible(viewNotes, 200,
        scrollable: find.byType(Scrollable).last);
    await tester.tap(viewNotes);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('update.whatsNewDialog')),
        findsOneWidget);
    expect(_allText(tester), contains('旅语 Lvyu v0.9.8'));
    expect(_allText(tester), contains('后台更新'));
    expect(_allText(tester), isNot(contains('\uFFFD')));
    await tester.tap(find.byKey(const ValueKey<String>('update.whatsNewDone')));
    await tester.pumpAndSettle();
    expect(find.text('HOME READY'), findsOneWidget);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(UpgradeAnnouncementStore.key), '0.9.8');
    expect(tester.takeException(), isNull);
  });

  testWidgets('「我的 → 关于」展示本版更新说明入口、文旅封面与重新打开指引', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 1400);
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(<String, Object>{
      'lvyu.account.v1': _accountJson,
      'lvyu.onboarded.v1': true,
      'lvyu.guide.home.v1.seen': true,
    });
    await tester.pumpWidget(_testApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('我的').last);
    await tester.pumpAndSettle();
    final Finder scrollable = find
        .descendant(
          of: find.byType(ProfilePage),
          matching: find.byType(Scrollable),
        )
        .first;
    final Finder aboutEntry = find.byKey(const Key('profile.about.whatsNew'));
    await tester.scrollUntilVisible(aboutEntry, 280, scrollable: scrollable);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile.aboutOrigin')), findsOneWidget);
    expect(find.text('更新说明'), findsOneWidget);
    expect(find.textContaining('v0.9.8 · 改名'), findsOneWidget);
    expect(find.textContaining('v0.9.6 新增内容'), findsNothing);
    expect(find.byKey(const Key('profile.whatsNewTile')), findsNothing,
        reason: '更新说明入口按用户要求移到关于区块，不在账号与更新里重复');
    await tester.tap(aboutEntry);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('update.whatsNewDialog')),
        findsOneWidget);
    expect(_allText(tester), contains('v0.9.8 · 完整更新说明'));
    expect(_allText(tester), contains('旅语 Lvyu v0.9.8'));
    await tester.tap(find.byKey(const ValueKey<String>('update.whatsNewDone')));
    await tester.pumpAndSettle();

    final Finder reopen = find.byKey(const Key('profile.about.reopenGuide'));
    await tester.scrollUntilVisible(reopen, 240, scrollable: scrollable);
    await tester.pumpAndSettle();
    await tester.tap(reopen);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('home.guide.sheetClose')),
        findsOneWidget);
    expect(_allText(tester), contains('初到旅语 · 四步会客'));
    expect(_allText(tester), contains('今天的第一句，已经替你选好。'));
    expect(tester.takeException(), isNull);
  });
}
