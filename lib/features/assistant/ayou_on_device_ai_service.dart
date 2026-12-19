import 'dart:async';
import 'dart:convert';

import '../../ai/ayou_chat_models.dart';
import '../../ai/ayou_local_ai_engine.dart';
import '../../ai/ayou_local_ai_factory.dart';
import '../../ai/ayou_prompt.dart';
import '../../core/app_language.dart';
import '../../core/json_store.dart';
import 'ayou_ai_service.dart';
import 'ayou_assistant_models.dart';

/// Adapter that plugs 阿游's real on-device engine into the existing
/// [AyouAiService] port consumed by the assistant controller/UI.
///
/// Contract:
/// - `fromModel` is `true` **only** when the loaded local model produced the
///   text returned by [AyouLocalAiEngine.generate].
/// - No model, loading/downloading, unsupported language, timeout, cancellation
///   or any generation failure returns [ayouRuleReply] with `fromModel: false`.
/// - [downloadModel] starts a real, verified download and returns immediately;
///   progress, loading, ready and error are delivered as [status] changes.
/// - The service owns its engine/worker isolate. One instance should be shared
///   for the app lifetime and disposed by its owner (e.g. app state).
class AyouOnDeviceAiService extends AyouAiService {
  AyouOnDeviceAiService({
    AyouLocalAiEngine? engine,
    bool autoInitialize = true,
    this.enableMalayModel = false,
    JsonStore? selectionStore,
  })  : _engine = engine ?? createDefaultAyouLocalAiEngine(),
        _selectionStore = selectionStore {
    _status = _mapStatus(_engine.status);
    _subscription = _engine.statusStream.listen(_onEngineStatus);
    if (autoInitialize) {
      unawaited(initialize());
    }
  }

  final AyouLocalAiEngine _engine;
  final JsonStore? _selectionStore;
  StreamSubscription<AyouEngineStatus>? _subscription;

  /// MNN-Pocket/Qwen instruction data is strongest in Chinese and English.
  /// Malay replies stay on the deterministic rule path until a Malay
  /// generation evaluation passes; flip this only with measured evidence.
  final bool enableMalayModel;

  late AyouAiStatus _status;
  String? _lastFallbackReason;
  bool _disposed = false;

  AyouLocalAiEngine get engine => _engine;
  AyouAiStatus get status => _status;

  /// Why the most recent reply fell back to rules (null when it was model
  /// output). Stable engine codes: `not_downloaded`, `model_not_ready`,
  /// `timeout`, `cancelled`, `empty_output`, `context_overflow`,
  /// `generation_failed`, `language_unsupported`, ...
  String? get lastFallbackReason => _lastFallbackReason;

  String? get lastModelId {
    return _status.state == AyouAiModelState.ready
        ? _engine.modelSpec.id
        : null;
  }

  /// Restores the last selected model, then checks the installed model
  /// (verifying SHA-256) and loads it if present. Never downloads automatically.
  Future<void> initialize() async {
    await _restoreSelection();
    await _engine.initialize();
  }

  Future<void> _restoreSelection() async {
    final JsonStore? store = _selectionStore;
    if (store == null) {
      return;
    }
    try {
      final String? raw = await store.read();
      if (raw == null || raw.isEmpty) {
        return;
      }
      final Object? decoded = jsonDecode(raw);
      final String id = decoded is Map
          ? '${decoded['modelId'] ?? ''}'
          : (decoded is String ? decoded : '');
      final AyouChatModelSpec? spec = ayouChatModelById(id);
      if (spec == null || spec.id == _engine.modelSpec.id) {
        return;
      }
      await _engine.selectModel(spec);
    } catch (_) {
      // 损坏的偏好不能阻挡启动：继续用默认模型。
    }
  }

  Future<void> _persistSelection(String modelId) async {
    final JsonStore? store = _selectionStore;
    if (store == null) {
      return;
    }
    try {
      await store.write(jsonEncode(<String, Object?>{
        'version': 1,
        'modelId': modelId,
      }));
    } catch (_) {
      // 写入失败不逆转已经生效的切换。
    }
  }

  /// Retries loading after a previous load/generation failure.
  Future<void> retryLoad() => _engine.retryLoad();

  /// Switches the selected model while idle. Installed models load at once;
  /// otherwise the state becomes not-downloaded until [downloadModel].
  Future<void> selectModel(AyouChatModelSpec spec) => _engine.selectModel(spec);

  @override
  List<AyouChatModelSpec> get modelChoices => ayouChatModelCatalog;

  @override
  AyouChatModelSpec get selectedModelChoice => _engine.modelSpec;

  @override
  Future<bool> isModelInstalled(String modelId) async {
    final AyouChatModelSpec? spec = ayouChatModelById(modelId);
    if (spec == null) {
      return false;
    }
    return _engine.isModelInstalled(spec);
  }

