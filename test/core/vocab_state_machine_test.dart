import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/core/json_store.dart';

/// 生词本状态机：未收藏 → 学习中 → 已掌握，以及待学 / 到期 / 学词队列。
void main() {
  test('未收藏的词做自评不会自动进入生词本、待学或到期队列', () {
    final LearningController c = LearningController(store: MemoryJsonStore());

    c.reviewVocab('vocab.unknown', known: true);
    expect(c.savedVocabIds, isEmpty);
    expect(c.vocabStatus('vocab.unknown'), VocabStatus.uncollected);
    expect(c.boxFor('vocab.unknown'), 0);
    expect(c.dueFor('vocab.unknown'), isNull);
    expect(c.isDue('vocab.unknown'), isFalse);
    expect(c.dueVocabIds, isEmpty);
    expect(c.learningVocabIds, isEmpty);
    expect(c.studyVocabIds, isEmpty);
    expect(c.savedCount, 0);
    expect(c.todayActions, 0, reason: '未收录词的自评不产生学习动作');

    c.reviewVocab('vocab.unknown', known: false);
    expect(c.savedVocabIds, isEmpty);
    expect(c.vocabStatus('vocab.unknown'), VocabStatus.uncollected);
    expect(c.dueVocabIds, isEmpty);
    expect(c.learningVocabIds, isEmpty);
    expect(c.todayActions, 0);
  });

  test('主动收藏从 0 级、今天到期开始；取消收藏清空进度，重新收藏从头开始', () {
    final LearningController c = LearningController(store: MemoryJsonStore());

    c.toggleSaved('vocab.a');
    expect(c.vocabStatus('vocab.a'), VocabStatus.learning);
    expect(c.boxFor('vocab.a'), 0);
    expect(c.isDue('vocab.a'), isTrue);
    expect(c.learningVocabIds, <String>['vocab.a']);
    expect(c.dueVocabIds, <String>['vocab.a']);
    expect(c.studyVocabIds, <String>['vocab.a']);
    expect(c.todayActions, 1);

    c.reviewVocab('vocab.a', known: true);
    c.reviewVocab('vocab.a', known: true);
    expect(c.boxFor('vocab.a'), 2);
    expect(c.isDue('vocab.a'), isFalse);

    c.toggleSaved('vocab.a');
    expect(c.isSaved('vocab.a'), isFalse);
    expect(c.vocabStatus('vocab.a'), VocabStatus.uncollected);
    expect(c.boxFor('vocab.a'), 0);
    expect(c.dueFor('vocab.a'), isNull);
    expect(c.learningVocabIds, isEmpty);
    expect(c.studyVocabIds, isEmpty);

    c.toggleSaved('vocab.a');
    expect(c.isSaved('vocab.a'), isTrue);
    expect(c.boxFor('vocab.a'), 0);
    expect(c.isDue('vocab.a'), isTrue);
  });

  test('收藏词连续认识逐级拉长间隔，到 4 级掌握并退出待学/到期队列', () {
    final LearningController c = LearningController(store: MemoryJsonStore());
    c.saveVocab('vocab.word');

    c.reviewVocab('vocab.word', known: true);
    expect(c.boxFor('vocab.word'), 1);
    expect(c.isDue('vocab.word'), isFalse);
    expect(c.learningVocabIds, <String>['vocab.word']);
    final DateTime? due1 = c.dueFor('vocab.word');
    expect(due1, isNotNull);
    c.reviewVocab('vocab.word', known: true);
    expect(c.boxFor('vocab.word'), 2);
    c.reviewVocab('vocab.word', known: true);
    expect(c.boxFor('vocab.word'), 3);
    expect(c.masteredVocabCount, 0);

    c.reviewVocab('vocab.word', known: true);
    expect(c.boxFor('vocab.word'), 4);
    expect(c.vocabStatus('vocab.word'), VocabStatus.mastered);
    expect(c.isVocabMastered('vocab.word'), isTrue);
    expect(c.masteredVocabCount, 1);
    expect(c.learningVocabCount, 0);
    expect(c.learningVocabIds, isEmpty);
    expect(c.dueVocabIds, isEmpty);
    expect(c.dueFor('vocab.word'), isNull);
    expect(c.isDue('vocab.word'), isFalse);
    // 已掌握仍然留在生词本里可回看；学词队列把它排在待学词之后。
    expect(c.isSaved('vocab.word'), isTrue);
    expect(c.savedCount, 1);
    expect(c.studyVocabIds, <String>['vocab.word']);

    // 已掌握词再点「认识了」只维持掌握并记一次动作，不会重新排期。
    c.reviewVocab('vocab.word', known: true);
    expect(c.vocabStatus('vocab.word'), VocabStatus.mastered);
    expect(c.dueFor('vocab.word'), isNull);
    expect(c.learningVocabIds, isEmpty);

    // 主动点「还不熟」才退回 0 级、当天重新到期。
    c.reviewVocab('vocab.word', known: false);
    expect(c.boxFor('vocab.word'), 0);
    expect(c.vocabStatus('vocab.word'), VocabStatus.learning);
    expect(c.isDue('vocab.word'), isTrue);
    expect(c.dueVocabIds, <String>['vocab.word']);
    expect(c.learningVocabIds, <String>['vocab.word']);
  });

  test('学词队列先待学后已掌握；待学按等级低、到期早、id 排序', () {
    final LearningController c = LearningController(store: MemoryJsonStore());
    c.saveVocab('vocab.dueB');
    c.saveVocab('vocab.dueA');
    c.saveVocab('vocab.box2');
    c.saveVocab('vocab.box1');
    c.reviewVocab('vocab.box1', known: true);
    c.reviewVocab('vocab.box2', known: true);
    c.reviewVocab('vocab.box2', known: true);
    c.saveVocab('vocab.mastered');
    for (int i = 0; i < 4; i++) {
      c.reviewVocab('vocab.mastered', known: true);
    }

    expect(c.vocabStatus('vocab.mastered'), VocabStatus.mastered);
    expect(c.learningVocabIds,
        <String>['vocab.dueA', 'vocab.dueB', 'vocab.box1', 'vocab.box2']);
    expect(c.studyVocabIds, <String>[
      'vocab.dueA',
      'vocab.dueB',
      'vocab.box1',
      'vocab.box2',
      'vocab.mastered',
    ]);
    expect(c.dueVocabIds, <String>['vocab.dueA', 'vocab.dueB']);
    expect(c.learningVocabCount, 4);
    expect(c.masteredVocabCount, 1);
    expect(c.savedCount, 5);
  });

  test('存档恢复：旧 toggleSaved 只有收藏 id 时补为 0 级今天到期，孤立进度被清掉', () async {
    final String legacy = jsonEncode(<String, Object>{
      'savedVocab': <String>['vocab.legacySaved', 'vocab.legacyMastered'],
      'vocabBox': <String, int>{
        'vocab.legacySaved': 1,
        'vocab.legacyMastered': 4,
        'vocab.orphan': 2,
      },
      'vocabDue': <String, String>{
        'vocab.orphan': DateTime.now().toIso8601String(),
        'vocab.legacyMastered': DateTime.now().toIso8601String(),
      },
    });
    final LearningController c = LearningController(
      store: MemoryJsonStore(legacy),
    );
    await c.load();

    expect(
        c.savedVocabIds, <String>{'vocab.legacySaved', 'vocab.legacyMastered'});
    expect(c.boxFor('vocab.legacySaved'), 1);
    expect(c.dueFor('vocab.legacySaved'), isNotNull);
    expect(c.vocabStatus('vocab.legacyMastered'), VocabStatus.mastered);
    expect(c.isDue('vocab.legacyMastered'), isFalse);
    expect(c.dueFor('vocab.legacyMastered'), isNull);
    expect(c.isSaved('vocab.orphan'), isFalse);
    expect(c.boxFor('vocab.orphan'), 0);
    expect(c.dueFor('vocab.orphan'), isNull);
    // 旧存档里学习中词缺到期日时补为今天到期；已掌握词不参与到期复习。
    expect(c.dueVocabIds, <String>['vocab.legacySaved']);
    expect(c.learningVocabIds, <String>['vocab.legacySaved']);
    expect(
        c.studyVocabIds, <String>['vocab.legacySaved', 'vocab.legacyMastered']);

    // 只有收藏 id、没有任何进度字段的旧存档：补成 0 级、今天到期。
    final LearningController bare = LearningController(
      store: MemoryJsonStore('{"savedVocab":["vocab.bare"]}'),
    );
    await bare.load();
    expect(bare.vocabStatus('vocab.bare'), VocabStatus.learning);
    expect(bare.boxFor('vocab.bare'), 0);
    expect(bare.isDue('vocab.bare'), isTrue);
    expect(bare.dueVocabIds, <String>['vocab.bare']);
    expect(bare.studyVocabIds, <String>['vocab.bare']);
  });

  test('新状态机写入的收藏、掌握与到期日可跨控制器恢复', () async {
    final MemoryJsonStore store = MemoryJsonStore();
    final LearningController first = LearningController(store: store);
    first.saveVocab('vocab.learning');
    first.reviewVocab('vocab.learning', known: true);
    first.saveVocab('vocab.mastered');
    for (int i = 0; i < 4; i++) {
      first.reviewVocab('vocab.mastered', known: true);
    }
    await Future<void>.delayed(Duration.zero);

    final LearningController second = LearningController(store: store);
    await second.load();
    expect(second.savedVocabIds, <String>{'vocab.learning', 'vocab.mastered'});
    expect(second.boxFor('vocab.learning'), 1);
    expect(second.dueFor('vocab.learning'), isNotNull);
    expect(second.isDue('vocab.learning'), isFalse);
    expect(second.vocabStatus('vocab.mastered'), VocabStatus.mastered);
    expect(second.dueFor('vocab.mastered'), isNull);
    expect(second.learningVocabIds, <String>['vocab.learning']);
    expect(second.studyVocabIds, <String>['vocab.learning', 'vocab.mastered']);
  });
}
