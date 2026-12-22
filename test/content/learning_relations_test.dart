import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/content/content_models.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/content/learning_relations.dart';

/// 四板块之间的「下一步」必须能对上真实内容包的 id。
///
/// 真实内容里的表达组带 `exp.` 前缀，而口语任务的 sourceRef 可能带
/// `docx:practice:` 或 `v03:practice:` 前缀；这里直接读 assets/content，
/// 避免页面看起来有链接、点进去却找不到对象的假关系。
void main() {
  late ContentBundle bundle;

  setUpAll(() async {
    final ContentLoadResult result = await ContentRepository(
      loader: (String path) async => File(path).readAsStringSync(),
    ).load();
    expect(result.hasErrors, isFalse, reason: '${result.issues}');
    bundle = result.bundle;
  });

  test('表达组 → 同主题情景对话：checkin 带 exp. 前缀也能找到', () {
    final ExpressionGroup group = bundle.expressions.groups.firstWhere(
      (ExpressionGroup g) => g.id == 'exp.checkin',
    );
    final DialogueScene? scene = LearningRelations.dialogueAfterExpressionGroup(
      bundle,
      group.id,
    );
    expect(scene, isNotNull);
    expect(scene!.topic, 'checkin');
    expect(LearningRelations.expressionGroupOf(bundle, group.items.first.id),
        same(group));
    expect(LearningRelations.expressionsForDialogue(bundle, 'checkin',
            limit: 3).length,
        3);
  });

  test('导游带团表达 → 第一篇景点讲解', () {
    final ExpressionGroup group = bundle.expressions.groups.firstWhere(
      (ExpressionGroup g) => g.id == 'exp.tour',
    );
    final GuideScript? script = LearningRelations.guideAfterExpressionGroup(
      bundle,
      group.id,
    );
    expect(script, isNotNull);
    expect(script!.kind, 'attraction');
  });

  test('每道讲解闯关都能对回讲解稿，且下标与 byType 列表一致', () {
    final List<OralTask> tasks = bundle.oral.byType('guidePractice');
    expect(tasks, isNotEmpty);
    for (int i = 0; i < tasks.length; i++) {
      final OralTask task = tasks[i];
      final GuideScript? script =
          LearningRelations.scriptForGuidePractice(bundle, task);
      expect(script, isNotNull, reason: '${task.id} 找不到来源讲解稿');
      expect(
        LearningRelations.guidePracticeIndexForScript(bundle, script!),
        i,
        reason: '${task.id} 的下标不一致',
      );
    }
  });

  test('同一情景对话重复打开时相关表达顺序稳定', () {
    final List<ContentItem> first =
        LearningRelations.expressionsForDialogue(bundle, 'dining', limit: 3);
    final List<ContentItem> second =
        LearningRelations.expressionsForDialogue(bundle, 'dining', limit: 3);
    expect(first.map((ContentItem i) => i.id).toList(),
        second.map((ContentItem i) => i.id).toList());
    expect(first, isNotEmpty);
  });
}
