import 'content_models.dart';
import 'content_schema.dart';

/// 问题级别。error 会让构建失败，warning 只进报告。
enum IssueSeverity { error, warning }

/// 一条校验结果。path 精确到「哪个模块哪个条目哪个字段」。
class ContentIssue {
  const ContentIssue({
    required this.severity,
    required this.code,
    required this.path,
    required this.message,
  });

  final IssueSeverity severity;
  final String code;
  final String path;
  final String message;

  bool get isError => severity == IssueSeverity.error;

  @override
  String toString() =>
      '[${severity.name.toUpperCase()}] $code @ $path：$message';
}

/// 内容校验器。构建脚本（Python）与 flutter test 跑的是同一套规则，
/// 后者是最后一道闸：有人绕过脚本手改 JSON，测试立刻红。
class ContentValidator {
  ContentValidator._();

  static List<ContentIssue> validate(ContentBundle bundle) {
    final List<ContentIssue> issues = <ContentIssue>[];
    final Map<String, String> seenIds = <String, String>{};

    void checkItem(ContentItem item, String path, {int? groupSize}) {
      _checkId(item.id, path, seenIds, issues);
      _checkLevel(item.level, '$path.level', issues);
      _checkText(item.text, '$path.text', issues);
      if (item.sourceRef.isEmpty) {
        _warn(issues, 'W_SOURCE_REF_MISSING', path, '缺少 sourceRef，评审无法回溯原文');
      }
      if (groupSize != null && groupSize > 0) {
        // no-op：保留形参，便于将来按组做长度统计
      }
    }

    // --- 常用表达 ---
    for (int gi = 0; gi < bundle.expressions.groups.length; gi++) {
      final ExpressionGroup group = bundle.expressions.groups[gi];
      final String gp = 'expressions.groups[$gi]';
      _checkId(group.id, gp, seenIds, issues);
      _checkLevel(group.level, '$gp.level', issues);
      _checkText(group.title, '$gp.title', issues);
      _checkUniqueOrder(
        group.items.map((ContentItem i) => i.order).toList(),
        gp,
        issues,
      );
      if (group.items.isEmpty) {
        _error(issues, 'E_GROUP_EMPTY', gp, '分组下没有任何条目');
      }
      for (int i = 0; i < group.items.length; i++) {
        checkItem(group.items[i], '$gp.items[$i]');
      }
    }

    // --- 导览讲解 ---
    for (int si = 0; si < bundle.guide.scripts.length; si++) {
      final GuideScript script = bundle.guide.scripts[si];
      final String sp = 'guide.scripts[$si]';
      _checkId(script.id, sp, seenIds, issues);
      _checkLevel(script.level, '$sp.level', issues);
      _checkText(script.title, '$sp.title', issues);
      if (!ContentSchema.guideKinds.contains(script.kind)) {
        _error(issues, 'E_KIND_UNKNOWN', '$sp.kind', '未知讲解类型：${script.kind}');
      }
      if (script.sentences.isEmpty) {
        _error(issues, 'E_SCRIPT_EMPTY', sp, '讲解稿没有切分出跟读句');
      }
      _checkUniqueOrder(
        script.sentences.map((ContentItem i) => i.order).toList(),
        sp,
        issues,
      );
      if (script.keywords.length < 2) {
        _warn(issues, 'W_KEYWORDS_FEW', '$sp.keywords', '关键词少于 2 个，练习提示不足');
      }
      if (script.mediaId.isNotEmpty &&
          !ContentSchema.isValidId(script.mediaId)) {
        _warn(issues, 'W_MEDIA_ID', '$sp.mediaId',
            '图片槽 id 不合规：${script.mediaId}');
      }
      for (int i = 0; i < script.sentences.length; i++) {
        final ContentItem s = script.sentences[i];
        checkItem(s, '$sp.sentences[$i]');
        if (s.text.zh.length > 40) {
          _warn(
            issues,
            'W_SENTENCE_LONG',
            '$sp.sentences[$i]',
            '句子 ${s.text.zh.length} 字，跟读条一屏放不下，建议再切分',
          );
        }
      }
    }

    // --- 情景对话 ---
    for (int si = 0; si < bundle.dialogue.scenes.length; si++) {
      final DialogueScene scene = bundle.dialogue.scenes[si];
      final String sp = 'dialogue.scenes[$si]';
      _checkId(scene.id, sp, seenIds, issues);
      _checkLevel(scene.level, '$sp.level', issues);
      _checkText(scene.title, '$sp.title', issues);
      if (!ContentSchema.dialogueTopics.contains(scene.topic)) {
        _error(issues, 'E_TOPIC_UNKNOWN', '$sp.topic', '未知对话主题：${scene.topic}');
      }
      _checkUniqueOrder(
        scene.exchanges.map((DialogueExchange e) => e.order).toList(),
        sp,
        issues,
      );
      for (int i = 0; i < scene.exchanges.length; i++) {
        final DialogueExchange ex = scene.exchanges[i];
        final String ep = '$sp.exchanges[$i]';
        _checkId(ex.id, ep, seenIds, issues);
        checkItem(ex.prompt, '$ep.prompt');
        if (ex.answers.isEmpty) {
          _error(issues, 'E_NO_ANSWER', ep, '提问没有对应答句');
        }
        _checkUniqueOrder(
          ex.answers.map((ContentItem a) => a.order).toList(),
          ep,
          issues,
        );
        for (int a = 0; a < ex.answers.length; a++) {
          checkItem(ex.answers[a], '$ep.answers[$a]');
        }
      }
      if (scene.exchanges.isEmpty) {
        _error(issues, 'E_SCENE_EMPTY', sp, '对话场景没有回合');
      }
    }

    // --- 口语练习 ---
    for (int ti = 0; ti < bundle.oral.tasks.length; ti++) {
      final OralTask task = bundle.oral.tasks[ti];
      final String tp = 'oral.tasks[$ti]';
      _checkId(task.id, tp, seenIds, issues);
      _checkLevel(task.level, '$tp.level', issues);
      _checkText(task.prompt, '$tp.prompt', issues);
      if (!ContentSchema.oralTypes.contains(task.type)) {
        _error(issues, 'E_ORAL_TYPE', '$tp.type', '未知题型：${task.type}');
      }
      if (task.mustInclude.isEmpty) {
        _warn(issues, 'W_NO_MUST_INCLUDE', tp, '没有必含信息点，无法自动打勾');
      }
      if (task.type != 'itinerary' && task.sampleAnswer.isEmpty) {
        _warn(issues, 'W_NO_SAMPLE', tp, '没有示范答案，学生只能凭感觉自评');
      }
      if (task.draft && task.sampleAnswer.isNotEmpty) {
        _warn(issues, 'W_SAMPLE_DRAFT', tp, '示范答案为 draft，学生端不显示，需教研审定');
      }
      if (task.type != 'itinerary' && !task.rubric.isComplete) {
        _warn(issues, 'W_RUBRIC_INCOMPLETE', '$tp.rubric', '评分要点三维不齐');
      }
      if (task.type == 'itinerary' && task.constraints.isEmpty) {
        _error(issues, 'E_PROFILE_EMPTY', '$tp.constraints', '游客画像没有任何约束信息');
      }
      if (task.targetSec <= 0) {
        _warn(issues, 'W_TARGET_SEC', '$tp.targetSec', '没有建议时长');
      }
    }

    // --- 词表 ---
    for (int ei = 0; ei < bundle.lexicon.entries.length; ei++) {
      final LexiconEntry entry = bundle.lexicon.entries[ei];
      final String ep = 'lexicon.entries[$ei]';
      _checkId(entry.id, ep, seenIds, issues);
      if (entry.pinyin.isEmpty) {
        _warn(issues, 'W_PINYIN_MISSING', ep, '「${entry.zh}」没有拼音');
      }
      if (entry.example.isEmpty) {
        _warn(issues, 'W_NO_EXAMPLE', ep, '「${entry.zh}」没有例句');
      }
      if (entry.refId.isNotEmpty && !_allIds(bundle).contains(entry.refId)) {
        _error(
            issues, 'E_REF_DANGLING', '$ep.refId', '引用不存在的条目：${entry.refId}');
      }
    }

    // --- 素材 ---
    bundle.media.audio.forEach((String id, String path) {
      if (!ContentSchema.isValidAudioPath(path)) {
        _error(issues, 'E_MEDIA_PATH', 'media.audio.$id', '音频路径不合规：$path');
      }
    });
    bundle.media.images.forEach((String id, String path) {
      if (!ContentSchema.isValidImagePath(path)) {
        _error(issues, 'E_MEDIA_PATH', 'media.images.$id', '图片路径不合规：$path');
      }
    });

    issues.sort((ContentIssue a, ContentIssue b) {
      if (a.isError != b.isError) {
        return a.isError ? -1 : 1;
      }
      final int byPath = a.path.compareTo(b.path);
      return byPath != 0 ? byPath : a.code.compareTo(b.code);
    });
    return issues;
  }

