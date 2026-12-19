import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/core/app_language.dart';
import 'package:luyu/core/json_store.dart';
import 'package:luyu/features/academy/academy_controller.dart';
import 'package:luyu/features/assistant/ayou_ai_service.dart';
import 'package:luyu/features/assistant/ayou_assistant_controller.dart';

class _RecordingAiService extends AyouAiService {
  final List<AyouAiRequest> requests = <AyouAiRequest>[];

  @override
  AyouAiStatus get status => const AyouAiStatus.ready(modelName: 'fake-mini');

  @override
  Future<AyouAiReply> reply(AyouAiRequest request) async {
    requests.add(request);
    return AyouAiReply(
      text: 'reply:${request.message}',
      fromModel: true,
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

  test('三种语言各四种玩法：界面、消息与历史都保留短标签，玩法 id 独立传给模型', () async {
    await controller.load();
    for (final AppLanguage language in AppLanguage.values) {
      final List<AyouQuickPlay> plays = ayouQuickPlays(language);
      expect(plays.length, 4, reason: language.name);
      expect(
        plays.map((AyouQuickPlay p) => p.id).toSet(),
        <String>{'quiz', 'rolePlay', 'rephrase', 'cheer'},
      );
      for (final AyouQuickPlay play in plays) {
        final int before = controller.messages.length;
        await controller.send(play.label, language: language);
        expect(controller.messages[before].text, play.label,
            reason: '${language.name}:${play.id}');
        expect(ai.requests.last.message, play.label,
            reason: '${language.name}:${play.id}');
        expect(ai.requests.last.quickPlayId, play.id,
            reason: '${language.name}:${play.id}');
        expect(ai.requests.last.language, language);
        expect(controller.messages[before + 1].text, 'reply:${play.label}');
        expect(controller.messages[before + 1].fromModel, isTrue);
      }
    }

    final AyouQuickPlay quiz = ayouQuickPlays(AppLanguage.zh).first;
    await controller.send(quiz.label, language: AppLanguage.zh);
    await controller.send('我试试回答', language: AppLanguage.zh);
    final AyouAiRequest followUp = ai.requests.last;
    expect(followUp.message, '我试试回答');
    expect(followUp.quickPlayId, 'quiz');
    expect(
      followUp.history.any(
        (AyouAiTurn turn) => turn.fromUser && turn.text == quiz.label,
      ),
      isTrue,
      reason: '历史保留用户真正说的短标签，不把长指令当成用户原话',
    );
    expect(
      followUp.history.any(
        (AyouAiTurn turn) => turn.fromUser && turn.text == quiz.prompt,
      ),
      isFalse,
    );
  });

  test('玩法标签匹配忽略大小写与多余空格', () {
    final AyouQuickPlay? play =
        ayouQuickPlayForLabel('  QUIZ   ME  ', AppLanguage.en);
    expect(play?.id, 'quiz');
    expect(ayouQuickPlayForLabel('unknown', AppLanguage.ms), isNull);
  });

  test('规则模式也能给出四种玩法的可执行开头，并如实说明限制', () async {
    final Map<String, String> quizNeedle = <String, String>{
      'zh': '考考你',
      'en': 'Quiz me:',
      'ms': 'Uji saya:',
    };
    final Map<String, String> roleNeedle = <String, String>{
      'zh': '我来当游客',
      'en': 'I am the tourist',
      'ms': 'saya pelancongnya',
    };
    final Map<String, String> rephraseNeedle = <String, String>{
      'zh': '换个说法',
      'en': 'Say it another way',
      'ms': 'Cakap dengan cara lain',
    };
    final Map<String, String> cheerNeedle = <String, String>{
      'zh': '你已经完成了',
      'en': 'You have completed',
      'ms': 'Anda sudah menyelesaikan',
    };
    final Map<String, String> limitNeedle = <String, String>{
      'zh': '规则',
      'en': 'Rule mode',
      'ms': 'Mod peraturan',
    };
    for (final AppLanguage language in AppLanguage.values) {
      for (final AyouQuickPlay play in ayouQuickPlays(language)) {
        final AyouAiReply reply = await LocalRuleAyouAiService().reply(
          AyouAiRequest(
            message: play.label,
            history: const <AyouAiTurn>[],
            language: language,
            quickPlayId: play.id,
            snapshot: const AyouStudySnapshot(
              nextNodeTitle: '酒店入住',
              currentQuestion: '客人问：附近有什么好吃的？',
            ),
          ),
        );
        expect(reply.fromModel, isFalse);
        final String needle = switch (play.id) {
          'quiz' => quizNeedle[language.name]!,
          'rolePlay' => roleNeedle[language.name]!,
          'rephrase' => rephraseNeedle[language.name]!,
          'cheer' => cheerNeedle[language.name]!,
          _ => '',
        };
        expect(reply.text, contains(needle),
            reason: '${language.name}:${play.id}');
        if (play.id != 'cheer') {
          expect(reply.text.toLowerCase(),
              contains(limitNeedle[language.name]!.toLowerCase()),
              reason: '规则模式需要如实说明限制：${language.name}:${play.id}');
        }
      }
    }
  });
}
