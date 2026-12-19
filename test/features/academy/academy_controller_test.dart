import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/core/json_store.dart';
import 'package:luyu/core/proficiency.dart';
import 'package:luyu/features/academy/academy_catalog.dart';
import 'package:luyu/features/academy/academy_controller.dart';
import 'package:luyu/features/academy/academy_models.dart';
import 'package:luyu/features/academy/academy_review.dart';
import 'package:luyu/features/academy/culture_catalog.dart';
import 'package:luyu/features/academy/foundation_catalog.dart';
import 'package:luyu/features/academy/roleplay_catalog.dart';

void main() {
  group('内容目录完整性', () {
    test('岗位线 8 关 × 8 步，地点线 5 站 × 7 步，id 全局唯一', () {
      expect(kJobNodes, hasLength(8));
      expect(kPlaceNodes, hasLength(5));
      expect(
        kJobNodes.map((JourneyNode n) => n.title).toList(),
        <String>['机场接机', '酒店入住', '餐饮服务', '景点讲解', '购物支付', '交通指引', '投诉处理', '应急求助'],
      );
      expect(
        kPlaceNodes.map((JourneyNode n) => n.title).toList(),
        <String>['吉隆坡', '槟城', '马六甲', '沙巴', '砂拉越'],
      );
      final Set<String> nodeIds = <String>{};
      final Set<String> stageIds = <String>{};
      for (final JourneyNode node in kJourneyNodes) {
        expect(nodeIds.add(node.id), isTrue, reason: node.id);
        expect(node.stages, isNotEmpty);
        if (node.track == JourneyTrack.job) {
          expect(node.stages, hasLength(8), reason: node.id);
          expect(
            node.stages.take(6).map((JourneyStage s) => s.kind).toList(),
            JourneyStageKind.values,
            reason: '岗位线每一关都应按听辨→词汇→拼句→对话→语音→Boss 排列',
          );
          expect(
            node.stages.skip(6).map((JourneyStage s) => s.kind).toList(),
            <JourneyStageKind>[
              JourneyStageKind.listening,
              JourneyStageKind.speaking,
            ],
            reason: '每关追加进阶听辨与巩固开口',
          );
        } else {
          expect(node.stages, hasLength(7), reason: node.id);
          expect(
            node.stages.skip(5).map((JourneyStage s) => s.kind).toList(),
            <JourneyStageKind>[
              JourneyStageKind.listening,
              JourneyStageKind.speaking,
            ],
            reason: '每站追加进阶听辨与巩固开口',
          );
        }
        for (final JourneyStage s in node.stages) {
          expect(stageIds.add(s.id), isTrue, reason: s.id);
          expect(s.title, isNotEmpty);
          expect(s.prompt, isNotEmpty);
          switch (s.kind) {
            case JourneyStageKind.listening:
              expect(s.ttsText, isNotNull, reason: s.id);
              expect(s.options.where((StageOption o) => o.correct), hasLength(1), reason: s.id);
              expect(s.options.length, greaterThanOrEqualTo(3), reason: s.id);
            case JourneyStageKind.vocab:
              expect(s.pairs, hasLength(4), reason: s.id);
              expect(s.pairs.map((VocabPair p) => p.zh).toSet(), hasLength(4), reason: s.id);
              for (final VocabPair p in s.pairs) {
                expect(p.pinyin, isNotEmpty, reason: s.id);
                expect(p.en, isNotEmpty, reason: s.id);
                expect(p.ms, isNotEmpty, reason: s.id);
              }
            case JourneyStageKind.sentence:
              expect(s.chunks.length, greaterThanOrEqualTo(3), reason: s.id);
              expect(s.chunks.join(), s.answer, reason: s.id);
              expect(s.answerPinyin, isNotEmpty, reason: s.id);
            case JourneyStageKind.dialogue:
            case JourneyStageKind.boss:
              expect(s.beats, isNotEmpty, reason: s.id);
              for (final DialogueBeat b in s.beats) {
                expect(b.guest, isNotEmpty);
                expect(b.replies.where((StageOption o) => o.correct), hasLength(1), reason: '${s.id} / ${b.guest}');
                expect(b.replies.length, greaterThanOrEqualTo(3));
              }
              if (s.kind == JourneyStageKind.boss) {
                expect(s.beats.length, greaterThanOrEqualTo(2), reason: s.id);
              }
            case JourneyStageKind.speaking:
              expect(s.speaking, isNotNull, reason: s.id);
              expect(s.speaking!.keywords.length, greaterThanOrEqualTo(3), reason: s.id);
              expect(s.speaking!.pinyin, isNotEmpty, reason: s.id);
              expect(s.speaking!.tip, isNotEmpty, reason: s.id);
          }
        }
      }
      expect(nodeIds, hasLength(13));
      expect(stageIds.length, 8 * 8 + 5 * 7,
          reason: '13 个核心关卡的 73 步 + 每关 2 步加练，共 99 步');
    });

    test('角色扮演 6 剧本覆盖 5 种游客类型，每个回应五维打分 0–2', () {
      expect(kRolePlayMissions, hasLength(6));
      expect(kRolePlayMissions.map((RolePlayMission m) => m.touristType).toSet(), kTouristTypes.toSet());
      expect(kTouristTypes, hasLength(5));
      final Set<String> ids = <String>{};
      for (final RolePlayMission m in kRolePlayMissions) {
        expect(ids.add(m.id), isTrue);
        expect(m.rounds, hasLength(3), reason: m.id);
        expect(m.phraseCard, isNotEmpty);
        expect(rolePlayById(m.nextMissionId), isNotNull, reason: '${m.id} 的下一关推荐应指向真实剧本');
        for (final RolePlayRound r in m.rounds) {
          expect(r.replies, hasLength(3));
          int bestCount = 0;
          int bestTotal = -1;
          for (final RolePlayReply reply in r.replies) {
            expect(reply.scores.keys.toSet(), RolePlayDimension.values.toSet());
            for (final int v in reply.scores.values) {
              expect(v, inInclusiveRange(0, 2));
            }
            expect(reply.feedback, isNotEmpty);
            if (reply.total > bestTotal) {
              bestTotal = reply.total;
              bestCount = 1;
            } else if (reply.total == bestTotal) {
              bestCount += 1;
            }
          }
          expect(bestCount, 1, reason: '每轮应有唯一最优回应');
          expect(bestTotal, greaterThanOrEqualTo(8), reason: '最优回应至少 8/10 分');
        }
      }
    });

    test('文化桥 15 题覆盖五个主题、三种题型，每题唯一正确答案', () {
      expect(kCultureCases, hasLength(15));
      expect(kCultureCategories, hasLength(5));
      expect(kCultureCases.map((CultureCase c) => c.category).toSet(), kCultureCategories.toSet());
      expect(kCultureCases.map((CultureCase c) => c.kind).toSet(), <String>{'文化判断', '情景选择', '错误示范纠偏'});
      final Set<String> ids = <String>{};
      for (final CultureCase c in kCultureCases) {
        expect(ids.add(c.id), isTrue);
        expect(c.options.where((StageOption o) => o.correct), hasLength(1), reason: c.id);
        expect(c.explanation, isNotEmpty);
        expect(c.takeaway, isNotEmpty);
      }
    });

    test('零基础启蒙营 6 课，A1 内从拼音声调到开口，步骤可互动', () {
      expect(kFoundationLessons, hasLength(6));
      final Set<String> ids = <String>{};
      for (final FoundationLesson l in kFoundationLessons) {
        expect(ids.add(l.id), isTrue);
        expect(l.steps, isNotEmpty);
        expect(l.goal, isNotEmpty);
        for (final FoundationStep s in l.steps) {
          if (s.kind == FoundationStepKind.choice) {
            expect(s.options.where((StageOption o) => o.correct), hasLength(1), reason: s.id);
          }
          if (s.kind == FoundationStepKind.order) {
            expect(s.chunks.join(), s.answer, reason: s.id);
          }
          if (s.kind == FoundationStepKind.speaking) {
            expect(s.speaking, isNotNull, reason: s.id);
          }
        }
      }
      expect(kFoundationLessons.first.steps.any((FoundationStep s) => s.kind == FoundationStepKind.teach), isTrue);
      expect(kFoundationLessons.expand((FoundationLesson l) => l.steps).where((FoundationStep s) => s.kind == FoundationStepKind.speaking).length, greaterThanOrEqualTo(4));
    });
  });

  group('CEFR 三级与旧存档迁移', () {
    test('只接受 A1/A2/B1，旧 A0 并入 A1，其余不降级', () {
      expect(CefrLevel.codes, <String>{'A1', 'A2', 'B1'});
      expect(CefrLevel.tryParse('A0'), isNull);
      expect(CefrLevel.tryParse('B1'), CefrLevel.b1);
      expect(CefrLevel.migrateStoredCode('A0'), 'A1');
      expect(CefrLevel.migrateStoredCode('A1'), 'A1');
      expect(CefrLevel.migrateStoredCode('A2'), 'A2');
      expect(CefrLevel.migrateStoredCode('B1'), 'B1');
      expect(CefrLevel.migrateStoredCode('garbage'), 'A1');
    });
  });

  group('AcademyController 学习闭环', () {
    DateTime now = DateTime(2026, 12, 18, 10);
    late MemoryJsonStore store;
    late AcademyController c;

    setUp(() {
      now = DateTime(2026, 12, 18, 10);
      store = MemoryJsonStore();
      c = AcademyController(store: store, clock: () => now);
    });

    test('关卡：答对3星、错一次2星，解锁下一关、每日任务与徽章', () {
      final JourneyNode pickup = kJobNodes.first;
      final JourneyNode checkin = kJobNodes[1];
      expect(c.isNodeUnlocked(pickup), isTrue);
      expect(c.isNodeUnlocked(checkin), isFalse);

      // 听辨门错一次仍得 2 星（调用方传 2），其余阶段 3 星。
      c.recordStage(stageId: pickup.stages.first.id, nodeId: pickup.id, kind: pickup.stages.first.kind, stars: 2);
      expect(c.starsFor(pickup.stages.first.id), 2);
      expect(c.totalStars, 2);
      expect(c.dailyDone('vocab'), isFalse);
      expect(c.dailyDone('dialogue'), isFalse);
      expect(c.dailyDone('speaking'), isFalse);
      // 听辨关可点亮独立的每日挑战，但三项每日任务仍为 0/3。
      expect(c.dailyChallengeDone, isTrue);
      expect(c.dailyDoneCount, 0);
      expect(c.allDailyDone, isFalse);

      // 重复刷低星不覆盖最佳成绩。
      c.recordStage(stageId: pickup.stages.first.id, nodeId: pickup.id, kind: pickup.stages.first.kind, stars: 1);
      expect(c.starsFor(pickup.stages.first.id), 2);

      c.recordStage(stageId: pickup.stages[1].id, nodeId: pickup.id, kind: JourneyStageKind.vocab, stars: 3);
      expect(c.dailyDone('vocab'), isTrue);
      c.recordStage(stageId: pickup.stages[3].id, nodeId: pickup.id, kind: JourneyStageKind.dialogue, stars: 3);
      expect(c.dailyDone('dialogue'), isTrue);
      expect(c.dailyDoneCount, 2);
      expect(c.allDailyDone, isFalse);
      expect(c.dailyChallengeDone, isTrue);
      c.recordStage(stageId: pickup.stages[4].id, nodeId: pickup.id, kind: JourneyStageKind.speaking, stars: 3);
      expect(c.dailyDone('speaking'), isTrue);
      expect(c.allDailyDone, isTrue);
      expect(c.dailyDoneCount, 3);
      expect(c.earnedBadgeIds, contains('daily_all'));
      expect(c.earnedBadgeIds, isNot(contains('first_step')));
      expect(c.streakDays, 1);

      for (final JourneyStage s in <JourneyStage>[pickup.stages[2], pickup.stages[5]]) {
        c.recordStage(stageId: s.id, nodeId: pickup.id, kind: s.kind, stars: 3);
      }
      expect(c.isNodeCleared(pickup), isTrue);
      expect(c.isNodeUnlocked(checkin), isTrue);
      expect(c.earnedBadgeIds, contains('first_step'));
      expect(c.earnedBadgeIds, contains('pickup_pro'));
      expect(c.recommendedNode?.id, 'job.checkin');
      expect(c.nextStage?.id, 'job.checkin.listening');
      expect(c.clearedCountInTrack(JourneyTrack.job), 1);
      expect(c.clearedCountInTrack(JourneyTrack.place), 0);
    });

    test('连续学习按自然日累计，断一天重新计数', () {
      now = DateTime(2026, 12, 18, 9);
      c.recordStage(stageId: kJobNodes.first.stages[0].id, nodeId: 'job.pickup', kind: JourneyStageKind.listening, stars: 1);
      now = DateTime(2026, 12, 19, 22);
      c.recordStage(stageId: kJobNodes.first.stages[1].id, nodeId: 'job.pickup', kind: JourneyStageKind.vocab, stars: 1);
      expect(c.streakDays, 2);
      expect(c.earnedBadgeIds, isNot(contains('streak_three')));
      now = DateTime(2026, 12, 20, 8);
      c.recordStage(stageId: kJobNodes.first.stages[2].id, nodeId: 'job.pickup', kind: JourneyStageKind.sentence, stars: 1);
      expect(c.streakDays, 3);
      expect(c.earnedBadgeIds, contains('streak_three'));
      // 12/21 没学；12/22 回来，从 1 重新算。
      now = DateTime(2026, 12, 22, 8);
      c.recordStage(stageId: kJobNodes.first.stages[3].id, nodeId: 'job.pickup', kind: JourneyStageKind.dialogue, stars: 1);
      expect(c.streakDays, 1);
    });

    test('错题间隔复习：1 天 → 3 天 → 7 天 → 掌握；答错回 1 天并累计 lapses', () {
      final DateTime t0 = DateTime(2026, 12, 18, 10);
      final ReviewItem seed = seedFromCulture(c: kCultureCases.first, now: t0);
      final ReviewItem stored = c.recordMistake(seed, at: t0);
      expect(stored.step, 0);
      expect(stored.lapses, 1);
      expect(stored.dueAt, DateTime(2026, 12, 19));
      expect(c.dueReviews(at: t0), isEmpty);
      expect(c.dueReviews(at: DateTime(2026, 12, 19, 8)), hasLength(1));

      // 第 1 天复习答对 → 3 天后。
      ReviewOutcome? out = c.finishReview(stored.id, correct: true, at: DateTime(2026, 12, 19, 9));
      expect(out!.item.step, 1);
      expect(out.item.dueAt, DateTime(2026, 12, 22));
      expect(out.item.mastered, isFalse);
      expect(c.dueReviews(at: DateTime(2026, 12, 21)), isEmpty);

      // 第 3 天答错 → 回到 1 天后，lapses 2。
      out = c.finishReview(stored.id, correct: false, at: DateTime(2026, 12, 22, 9));
      expect(out!.item.step, 0);
      expect(out.item.lapses, 2);
      expect(out.item.dueAt, DateTime(2026, 12, 23));

      // 重新走完：1 → 3 → 7 → 掌握。
      out = c.finishReview(stored.id, correct: true, at: DateTime(2026, 12, 23));
      expect(out!.item.step, 1);
      expect(out.item.dueAt, DateTime(2026, 12, 26));
      out = c.finishReview(stored.id, correct: true, at: DateTime(2026, 12, 26));
      expect(out!.item.step, 2);
      expect(out.item.dueAt, DateTime(2027, 1, 2));
      out = c.finishReview(stored.id, correct: true, at: DateTime(2027, 1, 2));
      expect(out!.item.step, 3);
      expect(out.item.mastered, isTrue);
      expect(c.allReviewItems, isEmpty);
      expect(c.masteredReviewCount, 1);
      expect(c.reviewSessions, 4);
      expect(c.earnedBadgeIds, contains('review_star'));
      expect(c.finishReview(stored.id, correct: true), isNull);

      // 已掌握的题再次答错：重新入队，lapses 累加。
      final ReviewItem again = c.recordMistake(seedFromCulture(c: kCultureCases.first, now: t0), at: DateTime(2027, 1, 3));
      expect(again.step, 0);
      expect(again.lapses, 3);
      expect(again.dueAt, DateTime(2027, 1, 4));
    });

    test('各类错题种子可回放：听辨、词汇、拼句、对话、语音、文化、角色扮演', () {
      final JourneyNode dining = kJobNodes[2];
      final DateTime t = DateTime(2026, 12, 18);
      final List<ReviewItem> seeds = <ReviewItem>[
        seedFromListening(node: dining, stage: dining.stages[0], now: t),
        seedFromVocab(node: dining, stage: dining.stages[1], pairIndex: 2, now: t),
        seedFromSentence(node: dining, stage: dining.stages[2], now: t),
        seedFromDialogue(node: dining, stage: dining.stages[3], beatIndex: 0, now: t),
        seedFromSpeaking(node: dining, stage: dining.stages[4], now: t),
        seedFromDialogue(node: dining, stage: dining.stages[5], beatIndex: 1, now: t),
        seedFromCulture(c: kCultureCases[3], now: t),
        seedFromRolePlay(mission: kRolePlayMissions.first, roundIndex: 0, now: t),
      ];
      for (final ReviewItem s in seeds) {
        expect(s.id, isNotEmpty);
        expect(s.explanation, isNotEmpty, reason: s.id);
        if (s.format == ReviewFormat.sentenceOrder) {
          expect(s.chunks.length, greaterThanOrEqualTo(3), reason: s.id);
        } else {
          expect(s.options.length, greaterThanOrEqualTo(3), reason: s.id);
          expect(s.correctIndex, inInclusiveRange(0, s.options.length - 1), reason: s.id);
        }
      }
      final ReviewItem vocab = seedFromVocab(node: dining, stage: dining.stages[1], pairIndex: 2, now: t);
      expect(vocab.category, ReviewCategory.vocabulary);
      expect(vocab.answer, '过敏');
      expect(vocab.correctIndex, 2);
      final ReviewItem sentence = seedFromSentence(node: dining, stage: dining.stages[2], now: t);
      expect(sentence.format, ReviewFormat.sentenceOrder);
      expect(sentence.chunks.join(), sentence.answer);
      final ReviewItem pron = seedFromSpeaking(node: dining, stage: dining.stages[4], now: t);
      expect(pron.category, ReviewCategory.pronunciation);
      expect(pron.options[pron.correctIndex], dining.stages[4].speaking!.targetZh);
      expect(pron.options.toSet(), hasLength(greaterThanOrEqualTo(3)));
      final ReviewItem emergency = seedFromDialogue(node: kJobNodes[7], stage: kJobNodes[7].stages[3], beatIndex: 0, now: t);
      expect(emergency.category, ReviewCategory.emergency);
      final ReviewItem role = seedFromRolePlay(mission: kRolePlayMissions[3], roundIndex: 0, now: t);
      expect(role.category, ReviewCategory.emergency);
    });

    test('薄弱类别与薄弱关卡来自错题权重，角色扮演/文化/启蒙写入报告', () {
      final DateTime t = DateTime(2026, 12, 18, 10);
      final JourneyNode dining = kJobNodes[2];
      final ReviewItem culture = c.recordMistake(seedFromCulture(c: kCultureCases[0], now: t), at: t);
      c.finishReview(culture.id, correct: false, at: t);
      final ReviewItem beat = seedFromDialogue(node: dining, stage: dining.stages[5], beatIndex: 0, now: t);
      c.recordMistake(beat, at: t);
      c.recordMistake(beat, at: t);
      expect(c.weakestNode?.id, 'job.dining');
      expect(c.weakestCategory, ReviewCategory.culture);

      expect(c.rolePlayBest(kRolePlayMissions[0].id), 0);
      final int best = c.recordRolePlay(kRolePlayMissions[0].id, 24, at: t);
      expect(best, 24);
      expect(c.rolePlayBest(kRolePlayMissions[0].id), 24);
      c.recordRolePlay(kRolePlayMissions[0].id, 20, at: t);
      expect(c.rolePlayBest(kRolePlayMissions[0].id), 24);
      expect(c.rolePlayClearedCount, 1);
      expect(c.dailyDone('dialogue'), isTrue);
      expect(c.earnedBadgeIds, contains('roleplay_star'));

      c.recordCulture(kCultureCases[0].id, correct: true, at: t);
      c.recordCulture(kCultureCases[1].id, correct: true, at: t);
      c.recordCulture(kCultureCases[2].id, correct: true, at: t);
      expect(c.cultureCorrect, 3);
      expect(c.earnedBadgeIds, contains('culture_envoy'));

      c.recordFoundation(kFoundationLessons.first.id, stars: 3, at: t);
      expect(c.foundationStars(kFoundationLessons.first.id), 3);
      expect(c.foundationCleared, 1);
      expect(c.dailyDone('vocab'), isTrue);
    });

    test('存档往返：重新加载控制器后星级、错题、每日任务、桌宠位置都还在', () async {
      final DateTime t = DateTime(2026, 12, 18, 10);
      final JourneyNode pickup = kJobNodes.first;
      c.recordStage(stageId: pickup.stages[0].id, nodeId: pickup.id, kind: JourneyStageKind.listening, stars: 3, at: t);
      c.recordRolePlay(kRolePlayMissions.first.id, 26, at: t);
      c.recordCulture(kCultureCases.first.id, correct: true, at: t);
      c.recordFoundation(kFoundationLessons.first.id, stars: 2, at: t);
      final ReviewItem seed = seedFromCulture(c: kCultureCases[1], now: t);
      c.recordMistake(seed, at: t);
      c.saveMascotPosition(0.25, 0.75);
      // 等待写入链完成。
      await Future<void>.delayed(Duration.zero);
      final String? saved = store.value;
      expect(saved, isNotNull);

      final AcademyController restored = AcademyController(store: MemoryJsonStore(saved), clock: () => t);
      await restored.load();
      expect(restored.starsFor(pickup.stages[0].id), 3);
      expect(restored.xp, c.xp);
      expect(restored.rolePlayBest(kRolePlayMissions.first.id), 26);
      expect(restored.cultureSolved(kCultureCases.first.id), isTrue);
      expect(restored.foundationStars(kFoundationLessons.first.id), 2);
      expect(restored.allReviewItems, hasLength(1));
      expect(restored.allReviewItems.first.id, seed.id);
      expect(restored.dueReviews(at: DateTime(2026, 12, 19)), hasLength(1));
      expect(restored.mascotDx, 0.25);
      expect(restored.mascotDy, 0.75);
      expect(restored.streakDays, 1);
      expect(restored.snapshot.dueReviews, 0);
    });

    test('损坏存档不崩溃', () async {
      final AcademyController broken = AcademyController(store: MemoryJsonStore('{not json'), clock: () => now);
      await broken.load();
      expect(broken.totalStars, 0);
      expect(broken.allReviewItems, isEmpty);
    });
  });
}