  static bool hasErrors(List<ContentIssue> issues) =>
      issues.any((ContentIssue i) => i.isError);

  /// 全部条目 id 的集合，用于查悬空引用。
  static Set<String> _allIds(ContentBundle bundle) {
    final Set<String> ids = <String>{};
    for (final ExpressionGroup g in bundle.expressions.groups) {
      ids.add(g.id);
      for (final ContentItem i in g.items) {
        ids.add(i.id);
      }
    }
    for (final GuideScript s in bundle.guide.scripts) {
      ids.add(s.id);
      for (final ContentItem i in s.sentences) {
        ids.add(i.id);
      }
    }
    for (final DialogueScene s in bundle.dialogue.scenes) {
      ids.add(s.id);
      for (final DialogueExchange e in s.exchanges) {
        ids.add(e.id);
        ids.add(e.prompt.id);
        for (final ContentItem a in e.answers) {
          ids.add(a.id);
        }
      }
    }
    for (final OralTask t in bundle.oral.tasks) {
      ids.add(t.id);
    }
    return ids;
  }

  static void _checkId(
    String id,
    String path,
    Map<String, String> seen,
    List<ContentIssue> issues,
  ) {
    final String key = id.trim();
    if (!ContentSchema.isValidId(key)) {
      _error(issues, 'E_ID_FORMAT', '$path.id', 'id 不合规：$id');
      return;
    }
    final String? first = seen[key];
    if (first != null) {
      _error(issues, 'E_ID_DUPLICATE', '$path.id', '与 $first 的 id 重复：$id');
    } else {
      seen[key] = path;
    }
  }

