import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/app.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/design/widgets/app_chrome.dart';
import 'package:lvyu/design/widgets/app_side_rail.dart';
import 'package:lvyu/features/academy/academy_catalog.dart';
import 'package:lvyu/features/academy/academy_home_page.dart';
import 'package:lvyu/features/academy/academy_models.dart';
import 'package:lvyu/features/handover/shift_catalog.dart';
import 'package:lvyu/features/handover/shift_desk_page.dart';
import 'package:lvyu/features/handover/shift_engine.dart';
import 'package:lvyu/features/handover/shift_models.dart';
import 'package:lvyu/features/handover/shift_task_page.dart';
import 'package:lvyu/features/academy/stage_player_page.dart';
import 'package:lvyu/features/home/home_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _accountA1 =
    '{"name":"阿明","city":"槟城","level":"A1","roleId":"guide",'
    '"createdAt":"2026-01-01T00:00:00.000"}';
const String _accountA0 =
    '{"name":"小安","city":"槟城","level":"A0","roleId":"guide",'
    '"createdAt":"2026-01-01T00:00:00.000"}';

ShiftTask _guideTask() =>
    kShiftTasks.firstWhere((ShiftTask task) => task.id == 'guide-rain');

Widget _app() {
  return LvyuApp(
    askProfile: false,
    repository: ContentRepository(
      loader: (String path) async => File(path).readAsStringSync(),
    ),
  );
}

Future<void> _pumpApp(
  WidgetTester tester,
  Size size, {
  String account = _accountA1,
  Map<String, Object> more = const <String, Object>{},
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    'lvyu.account.v1': account,
    'lvyu.onboarded.v1': true,
    'lvyu.guide.home.v1.seen': true,
    ...more,
  });
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_app());
  await tester.pumpAndSettle();
}

Future<void> _openChallengeTab(WidgetTester tester) async {
  final Finder rail = find.byType(AppSideRail);
  await tester.tap(find.byKey(ValueKey<String>(
      '${rail.evaluate().isNotEmpty ? 'sideRail' : 'bottomNav'}.item.2')));
  await tester.pumpAndSettle();
}

Finder _academyScroll() => find
    .descendant(
      of: find.byType(AcademyHomePage),
      matching: find.byType(Scrollable),
    )
    .first;

Finder _taskScroll() => find
    .descendant(
      of: find.byType(ShiftTaskPage),
      matching: find.byType(Scrollable),
    )
    .first;

Finder _deskScroll() => find
    .descendant(
      of: find.byKey(const ValueKey<String>('desk.inspector.scroll')),
      matching: find.byType(Scrollable),
    )
    .first;

Future<void> _reveal(
  WidgetTester tester,
  Finder target,
  Finder scrollable, {
  bool up = false,
}) async {
  await tester.scrollUntilVisible(
    target,
    up ? -240 : 240,
    scrollable: scrollable,
    maxScrolls: 80,
  );
  await tester.pumpAndSettle();
}

/// 为界面操作求一条合法路径；与引擎同源，但不驱动页面里的会话。
List<ShiftChunk> _solveRound(ShiftSession session) {
  final ShiftRound round = session.currentRound;
  final int maxPicks = session.level.maxPicks;
  final List<ShiftChunk> usable = session.availableChunks
      .where(
        (ShiftChunk c) =>
            !c.tags.any((String t) => round.blockedTags.containsKey(t)),
      )
      .toList();
  final List<List<ShiftChunk>> combos = <List<ShiftChunk>>[];

  void collect(int start, List<ShiftChunk> chosen) {
    if (chosen.isNotEmpty) combos.add(List<ShiftChunk>.of(chosen));
    if (chosen.length == maxPicks) return;
    for (int i = start; i < usable.length; i++) {
      chosen.add(usable[i]);
      collect(i + 1, chosen);
      chosen.removeLast();
    }
  }

  collect(0, <ShiftChunk>[]);
  for (final List<ShiftChunk> combo in combos) {
    final Set<String> tags = <String>{
      for (final ShiftChunk c in combo) ...c.tags,
    };
    if (round.requiredTags
        .every((ShiftRequirement r) => tags.contains(r.tag))) {
      return combo;
    }
  }
  throw StateError('第 ${session.roundNumber} 轮没有可解组合');
}

