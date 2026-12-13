import 'content_models.dart';
import 'content_report_rows.dart';
import 'content_validator.dart';

/// 生成给人看的内容完整性报告（Markdown）。
class ContentReport {
  ContentReport._();

  static String build(ContentBundle bundle, List<ContentIssue> issues) {
    final List<ReportRow> rows = ContentReportRows.collect(bundle);
    final StringBuffer out = StringBuffer();

    out.writeln('# 内容完整性报告');
    out.writeln();
    out.writeln(
        '> 由 `flutter test test/content/report_test.dart` 或 `tools/content_build.py` 生成。');
    out.writeln();

    // --- 1. 统计 ---
    out.writeln('## 1. 条目统计');
    out.writeln();
    out.writeln('| 板块 | 分组 | 条目 |');
    out.writeln('| --- | ---: | ---: |');
    out.writeln(
      '| 常用表达 | ${bundle.expressions.groups.length} 组 | ${bundle.expressions.itemCount} 句 |',
    );
    out.writeln(
      '| 导览讲解 | ${bundle.guide.scripts.length} 篇 | ${bundle.guide.sentenceCount} 句 |',
    );
    out.writeln(
      '| 情景对话 | ${bundle.dialogue.scenes.length} 个场景 | ${bundle.dialogue.exchangeCount} 回合 |',
    );
    out.writeln(
      '| 口语练习 | ${bundle.oral.tasks.length} 题 | '
      '随机问答 ${bundle.oral.byType('randomQa').length} / '
      '讲解 ${bundle.oral.byType('guidePractice').length} / '
      '行程 ${bundle.oral.byType('itinerary').length} |',
    );
    out.writeln('| 词表 | — | ${bundle.lexicon.entries.length} 词 |');
    out.writeln();
    out.writeln('合计 **${bundle.itemCount}** 条可学内容。');
    out.writeln();

    // --- 2. 字段完整性 ---
    final int total = rows.length;
    String pct(int filled) =>
        total == 0 ? '—' : '${(filled * 100 / total).toStringAsFixed(0)}%';
    final int pinyin = rows.where((ReportRow r) => r.hasPinyin).length;
    final int en = rows.where((ReportRow r) => r.hasEn).length;
    final int ms = rows.where((ReportRow r) => r.hasMs).length;
    final int audio = rows.where((ReportRow r) => r.hasAudio).length;
    final int source = rows.where((ReportRow r) => r.hasSourceRef).length;

    out.writeln('## 2. 字段完整性');
    out.writeln();
    out.writeln('| 字段 | 已填 | 总数 | 覆盖率 |');
    out.writeln('| --- | ---: | ---: | ---: |');
    out.writeln('| 中文原文 | $total | $total | 100% |');
    out.writeln('| 拼音 | $pinyin | $total | ${pct(pinyin)} |');
    out.writeln('| 英文 | $en | $total | ${pct(en)} |');
    out.writeln('| 马来语 | $ms | $total | ${pct(ms)} |');
    out.writeln('| 示范音 | $audio | $total | ${pct(audio)} |');
    out.writeln('| 溯源 | $source | $total | ${pct(source)} |');
    out.writeln();

    // --- 3. 问题汇总 ---
    final Map<String, List<ContentIssue>> byCode =
        <String, List<ContentIssue>>{};
    for (final ContentIssue issue in issues) {
      byCode.putIfAbsent(issue.code, () => <ContentIssue>[]).add(issue);
    }
    final int errors = issues.where((ContentIssue i) => i.isError).length;
    final int warnings = issues.length - errors;

    out.writeln('## 3. 问题汇总');
    out.writeln();
    out.writeln('**错误 $errors 条、警告 $warnings 条。**'
        '${errors > 0 ? ' 错误必须清零才能发布。' : ''}');
    out.writeln();
    if (byCode.isEmpty) {
      out.writeln('没有发现问题。');
      out.writeln();
    } else {
      out.writeln('| 级别 | 代码 | 数量 | 示例 |');
      out.writeln('| --- | --- | ---: | --- |');
      final List<String> codes = byCode.keys.toList()..sort();
      for (final String code in codes) {
        final List<ContentIssue> group = byCode[code]!;
        final String example = group.first.message.replaceAll('|', '\\|');
        out.writeln(
          '| ${group.first.isError ? '错误' : '警告'} | `$code` | ${group.length} | $example |',
        );
      }
      out.writeln();
    }

    // --- 4. 明细 ---
    if (issues.isNotEmpty) {
      out.writeln('## 4. 明细（最多 200 条）');
      out.writeln();
      for (final ContentIssue issue in issues.take(200)) {
        out.writeln(
          '- ${issue.isError ? '❌' : '⚠️'} `$issue.code` ${issue.path} — ${issue.message}',
        );
      }
      out.writeln();
    }

    return out.toString();
  }
}
