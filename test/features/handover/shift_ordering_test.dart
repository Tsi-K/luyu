import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/app.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/core/answer_shuffle.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/core/shift_controller.dart';
import 'package:lvyu/features/handover/shift_catalog.dart';
import 'package:lvyu/features/handover/shift_engine.dart';
import 'package:lvyu/features/handover/shift_models.dart';
import 'package:lvyu/features/handover/shift_task_page.dart';
import 'package:lvyu/features/home/home_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _account =
    '{"name":"阿明","city":"槟城","level":"A1","roleId":"guide",'
    '"createdAt":"2026-01-01T00:00:00.000"}';

ShiftTask _task() =>
    kShiftTasks.firstWhere((ShiftTask task) => task.id == 'guide-rain');

List<int> _rotated(int length, int shift) => <int>[
      for (int i = 0; i < length; i++) (i + shift) % length,
    ];

List<ShiftChunk> _chunksForRound(ShiftTask task, ShiftLevel level, int round) {
  return task.rounds[round].chunks
      .where((ShiftChunk chunk) => level.allowsTier(chunk.tier))
      .toList(growable: false);
}

List<int> _chunkOrder(ShiftTask task, ShiftLevel level, int round, int shift) =>
    _rotated(_chunksForRound(task, level, round).length, shift);

List<int> _fieldOrder(ShiftTask task, int field, int shift) =>
    _rotated(task.handoverFields[field].options.length, shift);

