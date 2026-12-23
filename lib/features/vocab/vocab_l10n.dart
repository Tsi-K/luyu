import 'package:flutter/widgets.dart';

import '../../core/app_scope.dart';

/// 生词学习新增文案的暂定表（zh / en / ms）。
///
/// 这些 key 与文案最终应收录进 `lib/core/strings.dart`。在文案表接入前，
/// [vocabT] 先查 `context.t(key)`，查不到时回退到这里，避免界面显示原始 key。
const Map<String, List<String>> kVocabStudyStrings = <String, List<String>>{
  'vocab.study.start': <String>[
    '开始学词',
    'Start learning words',
    'Mula belajar perkataan',
  ],
  'vocab.study.kicker': <String>[
    '生词学习',
    'Word study',
    'Belajar perkataan',
  ],
  'vocab.study.lead': <String>[
    '从收藏和待学词开始，一张一张学。',
    'Learn your saved and learning words, one card at a time.',
    'Belajar perkataan simpanan dan sedang dipelajari, satu kad demi satu.',
  ],
  'vocab.study.summary': <String>[
    '{learning} 个待学 · {due} 个今天到期',
    '{learning} to learn · {due} due today',
    '{learning} untuk dipelajari · {due} perlu diulang hari ini',
  ],
  'vocab.study.masteredSummary': <String>[
    '已掌握 {n} 个，可随时从头复习',
    '{n} mastered — review anytime',
    '{n} dikuasai — ulang bila-bila masa',
  ],
  'vocab.study.homeEmpty': <String>[
    '还没有生词，先收录想学的词',
    'No words saved yet — add the ones you want to learn',
    'Belum ada perkataan — simpan yang ingin dipelajari',
  ],
  'vocab.study.emptyTitle': <String>[
    '还没有可学的生词',
    'No words to learn yet',
    'Belum ada perkataan untuk dipelajari',
  ],
  'vocab.study.emptyMessage': <String>[
    '先收录想学的词，再开始一轮学习。',
    'Save a few words first, then start a round.',
    'Simpan beberapa perkataan dahulu, kemudian mulakan pusingan.',
  ],
  'vocab.study.collect': <String>[
    '先去收词',
    'Save words first',
    'Simpan perkataan dahulu',
  ],
  'vocab.study.noDueTitle': <String>[
    '今天没有到期的生词',
    'Nothing due today',
    'Tiada perkataan perlu diulang hari ini',
  ],
  'vocab.study.noDueMessage': <String>[
    '可以回到生词本，也可以从头学一轮待学词。',
    'Go back to your wordbook, or start a round with words still to learn.',
    'Kembali ke senarai perkataan, atau mulakan pusingan dengan perkataan yang belum dikuasai.',
  ],
  'vocab.study.browse': <String>[
    '查看生词本',
    'Open wordbook',
    'Buka senarai perkataan',
  ],
  'vocab.study.dueBadge': <String>[
    '今日待学',
    'Due today',
    'Perlu diulang hari ini',
  ],
  'vocab.study.learningBadge': <String>[
    '学习中',
    'Learning',
    'Sedang belajar',
  ],
  'vocab.study.masteredBadge': <String>[
    '已掌握',
    'Mastered',
    'Dikuasai',
  ],
  'vocab.study.uncollected': <String>[
    '未收藏',
    'Not saved',
    'Belum disimpan',
  ],
  'vocab.study.save': <String>['收藏', 'Save', 'Simpan'],
  'vocab.study.remove': <String>['移出生词本', 'Remove', 'Buang'],
  'vocab.study.addAndNext': <String>[
    '还不熟，加入生词本',
    'Not yet — save and continue',
    'Belum hafal — simpan dan teruskan',
  ],
  'vocab.study.again': <String>[
    '还不熟，再练',
    'Not yet — practise again',
    'Belum hafal — ulang lagi',
  ],
  'vocab.study.knownHint': <String>[
    '点「认识了」只翻到下一张，不会自动加入生词本。',
    '“Got it” only moves to the next card; it does not save the word.',
    '“Faham” hanya beralih ke kad seterusnya; ia tidak menyimpan perkataan.',
  ],
  'vocab.study.savedHint': <String>[
    '已收藏：「认识了」会更新掌握度，熟了自动退出待学队列。',
    'Saved: “Got it” updates mastery and leaves the learning queue once mastered.',
    'Disimpan: “Faham” mengemas kini penguasaan dan keluar daripada barisan pembelajaran apabila dikuasai.',
  ],
  'vocab.study.selfCheck': <String>[
    '先回想，再点卡片翻面看释义和例句。',
    'Recall first, then tap the card to check the meaning and example.',
    'Imbas kembali dahulu, kemudian ketik kad untuk menyemak maksud dan contoh.',
  ],
  'vocab.study.noExample': <String>[
    '这个词暂时没有例句，先听发音、记住意思。',
    'No example sentence yet — listen and remember the meaning first.',
    'Belum ada ayat contoh — dengar dan ingat maksudnya dahulu.',
  ],
  'vocab.study.finishedTitle': <String>[
    '这一轮学完了',
    'Round complete',
    'Pusingan selesai',
  ],
  'vocab.study.finishedBody': <String>[
    '本轮 {total} 个词：认识 {known} 个，需要继续练 {again} 个。',
    '{total} words this round: {known} remembered, {again} to practise again.',
    '{total} perkataan dalam pusingan ini: {known} diingati, {again} perlu dilatih lagi.',
  ],
  'vocab.study.restart': <String>[
    '再学一轮',
    'Start another round',
    'Mulakan pusingan lagi',
  ],
};

/// 取生词学习文案：优先读 `strings.dart`，尚未接入时用本地暂定表兜底。
String vocabT(BuildContext context, String key) {
  final String value = context.t(key);
  if (value != key) {
    return value;
  }
  final List<String>? row = kVocabStudyStrings[key];
  if (row == null || row.length < 3) {
    return key;
  }
  return row[context.language.index];
}

/// 带 `{placeholder}` 替换的生词学习文案。
String vocabTn(
  BuildContext context,
  String key,
  Map<String, String> values,
) {
  String result = vocabT(context, key);
  values.forEach((String name, String value) {
    result = result.replaceAll('{$name}', value);
  });
  return result;
}
