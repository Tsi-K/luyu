import 'dart:io';
import 'dart:ffi';

import 'ayou_chat_models.dart';
import 'ayou_local_ai_engine.dart';
import 'ayou_model_store_io.dart';
import 'llama_cpp_backend.dart';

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
    store: IoAyouModelStore(),
    backendFactory: LlamaCppIsolateBackend.new,
    model: model ?? mnnPocketQ4Model,
    generationTimeout: generationTimeout,
    loadTimeout: loadTimeout,
    threads: threads ?? (Platform.isAndroid ? 4 : 6),
    maxOutputTokens: maxOutputTokens,
    temperature: temperature,
    topK: topK,
    topP: topP,
    repeatPenalty: repeatPenalty,
    seedGenerator: seedGenerator,
    unsupportedPlatformReason: _unsupportedPlatformReason(),
  );
}

String? _unsupportedPlatformReason() {
  if (Platform.isAndroid && Abi.current() != Abi.androidArm64) {
    return 'Android 端侧模型当前仅支持 arm64-v8a，本机继续使用规则提示';
  }
  if (Platform.isWindows && Abi.current() != Abi.windowsX64) {
    return 'Windows 端侧模型当前仅支持 x64，本机继续使用规则提示';
  }
  return null;
}
