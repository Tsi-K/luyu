import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/app.dart';
import 'package:luyu/content/content_repository.dart';
import 'package:luyu/core/app_scope.dart';
import 'package:luyu/design/widgets/app_chrome.dart';
import 'package:luyu/features/handover/shift_catalog.dart';
import 'package:luyu/features/handover/shift_desk_page.dart';
import 'package:luyu/features/handover/shift_engine.dart';
import 'package:luyu/features/handover/shift_models.dart';
import 'package:luyu/features/handover/shift_task_page.dart';
import 'package:luyu/features/home/home_page.dart';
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
  return LuyuApp(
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
    'luyu.account.v1': account,
    'luyu.onboarded.v1': true,
    ...more,
  });
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_app());
  await tester.pumpAndSettle();
}

Finder _homeScroll() => find
    .descendant(of: find.byType(HomePage), matching: find.byType(Scrollable))
    .first;

Finder _taskScroll() => find
    .descendant(
      of: find.byType(ShiftTaskPage),
      matching: find.byType(Scrollable),
    )
    .first;

Finder _deskScroll() => find
    .descendant(
      of: find.byType(ShiftDeskPage),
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
  testWidgets('手机端：首页进入交班台，三轮回话、交班条与档案完整走通', (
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

    final Finder homeCard =
        find.byKey(const ValueKey<String>('home.shiftCard'));
    await _reveal(tester, homeCard, _homeScroll());
    await tester.tap(homeCard);
    await tester.pumpAndSettle();
    expect(find.byType(ShiftTaskPage), findsOneWidget);
    expect(find.byType(ShiftDeskPage), findsNothing);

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
    final String? stored = prefs.getString('luyu.shifts.v1');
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
    expect(find.textContaining('已交出去 1 张交班条'), findsOneWidget);
    final Finder doneCard = find.byKey(
      ValueKey<String>('shift.task.${task.id}'),
    );
    await _reveal(tester, doneCard, _deskScroll());
    expect(
      find.descendant(of: doneCard, matching: find.text('再走一遍')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('宽屏：首页交班卡可进值班台，切换档位会换掉可用话块', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester, const Size(1280, 800), account: _accountA0);

    final Finder homeCard =
        find.byKey(const ValueKey<String>('home.shiftCard'));
    final Finder deskLink = find.byKey(
      const ValueKey<String>('home.shiftDeskLink'),
    );
    await _reveal(tester, deskLink, _homeScroll());
    expect(homeCard, findsOneWidget);
    expect(find.textContaining('3 张值班卡'), findsWidgets);

    await tester.tap(deskLink);
    await tester.pumpAndSettle();
    expect(find.byType(ShiftDeskPage), findsOneWidget);
    for (final ShiftTask task in kShiftTasks) {
      final Finder card = find.byKey(ValueKey<String>('shift.task.${task.id}'));
      await _reveal(tester, card, _deskScroll());
      expect(
        card,
        findsOneWidget,
      );
    }
    expect(tester.takeException(), isNull);

    await tester.tap(
      find.descendant(
        of: find.byType(AppTopBar),
        matching: find.byIcon(Icons.arrow_back_rounded),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ShiftDeskPage), findsNothing);

    await _reveal(tester, homeCard, _homeScroll(), up: true);
    await tester.tap(homeCard);
    await tester.pumpAndSettle();
    expect(find.byType(ShiftTaskPage), findsOneWidget);

    // 账号是 A0；初始只应拿到 tier0 的整句，切到 A2 后换成压缩句与半句。
    final Finder a0Chip = find.byKey(const ValueKey<String>('shift.level.A0'));
    await _reveal(tester, a0Chip, _taskScroll());
    expect(a0Chip, findsOneWidget);
    final ShiftTask task = _guideTask();
    final ShiftChunk laterChunk = task.rounds.first.chunks.firstWhere(
      (ShiftChunk c) => !ShiftLevel.a0.allowsTier(c.tier),
    );
    Finder chunkKey(ShiftChunk c) =>
        find.byKey(ValueKey<String>('shift.chunk.${c.id}'));

    final Finder a2Chip = find.byKey(const ValueKey<String>('shift.level.A2'));
    await _reveal(tester, a2Chip, _taskScroll());
    await tester.tap(a2Chip);
    await tester.pumpAndSettle();
    await _reveal(tester, chunkKey(laterChunk), _taskScroll());
    expect(chunkKey(laterChunk), findsOneWidget);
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
      more: <String, Object>{'luyu.shifts.v1': seeded},
    );

    final Finder homeCard =
        find.byKey(const ValueKey<String>('home.shiftCard'));
    await _reveal(tester, homeCard, _homeScroll());
    expect(find.textContaining('这一档已交过班'), findsOneWidget);

    // 首页值班卡整张仍可直接进这一班；值班台入口单独可点。
    final Finder deskLink = find.byKey(
      const ValueKey<String>('home.shiftDeskLink'),
    );
    await _reveal(tester, deskLink, _homeScroll());
    await tester.tap(deskLink);
    await tester.pumpAndSettle();
    expect(find.byType(ShiftDeskPage), findsOneWidget);
    expect(find.textContaining('已交出去 1 张交班条'), findsOneWidget);
    final Finder doneCard =
        find.byKey(const ValueKey<String>('shift.task.guide-rain'));
    await _reveal(tester, doneCard, _deskScroll());
    expect(
      find.descendant(of: doneCard, matching: find.text('再走一遍')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
