import 'package:flutter/foundation.dart';
import 'package:pinyin/pinyin.dart';

/// 口语内容比对用的一个音节 / 词单位。
///
/// 汉字按「一个汉字 = 一个不带声调的拼音音节」切分；连续的拉丁字母 /
/// 数字片段作为一个整体词。保留原字 [surface] 只用于给学习者展示
/// 「漏了哪些字、哪处说错」，不参与打分。
@immutable
class OralToken {
  const OralToken({required this.surface, required this.syllable});

  final String surface;
  final String syllable;

  @override
  String toString() => '$surface($syllable)';
}

@immutable
class OralAlignment {
  const OralAlignment({
    required this.exact,
    required this.near,
    required this.wrong,
    required this.missing,
    required this.extra,
    required this.missingWords,
    required this.wrongWords,
    required this.extraWords,
    required this.precision,
    required this.recall,
    required this.f1,
  });

  final int exact;
  final int near;
  final int wrong;
  final int missing;
  final int extra;
  final List<String> missingWords;
  final List<String> wrongWords;
  final List<String> extraWords;
  final double precision;
  final double recall;
  final double f1;
}

/// 端侧 ASR 文本与参考文本的拼音级对齐。
///
/// 为什么不直接比汉字：端侧模型会把同音字写错（在 / 再、的 / 得、
/// 格 / 个），按不带声调的拼音对齐可以把这类 ASR 误差与「真的说错词」
/// 区分开；再把近音（zh/z、ch/c、sh/s、in/ing、en/eng、ang/an）按
/// 部分命中计分，避免口音被一票否决。
class OralText {
  const OralText._();

  static const double _nearWeight = 0.6;

  /// 口头填充词：识别出来也不算「冗余内容」，停顿与流利度另算。
  static const Set<String> _fillers = <String>{
    '嗯',
    '啊',
    '呃',
    '额',
    '唔',
    '哎',
    '哦',
    '噢',
  };

  /// 把任意中英数字混合文本切成拼音 / 词 token。
  ///
  /// 数字先转成中文读法（452 → 四百五十二、8.2 → 八点二），这样
  /// SenseVoice 的 ITN 输出「452米」与 Paraformer 的「四百五十二米」
  /// 会落到同一串音节。
  static List<OralToken> tokenize(
    String text, {
    bool stripFillers = false,
  }) {
    String prepared = text.replaceAll(RegExp(r'<\|[^|]*\|>'), ' ');
    prepared = _fullWidthToHalf(prepared);
    try {
      prepared = ChineseHelper.convertToSimplifiedChinese(prepared);
    } on Object {
      // 转换失败时按原文处理，不影响英文 / 数字 / 已简体文本。
    }
    prepared = _digitsToChinese(prepared);

    final List<OralToken> out = <OralToken>[];
    final List<int> runes = prepared.runes.toList();
    int i = 0;
    while (i < runes.length) {
      final int r = runes[i];
      if (_isHan(r)) {
        int j = i + 1;
        while (j < runes.length && _isHan(runes[j])) {
          j++;
        }
        final String run = String.fromCharCodes(runes.sublist(i, j));
        out.addAll(_hanRunToTokens(run));
        i = j;
        continue;
      }
      if (_isAsciiWord(r)) {
        int j = i + 1;
        while (j < runes.length && _isAsciiWord(runes[j])) {
          j++;
        }
        final String word = String.fromCharCodes(runes.sublist(i, j))
            .toLowerCase();
        out.add(OralToken(surface: word, syllable: word));
        i = j;
        continue;
      }
      i++; // 标点、空白、符号忽略
    }
    if (stripFillers) {
      out.removeWhere((OralToken t) =>
          t.surface.runes.length == 1 && _fillers.contains(t.surface));
    }
    return out;
  }