  /// Switches models only while idle. A busy engine (downloading, loading or
  /// generating) returns false and leaves the current model untouched.
  @override
  Future<bool> switchModel(String modelId) async {
    if (_disposed) {
      return false;
    }
    final AyouChatModelSpec? spec = ayouChatModelById(modelId);
    if (spec == null) {
      return false;
    }
    try {
      await _engine.selectModel(spec);
      await _persistSelection(spec.id);
      return true;
    } on StateError {
      return false;
    }
  }

  /// Cancels the active download; state returns to not-downloaded on settle.
  void cancelDownload() => _engine.cancelDownload();

  /// Cancels an in-flight model reply. The waiting [reply] call resolves to a
  /// rule fallback with `fromModel: false` and reason `cancelled`.
  void cancelGeneration() => _engine.cancelGeneration();

  void _onEngineStatus(AyouEngineStatus engineStatus) {
    if (_disposed) {
      return;
    }
    final AyouAiStatus next = _mapStatus(engineStatus);
    if (_sameStatus(_status, next)) {
      return;
    }
    _status = next;
    notifyListeners();
  }

  static bool _sameStatus(AyouAiStatus a, AyouAiStatus b) {
    return a.state == b.state &&
        a.modelName == b.modelName &&
        a.detail == b.detail &&
        a.progress == b.progress;
  }

  static AyouAiStatus _mapStatus(AyouEngineStatus s) {
    switch (s.state) {
      case AyouEngineState.notDownloaded:
        return AyouAiStatus.notDownloaded(detail: s.detail);
      case AyouEngineState.downloading:
      case AyouEngineState.verifying:
      case AyouEngineState.loading:
        return AyouAiStatus.loading(
          modelName: s.modelName,
          detail: s.detail,
          progress: s.progress,
        );
      case AyouEngineState.ready:
      case AyouEngineState.generating:
        // Keep the UI's "model ready" state while a reply is generating;
        // the controller has its own `isSending` indicator for that.
        return AyouAiStatus.ready(modelName: s.modelName, detail: s.detail);
      case AyouEngineState.error:
        return AyouAiStatus.error(detail: s.detail, modelName: s.modelName);
    }
  }

  @override
  Future<bool> downloadModel() async {
    if (_disposed || !_engine.isPlatformSupported) {
      return false;
    }
    // Run in the background: the status stream reports progress/loading/ready.
    unawaited(_engine.downloadModel());
    return true;
  }

  @override
  Future<AyouAiReply> reply(AyouAiRequest request) async {
    if (_disposed) {
      return _fallback(request, 'disposed');
    }
    // Exact progress/planning questions stay deterministic. Benchmarks on the
    // 0.3B/0.5B models showed grounding slips here (e.g. 0.5B called 1/3 done
    // "1/3 remaining" and denied two due reviews), while the existing rule
    // responder reads the same snapshot exactly. Open-ended language Q&A and
    // teaching hints still go to the model with the full snapshot.
    if (_isDeterministicSnapshotQuestion(request.message)) {
      return _fallback(request, 'snapshot_rule_route');
    }
    final String languageCode;
    switch (request.language) {
      case AppLanguage.zh:
        languageCode = 'zh';
      case AppLanguage.en:
        languageCode = 'en';
      case AppLanguage.ms:
        if (!enableMalayModel) {
          return _fallback(request, 'language_unsupported');
        }
        languageCode = 'ms';
    }

    final AyouStudySnapshot s = request.snapshot;
    final AyouPromptContext context = AyouPromptContext(
      pageTitle: s.pageTitle,
      pageHint: s.pageHint,
      currentQuestion: s.currentQuestion,
      dueMistakePrompts: s.dueMistakePrompts,
      weakestNodeTitle: s.weakestNodeTitle,
      dueReviews: s.dueReviews,
      doneTaskKeys: s.doneTaskKeys,
      streakDays: s.streakDays,
      totalStars: s.totalStars,
      roleName: s.roleName.isEmpty ? null : s.roleName,
      nextNodeTitle: s.nextNodeTitle,
      nextStageTitle: s.nextStageTitle,
      nextStageKind: s.nextStageKind,
    );
    final AyouPromptRequest promptRequest = AyouPromptRequest(
      message: request.message,
      languageCode: languageCode,
      history: <AyouPromptTurn>[
        for (final AyouAiTurn turn in request.history)
          AyouPromptTurn(fromUser: turn.fromUser, text: turn.text),
      ],
      context: context,
      activityInstruction:
          ayouQuickPlayById(request.quickPlayId, request.language)?.prompt,
    );

    try {
      final AyouEngineAnswer answer = await _engine.generate(promptRequest);
      if (_disposed) {
        return _fallback(request, 'disposed');
      }
      final AyouQuickPlay? quickPlay =
          ayouQuickPlayById(request.quickPlayId, request.language);
      if (quickPlay != null &&
          !ayouQuickPlayReplyUsable(
            playId: quickPlay.id,
            text: answer.text,
            firstTurn: ayouQuickPlayForLabel(
                  request.message,
                  request.language,
                ) !=
                null,
          )) {
        return _fallback(request, 'quick_play_output_rejected');
      }
      _lastFallbackReason = null;
      return AyouAiReply(
        text: answer.text,
        fromModel: true,
        suggestions: ayouDefaultSuggestions(request.language),
      );
    } on AyouEngineException catch (e) {
      return _fallback(request, e.code);
    } on Object {
      return _fallback(request, 'unexpected_error');
    }
  }

