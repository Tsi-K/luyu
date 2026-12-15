import 'content_models.dart';

/// 学习内容之间的「下一步」关系。
///
/// 四板块里的素材本来就有教学先后：先掌握高频句，再用讲解稿成段表达，
/// 然后进情景对话，最后到口语闯关。这里把关系集中成纯函数，页面只负责
/// 展示与跳转，测试也能直接覆盖，不影响内容 JSON 的结构。
class LearningRelations {
  const LearningRelations._();

  /// 这四组表达分别对应一个同名情景对话。
  static const Map<String, String> _dialogueByExpressionGroup =
      <String, String>{
    'checkin': 'checkin',
    'room': 'room',
    'dining': 'dining',
    'shopping': 'shopping',
  };

  static final Map<String, String> _expressionGroupByDialogue =
      <String, String>{
    for (final MapEntry<String, String> e
        in _dialogueByExpressionGroup.entries)
      e.value: e.key,
  };

  /// 找到一句表达所属的分组；找不到时返回 null。
  static ExpressionGroup? expressionGroupOf(
    ContentBundle bundle,
    String itemId,
  ) {
    for (final ExpressionGroup group in bundle.expressions.groups) {
      if (group.items.any((ContentItem item) => item.id == itemId)) {
        return group;
      }
    }
    return null;
  }

  /// 学完某组表达后可以去的情景对话。
  static DialogueScene? dialogueAfterExpressionGroup(
    ContentBundle bundle,
    String groupId,
  ) {
    final String? topic = _dialogueByExpressionGroup[_semanticGroupId(groupId)];
    if (topic == null) {
      return null;
    }
    for (final DialogueScene scene in bundle.dialogue.scenes) {
      if (scene.topic == topic) {
        return scene;
      }
    }
    return null;
  }

  /// 某类情景对话里用到的表达分组。
  static String? expressionGroupAfterDialogue(String topic) =>
      _expressionGroupByDialogue[topic];

  /// 「导游带团」表达在讲解稿里落地：先读第一篇景点讲解。
  static GuideScript? guideAfterExpressionGroup(
    ContentBundle bundle,
    String groupId,
  ) {
    if (_semanticGroupId(groupId) != 'tour' ||
        bundle.guide.scripts.isEmpty) {
      return null;
    }
    final List<GuideScript> scripts = bundle.guide.scripts.toList(growable: false)
      ..sort((GuideScript a, GuideScript b) => a.order - b.order);
    for (final GuideScript script in scripts) {
      if (script.kind == 'attraction') {
        return script;
      }
    }
    return scripts.first;
  }

  /// 讲解稿对应的口语闯关在 `byType('guidePractice')` 列表中的下标。
  ///
  /// 任务 id 形如 `gp.klcc`，sourceRef 形如 `docx:practice:klcc` 或
  /// `v03:practice:afamosa`，用末尾片段与讲解稿 id 对齐即可。
  static int? guidePracticeIndexForScript(
    ContentBundle bundle,
    GuideScript script,
  ) {
    final String suffix =
        script.id.startsWith('gd.') ? script.id.substring(3) : script.id;
    final List<OralTask> tasks = bundle.oral.byType('guidePractice');
    final int index = tasks.indexWhere((OralTask task) {
      final String ref = task.sourceRef;
      return ref == suffix || ref.endsWith(':$suffix') || ref.endsWith('.$suffix');
    });
    return index < 0 ? null : index;
  }

  /// 口语闯关对应回哪篇讲解稿。
  static GuideScript? scriptForGuidePractice(
    ContentBundle bundle,
    OralTask task,
  ) {
    final String suffix = task.id.startsWith('gp.') ? task.id.substring(3) : '';
    if (suffix.isEmpty) {
      return null;
    }
    for (final GuideScript script in bundle.guide.scripts) {
      if (script.id == 'gd.$suffix' || script.id == suffix) {
        return script;
      }
    }
    return null;
  }

  /// 同主题情景对话里用到的表达，按分组顺序返回，最多 [limit] 条。
  static List<ContentItem> expressionsForDialogue(
    ContentBundle bundle,
    String topic, {
    int limit = 3,
  }) {
    final String? groupId = expressionGroupAfterDialogue(topic);
    if (groupId == null) {
      return const <ContentItem>[];
    }
    for (final ExpressionGroup group in bundle.expressions.groups) {
      if (_semanticGroupId(group.id) == groupId) {
        final List<ContentItem> items = group.items.toList(growable: false)
          ..sort((ContentItem a, ContentItem b) => a.order - b.order);
        return items.take(limit).toList(growable: false);
      }
    }
    return const <ContentItem>[];
  }

  /// 实际内容里的组 id 带 `exp.` 前缀，关系表里只写语义名。
  static String _semanticGroupId(String groupId) =>
      groupId.startsWith('exp.') ? groupId.substring(4) : groupId;
}
