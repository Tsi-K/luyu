import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/content/content_models.dart';
import 'package:lvyu/content/content_validator.dart';

import '../support/harness.dart';

ContentIssue? _find(List<ContentIssue> issues, String code) {
  for (final ContentIssue issue in issues) {
    if (issue.code == code) {
      return issue;
    }
  }
  return null;
}

void main() {
  test('干净的 bundle 没有错误', () {
    final ContentBundle bundle = buildBundle();
    final List<ContentIssue> issues = ContentValidator.validate(bundle);
    expect(
      issues.where((ContentIssue i) => i.isError),
      isEmpty,
      reason: issues.where((ContentIssue i) => i.isError).join('\n'),
    );
  });

  test('重复 id 报 E_ID_DUPLICATE', () {
    final ContentBundle bundle = buildBundle(
      groups: <ExpressionGroup>[
        groupWith('exp.polite', <ContentItem>[
          item('exp.polite.01'),
          item('exp.polite.01', order: 2),
        ]),
      ],
    );
    final List<ContentIssue> issues = ContentValidator.validate(bundle);
    expect(_find(issues, 'E_ID_DUPLICATE'), isNotNull);
  });

  test('对话没有答句报 E_NO_ANSWER', () {
    final ContentBundle bundle = buildBundle(
      scenes: <DialogueScene>[
        dialogueScene('dlg.directions', <DialogueExchange>[
          exchange('dlg.directions.01', answers: <ContentItem>[]),
        ]),
      ],
    );
    final List<ContentIssue> issues = ContentValidator.validate(bundle);
    expect(_find(issues, 'E_NO_ANSWER'), isNotNull);
  });

  test('词表引用不存在的条目报 E_REF_DANGLING', () {
    final ContentBundle bundle = buildBundle(
      entries: <LexiconEntry>[lexiconEntry('vocab.a', refId: 'exp.nothere')],
    );
    final List<ContentIssue> issues = ContentValidator.validate(bundle);
    final ContentIssue? issue = _find(issues, 'E_REF_DANGLING');
    expect(issue, isNotNull);
    expect(issue!.path, contains('refId'));
  });

  test('难度不在 A1/A2/B1 报 E_LEVEL_UNKNOWN', () {
    final ContentBundle bundle = buildBundle(
      groups: <ExpressionGroup>[
        groupWith(
            'exp.polite', <ContentItem>[item('exp.polite.01', level: 'C2')]),
      ],
    );
    expect(
      _find(ContentValidator.validate(bundle), 'E_LEVEL_UNKNOWN'),
      isNotNull,
    );
  });

  test('人民币口径出告警而不是错误', () {
    final ContentBundle bundle = buildBundle(
      groups: <ExpressionGroup>[
        groupWith('exp.polite', <ContentItem>[
          item('exp.polite.01', zh: '这张明信片多少钱？十元。'),
        ]),
      ],
    );
    final List<ContentIssue> issues = ContentValidator.validate(bundle);
    final ContentIssue? issue = _find(issues, 'W_CURRENCY');
    expect(issue, isNotNull);
    expect(issue!.isError, isFalse);
  });

  test('缺少拼音与译文只算警告，不阻塞构建', () {
    final ContentBundle bundle = buildBundle(
      groups: <ExpressionGroup>[
        groupWith('exp.polite', <ContentItem>[
          item('exp.polite.01', pinyin: '', en: '', ms: ''),
        ]),
      ],
    );
    final List<ContentIssue> issues = ContentValidator.validate(bundle);
    expect(_find(issues, 'W_PINYIN_MISSING'), isNotNull);
    expect(_find(issues, 'W_EN_MISSING'), isNotNull);
    expect(_find(issues, 'W_MS_MISSING'), isNotNull);
    expect(ContentValidator.hasErrors(issues), isFalse);
  });

  test('图片路径不合规报 E_MEDIA_PATH', () {
    final ContentBundle bundle = buildBundle(
      media: const MediaManifest(
        images: <String, String>{'gd.klcc': 'assets/img/klcc.jpg'},
      ),
    );
    expect(
      _find(ContentValidator.validate(bundle), 'E_MEDIA_PATH'),
      isNotNull,
    );
  });
}
