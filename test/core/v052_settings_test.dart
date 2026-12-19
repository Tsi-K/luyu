import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/audio/scoring/oral_scorer.dart';
import 'package:luyu/content/scene_photo.dart';
import 'package:luyu/core/app_scope.dart';
import 'package:luyu/core/json_store.dart';

import '../support/harness.dart';

void main() {
  test('字号档位与边界', () {
    expect(AppTextScales.options.length, 4);
    expect(AppTextScales.options.first, AppTextScales.small);
    expect(AppTextScales.options, contains(AppTextScales.standard));
    expect(AppTextScales.options, contains(AppTextScales.large));
    expect(AppTextScales.options, contains(AppTextScales.xlarge));
    expect(AppTextScales.small, 0.9);
    expect(AppTextScales.clamp(0.5), 0.9);
    expect(AppTextScales.clamp(3), 1.35);
  });

  test('字号与语音识别开关随设置持久化', () async {
    final MemoryJsonStore store = MemoryJsonStore();
    final SettingsController first = SettingsController(store: store);
    expect(first.textScale, AppTextScales.standard);
    expect(first.recognitionEnabled, isTrue);
    first.setTextScale(1.25);
    first.setRecognitionEnabled(false);
    await Future<void>.delayed(Duration.zero);
    first.dispose();

    final SettingsController second = SettingsController(store: store);
    await second.load();
    expect(second.textScale, 1.25);
    expect(second.recognitionEnabled, isFalse);
    second.dispose();
  });

  test('答题参考时长按题型保底、按语速估算', () {
    expect(OralScorer.minimumSecondsFor('randomQa'), 10);
    expect(OralScorer.minimumSecondsFor('guidePractice'), 45);
    expect(OralScorer.minimumSecondsFor('itinerary'), 90);

    final qaShort = oralTask('qa.x', sampleAnswer: '是的，谢谢。', draft: false);
    expect(OralScorer.expectedSeconds(qaShort), 10,
        reason: '随机问答即使答案很短，也应给出至少 10 秒思考与组织时间');

    final guideShort = oralTask('gp.x',
        type: 'guidePractice', sampleAnswer: '双峰塔很高。', draft: false);
    expect(OralScorer.expectedSeconds(guideShort), 45,
        reason: '讲解练习需要成段表达，最短 45 秒');

    final itineraryShort = oralTask('itin.x',
        type: 'itinerary', sampleAnswer: '第一天到吉隆坡。', draft: false);
    expect(OralScorer.expectedSeconds(itineraryShort), 90,
        reason: '行程设计至少 90 秒');

    final qaLong = oralTask('qa.y',
        sampleAnswer: List<String>.filled(88, '好').join(), draft: false);
    expect(OralScorer.expectedSeconds(qaLong), 40,
        reason: '88 字 ÷ 2.2 字/秒 ≈ 40 秒');
  });

  test('24 个情景话题都有对应配图', () {
    const topics = <String>[
      'directions',
      'payment',
      'time',
      'food',
      'checkin',
      'room',
      'dining',
      'shopping',
      'pickup',
      'taxi',
      'clinic',
      'bank',
      'luggage',
      'ticket',
      'tour',
      'facilities',
      'laundry',
      'maintenance',
      'recommend',
      'allergy',
      'bargain',
      'refund',
      'lost',
      'weather',
    ];
    for (final String topic in topics) {
      expect(sceneImagePath(topic), 'assets/images/scene/$topic.jpg');
      expect(sceneTopicLabel(topic), isNotEmpty);
    }
    expect(sceneImagePath('unknown'), isNull);
  });
}
