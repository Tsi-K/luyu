import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/content/content_models.dart';
import 'package:luyu/content/content_report.dart';
import 'package:luyu/content/content_validator.dart';

import '../support/harness.dart';

void main() {
  test('报告包含统计、覆盖率与问题汇总', () {
    final ContentBundle bundle = buildBundle();
    final String report = ContentReport.build(
      bundle,
      ContentValidator.validate(bundle),
    );
    expect(report, contains('内容完整性报告'));
    expect(report, contains('| 拼音 |'));
    expect(report, contains('| 马来语 |'));
    expect(report, contains('问题汇总'));
    expect(report, contains('条目统计'));
  });

  test('有错误时报告明确要求清零', () {
    final ContentBundle bundle = buildBundle(
      groups: <ExpressionGroup>[
        groupWith('exp.polite', <ContentItem>[
          item('exp.polite.01'),
          item('exp.polite.01', order: 2),
        ]),
      ],
    );
    final String report = ContentReport.build(
      bundle,
      ContentValidator.validate(bundle),
    );
    expect(report, contains('错误必须清零'));
    expect(report, contains('E_ID_DUPLICATE'));
  });

  test('音频覆盖率反映 media.json 的接入情况', () {
    final ContentBundle withAudio = buildBundle(
      media: const MediaManifest(
        audio: <String, String>{
          'exp.polite.01': 'assets/audio/exp/polite_01.mp3'
        },
      ),
    );
    final String report = ContentReport.build(
      withAudio,
      ContentValidator.validate(withAudio),
    );
    expect(report, contains('| 示范音 |'));
  });
}
