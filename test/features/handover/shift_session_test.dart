import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/core/shift_controller.dart';
import 'package:lvyu/features/handover/shift_catalog.dart';
import 'package:lvyu/features/handover/shift_engine.dart';
import 'package:lvyu/features/handover/shift_models.dart';

ShiftTask _testTask() {
  return ShiftTask(
    id: 'test-shift',
    roleId: 'frontdesk',
    roleName: '酒店前台',
    title: '测试班次',
    hook: '测试钩子',
    teaser: '测试说明',
    shiftLine: '夜班',
    place: '测试大堂',
    guestName: '陈姐',
    materials: const <ShiftMaterial>[
      ShiftMaterial(title: '预订信息', lines: <String>['今晚 1 晚']),
    ],
    rounds: const <ShiftRound>[
      ShiftRound(
        guestText: '你好，我订了今晚的房间。',
        requiredTags: <ShiftRequirement>[ShiftRequirement('greet', '问候客人')],
        chunks: <ShiftChunk>[
          ShiftChunk(
            id: 'a0',
            label: '完整问候',
            text: '您好，欢迎光临。',
            tags: <String>{'greet'},
            tier: 0,
            note: '已问候客人。',
          ),
          ShiftChunk(
            id: 'g1',
            label: '问候并接行李',
            text: '您好，一路辛苦，行李我先帮您放好。',
            tags: <String>{'greet', 'luggage'},
            tier: 1,
            note: '已安排行李。',
          ),
          ShiftChunk(
            id: 'x0',
            label: '乱承诺',
            text: '今晚免费给您升套房。',
            tags: <String>{'bad'},
            tier: 0,
          ),
          ShiftChunk(
            id: 'c0',
            label: '问早餐',
            text: '早餐七点开始。',
            tags: <String>{'tea'},
            tier: 0,
          ),
          ShiftChunk(
            id: 'c1',
            label: '问茶',
            text: '要不要来杯热茶？',
            tags: <String>{'tea'},
            tier: 1,
          ),
        ],
        guestReply: '麻烦你了。',
        guestReplyByTag: <String, String>{'luggage': '谢谢，行李就麻烦你了。'},
        blockedTags: <String, String>{'bad': '不能随便承诺免费升房。'},
        notes: <String>['客人明天赶早班机。'],
        notesWhenAbsent: <String, String>{'luggage': '客人自己提行李。'},
      ),
      ShiftRound(
        guestText: '还有别的事吗？',
        requiredTags: <ShiftRequirement>[ShiftRequirement('bye', '道别')],
        chunks: <ShiftChunk>[
          ShiftChunk(
            id: 'bye0',
            label: '道别',
            text: '晚安，明早见。',
            tags: <String>{'bye'},
            tier: 0,
          ),
          ShiftChunk(
            id: 'bye1',
            label: '道别并确认叫醒',
            text: '晚安，明早七点叫醒您。',
            tags: <String>{'bye', 'wake'},
            tier: 1,
          ),
        ],
        guestReply: '好，谢谢。',
        guestReplyByTag: <String, String>{'wake': '对，七点见。'},
        notes: <String>['已道别。'],
      ),
    ],
    handoverFields: <ShiftHandoverField>[
      _field('f0', '行李',
          when: 'luggage', whenText: '已帮客人送行李。', unlessText: '客人自己提行李。'),
      _field('f1', '行李备注',
          when: 'luggage', whenText: '行李送上五楼。', unlessText: '行李没有送上楼。'),
      _field('f2', '叫醒',
          when: 'wake', whenText: '明早七点叫醒。', unlessText: '没有约叫醒。'),
      _field('f3', '叫醒备注',
          when: 'wake', whenText: '已登记七点叫醒。', unlessText: '不用登记叫醒。'),
    ],
    completionLine: '这一班交出去了。',
  );
}

ShiftHandoverField _field(
  String id,
  String label, {
  required String when,
  required String whenText,
  required String unlessText,
}) {
  return ShiftHandoverField(
    id: id,
    label: label,
    hint: '对照便笺',
    options: <ShiftHandoverOption>[
      ShiftHandoverOption(
        id: '${id}_yes',
        text: whenText,
        correct: true,
        whenTags: <String>{when},
      ),
      ShiftHandoverOption(
        id: '${id}_no',
        text: unlessText,
        correct: true,
        unlessTags: <String>{when},
      ),
      ShiftHandoverOption(id: '${id}_wrong', text: '记不清了'),
    ],
  );
}

/// 选出能过关、且不触碰禁止标签的组合；用于证明每一档都有可走的路径。
List<ShiftChunk>? _solveRound(ShiftSession session) {
  final List<ShiftChunk> available = session.availableChunks;
  final ShiftRound round = session.currentRound;
  final int maxPicks = session.level.maxPicks;
  bool allowed(ShiftChunk c) =>
      !c.tags.any((String t) => round.blockedTags.containsKey(t));
  final List<ShiftChunk> usable = available.where(allowed).toList();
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
  return null;
}

