import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/app.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/design/widgets/app_chrome.dart';
import 'package:lvyu/design/widgets/app_side_rail.dart';
import 'package:lvyu/features/academy/academy_catalog.dart';
import 'package:lvyu/features/academy/academy_home_page.dart';
import 'package:lvyu/features/academy/academy_models.dart';
import 'package:lvyu/features/academy/culture_bridge_page.dart';
import 'package:lvyu/features/academy/journey_node_page.dart';
import 'package:lvyu/features/academy/review_page.dart';
import 'package:lvyu/features/handover/culture_bridge_catalog.dart';
import 'package:lvyu/features/handover/ayou_companion.dart';
import 'package:lvyu/features/handover/shift_desk_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _guideAccount =
    '{"name":"阿明","city":"槟城","level":"A1","roleId":"guide",'
    '"createdAt":"2026-01-01T00:00:00.000"}';

Widget _app() => LvyuApp(
      askProfile: false,
      repository: ContentRepository(
        loader: (String path) async => File(path).readAsStringSync(),
      ),
    );

Future<void> _openDesk(
  WidgetTester tester, {
  Size size = const Size(414, 896),
  Map<String, Object> more = const <String, Object>{},
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    'lvyu.account.v1': _guideAccount,
    'lvyu.onboarded.v1': true,
      'lvyu.guide.home.v1.seen': true,
    ...more,
  });
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_app());
  await tester.pumpAndSettle();

  final Finder rail = find.byType(AppSideRail);
  final Finder nav =
      rail.evaluate().isNotEmpty ? rail : find.byType(AppBottomNav);
  await tester.tap(find.descendant(of: nav, matching: find.text('闯关')));
  await tester.pumpAndSettle();
  final Finder academyScroll = find
      .descendant(
        of: find.byType(AcademyHomePage),
        matching: find.byType(Scrollable),
      )
      .first;
  final Finder deskLink = find.byKey(const ValueKey<String>('academy.mapLink'));
  await tester.scrollUntilVisible(
    deskLink,
    240,
    scrollable: academyScroll,
    maxScrolls: 80,
  );
  await tester.pumpAndSettle();
  await tester.tap(deskLink);
  await tester.pumpAndSettle();
  expect(find.byType(ShiftDeskPage), findsOneWidget);
}

Finder _deskScroll() => find
    .descendant(
        of: find.byType(ShiftDeskPage), matching: find.byType(Scrollable))
    .first;

Future<void> _reveal(WidgetTester tester, Finder target,
    {bool up = false}) async {
  await tester.scrollUntilVisible(
    target,
    up ? -240 : 240,
    scrollable: _deskScroll(),
    maxScrolls: 60,
  );
  await tester.pumpAndSettle();
}

