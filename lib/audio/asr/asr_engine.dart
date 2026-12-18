import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

import 'asr_model_store.dart';
import 'asr_models.dart';
import 'asr_runtime.dart';

/// 一次整句识别结果（除文本外的字段只有 SenseVoice 会填）。
class AsrDecodeResult {
  const AsrDecodeResult({
    required this.text,
    this.language = '',
    this.emotion = '',
    this.event = '',
  });

  final String text;
  final String language;
  final String emotion;
  final String event;
}

/// 推理引擎端口：把「已安装的模型」载入内存，把 16 kHz float32 采样识别成文字。
///
/// 单测用 Fake 替换；正式实现是 [SherpaAsrEngine]。
abstract interface class AsrEngine {
  bool get isLoaded;

  Future<void> load(AsrInstalledModel model);

  AsrDecodeResult transcribe(Float32List samples, {required int sampleRate});

  Future<void> dispose();
}

/// sherpa-onnx 离线识别引擎（SenseVoice / Paraformer 共用同一套 OfflineRecognizer）。
///
/// 两个模型都是非流式整句模型：一次送入一段音频，同步返回整段文字。
/// 「部分结果」由上层把长录音切成多个窗口逐窗送入实现，而不是模型原生流式。
class SherpaAsrEngine implements AsrEngine {
  sherpa.OfflineRecognizer? _recognizer;
  AsrInstalledModel? _loaded;
  bool _bindingsInitialized = false;

  @override
  bool get isLoaded => _recognizer != null;

  @override
  Future<void> load(AsrInstalledModel model) async {
    await dispose();
    try {
      // Web：加载随插件分发的 WASM 模块（约 16.6 MB）；原生：绑定进程内的 C API。
      // 原生 Windows 先按绝对路径预加载随包的 onnxruntime.dll，避免命中系统旧版。
      if (!_bindingsInitialized) {
        await preloadAsrRuntime();
        await sherpa.initBindingsAsync();
        // Web：把 eval 作用域里的 OfflineRecognizer 等类导出到 globalThis，
        // 否则 sherpa_onnx 2.0.4 的 Web 工厂找不到构造函数（原生端为空操作）。
        await patchSherpaWebBindings();
        _bindingsInitialized = true;
      }
      // Web：把校验过的模型字节写入 MEMFS；原生：空操作，直接读磁盘。
      await stageAsrModelFiles(model);
      final sherpa.OfflineRecognizerConfig config = buildSherpaConfig(
        model,
        numThreads: kIsWeb ? 1 : 2,
      );
      // 原生端在短生命周期 isolate 里建识别器，不卡界面；Web 端退化为同步构造。
      final sherpa.OfflineRecognizer recognizer =
          await sherpa.OfflineRecognizer.createAsync(config);
      _recognizer = recognizer;
      _loaded = model;
    } on AsrException {
      await _cleanupFailedLoad(model);
      rethrow;
    } on Object catch (e) {
      await _cleanupFailedLoad(model);
      throw AsrException(AsrFailureKind.engineLoad, _short(e));
    }
  }

  Future<void> _cleanupFailedLoad(AsrInstalledModel model) async {
    try {
      await unstageAsrModelFiles(model);
    } on Object {}
  }

  /// 构造 sherpa-onnx 的离线识别配置。
  ///
  /// - Paraformer：只给 paraformer.model 与 tokens；greedy_search。
  /// - SenseVoice：给 senseVoice.model、language（默认 zh）与逆文本归一化
  ///   （把「二零二六年」这类口语数字转成规范写法）；greedy_search。
  static sherpa.OfflineRecognizerConfig buildSherpaConfig(
    AsrInstalledModel model, {
    required int numThreads,
    String senseVoiceLanguage = 'zh',
  }) {
    final AsrModelSpec spec = model.spec;
    String? modelPath;
    for (final AsrModelFile file in spec.files) {
      if (file.name.endsWith('.onnx')) {
        modelPath = model.paths[file.name];
        break;
      }
    }
    final String? tokensPath = model.paths[spec.tokensName];
    if (modelPath == null || tokensPath == null) {
      throw const AsrException(
          AsrFailureKind.engineLoad, 'model files missing');
    }
    switch (spec.family) {
      case AsrModelFamily.paraformer:
        return sherpa.OfflineRecognizerConfig(
          feat: const sherpa.FeatureConfig(sampleRate: 16000, featureDim: 80),
          model: sherpa.OfflineModelConfig(
            paraformer: sherpa.OfflineParaformerModelConfig(model: modelPath),
            tokens: tokensPath,
            numThreads: numThreads,
            debug: false,
            provider: 'cpu',
          ),
          decodingMethod: 'greedy_search',
        );
      case AsrModelFamily.senseVoice:
        return sherpa.OfflineRecognizerConfig(
          feat: const sherpa.FeatureConfig(sampleRate: 16000, featureDim: 80),
          model: sherpa.OfflineModelConfig(
            senseVoice: sherpa.OfflineSenseVoiceModelConfig(
              model: modelPath,
              language: senseVoiceLanguage,
              useInverseTextNormalization: true,
            ),
            tokens: tokensPath,
            numThreads: numThreads,
            debug: false,
            provider: 'cpu',
          ),
          decodingMethod: 'greedy_search',
        );
    }
  }

  @override
  AsrDecodeResult transcribe(Float32List samples, {required int sampleRate}) {
    final sherpa.OfflineRecognizer? recognizer = _recognizer;
    if (recognizer == null) {
      throw const AsrException(
          AsrFailureKind.engineLoad, 'recognizer not loaded');
    }
    sherpa.OfflineStream? stream;
    try {
      stream = recognizer.createStream();
      stream.acceptWaveform(samples: samples, sampleRate: sampleRate);
      recognizer.decode(stream);
      final sherpa.OfflineRecognizerResult result =
          recognizer.getResult(stream);
      return AsrDecodeResult(
        text: result.text,
        language: result.lang,
        emotion: result.emotion,
        event: result.event,
      );
    } on AsrException {
      rethrow;
    } on Object catch (e) {
      throw AsrException(AsrFailureKind.decode, _short(e));
    } finally {
      try {
        stream?.free();
      } on Object {}
    }
  }

  @override
  Future<void> dispose() async {
    final sherpa.OfflineRecognizer? recognizer = _recognizer;
    final AsrInstalledModel? loaded = _loaded;
    _recognizer = null;
    _loaded = null;
    if (recognizer != null) {
      try {
        recognizer.free();
      } on Object {}
      if (loaded != null) {
        try {
          await unstageAsrModelFiles(loaded);
        } on Object {}
      }
    }
  }

  static String _short(Object e) {
    final String s = e.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
    return s.length <= 240 ? s : '${s.substring(0, 240)}…';
  }
}