void main() {
  test('三档的可选话块、上限与标签规则', () {
    final ShiftTask task = _testTask();
    final ShiftSession a0 = ShiftSession(task: task, level: ShiftLevel.a0);
    final ShiftSession a1 = ShiftSession(task: task, level: ShiftLevel.a1);
    final ShiftSession a2 = ShiftSession(task: task, level: ShiftLevel.a2);

    expect(a0.availableChunks.map((ShiftChunk c) => c.id),
        <String>['a0', 'x0', 'c0']);
    expect(a1.availableChunks.map((ShiftChunk c) => c.id),
        containsAll(<String>['a0', 'g1', 'x0', 'c0', 'c1']));
    expect(
        a2.availableChunks.map((ShiftChunk c) => c.id), <String>['g1', 'c1']);
    expect(ShiftLevel.fromCode('A0'), ShiftLevel.a0);
    expect(ShiftLevel.fromCode('a2'), ShiftLevel.a2);
    expect(ShiftLevel.fromCode('A1'), ShiftLevel.a1);
    expect(ShiftLevel.fromCode('??'), ShiftLevel.a1);
    expect(a0.level.maxPicks, 2);
    expect(a1.level.maxPicks, 3);
    expect(a2.level.maxPicks, 3);
  });

  test('组合上限与取消选择', () {
    final ShiftSession session =
        ShiftSession(task: _testTask(), level: ShiftLevel.a0);
    expect(session.toggleChunk('a0'), isTrue);
    expect(session.toggleChunk('x0'), isTrue);
    expect(session.toggleChunk('c0'), isFalse);
    expect(session.selectedIds, <String>['a0', 'x0']);
    expect(session.toggleChunk('nope'), isFalse);
    expect(session.toggleChunk('x0'), isTrue);
    expect(session.selectedIds, <String>['a0']);
    expect(session.toggleChunk('c0'), isTrue);
    session.clearSelection();
    expect(session.selectedIds, isEmpty);
  });

  test('禁止标签整轮不通过，撤销后顾问提示清空', () {
    final ShiftSession session =
        ShiftSession(task: _testTask(), level: ShiftLevel.a1);
    session.toggleChunk('a0');
    session.toggleChunk('x0');
    final ShiftSubmitResult bad = session.submitRound();
    expect(bad.accepted, isFalse);
    expect(bad.message, contains('免费升房'));
    expect(session.lastCoachMessage, contains('免费升房'));
    expect(session.roundIndex, 0);
    expect(session.messages.length, 1);

    session.toggleChunk('x0');
    expect(session.lastCoachMessage, isNull);
    expect(session.missingLabels, isEmpty);
    final ShiftSubmitResult good = session.submitRound();
    expect(good.accepted, isTrue);
    expect(session.roundIndex, 1);
    expect(session.messages[1].fromGuest, isFalse);
    expect(session.messages[1].text, '您好，欢迎光临。');
    expect(session.messages[2].text, '麻烦你了。');
    expect(session.messages[3].text, '还有别的事吗？');
    expect(session.messages.length, 4);
    expect(session.notes,
        containsAll(<String>['已问候客人。', '客人明天赶早班机。', '客人自己提行李。']));
    expect(session.pathTags, <String>{'greet'});
  });

  test('缺少必需功能会给出缺项并留在本轮', () {
    final ShiftSession session =
        ShiftSession(task: _testTask(), level: ShiftLevel.a1);
    session.toggleChunk('c1');
    final ShiftSubmitResult result = session.submitRound();
    expect(result.accepted, isFalse);
    expect(result.missingLabels, <String>['问候客人']);
    expect(result.message, contains('问候客人'));
    expect(session.roundIndex, 0);
    expect(session.messages.length, 1);
    session.toggleChunk('c1');
    expect(session.missingLabels, isEmpty);
    expect(session.lastCoachMessage, isNull);
  });

  test('带可选动作的路径会改变客人回答、便笺和交班条', () {
    final ShiftSession session =
        ShiftSession(task: _testTask(), level: ShiftLevel.a1);
    session.toggleChunk('g1');
    expect(session.submitRound().accepted, isTrue);
    expect(session.notes, contains('已安排行李。'));
    expect(session.notes, isNot(contains('客人自己提行李。')));
    expect(session.messages[2].text, '谢谢，行李就麻烦你了。');
    expect(session.toggleChunk('bye1'), isTrue);
    expect(session.submitRound().accepted, isTrue);
    expect(session.awaitingHandover, isTrue);
    expect(session.inConversation, isFalse);
    expect(session.messages.last.text, '对，七点见。');
    expect(session.pathTags, <String>{'greet', 'luggage', 'bye', 'wake'});

    session.selectHandover('f0', 'f0_yes');
    expect(session.submitHandover().accepted, isFalse);
    expect(session.lastCoachMessage, contains('没有填'));
    session.selectHandover('f1', 'f1_yes');
    session.selectHandover('f2', 'f2_yes');
    session.selectHandover('f3', 'f3_yes');
    final ShiftSubmitResult done = session.submitHandover();
    expect(done.accepted, isTrue);
    expect(done.completed, isTrue);
    expect(session.completed, isTrue);
    expect(session.inConversation, isFalse);

    final record = session.buildRecord();
    expect(record.fields.length, 4);
    expect(record.fields.map((ShiftRecordField f) => f.text), <String>[
      '已帮客人送行李。',
      '行李送上五楼。',
      '明早七点叫醒。',
      '已登记七点叫醒。',
    ]);
    expect(record.taskId, 'test-shift');
    expect(record.levelCode, 'A1');
    expect(record.pathTags, containsAll(<String>['luggage', 'wake']));
    expect(session.submitHandover().accepted, isFalse);
  });

  test('没有做过的可选动作会让交班条对应栏变成「对不上」', () {
    final ShiftSession session =
        ShiftSession(task: _testTask(), level: ShiftLevel.a0);
    session.toggleChunk('a0');
    expect(session.submitRound().accepted, isTrue);
    session.toggleChunk('bye0');
    expect(session.submitRound().accepted, isTrue);
    expect(session.awaitingHandover, isTrue);

    final ShiftSubmitResult empty = session.submitHandover();
    expect(empty.accepted, isFalse);
    expect(empty.missingLabels.length, 4);

    for (final ShiftHandoverField f in session.handoverFields) {
      session.selectHandover(f.id, '${f.id}_no');
    }
    session.selectHandover('f0', 'f0_yes');
    final ShiftSubmitResult wrong = session.submitHandover();
    expect(wrong.accepted, isFalse);
    expect(wrong.wrongFields, <String>['f0']);
    expect(session.wrongFields, <String>['f0']);
    expect(session.lastCoachMessage, contains('对不上'));

    session.selectHandover('f0', 'f0_no');
    expect(session.wrongFields, isEmpty);
    expect(session.lastCoachMessage, isNull);
    final ShiftSubmitResult done = session.submitHandover();
    expect(done.completed, isTrue);
    final record = session.buildRecord();
    expect(record.fields.first.text, '客人自己提行李。');
    expect(record.pathTags, isNot(contains('luggage')));
    expect(record.pathTags, isNot(contains('wake')));
  });

  test('A2 不能碰 tier0 的起步句', () {
    final ShiftSession session =
        ShiftSession(task: _testTask(), level: ShiftLevel.a2);
    expect(session.toggleChunk('a0'), isFalse);
    expect(session.toggleChunk('bye0'), isFalse);
    expect(session.toggleChunk('g1'), isTrue);
  });

  test('三张值班卡在 A0 / A1 / A2 都有可完成的路径，且交班条四栏有唯一解', () {
    expect(kShiftTasks.map((ShiftTask t) => t.id).toSet().length, 3);
    for (final ShiftTask task in kShiftTasks) {
      expect(task.rounds.length, 3, reason: task.id);
      expect(task.handoverFields.length, 4, reason: task.id);
      expect(task.materials, isNotEmpty, reason: task.id);
      for (final ShiftLevel level in ShiftLevel.values) {
        final ShiftSession session = ShiftSession(task: task, level: level);
        for (int r = 0; r < task.rounds.length; r++) {
          final List<ShiftChunk>? combo = _solveRound(session);
          expect(combo, isNotNull,
              reason: '${task.id} ${level.code} 第 ${r + 1} 轮无解');
          for (final ShiftChunk chunk in combo!) {
            expect(session.toggleChunk(chunk.id), isTrue);
          }
          final ShiftSubmitResult result = session.submitRound();
          expect(result.accepted, isTrue,
              reason:
                  '${task.id} ${level.code} 第 ${r + 1} 轮：${result.message}');
        }
        expect(session.awaitingHandover, isTrue);

        for (final ShiftHandoverField field in task.handoverFields) {
          final List<ShiftHandoverOption> matches = field.options
              .where((ShiftHandoverOption o) => o.matches(session.pathTags))
              .toList();
          expect(matches.length, 1,
              reason:
                  '${task.id} ${level.code} / ${field.id} 正确选项数量 ${matches.length}');
          session.selectHandover(field.id, matches.single.id);
        }
        final ShiftSubmitResult handover = session.submitHandover();
        expect(handover.accepted, isTrue,
            reason: '${task.id} ${level.code} 交班条：${handover.wrongFields}');
        expect(session.completed, isTrue);
        expect(session.handoverFields.length, 4, reason: task.id);
        expect(
            session.handoverFields
                .every((ShiftHandoverField f) => f.options.length >= 2),
            isTrue);
        final record = session.buildRecord();
        expect(record.fields.length, 4);
        expect(record.fields.every((ShiftRecordField f) => f.text.isNotEmpty),
            isTrue);
        expect(session.notes, isNotEmpty, reason: task.id);
        expect(session.messages.length, 9, reason: '${task.id} 应有三轮完整对话');
      }
    }
  });
}
