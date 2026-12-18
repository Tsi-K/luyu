import 'ayou_chat_models.dart';
import 'ayou_local_ai_engine.dart';
import 'ayou_local_ai_factory_stub.dart'
    if (dart.library.io) 'ayou_local_ai_factory_io.dart' as impl;

/// Creates the production engine for the current platform.
///
/// Windows/Android/Linux use [IoAyouModelStore] + [LlamaCppIsolateBackend].
/// Web is intentionally not wired yet: the stub store reports an error and
/// every reply falls back to rules; llama.cpp's FFI runtime is native-only.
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
  return impl.createDefaultAyouLocalAiEngine(
    model: model,
    generationTimeout: generationTimeout,
    loadTimeout: loadTimeout,
    threads: threads,
    maxOutputTokens: maxOutputTokens,
    temperature: temperature,
    topK: topK,
    topP: topP,
    repeatPenalty: repeatPenalty,
    seedGenerator: seedGenerator,
  );
}