  AyouAiReply _fallback(AyouAiRequest request, String reason) {
    _lastFallbackReason = reason;
    final String ruleText = ayouRuleReply(request);
    // `ayouRuleReply` itself explains that no model is loaded for the
    // not-ready reasons. For a model that *was* available but failed/timed out
    // or was cancelled, say so before the rule hint: the UI additionally tags
    // this bubble as a rule hint, so nothing here can be mistaken for model
    // output.
    const Set<String> notReadyReasons = <String>{
      'not_downloaded',
      'downloading',
      'model_not_ready',
      'language_unsupported',
      'disposed',
      'snapshot_rule_route',
    };
    final String? prefixText;
    if (reason == 'quick_play_output_rejected') {
      // 模型已就绪但这次互动草稿不合格：说明是这次输出质量兜底，不谎称
      // 没有模型，也不把复述要求 / 元说明当成模型回答展示。
      prefixText = _rejectedReplyPrefix(request.language);
    } else if (!notReadyReasons.contains(reason)) {
      prefixText = _fallbackPrefix(request.language);
    } else {
      prefixText = null;
    }
    final String text =
        prefixText == null ? ruleText : '$prefixText\n$ruleText';
    return AyouAiReply(
      text: text,
      fromModel: false,
      suggestions: ayouDefaultSuggestions(request.language),
    );
  }

  static String _fallbackPrefix(AppLanguage language) {
    switch (language) {
      case AppLanguage.zh:
        return '刚才本机模型没能接上话，先用规则提示回答：';
      case AppLanguage.en:
        return 'The on-device model could not answer just now, so here is a rule-based hint:';
      case AppLanguage.ms:
        return 'Model pada peranti tidak dapat menjawab sebentar tadi, jadi ini petunjuk berperaturan:';
    }
  }

  static String _rejectedReplyPrefix(AppLanguage language) {
    switch (language) {
      case AppLanguage.zh:
        return '本机小模型这次的互动回复不够合格，先用规则提示给出干净的开头：';
      case AppLanguage.en:
        return 'The on-device model’s activity reply was not usable this time, so here is a clear rule-based starter:';
      case AppLanguage.ms:
        return 'Balasan aktiviti model pada peranti tidak cukup sesuai kali ini, jadi ini pembuka berasaskan peraturan yang jelas:';
    }
  }

  static final List<RegExp> _snapshotQuestionPatterns = <RegExp>[
    RegExp(r'(今天|今日).{0,8}(任务|打卡|还剩|剩)'),
    RegExp(r'(还剩|剩下|剩余|完成).{0,8}(任务|打卡|项)'),
    RegExp(r'(错题|回炉).{0,10}(复习|要|需要|吗|几道|多少|哪些|到期)'),
    RegExp(r'(到期|需要|要|该).{0,6}(复习|回炉|清).{0,6}(错题|吗|几道|多少)?'),
    RegExp(r'(下一步|下一站).{0,8}(学|练|做|该|是|去|干)'),
    RegExp(r'(学什么|练什么|该做什么|该学什么)'),
    RegExp(r'\b(today.?s?|daily)\b.{0,16}\b(task|check.?in|todo|to-do)',
        caseSensitive: false),
    RegExp(
        r'\b(task|check.?in)s?\b.{0,16}\b(left|remain|done|finished|completed)',
        caseSensitive: false),
    RegExp(
        r'\b(what|which)\b.{0,20}\b(learn|practi[cs]e|do|study)\b.{0,10}\bnext\b',
        caseSensitive: false),
    RegExp(r'\bnext\s+(step|lesson|stage|unit|topic)\b', caseSensitive: false),
    RegExp(
        r'\b(due|overdue)\b.{0,12}\b(review|revision|mistake|wrong)|mistakes?\b.{0,12}\b(due|review)',
        caseSensitive: false),
    RegExp(
        r'\b(tugasan|daftar)\b.{0,20}\b(hari ini|tinggal|belum|selesai)|apa\b.{0,14}\bseterusnya|ulang kaji',
        caseSensitive: false),
  ];

  /// True for explicit "what's left today / next step / due reviews" questions.
  /// Deliberately narrow: open-ended "how do I recommend a restaurant?" stays
  /// on the model path.
  static bool _isDeterministicSnapshotQuestion(String message) {
    final String text = message.trim();
    if (text.isEmpty) {
      return false;
    }
    return _snapshotQuestionPatterns.any((RegExp p) => p.hasMatch(text));
  }

  @override
  void dispose() {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _subscription?.cancel();
    _subscription = null;
    unawaited(_engine.dispose());
    super.dispose();
  }
}
