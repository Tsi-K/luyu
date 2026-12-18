import '../../core/shift_controller.dart';
import 'shift_models.dart';

/// 对话里的一条气泡。
class ShiftMessage {
  const ShiftMessage({required this.fromGuest, required this.text});

  final bool fromGuest;
  final String text;
}

class ShiftSubmitResult {
  const ShiftSubmitResult({
    required this.accepted,
    this.completed = false,
    this.missingLabels = const <String>[],
    this.wrongFields = const <String>[],
    this.message,
  });

  final bool accepted;
  final bool completed;
  final List<String> missingLabels;
  final List<String> wrongFields;
  final String? message;
}

/// 一局交班训练的全部可推导状态。
///
/// 规则只有两条：
/// 1. 每轮回应必须覆盖所有必需功能，且不能带上本轮不合适的承诺；
/// 2. 交班条四问必须与这次实际走过的事实一致。
///
/// 可选功能会改变客人的回答、写入便笺的事实，并进一步改变交班条里正确的话。
class ShiftSession {
  ShiftSession({required this.task, required this.level}) {
    assert(task.rounds.isNotEmpty, '交班任务至少要有一轮回应');
    assert(task.handoverFields.length == 4, '交班条固定四问');
    _messages.add(
      ShiftMessage(fromGuest: true, text: task.rounds.first.guestText),
    );
  }

  final ShiftTask task;
  final ShiftLevel level;

  int roundIndex = 0;
  bool awaitingHandover = false;
  bool completed = false;

  final Set<String> pathTags = <String>{};
  final List<String> selectedIds = <String>[];
  final List<ShiftMessage> _messages = <ShiftMessage>[];
  final List<String> _notes = <String>[];
  final Map<String, String> handover = <String, String>{};

  String? lastCoachMessage;
  List<String> missingLabels = <String>[];
  List<String> wrongFields = <String>[];

  List<ShiftMessage> get messages => List<ShiftMessage>.unmodifiable(_messages);
  List<String> get notes => List<String>.unmodifiable(_notes);
  List<ShiftHandoverField> get handoverFields => task.handoverFields;

  bool get inConversation => !awaitingHandover && !completed;
  int get totalRounds => task.rounds.length;
  int get roundNumber => roundIndex + 1;
  ShiftRound get currentRound => task.rounds[roundIndex];
  bool get allHandoverFilled =>
      handoverFields.every((ShiftHandoverField f) => handover[f.id] != null);

  List<ShiftChunk> get availableChunks => task.rounds[roundIndex].chunks
      .where((ShiftChunk c) => level.allowsTier(c.tier))
      .toList(growable: false);

  List<ShiftChunk> get selectedChunks => <ShiftChunk>[
        for (final String id in selectedIds)
          availableChunks.firstWhere((ShiftChunk c) => c.id == id),
      ];

  Set<String> get selectedTags => <String>{
        for (final ShiftChunk chunk in selectedChunks) ...chunk.tags,
      };

  /// 添/撤一块话。超过本轮可选上限时返回 false。
  bool toggleChunk(String id) {
    if (completed || awaitingHandover) return false;
    if (selectedIds.contains(id)) {
      selectedIds.remove(id);
      _clearRoundFeedback();
      return true;
    }
    final bool exists = availableChunks.any((ShiftChunk c) => c.id == id);
    if (!exists || selectedIds.length >= level.maxPicks) return false;
    selectedIds.add(id);
    _clearRoundFeedback();
    return true;
  }

  void clearSelection() {
    selectedIds.clear();
    _clearRoundFeedback();
  }

  void _clearRoundFeedback() {
    lastCoachMessage = null;
    missingLabels = <String>[];
  }

