import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/core/app_language.dart';
import 'package:luyu/core/json_store.dart';
import 'package:luyu/features/academy/academy_catalog.dart';
import 'package:luyu/features/academy/academy_controller.dart';
import 'package:luyu/features/academy/academy_models.dart';
import 'package:luyu/features/academy/ayou_companion.dart';

/// 阿游只陈述真实进度：到期回炉、三项任务和关卡练习是不同维度，
/// 不能用其中一个维度的状态代替另一个。
void main() {
  final JourneyNode pickup = kJourneyNodes.first;
  DateTime now = DateTime(2026, 12, 18, 10);
  late AcademyController c;

  setUp(() {
    now = DateTime(2026, 12, 18, 10);
    c = AcademyController(store: MemoryJsonStore(), clock: () => now);
  });

  tearDown(() => c.dispose());

  void record(JourneyNode node, JourneyStage stage, {int stars = 1}) {
    c.recordStage(
      stageId: stage.id,
      nodeId: node.id,
      kind: stage.kind,
      stars: stars,
      at: now,
    );
  }

  test('阿游 advice：只有三项打卡全齐才报完成；2/3 时三个语种都如实说 2/3', () {
    final JourneyStage listening = pickup.stages
        .firstWhere((JourneyStage s) => s.kind == JourneyStageKind.listening);
    record(pickup, listening, stars: 2);
    // 完成听辨关会点亮独立的“今日已闯关”，但三项任务一项也没完成。
    expect(c.dailyChallengeDone, isTrue);
    expect(c.dailyDoneCount, 0);
    expect(c.allDailyDone, isFalse);
    AyouAdvice advice = ayouAdvice(c);
    expect(advice.zh, contains('0/3'));
    expect(advice.zh, isNot(contains('都完成')));
    expect(advice.en, contains('0/3 check-ins done'));
    expect(advice.en, isNot(contains('All three')));
    expect(advice.ms, contains('0/3 daftar'));
    expect(advice.ms, isNot(contains('Ketiga-tiga')));

    final JourneyStage vocab = pickup.stages
        .firstWhere((JourneyStage s) => s.kind == JourneyStageKind.vocab);
    final JourneyStage dialogue = pickup.stages
        .firstWhere((JourneyStage s) => s.kind == JourneyStageKind.dialogue);
    final JourneyStage speaking = pickup.stages
        .firstWhere((JourneyStage s) => s.kind == JourneyStageKind.speaking);
    record(pickup, vocab);
    record(pickup, dialogue);
    expect(c.dailyDoneCount, 2);
    expect(c.allDailyDone, isFalse);
    expect(c.dailyChallengeDone, isTrue);
    advice = ayouAdvice(c);
    expect(advice.zh, contains('2/3'));
    expect(advice.zh, isNot(contains('都完成')));
    expect(advice.en, contains('2/3 check-ins done'));
    expect(advice.en, isNot(contains('All three')));
    expect(advice.ms, contains('2/3 daftar'));
    expect(advice.ms, isNot(contains('Ketiga-tiga')));
    expect(advice.action, AyouAction.journey);

    record(pickup, speaking);
    expect(c.dailyDoneCount, 3);
    expect(c.allDailyDone, isTrue);
    advice = ayouAdvice(c);
    expect(advice.zh, contains('都完成啦'));
    expect(advice.en, contains('All three daily check-ins are done!'));
    expect(advice.ms, contains('Ketiga-tiga daftar harian selesai!'));
    expect(advice.action, AyouAction.culture);
  });

  test('阿游学习报告：尚未全练过推荐真实的未过关卡，全练过后不再误称“下一步”', () {
    final int totalStages = kJourneyNodes.fold<int>(
      0,
      (int sum, JourneyNode n) => sum + n.stages.length,
    );
    for (final JourneyStage stage in pickup.stages) {
      record(pickup, stage);
    }
    AyouReport report = ayouReport(c);
    expect(report.clearedStages, pickup.stages.length);
    expect(report.clearedStages, lessThan(totalStages));
    expect(report.suggestion, contains('下一步推荐'));
    expect(report.suggestion, contains('酒店入住'));
    expect(report.suggestion, isNot(contains('全部关卡都练过了')));

    for (final JourneyNode node in kJourneyNodes.skip(1)) {
      for (final JourneyStage stage in node.stages) {
        record(node, stage);
      }
    }
    report = ayouReport(c);
    expect(report.clearedStages, totalStages);
    expect(report.suggestion, contains('全部关卡都练过了'));
    expect(report.suggestion, isNot(contains('下一步推荐')));
  });

  test('每日任务带三语短标签，阿游提醒按界面语言取对应译文', () {
    final List<AyouDailyItem> items = ayouDailyItems(c);
    expect(items.map((AyouDailyItem i) => i.key), <String>[
      'vocab',
      'dialogue',
      'speaking',
    ]);
    expect(
      items.map((AyouDailyItem i) => ayouDailyShortLabel(i, 'zh')),
      <String>['词汇', '情景对话', '语音打卡'],
    );
    expect(
      items.map((AyouDailyItem i) => ayouDailyShortLabel(i, 'en')),
      <String>['Vocabulary', 'Dialogue', 'Speaking check-in'],
    );
    expect(
      items.map((AyouDailyItem i) => ayouDailyShortLabel(i, 'ms')),
      <String>['Kosa kata', 'Dialog', 'Daftar bertutur'],
    );
    for (final AyouDailyItem item in items) {
      expect(item.zh, isNotEmpty);
      expect(item.en, isNotEmpty);
      expect(item.ms, isNotEmpty);
    }

    final AyouAdvice advice = ayouAdvice(c);
    expect(advice.messageFor(AppLanguage.zh), advice.zh);
    expect(advice.messageFor(AppLanguage.en), advice.en);
    expect(advice.messageFor(AppLanguage.ms), advice.ms);
    expect(advice.actionLabelFor(AppLanguage.zh), advice.actionZh);
    expect(advice.actionLabelFor(AppLanguage.en), advice.actionEn);
    expect(advice.actionLabelFor(AppLanguage.ms), advice.actionMs);
  });
}