  static void _checkLevel(
      String level, String path, List<ContentIssue> issues) {
    if (!ContentSchema.isValidLevel(level)) {
      _error(issues, 'E_LEVEL_UNKNOWN', path, '难度只能是 A0/A1/A2，实际是 $level');
    }
  }

  static void _checkUniqueOrder(
    List<int> orders,
    String path,
    List<ContentIssue> issues,
  ) {
    final Set<int> seen = <int>{};
    for (final int order in orders) {
      if (!seen.add(order)) {
        _error(issues, 'E_ORDER_DUPLICATE', path, 'order 重复：$order');
      }
    }
  }

  static void _checkText(L10n text, String path, List<ContentIssue> issues) {
    if (text.pinyin.isEmpty) {
      _warn(issues, 'W_PINYIN_MISSING', path, '缺少拼音：${text.zh}');
    }
    if (text.en.isEmpty) {
      _warn(issues, 'W_EN_MISSING', '$path.en', '缺少英文对照');
    }
    if (text.ms.isEmpty) {
      _warn(issues, 'W_MS_MISSING', '$path.ms', '缺少马来语对照（需母语者）');
    }
    if (ContentSchema.legacyCurrency.hasMatch(text.zh)) {
      _warn(
        issues,
        'W_CURRENCY',
        path,
        '中文里含人民币口径金额，应统一为马币（RM）：${text.zh}',
      );
    }
  }

  static void _error(
    List<ContentIssue> issues,
    String code,
    String path,
    String message,
  ) {
    issues.add(
      ContentIssue(
        severity: IssueSeverity.error,
        code: code,
        path: path,
        message: message,
      ),
    );
  }

  static void _warn(
    List<ContentIssue> issues,
    String code,
    String path,
    String message,
  ) {
    issues.add(
      ContentIssue(
        severity: IssueSeverity.warning,
        code: code,
        path: path,
        message: message,
      ),
    );
  }
}