  /// 按拼音音节对齐参考文本 [reference] 与识别文本 [hypothesis]。
  static OralAlignment align(String reference, String hypothesis) {
    final List<OralToken> ref = tokenize(reference);
    final List<OralToken> hyp = tokenize(hypothesis, stripFillers: true);
    if (ref.isEmpty) {
      return const OralAlignment(
        exact: 0,
        near: 0,
        wrong: 0,
        missing: 0,
        extra: 0,
        missingWords: <String>[],
        wrongWords: <String>[],
        extraWords: <String>[],
        precision: 0,
        recall: 0,
        f1: 0,
      );
    }
    final int n = ref.length;
    final int m = hyp.length;
    final List<Float64List> dp =
        List<Float64List>.generate(n + 1, (_) => Float64List(m + 1));
    for (int i = 0; i <= n; i++) {
      dp[i][0] = i.toDouble();
    }
    for (int j = 0; j <= m; j++) {
      dp[0][j] = j.toDouble();
    }
    for (int i = 1; i <= n; i++) {
      for (int j = 1; j <= m; j++) {
        final double subCost = _tokenCost(ref[i - 1], hyp[j - 1]);
        final double sub = dp[i - 1][j - 1] + subCost;
        final double del = dp[i - 1][j] + 1.0;
        final double ins = dp[i][j - 1] + 1.0;
        double best = sub;
        if (del < best) best = del;
        if (ins < best) best = ins;
        dp[i][j] = best;
      }
    }
    // 回溯：优先对角（命中 / 替换），再删除（漏词），最后插入（冗余）。
    final List<String> ops = <String>[];
    int i = n, j = m;
    while (i > 0 || j > 0) {
      if (i > 0 && j > 0) {
        final double subCost = _tokenCost(ref[i - 1], hyp[j - 1]);
        if ((dp[i][j] - (dp[i - 1][j - 1] + subCost)).abs() < 1e-9) {
          if (subCost == 0) {
            ops.add('match');
          } else if (subCost < 1.0) {
            ops.add('near');
          } else {
            ops.add('sub');
          }
          i--;
          j--;
          continue;
        }
      }
      if (i > 0 && (dp[i][j] - (dp[i - 1][j] + 1.0)).abs() < 1e-9) {
        ops.add('del');
        i--;
        continue;
      }
      if (j > 0 && (dp[i][j] - (dp[i][j - 1] + 1.0)).abs() < 1e-9) {
        ops.add('ins');
        j--;
        continue;
      }
      // 浮点误差兜底：不应到达；避免死循环。
      if (i > 0) {
        ops.add('del');
        i--;
      } else {
        ops.add('ins');
        j--;
      }
    }
    final List<String> ordered = ops.reversed.toList(growable: false);

    int exact = 0, near = 0, wrong = 0, missing = 0, extra = 0;
    final List<String> missingWords = <String>[];
    final List<String> wrongWords = <String>[];
    final List<String> extraWords = <String>[];
    StringBuffer? missingBuf;
    StringBuffer? wrongExpected;
    StringBuffer? wrongActual;
    StringBuffer? extraBuf;

    void flushMissing() {
      if (missingBuf != null && missingBuf!.isNotEmpty) {
        missingWords.add(missingBuf!.toString());
      }
      missingBuf = null;
    }

    void flushWrong() {
      if (wrongExpected != null && wrongExpected!.isNotEmpty) {
        wrongWords.add('${wrongExpected!}→${wrongActual!}');
      }
      wrongExpected = null;
      wrongActual = null;
    }

    void flushExtra() {
      if (extraBuf != null && extraBuf!.isNotEmpty) {
        extraWords.add(extraBuf!.toString());
      }
      extraBuf = null;
    }

    void flushAll() {
      flushMissing();
      flushWrong();
      flushExtra();
    }

    int ri = 0, hi = 0;
    for (final String op in ordered) {
      switch (op) {
        case 'match':
          flushAll();
          exact++;
          ri++;
          hi++;
          break;
        case 'near':
          flushAll();
          near++;
          ri++;
          hi++;
          break;
        case 'sub':
          flushMissing();
          flushExtra();
          wrong++;
          wrongExpected ??= StringBuffer();
          wrongActual ??= StringBuffer();
          wrongExpected!.write(ref[ri].surface);
          wrongActual!.write(hyp[hi].surface);
          ri++;
          hi++;
          break;
        case 'del':
          flushWrong();
          flushExtra();
          missing++;
          missingBuf ??= StringBuffer();
          missingBuf!.write(ref[ri].surface);
          ri++;
          break;
        case 'ins':
          flushMissing();
          flushWrong();
          extra++;
          extraBuf ??= StringBuffer();
          extraBuf!.write(hyp[hi].surface);
          hi++;
          break;
      }
    }
    flushAll();

    final double credit = exact + _nearWeight * near;
    final double recall = (credit / n).clamp(0.0, 1.0).toDouble();
    final int hypCount = exact + near + wrong + extra;
    final double precision =
        hypCount == 0 ? 0.0 : (credit / hypCount).clamp(0.0, 1.0).toDouble();
    final double f1 = (precision + recall) == 0
        ? 0.0
        : (2 * precision * recall / (precision + recall)).clamp(0.0, 1.0);
    return OralAlignment(
      exact: exact,
      near: near,
      wrong: wrong,
      missing: missing,
      extra: extra,
      missingWords: List<String>.unmodifiable(missingWords),
      wrongWords: List<String>.unmodifiable(wrongWords),
      extraWords: List<String>.unmodifiable(extraWords),
      precision: precision,
      recall: recall,
      f1: f1,
    );
  }

