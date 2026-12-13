import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/content/content_models.dart';
import 'package:luyu/content/content_schema.dart';

import '../support/harness.dart';

Map<String, dynamic> _fixture() => jsonDecode(
      File('test/fixtures/content/minimal_bundle.json').readAsStringSync(),
    ) as Map<String, dynamic>;

void main() {
  test('解析常用表达分组与条目', () {
    final ExpressionModule module = ExpressionModule.fromJson(_fixture());
    expect(module.groups, hasLength(1));
    expect(module.groups.first.items.first.text.zh, '你好');
    expect(module.groups.first.items.first.text.pinyin, 'nǐ hǎo');
    expect(module.itemCount, 1);
  });

  test('字段缺失时抛 ContentFormatException 并带上路径', () {
    final Map<String, dynamic> json = _fixture();
    (json['groups'] as List<dynamic>)[0]['items'][0].remove('zh');
    expect(
      () => ExpressionModule.fromJson(json),
      throwsA(
        isA<ContentFormatException>().having(
          (ContentFormatException e) => e.path,
          'path',
          contains('items[0].zh'),
        ),
      ),
    );
  });

  test('id 不合规直接报错，不进入运行时', () {
    final Map<String, dynamic> json = _fixture();
    (json['groups'] as List<dynamic>)[0]['items'][0]['id'] = '礼貌用语01';
    expect(
      () => ExpressionModule.fromJson(json),
      throwsA(isA<ContentFormatException>()),
    );
  });

  test('对话支持一问多答', () {
    final DialogueScene scene =
        dialogueScene('dlg.directions', <DialogueExchange>[
      exchange('dlg.directions.01', answers: <ContentItem>[
        item('dlg.directions.01.a1'),
        item('dlg.directions.01.a2', zh: '先坐地铁，再走五分钟。'),
      ]),
    ]);
    final DialogueModule module = DialogueModule(
      scenes: <DialogueScene>[scene],
    );
    expect(module.scenes.first.exchanges.first.hasMultipleAnswers, isTrue);
    expect(module.exchangeCount, 1);
  });

  test('讲解稿按句切分并可统计字数', () {
    final GuideScript script = guideScript('gd.klcc', <ContentItem>[
      item('gd.klcc.p1', zh: '双峰塔高四百五十二米。'),
      item('gd.klcc.p2', order: 2, zh: '两座塔之间有空中走廊。'),
    ]);
    expect(script.sentences, hasLength(2));
    expect(script.charCount, greaterThan(10));
  });

  test('draft 的示范答案不会进入学生端', () {
    final OralTask task = oralTask('qa.001');
    expect(task.draft, isTrue);
    expect(task.displayAnswer, isEmpty);
  });

  test('ContentBundle 汇总条目数', () {
    final ContentBundle bundle = buildBundle();
    expect(bundle.itemCount, greaterThan(0));
    expect(bundle.expressions.groups, hasLength(1));
  });

  test('音频缺失能被统计出来', () {
    final ContentBundle bundle = buildBundle();
    expect(bundle.audioMissingCount, greaterThan(0));
    expect(bundle.media.isEmpty, isTrue);
  });
}
