import 'content_models.dart';

/// 报告用的扁平行：把四种形态的内容拉平成「一条一行」，才能统一统计覆盖率。
class ReportRow {
  const ReportRow({
    required this.id,
    required this.path,
    required this.zh,
    required this.pinyin,
    required this.en,
    required this.ms,
    required this.hasAudio,
    required this.hasSourceRef,
  });

  final String id;
  final String path;
  final String zh;
  final String pinyin;
  final String en;
  final String ms;
  final bool hasAudio;
  final bool hasSourceRef;

  bool get hasPinyin => pinyin.isNotEmpty;
  bool get hasEn => en.isNotEmpty;
  bool get hasMs => ms.isNotEmpty;
}

class ContentReportRows {
  ContentReportRows._();

  static List<ReportRow> collect(ContentBundle bundle) {
    final List<ReportRow> rows = <ReportRow>[];

    ReportRow fromItem(ContentItem item, String path) => ReportRow(
          id: item.id,
          path: path,
          zh: item.text.zh,
          pinyin: item.text.pinyin,
          en: item.text.en,
          ms: item.text.ms,
          hasAudio: bundle.media.audioFor(item.id) != null,
          hasSourceRef: item.sourceRef.isNotEmpty,
        );

    for (int gi = 0; gi < bundle.expressions.groups.length; gi++) {
      final ExpressionGroup group = bundle.expressions.groups[gi];
      for (int i = 0; i < group.items.length; i++) {
        rows.add(fromItem(group.items[i], 'expressions.groups[$gi].items[$i]'));
      }
    }

    for (int si = 0; si < bundle.guide.scripts.length; si++) {
      final GuideScript script = bundle.guide.scripts[si];
      for (int i = 0; i < script.sentences.length; i++) {
        rows.add(
            fromItem(script.sentences[i], 'guide.scripts[$si].sentences[$i]'));
      }
    }

    for (int si = 0; si < bundle.dialogue.scenes.length; si++) {
      final DialogueScene scene = bundle.dialogue.scenes[si];
      for (int ei = 0; ei < scene.exchanges.length; ei++) {
        final DialogueExchange ex = scene.exchanges[ei];
        rows.add(
            fromItem(ex.prompt, 'dialogue.scenes[$si].exchanges[$ei].prompt'));
        for (int ai = 0; ai < ex.answers.length; ai++) {
          rows.add(
            fromItem(ex.answers[ai],
                'dialogue.scenes[$si].exchanges[$ei].answers[$ai]'),
          );
        }
      }
    }

    for (int ti = 0; ti < bundle.oral.tasks.length; ti++) {
      final OralTask task = bundle.oral.tasks[ti];
      rows.add(
        ReportRow(
          id: task.id,
          path: 'oral.tasks[$ti]',
          zh: task.prompt.zh,
          pinyin: task.prompt.pinyin,
          en: task.prompt.en,
          ms: task.prompt.ms,
          hasAudio: bundle.media.audioFor(task.id) != null,
          hasSourceRef: task.sourceRef.isNotEmpty,
        ),
      );
    }

    for (int ei = 0; ei < bundle.lexicon.entries.length; ei++) {
      final LexiconEntry entry = bundle.lexicon.entries[ei];
      rows.add(
        ReportRow(
          id: entry.id,
          path: 'lexicon.entries[$ei]',
          zh: entry.zh,
          pinyin: entry.pinyin,
          en: entry.en,
          ms: entry.ms,
          hasAudio: bundle.media.audioFor(entry.id) != null,
          hasSourceRef: entry.refId.isNotEmpty,
        ),
      );
    }

    return rows;
  }
}
