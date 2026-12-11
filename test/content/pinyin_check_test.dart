import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/content/pinyin_check.dart';

void main() {
  test('规范拼音通过', () {
    expect(PinyinCheck.isClean('你好', 'nǐ hǎo'), isTrue);
    expect(PinyinCheck.isClean('双峰塔', 'shuāng fēng tǎ'), isTrue);
  });

  test('缺拼音', () {
    final List<PinyinIssue> issues = PinyinCheck.inspect('你好', '  ');
    expect(issues.single.verdict, PinyinVerdict.missing);
  });

  test('拼音里混入汉字', () {
    final List<PinyinIssue> issues = PinyinCheck.inspect('你好', '你好');
    expect(
      issues.map((PinyinIssue i) => i.verdict),
      contains(PinyinVerdict.hasHanzi),
    );
  });

  test('数字标调不被接受', () {
    final List<PinyinIssue> issues = PinyinCheck.inspect('你好', 'ni3 hao3');
    expect(
      issues.map((PinyinIssue i) => i.verdict),
      contains(PinyinVerdict.hasDigit),
    );
  });

  test('音节数偏差超过 1 会报出', () {
    final List<PinyinIssue> issues = PinyinCheck.inspect(
      '双峰塔高四百五十二米',
      'shuāng fēng tǎ',
    );
    expect(
      issues.map((PinyinIssue i) => i.verdict),
      contains(PinyinVerdict.syllableMismatch),
    );
  });

  test('儿化音折算 1 个音节的容差', () {
    // 三个汉字、两个音节：花 / 儿 合成 huār，只算 1 个
    expect(PinyinCheck.countSyllables('huā r'), 2);
    expect(PinyinCheck.isClean('花儿', 'huār'), isTrue);
  });
}