void main() {
  group('双线目录与过桥一句', () {
    test('八岗各八阶段、五城各七阶段，节点 ID 唯一', () {
      expect(kJobNodes, hasLength(8));
      expect(kPlaceNodes, hasLength(5));
      expect(kJourneyNodes, hasLength(13));
      for (final JourneyNode node in kJobNodes) {
        expect(node.stages, hasLength(8));
        expect(node.track, JourneyTrack.job);
      }
      for (final JourneyNode node in kPlaceNodes) {
        expect(node.stages, hasLength(7));
        expect(node.track, JourneyTrack.place);
      }
      final Set<String> ids = <String>{
        ...kJobNodes.map((JourneyNode n) => n.id),
        ...kPlaceNodes.map((JourneyNode n) => n.id),
      };
      expect(ids, hasLength(13));
    });

    test('过桥一句三语齐全，并随地点节点切换', () {
      final Set<String> placeIds =
          kPlaceNodes.map((JourneyNode n) => n.id).toSet();
      expect(kCultureBridges, hasLength(5));
      for (final CultureBridgeCard card in kCultureBridges) {
        expect(card.title.en, isNotEmpty);
        expect(card.title.ms, isNotEmpty);
        expect(card.body.en, isNotEmpty);
        expect(card.body.ms, isNotEmpty);
        for (final String id in card.placeIds) {
          expect(placeIds.contains(id), isTrue);
        }
      }
      expect(bridgePlaceForNode(nodeById('job.pickup')), 'place.kl');
      expect(bridgePlaceForNode(nodeById('job.checkin')), 'place.penang');
      expect(bridgePlaceForNode(nodeById('job.guide')), 'place.melaka');
      expect(bridgePlaceForNode(nodeById('job.emergency')), 'place.sabah');
      expect(bridgePlaceForNode(nodeById('place.melaka')), 'place.melaka');

      final List<CultureBridgeCard> penang =
          cultureBridgesForPlace('place.penang');
      expect(penang.first.id, 'table');
      expect(penang.last.id, 'alternative');
      expect(penang.any((CultureBridgeCard c) => c.id == 'address'), isFalse);
      expect(cultureBridgesForPlace('place.sarawak').first.id, 'address');
    });
  });

  testWidgets('双线地图：岗位线八站与地点线五城同图，锁定站可看目标但不能开跑', (
    WidgetTester tester,
  ) async {
    await _openDesk(tester);

    // 首访默认推荐岗位线第一站「机场接机」，唯一主按钮开启闯关。
    final Finder first = find.byKey(
      const ValueKey<String>('desk.station.job.pickup'),
    );
    expect(first, findsOneWidget);
    expect(find.text('机场接机'), findsWidgets);
    expect(
        find.byKey(const ValueKey<String>('shift.deskStart')), findsOneWidget);
    expect(find.text('可开始'), findsOneWidget);

    // 同线的第二站处于未解锁态：可以选中读目标和先修条件，但不出现开跑按钮。
    final Finder second =
        find.byKey(const ValueKey<String>('desk.job.checkin'));
    await _reveal(tester, second, up: true);
    await tester.tap(second);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('desk.station.job.checkin')),
      findsOneWidget,
    );
    expect(find.text('待解锁'), findsOneWidget);
    expect(find.textContaining('先通过「机场接机」'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('shift.deskStart')), findsNothing);

    // 地点线是独立的一条线：吉隆坡首站可开始。
    final Finder kl = find.byKey(const ValueKey<String>('desk.place.kl'));
    await _reveal(tester, kl, up: true);
    await tester.tap(kl);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('desk.station.place.kl')),
      findsOneWidget,
    );
    expect(find.text('吉隆坡'), findsWidgets);
    expect(
        find.byKey(const ValueKey<String>('shift.deskStart')), findsOneWidget);

    // 切换到槟城：能看 B1/A2 目标与阶段预告，但先要过吉隆坡。
    await tester.tap(find.byKey(const ValueKey<String>('desk.place.penang')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('desk.station.place.penang')),
      findsOneWidget,
    );
    expect(find.textContaining('先通过「吉隆坡」'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('shift.deskStart')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('主按钮把当前站点交给 JourneyNodePage 的六阶段路线', (
    WidgetTester tester,
  ) async {
    await _openDesk(tester);
    final Finder start = find.byKey(const ValueKey<String>('shift.deskStart'));
    await _reveal(tester, start);
    await tester.tap(start);
    await tester.pumpAndSettle();
    expect(find.byType(JourneyNodePage), findsOneWidget);
    // 页面内能看到本关的阶段名称（听辨门、词汇桥等）。
    expect(find.text('听辨门'), findsWidgets);
    expect(find.text('词汇桥'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('存档里的星级、解锁与到期错题会直接改变值班图状态', (
    WidgetTester tester,
  ) async {
    final JourneyNode pickup = kJobNodes.first;
    final List<int> starPattern = <int>[3, 2, 2, 1, 1, 1];
    final Map<String, int> stageStars = <String, int>{
      // 存档只点亮六个核心步；0.9.3 的两步加练不参与清关闸门。
      for (int i = 0; i < starPattern.length; i++)
        pickup.stages[i].id: starPattern[i],
    };
    final String academy = jsonEncode(<String, Object?>{
      'version': 1,
      'xp': 86,
      'stageStars': stageStars,
      'stageDates': <String, String>{},
      'studyDays': <String>[],
      'dailyDay': '',
      'dailyDone': <String>[],
      'reviews': <String, Object?>{
        'job.checkin.listening.bad': <String, Object?>{
          'id': 'job.checkin.listening.bad',
          'category': 'vocabulary',
          'format': 'listeningMeaning',
          'prompt': '听音选义：押金',
          'options': <String>['deposit', 'luggage', 'flight'],
          'correctIndex': 0,
          'explanation': '押金是 deposit。',
          'dueAt': '2020-01-01T00:00:00.000',
          'createdAt': '2019-12-31T00:00:00.000',
          'step': 0,
          'lapses': 1,
          'sourceNodeId': 'job.checkin',
        },
      },
      'reviewSessions': 0,
    });
    await _openDesk(
      tester,
      more: <String, Object>{'lvyu.academy.v1': academy},
    );

    // 上一关通关后推荐下一站「酒店入住」，默认卡随之更新。
    expect(
      find.byKey(const ValueKey<String>('desk.station.job.checkin')),
      findsOneWidget,
    );
    expect(find.text('可开始'), findsOneWidget);
    final Finder progress = find.textContaining('岗位线 1/8');
    await _reveal(tester, progress);
    expect(progress, findsOneWidget);
    expect(find.textContaining('累计 10 星'), findsOneWidget);

    // 回看已通关的机场接机：核心六步 18 星加两步加练共 24 星；10/24 星。
    final Finder pickupChip =
        find.byKey(const ValueKey<String>('desk.job.pickup'));
    await _reveal(tester, pickupChip, up: true);
    await tester.tap(pickupChip);
    await tester.pumpAndSettle();
    expect(find.textContaining('已通关 · 10/24 星'), findsOneWidget);
    expect(find.text('再练一次，刷新星级'), findsOneWidget);

    // 到期的错题出现为一张独立回炉入口，点进去是统一的 ReviewPage。
    final Finder reviewCard =
        find.byKey(const ValueKey<String>('desk.reviewCard'));
    await _reveal(tester, reviewCard);
    expect(find.textContaining('回炉站 · 今天有 1 题'), findsOneWidget);
    await tester.tap(reviewCard);
    await tester.pumpAndSettle();
    expect(find.byType(ReviewPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('文化桥随选中站点换卡，阿游可拖动并切换三语现场提示', (
    WidgetTester tester,
  ) async {
    await _openDesk(tester);

    // 默认机场接机归属吉隆坡：先看到称呼与支付，再看通用表达桥。
    await tester.tap(find.byKey(const ValueKey<String>('desk.cultureButton')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('culture.sheet')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('culture.card.address')),
        findsOneWidget);
    expect(find.byKey(const ValueKey<String>('culture.card.payment')),
        findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('culture.card.alternative')),
      findsOneWidget,
    );
    expect(
        find.byKey(const ValueKey<String>('culture.card.table')), findsNothing);
    final Finder closeCulture =
        find.byKey(const ValueKey<String>('culture.close'));
    await tester.ensureVisible(closeCulture);
    await tester.pumpAndSettle();
    await tester.tap(closeCulture);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('culture.sheet')), findsNothing);

    // 选中槟城（未解锁也可预览）：过桥一句换成当地最相关的餐桌忌口。
    await tester.tap(find.byKey(const ValueKey<String>('desk.place.penang')));
    await tester.pumpAndSettle();
    expect(find.textContaining('过桥一句 · 清真、素食与忌口'), findsOneWidget);

    // 0.8.3：阿游升级为全局浮层（页面内旧浮标不再重复出现）。
    // 默认左下，拖向右侧并上移后停在手指位置；此时选中槟城为锁定站，点开给现场提示。
    final Finder dock = find.byKey(const ValueKey<String>('ayou.dock'));
    expect(dock, findsOneWidget);
    final Offset before = tester.getCenter(dock);
    await tester.drag(dock, const Offset(200, -120));
    await tester.pumpAndSettle();
    final Offset after = tester.getCenter(dock);
    expect(after.dx, greaterThan(before.dx + 150));
    expect(after.dy, lessThan(before.dy));
    expect(find.byType(ShiftDeskPage), findsOneWidget);
    expect(find.byType(AyouDockLayer), findsNothing,
        reason: '有全局阿游时交班台不再叠一个页面内阿游');
    await tester.tap(dock);
    await tester.pumpAndSettle();
    final Finder bubble = find.byKey(const ValueKey<String>('ayou.bubble'));
    expect(bubble, findsOneWidget);
    expect(
      tester
          .widget<Text>(
              find.byKey(const ValueKey<String>('ayou.bubble.message')))
          .data,
      contains('这一站还要先通过「吉隆坡」'),
    );
    // 关闭气泡后不遮挡页面按钮。
    await tester.tap(find.byKey(const ValueKey<String>('ayou.bubble.close')));
    await tester.pumpAndSettle();
    expect(bubble, findsNothing);
    expect(find.byType(ShiftDeskPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('过桥一句的主按钮进入文化桥题库，而不是另开一套本地题', (
    WidgetTester tester,
  ) async {
    await _openDesk(tester);
    await tester.tap(find.byKey(const ValueKey<String>('desk.cultureButton')));
    await tester.pumpAndSettle();
    final Finder practice =
        find.byKey(const ValueKey<String>('culture.practice'));
    await tester.ensureVisible(practice);
    await tester.pumpAndSettle();
    await tester.tap(practice);
    await tester.pumpAndSettle();
    expect(find.byType(CultureBridgePage), findsOneWidget);
    expect(find.byType(ShiftDeskPage), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
