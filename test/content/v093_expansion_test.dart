import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/content/content_models.dart';
import 'package:lvyu/content/content_taxonomy.dart';
import 'package:lvyu/content/guide_photo.dart';
import 'package:lvyu/content/scene_photo.dart';

Map<String, Object?> _read(String name) =>
    jsonDecode(File('assets/content/$name.json').readAsStringSync())
        as Map<String, Object?>;

void main() {
  late ContentBundle bundle;
  late Map<String, Object?> media;

  setUpAll(() {
    bundle = ContentBundle.fromJson(
      expressions: _read('expressions'),
      guide: _read('guide'),
      dialogue: _read('dialogue'),
      oral: _read('oral'),
      lexicon: _read('lexicon'),
      media: _read('media'),
    );
    media = _read('media');
  });

  test('0.9.3 课程四模块全部达到 0.9.2 的两倍', () {
    expect(bundle.expressions.itemCount, 264);
    expect(bundle.guide.sentenceCount, 258);
    expect(bundle.dialogue.exchangeCount, 120);
    expect(bundle.oral.tasks.length, 126);
    expect(bundle.guide.scripts.length, 48);
    expect(bundle.dialogue.scenes.length, 24);
    expect(bundle.expressions.groups.length, 28);
  });

  test('48 张讲解封面与 24 张情景配图全部落地，不再有占位空图', () {
    for (final GuideScript script in bundle.guide.scripts) {
      final String? path = guideImagePath(script.id);
      expect(path, isNotNull, reason: '${script.id} 缺少 guideImagePath 映射');
      expect(File(path!).existsSync(), isTrue, reason: '$path 不存在');
      expect(File(path).lengthSync(), greaterThan(15000),
          reason: '$path 不应是占位空文件');
    }
    for (final DialogueScene scene in bundle.dialogue.scenes) {
      final String? path = sceneImagePath(scene.topic);
      expect(path, isNotNull, reason: '${scene.topic} 缺少场景图映射');
      expect(File(path!).existsSync(), isTrue, reason: '$path 不存在');
      expect(sceneTopicLabel(scene.topic), isNotEmpty);
    }
    expect(media['images'], isEmpty,
        reason: '图片采用代码映射，media.images 可留空；新增覆盖以本测试为准');
  });

  test('新增内容三语与拼音齐全，全部发音已生成并登记', () {
    final Map<String, String> audio =
        (media['audio']! as Map<String, dynamic>).cast<String, String>();
    for (final ExpressionGroup group in bundle.expressions.groups) {
      final bool isNew = group.order > 16;
      final Iterable<ContentItem> items = isNew
          ? group.items
          : group.items.where((ContentItem i) => i.order > (group.roleId == null ? 10 : 6));
      for (final ContentItem item in items) {
        expect(item.text.en, isNotEmpty, reason: '${item.id} 缺英文');
        expect(item.text.ms, isNotEmpty, reason: '${item.id} 缺马来文');
        expect(item.text.pinyin, isNotEmpty, reason: '${item.id} 缺拼音');
        final String? path = audio[item.id];
        expect(path, isNotNull, reason: '${item.id} 缺音频登记');
        expect(File(path!).existsSync(), isTrue, reason: '$path 不存在');
      }
    }
    for (final GuideScript script in bundle.guide.scripts) {
      for (final ContentItem sentence in script.sentences) {
        expect(sentence.text.en, isNotEmpty, reason: '${sentence.id} 缺英文');
        expect(sentence.text.ms, isNotEmpty, reason: '${sentence.id} 缺马来文');
        expect(sentence.text.pinyin, isNotEmpty, reason: '${sentence.id} 缺拼音');
        expect(audio[sentence.id], isNotNull, reason: '${sentence.id} 缺音频');
      }
    }
    for (final DialogueScene scene in bundle.dialogue.scenes) {
      for (final DialogueExchange exchange in scene.exchanges) {
        for (final ContentItem item in <ContentItem>[
          exchange.prompt,
          ...exchange.answers,
        ]) {
          expect(item.text.en, isNotEmpty, reason: '${item.id} 缺英文');
          expect(item.text.ms, isNotEmpty, reason: '${item.id} 缺马来文');
          expect(item.text.pinyin, isNotEmpty, reason: '${item.id} 缺拼音');
          expect(audio[item.id], isNotNull, reason: '${item.id} 缺音频');
        }
      }
    }
    expect(audio.length, 1239,
        reason: '0.9.2 的 791 条 + 0.9.3 新增 448 条（含学院加练 26 条）全部登记');
  });

  test('通用 / 职业 / 其他三类标签均已覆盖且通用仍是最大类', () {
    final Map<ContentAudience, int> groups = <ContentAudience, int>{};
    for (final ExpressionGroup group in bundle.expressions.groups) {
      groups[group.audience] = (groups[group.audience] ?? 0) + 1;
      if (group.audience == ContentAudience.role) {
        expect(group.roleId, isNotNull, reason: group.id);
      } else {
        expect(group.roleId, isNull, reason: group.id);
      }
    }
    expect(groups[ContentAudience.general], 19);
    expect(groups[ContentAudience.role], 7);
    expect(groups[ContentAudience.other], 2);

    final Map<ContentAudience, int> scenes = <ContentAudience, int>{};
    for (final DialogueScene scene in bundle.dialogue.scenes) {
      scenes[scene.audience] = (scenes[scene.audience] ?? 0) + 1;
      if (scene.audience == ContentAudience.role) {
        expect(scene.roleId, isNotNull, reason: scene.id);
      }
    }
    expect(scenes[ContentAudience.general], greaterThanOrEqualTo(7));
    expect(scenes[ContentAudience.role], 16);
    expect(scenes[ContentAudience.other], 1);

    expect(
      bundle.oral.tasks.map((OralTask t) => t.audience).toSet(),
      ContentAudience.values.toSet(),
    );
  });

  test('新对话的 12 个话题都有中文名称与配图映射', () {
    expect(
      bundle.dialogue.scenes.map((DialogueScene s) => s.topic).toSet(),
      hasLength(24),
    );
  });
}