  /// 一个关键词（要点）被识别文本覆盖的比例 0–1。
  ///
  /// 用词袋交集而不是连续子串：学习者把「世界最高的双塔楼」说成
  /// 「世界最高双塔楼」、把「城市夜景」拆成「城市的景色…晚上的夜景」
  /// 都能算说到要点。同一个字出现多次按最少次数计。
  static double keywordCoverage(String keyword, String hypothesis) {
    final List<OralToken> kw = tokenize(keyword, stripFillers: true);
    if (kw.isEmpty) {
      return 0;
    }
    final List<OralToken> hyp = tokenize(hypothesis, stripFillers: true);
    if (hyp.isEmpty) {
      return 0;
    }
    final List<bool> used = List<bool>.filled(hyp.length, false);
    double credit = 0;
    for (final OralToken k in kw) {
      int bestIndex = -1;
      double bestWeight = 0;
      for (int j = 0; j < hyp.length; j++) {
        if (used[j]) continue;
        final double w = _matchWeight(k, hyp[j]);
        if (w > bestWeight) {
          bestWeight = w;
          bestIndex = j;
          if (w == 1.0) break;
        }
      }
      if (bestIndex >= 0) {
        used[bestIndex] = true;
        credit += bestWeight;
      }
    }
    return (credit / kw.length).clamp(0.0, 1.0).toDouble();
  }

  static double _tokenCost(OralToken a, OralToken b) {
    final double w = _matchWeight(a, b);
    if (w == 1.0) return 0.0;
    if (w > 0.0) return 1.0 - w;
    return 1.0;
  }

  /// 1.0 = 同音同调类（去声调后相同）；0.6 = 近音；0 = 不同。
  static double _matchWeight(OralToken a, OralToken b) {
    if (a.syllable == b.syllable) {
      return 1.0;
    }
    final String fa = _fuzzy(a.syllable);
    final String fb = _fuzzy(b.syllable);
    if (fa == fb) {
      return _nearWeight;
    }
    if (a.syllable.length >= 3 &&
        b.syllable.length >= 3 &&
        _editDistanceAtMostOne(a.syllable, b.syllable)) {
      return _nearWeight;
    }
    return 0.0;
  }

  static String _fuzzy(String syllable) {
    String s = syllable.toLowerCase().replaceAll('ü', 'v').replaceAll('u:', 'v');
    s = s.replaceAll('zh', 'z').replaceAll('ch', 'c').replaceAll('sh', 's');
    s = s.replaceAll('ing', 'in').replaceAll('eng', 'en').replaceAll('ang', 'an');
    return s;
  }

  static bool _editDistanceAtMostOne(String a, String b) {
    if ((a.length - b.length).abs() > 1) return false;
    if (a.length == b.length) {
      int diff = 0;
      for (int i = 0; i < a.length; i++) {
        if (a[i] != b[i] && ++diff > 1) return false;
      }
      return true;
    }
    final String longer = a.length > b.length ? a : b;
    final String shorter = a.length > b.length ? b : a;
    int i = 0, j = 0;
    bool skipped = false;
    while (i < longer.length && j < shorter.length) {
      if (longer[i] == shorter[j]) {
        i++;
        j++;
      } else if (skipped) {
        return false;
      } else {
        skipped = true;
        i++;
      }
    }
    return true;
  }

  static List<OralToken> _hanRunToTokens(String run) {
    final List<int> runes = run.runes.toList();
    List<String> syllables;
    try {
      final String pinyin = PinyinHelper.getPinyin(
        run,
        separator: ' ',
        format: PinyinFormat.WITHOUT_TONE,
      );
      syllables = pinyin
          .split(RegExp(r'\s+'))
          .where((String s) => s.isNotEmpty)
          .toList(growable: false);
    } on Object {
      syllables = const <String>[];
    }
    if (syllables.length != runes.length) {
      // 词组转换结果与字数不一致（生僻字 / 未登录词）时逐字回退。
      syllables = <String>[];
      for (final int r in runes) {
        final String ch = String.fromCharCode(r);
        try {
          final String p = PinyinHelper.getPinyin(
            ch,
            separator: ' ',
            format: PinyinFormat.WITHOUT_TONE,
          );
          syllables.add(p.trim().isEmpty ? ch : p.trim());
        } on Object {
          syllables.add(ch);
        }
      }
    }
    return <OralToken>[
      for (int i = 0; i < runes.length; i++)
        OralToken(
          surface: String.fromCharCode(runes[i]),
          syllable: syllables[i].toLowerCase().replaceAll('ü', 'v'),
        ),
    ];
  }