/// 与引擎同源、但独立于页面状态的合法通关路径。
List<ShiftChunk> _solveRound(ShiftSession session) {
  final ShiftRound round = session.currentRound;
  final int maxPicks = session.level.maxPicks;
  final List<ShiftChunk> usable = session.availableChunks
      .where((ShiftChunk c) =>
          !c.tags.any((String t) => round.blockedTags.containsKey(t)))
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
  testWidgets('经典交班台：词块与交接栏进入/重开均换位，判定与记录仍按原 id', (
    WidgetTester tester,
  ) async {
    final ShiftTask task = _task();
    final ShiftLevel level = ShiftLevel.a1;
    final List<List<int>> entryOrders = <List<int>>[
      for (int r = 0; r < task.rounds.length; r++)
        _chunkOrder(task, level, r, 1),
      for (int f = 0; f < task.handoverFields.length; f++)
        _fieldOrder(task, f, 1),
    ];
    final List<List<int>> resetOrders = <List<int>>[
      for (int r = 0; r < task.rounds.length; r++)
        _chunkOrder(task, level, r, 2),
      for (int f = 0; f < task.handoverFields.length; f++)
        _fieldOrder(task, f, 2),
    ];
    for (int i = 0; i < entryOrders.length; i++) {
      expect(entryOrders[i], isNot(equals(resetOrders[i])),
          reason: '第 $i 组选项应有可观察的重新洗牌');
    }

    final ShiftSession shadow = ShiftSession(task: task, level: level);
    final List<List<String>> roundPicks = <List<String>>[];
    for (int r = 0; r < shadow.totalRounds; r++) {
      final List<ShiftChunk> combo = _solveRound(shadow);
      roundPicks.add(combo.map((ShiftChunk c) => c.id).toList());
      for (final ShiftChunk chunk in combo) {
        expect(shadow.toggleChunk(chunk.id), isTrue);
      }
      expect(shadow.submitRound().accepted, isTrue);
    }
    final List<ShiftHandoverOption> expectedOptions = <ShiftHandoverOption>[];
    for (final ShiftHandoverField field in shadow.handoverFields) {
      final ShiftHandoverOption? expected = shadow.expectedOption(field);
      expect(expected, isNotNull);
      expectedOptions.add(expected!);
    }

    SharedPreferences.setMockInitialValues(<String, Object>{
      'lvyu.account.v1': _account,
      'lvyu.onboarded.v1': true,
      'lvyu.guide.home.v1.seen': true,
    });
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(430, 1600);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(LvyuApp(
      askProfile: false,
      answerShuffler: AnswerShuffler.sequence(<List<int>>[
        ...entryOrders,
        ...resetOrders,
      ]),
      repository: ContentRepository(
        loader: (String path) async => File(path).readAsStringSync(),
      ),
    ));
    await tester.pumpAndSettle();

    final Finder taskScroll = find
        .descendant(
          of: find.byType(ShiftTaskPage),
          matching: find.byType(Scrollable),
        )
        .first;
    Future<void> reveal(Finder target) async {
      await tester.scrollUntilVisible(
        target,
        240,
        scrollable: taskScroll,
        maxScrolls: 100,
      );
      await tester.pumpAndSettle();
    }

    Future<void> tapVisible(Finder target) async {
      await reveal(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    Future<List<String>> visibleChunkIds(int round, List<int> order) async {
      final List<ShiftChunk> chunks = _chunksForRound(task, level, round);
      final List<MapEntry<String, double>> items = <MapEntry<String, double>>[];
      await reveal(find.byKey(ValueKey<String>(
        'shift.chunk.${chunks[order.last].id}',
      )));
      for (final int i in order) {
        final Finder key = find.byKey(ValueKey<String>(
          'shift.chunk.${chunks[i].id}',
        ));
        items.add(
            MapEntry<String, double>(chunks[i].id, tester.getTopLeft(key).dy));
      }
      items.sort((MapEntry<String, double> a, MapEntry<String, double> b) =>
          a.value.compareTo(b.value));
      return items.map((MapEntry<String, double> e) => e.key).toList();
    }

    Future<List<String>> visibleFieldOptionIds(
      ShiftHandoverField field,
      List<int> order,
    ) async {
      final List<MapEntry<String, double>> items = <MapEntry<String, double>>[];
      await reveal(find.byKey(ValueKey<String>(
        'shift.option.${field.id}.${field.options[order.last].id}',
      )));
      for (final int i in order) {
        final Finder key = find.byKey(ValueKey<String>(
          'shift.option.${field.id}.${field.options[i].id}',
        ));
        items.add(MapEntry<String, double>(
          field.options[i].id,
          tester.getTopLeft(key).dy,
        ));
      }
      items.sort((MapEntry<String, double> a, MapEntry<String, double> b) =>
          a.value.compareTo(b.value));
      return items.map((MapEntry<String, double> e) => e.key).toList();
    }

    final NavigatorState homeNavigator =
        Navigator.of(tester.element(find.byType(HomePage)));
    homeNavigator.push<void>(MaterialPageRoute<void>(
      builder: (_) => ShiftTaskPage(task: task, initialLevel: level),
    ));
    await tester.pumpAndSettle();

    // 首次进入：第一轮词块按注入的入口顺序展示。
    expect(
      await visibleChunkIds(0, entryOrders[0]),
      <String>[
        for (final int i in entryOrders[0])
          _chunksForRound(task, level, 0)[i].id,
      ],
    );
    for (final String id in roundPicks[0]) {
      await tapVisible(find.byKey(ValueKey<String>('shift.chunk.$id')));
    }
    await tapVisible(find.byKey(const ValueKey<String>('shift.submitRound')));
    expect(
      await visibleChunkIds(1, entryOrders[1]),
      <String>[
        for (final int i in entryOrders[1])
          _chunksForRound(task, level, 1)[i].id,
      ],
    );

    // 中途重新开始：第一轮词块换成第二组顺序，之前选过的内容清空。
    await tester.tap(find.byTooltip('重新开始这一班'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('shift.submitRound')),
        findsOneWidget);
    expect(
      await visibleChunkIds(0, resetOrders[0]),
      <String>[
        for (final int i in resetOrders[0])
          _chunksForRound(task, level, 0)[i].id,
      ],
    );

    // 用重开后的新顺序完整走到交接单。
    for (int r = 0; r < task.rounds.length; r++) {
      expect(
        await visibleChunkIds(r, resetOrders[r]),
        <String>[
          for (final int i in resetOrders[r])
            _chunksForRound(task, level, r)[i].id,
        ],
      );
      for (final String id in roundPicks[r]) {
        await tapVisible(find.byKey(ValueKey<String>('shift.chunk.$id')));
      }
      await tapVisible(find.byKey(const ValueKey<String>('shift.submitRound')));
    }

    for (int f = 0; f < task.handoverFields.length; f++) {
      final ShiftHandoverField field = task.handoverFields[f];
      final List<int> order = resetOrders[task.rounds.length + f];
      expect(
        await visibleFieldOptionIds(field, order),
        <String>[for (final int i in order) field.options[i].id],
      );
    }

    final ShiftHandoverField firstField = task.handoverFields.first;
    final ShiftHandoverOption wrongOption = firstField.options.firstWhere(
      (ShiftHandoverOption option) => option.id != expectedOptions.first.id,
    );
    await tapVisible(find.byKey(ValueKey<String>(
      'shift.option.${firstField.id}.${wrongOption.id}',
    )));
    for (int f = 1; f < task.handoverFields.length; f++) {
      await tapVisible(find.byKey(ValueKey<String>(
        'shift.option.${task.handoverFields[f].id}.${expectedOptions[f].id}',
      )));
    }
    await tapVisible(
        find.byKey(const ValueKey<String>('shift.submitHandover')));
    final AppScope scope =
        AppScope.of(tester.element(find.byType(ShiftTaskPage)));
    expect(scope.shifts.isCompleted(task.id, level.code), isFalse);
    expect(find.text('对不上'), findsOneWidget);
    expect(
      find.text('有几栏和今晚的经过对不上，再对照便笺核对一下。'),
      findsOneWidget,
    );

    await tapVisible(find.byKey(ValueKey<String>(
      'shift.option.${firstField.id}.${expectedOptions.first.id}',
    )));
    await tapVisible(
        find.byKey(const ValueKey<String>('shift.submitHandover')));
    expect(scope.shifts.isCompleted(task.id, level.code), isTrue);
    expect(
      scope.shifts.records.last.fields.map((ShiftRecordField f) => f.text),
      expectedOptions.map((ShiftHandoverOption o) => o.text).toList(),
    );
  });
}
