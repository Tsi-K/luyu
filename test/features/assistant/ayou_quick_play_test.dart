import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/core/app_language.dart';
import 'package:luyu/core/json_store.dart';
import 'package:luyu/features/academy/academy_controller.dart';
import 'package:luyu/features/assistant/ayou_ai_service.dart';
import 'package:luyu/features/assistant/ayou_assistant_controller.dart';
import 'package:luyu/features/assistant/ayou_assistant_models.dart';
import 'package:luyu/features/assistant/ayou_quick_play_engine.dart';

class _RecordingAiService extends AyouAiService {
  final List<AyouAiRequest> requests = <AyouAiRequest>[];
  bool modelAnswers = true;

  @override
  AyouAiStatus get status => const AyouAiStatus.ready(modelName: 'fake-mini');

  @override
  Future<AyouAiReply> reply(AyouAiRequest request) async {
    requests.add(request);
    return AyouAiReply(
      text: 'reply:${request.message}',
      fromModel: modelAnswers,
      suggestions: const <String>['next?'],
    );
  }
}

void main() {
  late AcademyController academy;
  late AyouAssistantController controller;
  late _RecordingAiService ai;

  setUp(() {
    academy = AcademyController(store: MemoryJsonStore());
    ai = _RecordingAiService();
    controller = AyouAssistantController(
      aiService: ai,
      academy: academy,
      store: MemoryJsonStore(),
    );
  });

  tearDown(() {
    controller.dispose();
    academy.dispose();
    ai.dispose();
  });

  test('三语四种玩法：考考我 / 情景陪练走本地多轮引擎，换说法 / 打气仍用短标签 + 活动 id 调模型', () async {
    await controller.load();
    for (final AppLanguage language in AppLanguage.values) {
      final List<AyouQuickPlay> plays = ayouQuickPlays(language);
      expect(plays.length, 4, reason: language.name);
      expect(
        plays.map((AyouQuickPlay p) => p.id).toSet(),
        <String>{'quiz', 'rolePlay', 'rephrase', 'cheer'},
      );

      // 考考我：本地出题，不调用模型；回答后继续下一题。
      final int beforeQuiz = ai.requests.length;
      await controller.send(plays[0].label, language: language);
      expect(ai.requests.length, beforeQuiz);
      final AyouChatMessage quizStart = controller.messages.last;
      expect(quizStart.isPractice, isTrue);
      expect(quizStart.fromModel, isFalse);
      final String q1 = switch (language) {
        AppLanguage.zh => '1/4',
        AppLanguage.en => 'question 1 of 4',
        AppLanguage.ms => 'soalan 1 daripada 4',
      };
      final String q2 = switch (language) {
        AppLanguage.zh => '2/4',
        AppLanguage.en => 'question 2 of 4',
        AppLanguage.ms => 'soalan 2 daripada 4',
      };
      final String nextGuest = switch (language) {
        AppLanguage.zh => '我接着说',
        AppLanguage.en => 'I continue',
        AppLanguage.ms => 'Saya sambung',
      };
      expect(quizStart.text, contains(q1));
      final int messagesBeforeAnswer = controller.messages.length;
      await controller.send('A', language: language);
      expect(ai.requests.length, beforeQuiz);
      expect(controller.messages.length, messagesBeforeAnswer + 2);
      expect(controller.messages.last.isPractice, isTrue);
      expect(controller.messages.last.text, contains(q2));
      expect(controller.messages[messagesBeforeAnswer].role, AyouChatRole.user);

      // 情景陪练：本地游客角色 + 关键词反馈，不调用模型。
      await controller.send(plays[1].label, language: language);
      expect(ai.requests.length, beforeQuiz);
      expect(controller.messages.last.isPractice, isTrue);
      await controller.send('您好，请把护照给我，我帮您办理入住。', language: language);
      expect(ai.requests.length, beforeQuiz);
      expect(controller.messages.last.isPractice, isTrue);
      expect(controller.messages.last.text, contains(nextGuest));
    }

    // 单轮按钮仍走模型，用户消息保持短标签，活动 id 独立传递。
    for (final AppLanguage language in AppLanguage.values) {
      for (final AyouQuickPlay play in ayouQuickPlays(language).skip(2)) {
        final int before = ai.requests.length;
        await controller.send(play.label, language: language);
        expect(ai.requests.length, before + 1);
        expect(ai.requests.last.message, play.label);
        expect(ai.requests.last.quickPlayId, play.id);
        expect(controller.messages.last.text, 'reply:${play.label}');
        expect(controller.messages.last.isPractice, isFalse);
      }
    }
  });

  test('考考我四题完成后释放当前练习，下一次普通提问恢复模型问答', () async {
    await controller.load();
    await controller.send('考考我', language: AppLanguage.zh);
    for (int i = 0; i < 4; i++) {
      await controller.send(i == 0 ? 'A' : 'B', language: AppLanguage.zh);
    }
    expect(controller.messages.last.isPractice, isTrue);
    expect(controller.messages.last.text, contains('想继续练'));
    final int before = ai.requests.length;
    await controller.send('你好', language: AppLanguage.zh);
    expect(ai.requests.length, before + 1);
    expect(ai.requests.last.quickPlayId, isNull);
  });

  test('换说法 / 打气：模型未生成可用草稿时直接给内置示范，不显示“模型不合格”说明', () async {
    await controller.load();
    ai.modelAnswers = false;
    await controller.send('换个说法', language: AppLanguage.zh);
    expect(ai.requests.last.quickPlayId, 'rephrase');
    expect(controller.messages.last.isPractice, isTrue);
    expect(controller.messages.last.fromModel, isFalse);
    expect(controller.messages.last.text, contains('您好'));
    expect(controller.messages.last.text, isNot(contains('不够合格')));

    await controller.send('给我打气', language: AppLanguage.zh);
    expect(controller.messages.last.isPractice, isTrue);
    expect(controller.messages.last.text, contains('你已经完成了'));
    expect(controller.messages.last.text, isNot(contains('不够合格')));
  });

  test('本地引擎：四题计分与正确答案反馈；情景陪练三回合完成', () {
    final AyouQuickPlaySession quiz = AyouQuickPlaySession.start(
      'quiz',
      seed: 0,
      language: AppLanguage.zh,
    )!;
    final AyouQuickPlayTurn first = quiz.begin();
    expect(first.complete, isFalse);
    expect(first.text, contains('第 1/4 题'));
    expect(first.text, contains('早餐'));
    final AyouQuickPlayTurn second = quiz.reply('A');
    expect(second.text, contains('答对了'));
    expect(second.text, contains('第 2/4 题'));
    final AyouQuickPlayTurn third = quiz.reply('不知道');
    expect(third.text, contains('这题选 B'));
    expect(third.text, contains('第 3/4 题'));
    expect(quiz.reply('B').text, contains('第 4/4 题'));
    final AyouQuickPlayTurn last = quiz.reply('B');
    expect(last.complete, isTrue);
    expect(last.text, contains('4 题答对 2 题'));
    expect(quiz.isComplete, isTrue);

    final AyouQuickPlaySession role = AyouQuickPlaySession.start(
      'rolePlay',
      seed: 0,
      language: AppLanguage.en,
    )!;
    expect(role.begin().text, contains('Role-play practice'));
    final AyouQuickPlayTurn secondTurn = role.reply('您好，请把护照给我，我帮您办理入住。');
    expect(secondTurn.text, contains('I continue'));
    final AyouQuickPlayTurn thirdTurn = role.reply('早餐早上七点开始，在二楼餐厅。');
    expect(thirdTurn.text, contains('I continue'));
    final AyouQuickPlayTurn finalTurn = role.reply('非常抱歉，我马上帮您联系维修，或者给您换一个房间。');
    expect(finalTurn.complete, isTrue);
    expect(finalTurn.text, contains('3 of 3'));
  });

  test('玩法标签匹配忽略大小写与多余空格', () {
    final AyouQuickPlay? play =
        ayouQuickPlayForLabel('  QUIZ   ME  ', AppLanguage.en);
    expect(play?.id, 'quiz');
    expect(ayouQuickPlayForLabel('unknown', AppLanguage.ms), isNull);
  });
}
