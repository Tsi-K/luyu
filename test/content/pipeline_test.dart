import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/content/content_models.dart';
import 'package:luyu/content/content_schema.dart';
import 'package:luyu/content/content_validator.dart';

/// 端到端回归：Python 侧产出的 JSON 必须能被 Dart 侧解析、并通过同一套校验。
///
/// 这条测试是「内容即代码」的落点 —— 有人绕过 content_build.py 手改 JSON，
/// 这里就会红。
Map<String, Object?> _read(String name) {
  final File file = File('assets/content/$name.json');
  expect(file.existsSync(), isTrue,
      reason: '${file.path} 不存在，先跑 tools/content_build.py');
  return jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
}

void main() {
  late ContentBundle bundle;
  late List<ContentIssue> issues;

  setUpAll(() {
    bundle = ContentBundle.fromJson(
      expressions: _read('expressions'),
      guide: _read('guide'),
      dialogue: _read('dialogue'),
      oral: _read('oral'),
      lexicon: _read('lexicon'),
      media: _read('media'),
    );
    issues = ContentValidator.validate(bundle);
  });

  test('构建产物能解析，且没有校验错误', () {
    final List<ContentIssue> errors = issues
        .where((ContentIssue i) => i.severity == IssueSeverity.error)
        .toList();
    expect(
      errors,
      isEmpty,
      reason: errors
          .map((ContentIssue i) => '${i.code} ${i.path} ${i.message}')
          .join('\n'),
    );
  });

  test('条目数量与 v0.6.1 内容包一致', () {
    expect(bundle.expressions.itemCount, 132);
    expect(bundle.guide.sentenceCount, 129);
    expect(bundle.dialogue.exchangeCount, 60);
    expect(bundle.oral.tasks.length, 63);
    expect(bundle.lexicon.entries.length, 300);
  });

  test('四大板块齐全，12 个场景各 5 回合', () {
    expect(
      bundle.expressions.groups
          .where((ExpressionGroup g) => g.roleId == null)
          .map((ExpressionGroup g) => g.id),
      <String>[
      'exp.polite',
      'exp.intro',
      'exp.service',
      'exp.checkin',
      'exp.room',
      'exp.tour',
      'exp.dining',
      'exp.shopping',
      'exp.emergency',
    ],
    );
    expect(bundle.guide.scripts.length, 24);
    expect(bundle.dialogue.scenes.length, 12);
    for (final DialogueScene scene in bundle.dialogue.scenes) {
      expect(scene.exchanges, hasLength(5), reason: scene.id);
    }
    final List<OralTask> tasks = bundle.oral.tasks;
    expect(tasks.where((OralTask t) => t.type == 'randomQa'), hasLength(40));
    expect(
        tasks.where((OralTask t) => t.type == 'guidePractice'), hasLength(20));
    expect(tasks.where((OralTask t) => t.type == 'itinerary'), hasLength(3));
  });

  test('七个岗位各有 6 句岗位短句，等级覆盖 Pre-A1/A1/A2', () {
    final List<ExpressionGroup> roleGroups = bundle.expressions.groups
        .where((ExpressionGroup g) => g.roleId != null)
        .toList();
    expect(roleGroups, hasLength(7));
    expect(
      roleGroups.map((ExpressionGroup g) => g.roleId),
      <String>[
        'guide',
        'frontdesk',
        'housekeeping',
        'homestay',
        'interpreter',
        'fnb',
        'retail',
      ],
    );
    for (final ExpressionGroup group in roleGroups) {
      expect(group.items, hasLength(6), reason: group.id);
      expect(
        group.items.map((ContentItem it) => it.level).toSet(),
        <String>{'A0', 'A1', 'A2'},
        reason: group.id,
      );
      for (final ContentItem item in group.items) {
        expect(item.text.pinyin, isNotEmpty, reason: item.id);
        expect(item.translationStatus, 'ready', reason: item.id);
      }
    }
  });

  test('一问多答在导入后仍然保留（资料里共 6 组）', () {
    final List<DialogueExchange> multi = <DialogueExchange>[
      for (final DialogueScene scene in bundle.dialogue.scenes)
        ...scene.exchanges.where((DialogueExchange e) => e.hasMultipleAnswers),
    ];
    expect(multi, hasLength(44));
  });

  test('讲解练习的关键词回填到了讲解稿上（gp.<slug> → gd.<slug>）', () {
    final Set<String> practised = <String>{
      for (final OralTask t in bundle.oral.tasks)
        if (t.type == 'guidePractice' && t.id.startsWith('gp.'))
          'gd.${t.id.substring(3)}',
    };
    expect(practised, hasLength(20));
    for (final GuideScript script in bundle.guide.scripts) {
      if (practised.contains(script.id)) {
        expect(script.keywords, isNotEmpty, reason: '${script.id} 缺关键词');
      }
    }
  });

  test('拼音保留原文标点与数字，且不含汉字、数字声调', () {
    for (final ContentItem item in bundle.expressions.groups.expand(
      (ExpressionGroup g) => g.items,
    )) {
      expect(ContentSchema.hanzi.hasMatch(item.text.pinyin), isFalse,
          reason: item.id);
      final int zhDigits = RegExp(r'[0-9]').allMatches(item.text.zh).length;
      expect(RegExp(r'[0-9]').allMatches(item.text.pinyin).length, zhDigits,
          reason: item.id);
      for (final RegExpMatch m
          in RegExp(r'[，。！？；：、]').allMatches(item.text.zh)) {
        expect(item.text.pinyin.contains(m.group(0)!), isTrue,
            reason: '${item.id} 拼音缺标点 ${m.group(0)}');
      }
    }
    // 讲解稿里既有数字又有标点，抽一句做具体断言
    final ContentItem sentence = bundle.guide.scripts.first.sentences[1];
    expect(sentence.text.pinyin, contains('452'));
    expect(sentence.text.pinyin, contains('，'));
  });

  test('金额口径只剩 RM，没有「人民币 / 元」（S11）', () {
    final List<String> offenders = <String>[
      for (final ExpressionGroup g in bundle.expressions.groups)
        ...g.items
            .where((ContentItem i) =>
                ContentSchema.legacyCurrency.hasMatch(i.text.zh))
            .map((ContentItem i) => i.id),
      for (final DialogueScene s in bundle.dialogue.scenes)
        ...s.exchanges
            .where((DialogueExchange e) =>
                ContentSchema.legacyCurrency.hasMatch(e.prompt.text.zh))
            .map((DialogueExchange e) => e.id),
    ];
    expect(offenders, isEmpty, reason: '这些条目仍是人民币口径：$offenders');
  });
}