  ShiftSubmitResult submitRound() {
    if (completed || awaitingHandover) {
      return const ShiftSubmitResult(accepted: false, message: '这一班已经走到了交班环节。');
    }
    final ShiftRound round = currentRound;
    final List<ShiftChunk> chosen = selectedChunks;
    if (chosen.isEmpty) {
      lastCoachMessage = '先从下面选出要说的内容。';
      missingLabels = <String>[];
      return ShiftSubmitResult(accepted: false, message: lastCoachMessage);
    }

    final Set<String> tags = <String>{
      for (final ShiftChunk chunk in chosen) ...chunk.tags,
    };
    final List<String> blocked = <String>[
      for (final String tag in round.blockedTags.keys)
        if (tags.contains(tag)) round.blockedTags[tag]!,
    ];
    if (blocked.isNotEmpty) {
      final String message = blocked.join(' ');
      lastCoachMessage = message;
      missingLabels = <String>[];
      return ShiftSubmitResult(accepted: false, message: message);
    }

    final List<ShiftRequirement> missing = round.requiredTags
        .where((ShiftRequirement r) => !tags.contains(r.tag))
        .toList(growable: false);
    if (missing.isNotEmpty) {
      missingLabels = missing.map((ShiftRequirement r) => r.label).toList();
      final String message = '客人还在等您：${missingLabels.join('、')}。';
      lastCoachMessage = message;
      return ShiftSubmitResult(
        accepted: false,
        missingLabels: missingLabels,
        message: message,
      );
    }

    // 1) 学习者的话真正发出去。
    _messages.add(
      ShiftMessage(
        fromGuest: false,
        text: chosen.map((ShiftChunk c) => c.text).join(),
      ),
    );
    pathTags.addAll(tags);

    // 2) 实际做出的可选动作写进便笺；没做的也留下可核对的「未做」记录。
    for (final ShiftChunk chunk in chosen) {
      if (chunk.note != null) _addNoteUnique(chunk.note!);
    }
    for (final String note in round.notes) {
      _addNoteUnique(note);
    }
    round.notesWhenAbsent.forEach((String tag, String note) {
      if (!tags.contains(tag)) _addNoteUnique(note);
    });

    // 3) 同一条客人回应由本轮实际选中的功能标签决定。
    String guestReply = round.guestReply;
    for (final MapEntry<String, String> entry
        in round.guestReplyByTag.entries) {
      if (tags.contains(entry.key)) {
        guestReply = entry.value;
        break;
      }
    }
    _messages.add(ShiftMessage(fromGuest: true, text: guestReply));

    // 4) 推进到下一轮，或进入交班条。
    selectedIds.clear();
    lastCoachMessage = null;
    missingLabels = <String>[];
    if (roundIndex + 1 < task.rounds.length) {
      roundIndex++;
      _messages.add(
        ShiftMessage(fromGuest: true, text: currentRound.guestText),
      );
    } else {
      awaitingHandover = true;
    }
    return const ShiftSubmitResult(accepted: true);
  }

  void _addNoteUnique(String note) {
    if (!_notes.contains(note)) _notes.add(note);
  }

  ShiftHandoverOption? expectedOption(ShiftHandoverField field) {
    for (final ShiftHandoverOption option in field.options) {
      if (option.matches(pathTags)) return option;
    }
    return null;
  }

  void selectHandover(String fieldId, String optionId) {
    if (!awaitingHandover || completed) return;
    final ShiftHandoverField field =
        handoverFields.firstWhere((ShiftHandoverField f) => f.id == fieldId);
    if (!field.options.any((ShiftHandoverOption o) => o.id == optionId)) return;
    handover[fieldId] = optionId;
    wrongFields = <String>[];
    lastCoachMessage = null;
  }

  ShiftSubmitResult submitHandover() {
    if (!awaitingHandover) {
      return const ShiftSubmitResult(accepted: false, message: '先把客人的事接完。');
    }
    if (completed) {
      return const ShiftSubmitResult(
          accepted: false, message: '这张交班条已经交给下一班了。');
    }
    final List<ShiftHandoverField> blank = handoverFields
        .where((ShiftHandoverField f) => handover[f.id] == null)
        .toList(growable: false);
    if (blank.isNotEmpty) {
      lastCoachMessage = '交班条还有 ${blank.length} 栏没有填。';
      return ShiftSubmitResult(
        accepted: false,
        missingLabels: blank.map((ShiftHandoverField f) => f.label).toList(),
        message: lastCoachMessage,
      );
    }

    final List<String> wrong = <String>[];
    for (final ShiftHandoverField field in handoverFields) {
      final ShiftHandoverOption? expected = expectedOption(field);
      if (expected == null || expected.id != handover[field.id]) {
        wrong.add(field.id);
      }
    }
    if (wrong.isNotEmpty) {
      wrongFields = wrong;
      lastCoachMessage = '有几栏和今晚的经过对不上，再对照便笺核对一下。';
      return ShiftSubmitResult(
        accepted: false,
        wrongFields: wrong,
        message: lastCoachMessage,
      );
    }

    completed = true;
    wrongFields = <String>[];
    lastCoachMessage = null;
    return const ShiftSubmitResult(accepted: true, completed: true);
  }

  ShiftRecord buildRecord() {
    final DateTime now = DateTime.now();
    String handoverText(ShiftHandoverField field) {
      for (final ShiftHandoverOption option in field.options) {
        if (option.id == handover[field.id]) return option.text;
      }
      return '';
    }

    return ShiftRecord(
      id: '${task.id}-${now.microsecondsSinceEpoch}',
      taskId: task.id,
      taskTitle: task.title,
      roleId: task.roleId,
      roleName: task.roleName,
      levelCode: level.code,
      completedAt: now,
      fields: <ShiftRecordField>[
        for (final ShiftHandoverField field in handoverFields)
          ShiftRecordField(
            label: field.label,
            text: handoverText(field),
          ),
      ],
      pathTags: pathTags.toList(growable: false),
    );
  }
}
