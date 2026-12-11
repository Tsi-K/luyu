import 'content_schema.dart';

/// 拼音体检结果。
enum PinyinVerdict { ok, missing, hasHanzi, hasDigit, syllableMismatch }

class PinyinIssue {
  const PinyinIssue(this.verdict, this.message);

  final PinyinVerdict verdict;
  final String message;
}

/// 拼音检查：只做机械可判的部分（漏写、混入汉字、数字调、音节数偏差），
/// 声调是否标对、多音字选哪个，仍要人工校对。
class PinyinCheck {
  PinyinCheck._();

  /// 允许 1 个音节的偏差：儿化音「花儿 huār」、轻声「的 de」等会影响切分。
  static const int tolerance = 1;

  static int countHanzi(String text) {
    int count = 0;
    for (final int rune in text.runes) {
      final String ch = String.fromCharCode(rune);
      if (ContentSchema.hanzi.hasMatch(ch)) {
        count++;
      }
    }
    return count;
  }

  /// 音节数 = 空格切分后的 token 数；token 内的隔音符号（Xi'an）不另计。
  static int countSyllables(String pinyin) {
    final String trimmed = pinyin.trim();
    if (trimmed.isEmpty) {
      return 0;
    }
    return trimmed
        .split(RegExp(r'\s+'))
        .where((String t) => t.isNotEmpty)
        .length;
  }

  static List<PinyinIssue> inspect(String zh, String pinyin) {
    final List<PinyinIssue> issues = <PinyinIssue>[];
    if (pinyin.trim().isEmpty) {
      return <PinyinIssue>[
        const PinyinIssue(PinyinVerdict.missing, '缺少拼音'),
      ];
    }
    if (ContentSchema.hanzi.hasMatch(pinyin)) {
      issues.add(
        const PinyinIssue(PinyinVerdict.hasHanzi, '拼音里混入了汉字'),
      );
    }
    if (RegExp(r'[0-9]').hasMatch(pinyin)) {
      issues.add(
        const PinyinIssue(
          PinyinVerdict.hasDigit,
          '使用了数字标调（ma1），应改为带调符号（mā）',
        ),
      );
    }
    final int hanzi = countHanzi(zh);
    final int syllables = countSyllables(pinyin);
    if (hanzi > 0 && (syllables - hanzi).abs() > tolerance) {
      issues.add(
        PinyinIssue(
          PinyinVerdict.syllableMismatch,
          '汉字 $hanzi 个，拼音 $syllables 个音节，偏差超过 $tolerance',
        ),
      );
    }
    return issues;
  }

  static bool isClean(String zh, String pinyin) => inspect(zh, pinyin).isEmpty;
}