  static bool _isHan(int r) =>
      (r >= 0x3400 && r <= 0x4DBF) ||
      (r >= 0x4E00 && r <= 0x9FFF) ||
      (r >= 0xF900 && r <= 0xFAFF) ||
      (r >= 0x20000 && r <= 0x2FA1F);

  static bool _isAsciiWord(int r) =>
      (r >= 0x30 && r <= 0x39) ||
      (r >= 0x41 && r <= 0x5A) ||
      (r >= 0x61 && r <= 0x7A);

  static String _fullWidthToHalf(String input) {
    final StringBuffer sb = StringBuffer();
    for (final int r in input.runes) {
      if (r >= 0xFF10 && r <= 0xFF19) {
        sb.writeCharCode(r - 0xFF10 + 0x30);
      } else if (r >= 0xFF21 && r <= 0xFF3A) {
        sb.writeCharCode(r - 0xFF21 + 0x41);
      } else if (r >= 0xFF41 && r <= 0xFF5A) {
        sb.writeCharCode(r - 0xFF41 + 0x61);
      } else if (r == 0xFF0E) {
        sb.write('.');
      } else {
        sb.writeCharCode(r);
      }
    }
    return sb.toString();
  }

  /// 把文本里的阿拉伯数字读法转成汉字（整数标准读法，小数逐位读）。
  static String _digitsToChinese(String input) {
    return input.replaceAllMapped(
      RegExp(r'\d+(?:\.\d+)?'),
      (Match m) {
        final String raw = m.group(0)!;
        final int dot = raw.indexOf('.');
        if (dot >= 0) {
          final String whole = raw.substring(0, dot);
          final String frac = raw.substring(dot + 1);
          final String wholeCn = _intToChinese(int.tryParse(whole) ?? 0);
          final StringBuffer fb = StringBuffer();
          for (final int r in frac.runes) {
            fb.write(_digitChars[r - 0x30]);
          }
          return '$wholeCn点$fb';
        }
        if (raw.length > 1 && raw.startsWith('0')) {
          // 007 这类编号逐位读，避免前导零丢失。
          final StringBuffer sb = StringBuffer();
          for (final int r in raw.runes) {
            sb.write(_digitChars[r - 0x30]);
          }
          return sb.toString();
        }
        final int? n = int.tryParse(raw);
        if (n == null || n < 0 || n > 999999999) {
          return raw;
        }
        return _intToChinese(n);
      },
    );
  }

  static const String _digitChars = '零一二三四五六七八九';
  static const List<String> _smallUnits = <String>['', '十', '百', '千'];
  static const List<String> _bigUnits = <String>['', '万', '亿'];

  static String _intToChinese(int n) {
    if (n == 0) return '零';
    final List<int> groups = <int>[];
    int rest = n;
    while (rest > 0) {
      groups.add(rest % 10000);
      rest ~/= 10000;
    }
    final StringBuffer out = StringBuffer();
    bool pendingZero = false;
    for (int gi = groups.length - 1; gi >= 0; gi--) {
      final int g = groups[gi];
      if (g == 0) {
        if (out.isNotEmpty) pendingZero = true;
        continue;
      }
      if (out.isNotEmpty && (pendingZero || g < 1000)) {
        out.write('零');
      }
      out.write(_sectionToChinese(g));
      out.write(_bigUnits[gi]);
      pendingZero = false;
    }
    String s = out.toString();
    // 10–19 的标准读法不带「一」：十、十六、十九。
    if (s.startsWith('一十')) {
      s = s.substring(1);
    }
    return s;
  }

  static String _sectionToChinese(int section) {
    final StringBuffer out = StringBuffer();
    bool pendingZero = false;
    for (int pos = 3; pos >= 0; pos--) {
      final int divisor = switch (pos) {
        3 => 1000,
        2 => 100,
        1 => 10,
        _ => 1,
      };
      final int d = (section ~/ divisor) % 10;
      if (d == 0) {
        if (out.isNotEmpty) pendingZero = true;
        continue;
      }
      if (pendingZero) {
        out.write('零');
        pendingZero = false;
      }
      out.write(_digitChars[d]);
      out.write(_smallUnits[pos]);
    }
    return out.toString();
  }
}