void main() {
  testWidgets('手机端：经典交班任务（旧版直接入口）三轮回话、交班条与档案完整走通', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester, const Size(414, 896));

    final ShiftTask task = _guideTask();
    final ShiftLevel level = ShiftLevel.a1;
    final List<List<String>> roundPicks = <List<String>>[];
    final List<Map<String, String>> handoverPicks = <Map<String, String>>[];
    final ShiftSession shadow = ShiftSession(task: task, level: level);

    for (int r = 0; r < shadow.totalRounds; r++) {
      final List<ShiftChunk> combo = _solveRound(shadow);
      roundPicks.add(combo.map((ShiftChunk c) => c.id).toList());
      for (final ShiftChunk chunk in combo) {
        expect(shadow.toggleChunk(chunk.id), isTrue);
      }
      expect(shadow.submitRound().accepted, isTrue);
    }
    expect(shadow.awaitingHandover, isTrue);
    for (final ShiftHandoverField field in shadow.handoverFields) {
      final ShiftHandoverOption? expected = shadow.expectedOption(field);
      expect(expected, isNotNull);
      handoverPicks.add(<String, String>{field.id: expected!.id});
      shadow.selectHandover(field.id, expected.id);
    }
    expect(shadow.submitHandover().accepted, isTrue);

    // 0.8.0 起首页交班卡进入新通关体系；旧版值班卡页面保留为历史实战界面，
    // 这里直接推入以继续保护三轮回话、交接单与旧档案兼容性。
    Navigator.of(tester.element(find.byType(HomePage))).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ShiftTaskPage(task: task, initialLevel: level),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ShiftTaskPage), findsOneWidget);

    for (int r = 0; r < roundPicks.length; r++) {
      for (final String id in roundPicks[r]) {
        final Finder chunk = find.byKey(ValueKey<String>('shift.chunk.$id'));
        await _reveal(tester, chunk, _taskScroll());
        await tester.tap(chunk);
        await tester.pumpAndSettle();
      }
      final Finder submit = find.byKey(
        const ValueKey<String>('shift.submitRound'),
      );
      await _reveal(tester, submit, _taskScroll());
      await tester.tap(submit);
      await tester.pumpAndSettle();
    }

    expect(
      find.byKey(const ValueKey<String>('shift.submitHandover')),
      findsOneWidget,
    );
    for (final Map<String, String> pick in handoverPicks) {
      for (final MapEntry<String, String> entry in pick.entries) {
        final Finder option = find.byKey(
          ValueKey<String>('shift.option.${entry.key}.${entry.value}'),
        );
        await _reveal(tester, option, _taskScroll());
        await tester.tap(option);
        await tester.pumpAndSettle();
      }
    }
    final Finder passSlip = find.byKey(
      const ValueKey<String>('shift.submitHandover'),
    );
    await _reveal(tester, passSlip, _taskScroll());
    await tester.tap(passSlip);
    await tester.pumpAndSettle();

    expect(find.byType(ShiftTaskPage), findsOneWidget);
    final Finder firstField = find.byKey(
      const ValueKey<String>('shift.record.field.0'),
    );
    await _reveal(tester, firstField, _taskScroll());
    expect(firstField, findsOneWidget);
    final BuildContext taskContext = tester.element(find.byType(ShiftTaskPage));
    expect(
      AppScope.of(taskContext).shifts.isCompleted(task.id, level.code),
      isTrue,
    );
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? stored = prefs.getString('lvyu.shifts.v1');
    expect(stored, isNotNull);
    final List<dynamic> decoded = jsonDecode(stored!) as List<dynamic>;
    expect(decoded, hasLength(1));
    expect(
      (decoded.single as Map<String, dynamic>)['taskId'],
      task.id,
    );

    final Finder backToDesk = find.byKey(
      const ValueKey<String>('shift.backToDesk'),
    );
    await _reveal(tester, backToDesk, _taskScroll());
    await tester.tap(backToDesk);
    await tester.pumpAndSettle();
    expect(find.byType(ShiftDeskPage), findsOneWidget);
    final Finder archive = find.textContaining('已交出去 1 张交班条');
    await _reveal(tester, archive, _deskScroll());
    expect(archive, findsOneWidget);
    // 旧交班条仍是可回看的历史；新的星级进度由 AcademyController 管理。
    expect(find.byType(ShiftDeskPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('宽屏：闯关页继续按钮直达推荐阶段，通关图入口可打开双线地图', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester, const Size(1280, 800), account: _accountA0);
    await _openChallengeTab(tester);

    final Finder deskLink =
        find.byKey(const ValueKey<String>('academy.mapLink'));
    await _reveal(tester, deskLink, _academyScroll());
    expect(find.byType(AcademyHomePage), findsOneWidget);

    await tester.tap(deskLink);
    await tester.pumpAndSettle();
    expect(find.byType(ShiftDeskPage), findsOneWidget);
    // 地理地图与等价站表都在同一页：站表可核对十三站与原目录一一对应。
    expect(find.byKey(const ValueKey<String>('desk.geo.map')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('desk.view.toggle')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('desk.stationTable')),
        findsOneWidget);
    for (final JourneyNode node in kJobNodes) {
      expect(find.byKey(ValueKey<String>('desk.table.${node.id}')),
          findsOneWidget);
    }
    for (final JourneyNode node in kPlaceNodes) {
      expect(find.byKey(ValueKey<String>('desk.table.${node.id}')),
          findsOneWidget);
    }
    await tester.tap(find.byKey(const ValueKey<String>('desk.view.toggle')));
    await tester.pumpAndSettle();
    // 宽屏下切回地图：雪隆入口拆为两个真实锚点，下钻吉隆坡可预览餐厅岗。
    await tester
        .tap(find.byKey(const ValueKey<String>('desk.anchor.cluster.klang')));
    await tester.pumpAndSettle();
    await tester
        .tap(find.byKey(const ValueKey<String>('desk.anchor.anchor.kl')));
    await tester.pumpAndSettle();
    final Finder dining = find.byKey(const ValueKey<String>('desk.job.dining'));
    expect(dining, findsOneWidget);
    await tester.tap(dining);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('desk.station.job.dining')),
      findsOneWidget,
    );
    expect(find.textContaining('先通过「酒店入住」'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('desk.region.west')));
    await tester.pumpAndSettle();
    await tester
        .tap(find.byKey(const ValueKey<String>('desk.anchor.anchor.penang')));
    await tester.pumpAndSettle();
    final Finder penang =
        find.byKey(const ValueKey<String>('desk.place.penang'));
    expect(penang, findsOneWidget);
    await tester.tap(penang);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('desk.station.place.penang')),
      findsOneWidget,
    );
    expect(find.textContaining('先通过「吉隆坡」'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(
      find.descendant(
        of: find.byType(AppTopBar),
        matching: find.byIcon(Icons.arrow_back_rounded),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ShiftDeskPage), findsNothing);

    // 闯关页顶部主按钮直接继续阿游推荐的下一阶段；地图只负责选站。
    final Finder startNext =
        find.byKey(const ValueKey<String>('academy.continue'));
    await _reveal(tester, startNext, _academyScroll(), up: true);
    expect(find.textContaining('南洋通关'), findsWidgets);
    await tester.tap(startNext);
    await tester.pumpAndSettle();
    expect(find.byType(StagePlayerPage), findsOneWidget);
    expect(
        find.byKey(const ValueKey<String>('stage.option.0')), findsOneWidget);
    expect(find.text('六步闯关'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('已保存的交班记录在重启后仍显示在值班台与首页', (
    WidgetTester tester,
  ) async {
    final String seeded = jsonEncode(<Map<String, Object>>[
      <String, Object>{
        'id': 'old-run',
        'taskId': 'guide-rain',
        'taskTitle': '雨天的山路',
        'roleId': 'guide',
        'roleName': '导游 / 领队',
        'levelCode': 'A1',
        'completedAt': '2026-12-17T10:00:00.000',
        'fields': <Map<String, String>>[
          <String, String>{'label': '交给谁', 'text': '景区接待处王师傅'},
        ],
        'pathTags': <String>['plan', 'wheelchair'],
      },
    ]);
    await _pumpApp(
      tester,
      const Size(414, 896),
      more: <String, Object>{'lvyu.shifts.v1': seeded},
    );

    // 旧版交班档案仍由 ShiftController 读回，供经典值班卡与旧记录回看；
    // 新首页卡不再以“是否在旧版交过班”作为主状态。
    expect(
      AppScope.of(tester.element(find.byType(HomePage))).shifts.records,
      hasLength(1),
    );
    await _openChallengeTab(tester);

    final Finder deskLink =
        find.byKey(const ValueKey<String>('academy.mapLink'));
    await _reveal(tester, deskLink, _academyScroll());
    expect(find.textContaining('下一站'), findsWidgets);
    await tester.tap(deskLink);
    await tester.pumpAndSettle();
    expect(find.byType(ShiftDeskPage), findsOneWidget);
    final Finder archive = find.textContaining('已交出去 1 张交班条');
    await _reveal(tester, archive, _deskScroll());
    expect(archive, findsOneWidget);
    await _reveal(
      tester,
      find.byKey(const ValueKey<String>('desk.station.job.pickup')),
      _deskScroll(),
      up: true,
    );
    expect(find.text('机场接机'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
