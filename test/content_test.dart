import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/core/app_language.dart';
import 'package:lvyu/core/strings.dart';
import 'package:lvyu/data/mock_data.dart';
import 'package:lvyu/data/models.dart';

/// 内容层测试：不依赖 Flutter 渲染，纯数据一致性。
/// 换成真实内容包后，这组测试就是内容导入的守门人。
void main() {
  group('文案表', () {
    test('每个键都有中 / 英 / 马三条译文且非空', () {
      expect(kStrings.isNotEmpty, isTrue);
      kStrings.forEach((String key, List<String> values) {
        expect(values.length, 3, reason: '键 "$key" 的译文条数不是 3');
        for (final String value in values) {
          expect(value.trim().isEmpty, isFalse, reason: '键 "$key" 存在空译文');
        }
      });
    });

    test('缺失的键回退为键名本身，便于一眼发现', () {
      expect(const Strings(AppLanguage.zh).t('__not_exist__'), '__not_exist__');
    });

    test('三种语言对同一键给出不同文本（中文与英文不共用）', () {
      final Strings zh = const Strings(AppLanguage.zh);
      final Strings en = const Strings(AppLanguage.en);
      expect(zh.t('nav.home'), isNot(equals(en.t('nav.home'))));
    });
  });

  group('内容结构', () {
    test('场景 id 唯一', () {
      final Set<String> ids = <String>{};
      for (final Scene scene in MockData.scenes) {
        expect(ids.add(scene.id), isTrue, reason: '重复的场景 id: ${scene.id}');
      }
    });

    test('每个场景都有对话、目标与可解析的生词', () {
      final Set<String> vocabIds =
          MockData.vocab.map((Vocab v) => v.id).toSet();
      for (final Scene scene in MockData.scenes) {
        expect(scene.dialogue.isNotEmpty, isTrue, reason: '${scene.id} 无对话');
        expect(scene.objectives.isNotEmpty, isTrue, reason: '${scene.id} 无目标');
        expect(scene.vocabIds.isNotEmpty, isTrue, reason: '${scene.id} 无生词');
        for (final String id in scene.vocabIds) {
          expect(vocabIds.contains(id), isTrue,
              reason: '${scene.id} 引用了不存在的生词 $id');
        }
      }
    });

    test('生词的场景归属真实存在', () {
      final Set<String> sceneIds =
          MockData.scenes.map((Scene s) => s.id).toSet();
      for (final Vocab vocab in MockData.vocab) {
        expect(sceneIds.contains(vocab.sceneId), isTrue,
            reason: '生词 ${vocab.id} 指向不存在的场景 ${vocab.sceneId}');
      }
    });

    test('题目答案索引在选项范围内', () {
      for (final QuizQuestion q in MockData.questions) {
        expect(q.options.length >= 2, isTrue, reason: '${q.id} 选项过少');
        expect(q.answerIndex >= 0 && q.answerIndex < q.options.length, isTrue,
            reason: '${q.id} 答案索引越界');
      }
    });

    test('每个场景至少有一道题', () {
      for (final Scene scene in MockData.scenes) {
        final int count = MockData.questions
            .where((QuizQuestion q) => q.sceneId == scene.id)
            .length;
        expect(count > 0, isTrue, reason: '${scene.id} 没有小测题目');
      }
    });
  });
}
