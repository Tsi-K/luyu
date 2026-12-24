import 'dart:convert';
import 'dart:io';
import 'dart:ui' show PointerDeviceKind;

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
      of: find.byKey(const ValueKey<String>('desk.inspector.scroll')),
      matching: find.byType(Scrollable),
    )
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

  testWidgets('地理闯关地图：真实锚点可下钻，十三站仍保留原解锁与预览规则', (
    WidgetTester tester,
  ) async {
    await _openDesk(tester, size: const Size(390, 844));

    // 西马区域视图只显示真实锚点；雪隆两处紧邻锚点先合并为入口，不是虚构地点。
    expect(find.byKey(const ValueKey<String>('desk.geo.map')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('desk.anchor.cluster.klang')),
        findsOneWidget);
    // v0.10.1：浮标默认落到底部站点详情卡内，不再预占地图面积。
    // 它仍可拖动到整页任何安全位置（含地图），见下方拖动回归。
    final Rect inspectorRect = tester
        .getRect(find.byKey(const ValueKey<String>('desk.inspector.phone')));
    final Rect dockRect =
        tester.getRect(find.byKey(const ValueKey<String>('ayou.dock')));
    expect(dockRect.top, greaterThanOrEqualTo(inspectorRect.top));
    expect(dockRect.bottom, lessThanOrEqualTo(inspectorRect.bottom));
    expect(dockRect.left, greaterThanOrEqualTo(inspectorRect.left));
    expect(dockRect.right, lessThanOrEqualTo(inspectorRect.right));
    final Finder first = find.byKey(
      const ValueKey<String>('desk.station.job.pickup'),
    );
    expect(first, findsOneWidget);
    expect(find.text('机场接机'), findsWidgets);
    await _reveal(
        tester, find.byKey(const ValueKey<String>('shift.deskStart')));
    expect(
        find.byKey(const ValueKey<String>('shift.deskStart')), findsOneWidget);
    expect(find.text('可开始'), findsOneWidget);

    // 点雪隆入口拆为 KLIA 与吉隆坡两个真实锚点，再下钻到机场站。
    await tester.tap(
        find.byKey(const ValueKey<String>('desk.anchor.cluster.klang')),
        kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('desk.anchor.anchor.klia')),
        findsOneWidget);
    expect(find.byKey(const ValueKey<String>('desk.anchor.anchor.kl')),
        findsOneWidget);
    await tester
        .tap(find.byKey(const ValueKey<String>('desk.anchor.anchor.klia')));
    await tester.pumpAndSettle();
    expect(
        find.byKey(const ValueKey<String>('desk.job.pickup')), findsOneWidget);
    expect(tester.takeException(), isNull);

    // 回到西马区域，点乔治市/槟城锚点，同城展开三个真实归属站。
    await tester.tap(find.byKey(const ValueKey<String>('desk.region.west')));
    await tester.pumpAndSettle();
    await tester
        .tap(find.byKey(const ValueKey<String>('desk.anchor.anchor.penang')));
    await tester.pumpAndSettle();
    final Finder second =
        find.byKey(const ValueKey<String>('desk.job.checkin'));
    expect(second, findsOneWidget);
    await tester.tap(second);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('desk.station.job.checkin')),
      findsOneWidget,
    );
    expect(find.text('待解锁'), findsOneWidget);
    expect(find.textContaining('先通过「机场接机」'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('shift.deskStart')), findsNothing);

    // 地点线与岗位线平行：吉隆坡首站可开始，可回到区域后下钻。
    await tester.tap(find.byKey(const ValueKey<String>('desk.region.west')));
    await tester.pumpAndSettle();
    await tester
        .tap(find.byKey(const ValueKey<String>('desk.anchor.cluster.klang')));
    await tester.pumpAndSettle();
    await tester
        .tap(find.byKey(const ValueKey<String>('desk.anchor.anchor.kl')));
    await tester.pumpAndSettle();
    final Finder kl = find.byKey(const ValueKey<String>('desk.place.kl'));
    expect(kl, findsOneWidget);
    await tester.tap(kl);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('desk.station.place.kl')),
      findsOneWidget,
    );
    expect(find.text('吉隆坡'), findsWidgets);
    await _reveal(
        tester, find.byKey(const ValueKey<String>('shift.deskStart')));
    expect(
        find.byKey(const ValueKey<String>('shift.deskStart')), findsOneWidget);

    // 回到西马区域，下钻槟城锚点；地点站与岗位站同属乔治市，未解锁仍可看先修。
    await tester.tap(find.byKey(const ValueKey<String>('desk.region.west')));
    await tester.pumpAndSettle();
    await tester
        .tap(find.byKey(const ValueKey<String>('desk.anchor.anchor.penang')));
    await tester.pumpAndSettle();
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

  testWidgets('存档星级、解锁与到期错题实时改变地理地图与站卡状态', (
    WidgetTester tester,
  ) async {
    final JourneyNode pickup = kJobNodes.first;
    final List<int> starPattern = <int>[3, 2, 2, 1, 1, 1];
    final Map<String, int> stageStars = <String, int>{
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
    expect(
      find.byKey(const ValueKey<String>('desk.station.job.checkin')),
      findsOneWidget,
    );
    expect(find.text('可开始'), findsOneWidget);
    final Finder progress = find.textContaining('岗位线 1/8');
    await _reveal(tester, progress);
    expect(progress, findsOneWidget);
    expect(find.textContaining('累计 10 星'), findsOneWidget);

    // 机场接机已通关；其真实锚点 KLIA 同城展开后出现独立站徽章，可回看星级。
    await tester
        .tap(find.byKey(const ValueKey<String>('desk.anchor.cluster.klang')));
    await tester.pumpAndSettle();
    await tester
        .tap(find.byKey(const ValueKey<String>('desk.anchor.anchor.klia')));
    await tester.pumpAndSettle();
    final Finder pickupChip =
        find.byKey(const ValueKey<String>('desk.job.pickup'));
    expect(pickupChip, findsOneWidget);
    await tester.tap(pickupChip);
    await tester.pumpAndSettle();
    expect(find.textContaining('已通关 · 10/24 星'), findsOneWidget);
    expect(find.text('再练一次，刷新星级'), findsOneWidget);

    // 到期错题是独立叠加：站卡仍可复习，地图徽章显示到期数。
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

    // 回到西马区域，下钻槟城并选中地点站（未解锁也可预览）：过桥一句换成当地最相关的餐桌忌口。
    await tester.tap(find.byKey(const ValueKey<String>('desk.region.west')));
    await tester.pumpAndSettle();
    await tester
        .tap(find.byKey(const ValueKey<String>('desk.anchor.anchor.penang')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('desk.place.penang')));
    await tester.pumpAndSettle();
    expect(find.textContaining('过桥一句 · 清真、素食与忌口'), findsOneWidget);

    // 0.8.3：阿游升级为全局浮层（页面内旧浮标不再重复出现）。
    // 默认左下，拖向右侧并上移后停在手指位置；此时选中槟城为锁定站，点开给现场提示。
    final Finder dock = find.byKey(const ValueKey<String>('ayou.dock'));
    expect(dock, findsOneWidget);
    final Rect phoneInspector = tester
        .getRect(find.byKey(const ValueKey<String>('desk.inspector.phone')));
    final Offset before = tester.getCenter(dock);
    expect(before.dy, greaterThan(phoneInspector.top),
        reason: 'v0.10.1 默认停入详情卡，不预占地图');
    // 单指把它从卡片拖到地图上方，再拖回底部详情框内；两处都不再被夹住。
    await tester.drag(dock, const Offset(-190, -250));
    await tester.pumpAndSettle();
    final Offset overMap = tester.getCenter(dock);
    expect(overMap.dx, lessThan(before.dx - 150));
    expect(overMap.dy, lessThan(phoneInspector.top - 20));
    await tester.drag(dock, const Offset(0, 210));
    await tester.pumpAndSettle();
    final Offset backInCard = tester.getCenter(dock);
    expect(backInCard.dy, greaterThan(phoneInspector.top + 20),
        reason: '拖标可以自由回到详情卡内部，而不被底栏避让上限挡住');
    expect(backInCard.dy, lessThan(phoneInspector.bottom));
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

  testWidgets('v0.10.1 地图：文旅图鉴覆盖十六州区，可开关、点看并可读三语出处', (
    WidgetTester tester,
  ) async {
    await _openDesk(tester, size: const Size(390, 844));

    // 西马概览显示七个重点文旅短名，覆盖北马、霹雳、彭亨、柔佛与东海岸；
    // 它们自动避让站点锚点，比如怡保短名会让到乔治市锚点下方。
    for (final String id in <String>[
      'langkawi',
      'ipoh_old_town',
      'taman_negara',
      'tioman',
      'desaru',
      'redang',
      'kota_bharu',
      // 邦咯岛小圆徽自动左移避让怡保短名，概览也能见到。
      'pangkor',
      // 金马仑小圆徽自动移到怡保短名下方，也保留在概览。
      'cameron_highlands',
    ]) {
      expect(find.byKey(ValueKey<String>('desk.atlas.$id')), findsOneWidget,
          reason: '西马概览应含文旅参考点 $id');
    }
    // 小圆徽不硬压在锚点或重要短名上；放大有空间时再出现，目录仍列全。
    for (final String id in <String>[
      'kuala_perlis',
      'lenggong',
      'sekinchan',
      'port_dickson',
    ]) {
      expect(find.byKey(ValueKey<String>('desk.atlas.$id')), findsNothing,
          reason: '概览空间不足时 $id 应避让而不是叠字');
    }
    // 邻接锚点的三级条目只在更深尺度出现，不把概览挤满；东马属于另一区域。
    expect(find.byKey(const ValueKey<String>('desk.atlas.petronas_towers')),
        findsNothing);
    expect(find.byKey(const ValueKey<String>('desk.atlas.gunung_mulu')),
        findsNothing);

    // 点开一级条目可读具体文旅摘要、参考点性质与真实出处。
    await tester.tap(find.byKey(const ValueKey<String>('desk.atlas.langkawi')));
    await tester.pumpAndSettle();
    final Finder sheet =
        find.byKey(const ValueKey<String>('culture.atlas.item.sheet'));
    expect(sheet, findsOneWidget);
    expect(find.text('浮罗交怡（兰卡威）'), findsOneWidget);
    expect(find.textContaining('安达曼海'), findsOneWidget);
    expect(find.textContaining('不是景区入口'), findsOneWidget);
    expect(find.textContaining('naturallylangkawi.my'), findsOneWidget);
    await tester
        .tap(find.byKey(const ValueKey<String>('culture.atlas.item.close')));
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);

    // 图鉴目录离线列出全部条目，可从目录进入单个条目详情。
    await tester
        .tap(find.byKey(const ValueKey<String>('desk.atlas.directory')));
    await tester.pumpAndSettle();
    final Finder directory =
        find.byKey(const ValueKey<String>('culture.atlas.directory'));
    expect(directory, findsOneWidget);
    expect(find.text('马来西亚文旅图鉴'), findsOneWidget);
    expect(find.textContaining('31 处背景知识'), findsOneWidget);
    expect(
        find.byKey(const ValueKey<String>('culture.atlas.item.kuala_perlis')),
        findsOneWidget);
    await tester.tap(
        find.byKey(const ValueKey<String>('culture.atlas.item.kuala_perlis')));
    await tester.pumpAndSettle();
    // 目录仍在下层，因此标题在条目弹层和目录行各出现一次。
    expect(find.text('玻璃市港口'), findsNWidgets(2));
    expect(find.textContaining('前往浮罗交怡的门户'), findsWidgets);
    await tester
        .tap(find.byKey(const ValueKey<String>('culture.atlas.item.close')));
    await tester.pumpAndSettle();
    // 关闭条目详情后目录仍在；用返回键关闭整层。
    expect(directory, findsOneWidget);
    // 模拟系统返回键/遮罩返回关闭底部弹层。
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(directory, findsNothing);

    // 关闭文旅层只影响背景图鉴，不改变闯关站、选中项或进度。
    expect(find.byKey(const ValueKey<String>('desk.station.job.pickup')),
        findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('desk.atlas.toggle')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('desk.atlas.langkawi')),
        findsNothing);
    expect(find.byKey(const ValueKey<String>('desk.atlas.toggle')),
        findsOneWidget);
    expect(find.byKey(const ValueKey<String>('desk.station.job.pickup')),
        findsOneWidget);

    // 重新打开并切东马：海口与海岛分布在沙巴、砂拉越两端。
    await tester.tap(find.byKey(const ValueKey<String>('desk.atlas.toggle')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('desk.region.east')));
    await tester.pumpAndSettle();
    for (final String id in <String>[
      'gunung_mulu',
      'niah',
      'sibu',
      'sepilok',
      'sipadan',
    ]) {
      expect(find.byKey(ValueKey<String>('desk.atlas.$id')), findsOneWidget,
          reason: '东马概览应含文旅参考点 $id');
    }
    // 纳闽与KK锚点的可见区重叠时先让小圆徽避让，不抢锚点点击；仍在图鉴目录。
    expect(
        find.byKey(const ValueKey<String>('desk.atlas.labuan')), findsNothing);
    expect(find.byKey(const ValueKey<String>('desk.atlas.langkawi')),
        findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('v0.10.1 Android式单指触摸平移地图，不依赖外层多点手势识别', (
    WidgetTester tester,
  ) async {
    await _openDesk(tester, size: const Size(390, 844));
    final Finder gesture =
        find.byKey(const ValueKey<String>('desk.geo.gesture'));
    final Rect mapRect = tester.getRect(gesture);
    final Finder cluster =
        find.byKey(const ValueKey<String>('desk.anchor.cluster.klang'));
    final Offset before = tester.getCenter(cluster);

    // 以 Android/触摸语义发原始单指事件，像手指一样从底图空白处往左拖。
    final TestGesture drag = await tester.startGesture(
      mapRect.topLeft + Offset(mapRect.width * 0.75, mapRect.height * 0.62),
      kind: PointerDeviceKind.touch,
    );
    await drag.moveBy(const Offset(-58, 0));
    await tester.pump();
    await drag.up();
    await tester.pumpAndSettle();
    final Offset afterDrag = tester.getCenter(cluster);
    expect(afterDrag.dx, lessThan(before.dx - 45), reason: '单指触摸平移应让地图内容随手左移');
    expect((afterDrag.dy - before.dy).abs(), lessThan(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('v0.10.1 连续放大不传送到推荐站，缩回后相机位置保持不变', (
    WidgetTester tester,
  ) async {
    // 连续用 + 放大时不跟随推荐站传送；达到同城阅读尺度只展开
    // 视野中心最近的真实锚点 KL，选中站仍在 KLIA 也绝不改相机中心。
    await _openDesk(tester, size: const Size(390, 844));
    final Finder zoomIn = find.byKey(const ValueKey<String>('desk.zoom.in'));
    for (int i = 0; i < 3; i += 1) {
      await tester.tap(zoomIn);
      await tester.pumpAndSettle();
    }
    final Finder klHub =
        find.byKey(const ValueKey<String>('desk.anchor.anchor.kl'));
    final Finder kliaHub =
        find.byKey(const ValueKey<String>('desk.anchor.anchor.klia'));
    expect(klHub, findsOneWidget);
    expect(kliaHub, findsOneWidget);
    final Offset klAtZoom3 = tester.getCenter(klHub);
    await tester.tap(zoomIn);
    await tester.pumpAndSettle();
    // 地点在画面边缘时不硬展开、也不偷偷移动相机；可继续拖动到视野内。
    expect(find.byKey(const ValueKey<String>('desk.job.pickup')), findsNothing,
        reason: '不能因为当前选中机场站就传送到 KLIA');
    expect(find.byKey(const ValueKey<String>('desk.job.dining')), findsNothing,
        reason: '视野边缘的锚点不会被强行拉入中心');
    expect(find.byKey(const ValueKey<String>('desk.anchor.anchor.kl')),
        findsOneWidget,
        reason: '未强制切到任何城市详情，地图锚点仍在原位');
    await tester.tap(find.byKey(const ValueKey<String>('desk.zoom.out')));
    await tester.pumpAndSettle();
    expect(klHub, findsOneWidget);
    final Offset klAfterRoundTrip = tester.getCenter(klHub);
    expect(klAfterRoundTrip.dx, closeTo(klAtZoom3.dx, 1.0));
    expect(klAfterRoundTrip.dy, closeTo(klAtZoom3.dy, 1.0),
        reason: '放大再缩回，相机未被重设到某城市');
    expect(find.byKey(const ValueKey<String>('desk.station.job.pickup')),
        findsOneWidget);

    // 再放大到同城阅读尺度，用 Android 式单指把视野移向雪隆南部：
    // 细节层按“当前视野中心”自动切到 KL；继续上移自然切到 KLIA，
    // 不需要点返回或重置，证明放大后的详情只是可移动地图的一层。
    await tester.tap(zoomIn);
    await tester.pumpAndSettle();
    final Rect mapRect = tester.getRect(
      find.byKey(const ValueKey<String>('desk.geo.gesture')),
    );
    final TestGesture firstPan = await tester.startGesture(
      mapRect.center,
      kind: PointerDeviceKind.touch,
    );
    await firstPan.moveBy(const Offset(63, -155));
    await tester.pump();
    await firstPan.up();
    await tester.pumpAndSettle();
    expect(
        find.byKey(const ValueKey<String>('desk.job.dining')), findsOneWidget,
        reason: '拖到视野中心后按当前最近锚点 KL 展开，而非锁死');
    expect(find.byKey(const ValueKey<String>('desk.job.pickup')), findsNothing);
    expect(find.byKey(const ValueKey<String>('desk.anchor.anchor.kl')),
        findsNothing,
        reason: '同城站徽章是视野细节层，不是固定的城市锁定');

    final TestGesture secondPan = await tester.startGesture(
      mapRect.center,
      kind: PointerDeviceKind.touch,
    );
    await secondPan.moveBy(const Offset(0, -150));
    await tester.pump();
    await secondPan.up();
    await tester.pumpAndSettle();
    expect(
        find.byKey(const ValueKey<String>('desk.job.pickup')), findsOneWidget,
        reason: '手指继续上移，相机南移到 KLIA 最近处，详情随之切换');
    expect(find.byKey(const ValueKey<String>('desk.job.dining')), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
