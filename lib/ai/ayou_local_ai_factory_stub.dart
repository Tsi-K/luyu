import 'ayou_cancel_token.dart';
import 'ayou_chat_models.dart';
import 'ayou_generation.dart';
import 'ayou_local_ai_engine.dart';
import 'ayou_model_store.dart';

AyouLocalAiEngine createDefaultAyouLocalAiEngine({
  AyouChatModelSpec? model,
  Duration generationTimeout = AyouGenerationLimits.defaultTimeout,
  Duration loadTimeout = AyouGenerationLimits.defaultLoadTimeout,
  int? threads,
  int? maxOutputTokens,
  double temperature = AyouGenerationLimits.defaultTemperature,
  int topK = AyouGenerationLimits.defaultTopK,
  double topP = AyouGenerationLimits.defaultTopP,
  double repeatPenalty = AyouGenerationLimits.defaultRepeatPenalty,
  int Function()? seedGenerator,
}) {
  return AyouLocalAiEngine(
    store: _UnsupportedStore(),
    backendFactory: _UnsupportedBackend.new,
    model: model ?? mnnPocketQ4Model,
    generationTimeout: generationTimeout,
    loadTimeout: loadTimeout,
    threads: threads ?? 4,
    maxOutputTokens: maxOutputTokens,
    temperature: temperature,
    topK: topK,
    topP: topP,
    repeatPenalty: repeatPenalty,
    seedGenerator: seedGenerator,
    unsupportedPlatformReason: '当前平台暂未接入端侧大模型，继续使用规则提示',
  );
}

class _UnsupportedStore implements AyouModelStore {
  @override
  Future<bool> isInstalled(AyouChatModelSpec spec) async => false;

  @override
  Future<String?> resolve(AyouChatModelSpec spec) async => null;

  @override
  Future<String> download(
    AyouChatModelSpec spec, {
    required void Function(int received, int total) onProgress,
    required AyouCancellationToken cancelToken,
  }) async {
    throw const AyouModelStoreException(
        'unsupported_platform', 'Web 端暂未接入端侧大模型，继续使用规则提示');
  }

  @override
  Future<void> remove(AyouChatModelSpec spec) async {}
}

class _UnsupportedBackend implements AyouGenerationBackend {
  @override
  String get backendId => 'unavailable';

  @override
  String get backendVersion => 'none';

  @override
  bool get isLoaded => false;

  @override
  int get contextSize => 0;

  @override
  Map<String, Object?> get loadMetadata => const <String, Object?>{};

  @override
  Future<void> load({
    required String modelPath,
    int contextSize = 2048,
    int threads = 4,
    int batchSize = 512,
  }) async {
    throw const AyouBackendException(
        'unsupported_platform', '当前平台没有可用的端侧大模型运行时');
  }

  @override
  Future<AyouGenerationResult> generate(AyouGenerationRequest request) async {
    throw const AyouBackendException(
        'unsupported_platform', '当前平台没有可用的端侧大模型运行时');
  }

  @override
  void cancel() {}

  @override
  Future<void> dispose() async {}
}
