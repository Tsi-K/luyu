/// Standalone on-device LLM probe for Windows/desktop verification.
///
/// This is NOT used by the Flutter UI. It loads the exact same pure-Dart
/// binding as the app (`lib/ai/llama_cpp_ffi.dart`) against the official
/// llama.cpp b13465 runtime DLLs, so it proves the ABI, model file, chat
/// template, sampling and real generated text without needing a Flutter host.
///
/// Usage (from lvyu-dev, after placing b13465 DLLs next to the compiled exe):
///   dart compile exe tools/ai_probe/ai_probe.dart -o build/ai-probe/llama-win/ai_probe.exe
///   cd build/ai-probe/llama-win
///   ./ai_probe.exe <model.gguf> "<prompt>" [maxTokens] [threads] [contextSize]
///
/// Output is one JSON line on stdout. Diagnostics go to stderr.
library;

import 'dart:convert';
import 'dart:io';

import 'package:lvyu/ai/llama_cpp_ffi.dart';

Future<void> main(List<String> args) async {
  if (args.length < 2) {
    stderr.writeln(
        'usage: ai_probe <model.gguf> <prompt> [maxTokens] [threads] [contextSize] [libraryDir]');
    exitCode = 64;
    return;
  }
  final String modelPath = args[0];
  final String prompt = args[1];
  final int maxTokens = args.length > 2 ? int.parse(args[2]) : 80;
  final int threads = args.length > 3 ? int.parse(args[3]) : 6;
  final int contextSize = args.length > 4 ? int.parse(args[4]) : 2048;
  final String libraryDir =
      args.length > 5 ? args[5] : File(Platform.resolvedExecutable).parent.path;
  final String libraryPath =
      '$libraryDir${Platform.pathSeparator}${Platform.isWindows ? 'llama.dll' : 'libllama.so'}';

  final Map<String, int> abi = LlamaCppAbi.layoutVersion;
  stderr.writeln('ABI layout: ${jsonEncode(abi)}');

  final Stopwatch loadWatch = Stopwatch()..start();
  final LlamaCppSession session = LlamaCppSession.load(
    libraryPath: libraryPath,
    modelPath: modelPath,
    contextSize: contextSize,
    threads: threads,
  );
  loadWatch.stop();

  final String system = '你是中文教材 App「旅语」的端侧伴学伙伴阿游。用简短、友善的中文回答，一次只讲一个重点；'
      '不确定时直接承认，不编造课程内容。只输出给学员看的回答。';
  final List<LlamaChatInput> messages = <LlamaChatInput>[
    LlamaChatInput(role: 'system', content: system),
    LlamaChatInput(role: 'user', content: prompt),
  ];
  final String renderedPrompt = session.renderChat(messages);
  final List<int> promptTokenIds = session.tokenize(renderedPrompt);
  final Stopwatch genWatch = Stopwatch()..start();
  final LlamaCppGeneration generation = session.generate(
    messages: messages,
    maxTokens: maxTokens,
    temperature: 0.7,
    topK: 20,
    topP: 0.8,
    repeatPenalty: 1.05,
    seed: 42,
  );
  genWatch.stop();

  // Effective generation rate over the whole call (including prompt prefill);
  // decodeTokensPerSecond excludes prefill using the first-token timestamp.
  final double effectiveTps = generation.elapsedMs > 0
      ? double.parse((generation.completionTokens * 1000 / generation.elapsedMs)
          .toStringAsFixed(2))
      : 0;
  final int decodeWindowMs = generation.elapsedMs - generation.firstTokenMs;
  final double decodeTps = decodeWindowMs > 0 && generation.completionTokens > 1
      ? double.parse(((generation.completionTokens - 1) * 1000 / decodeWindowMs)
          .toStringAsFixed(2))
      : 0;
  final double prefillTps = generation.firstTokenMs > 0
      ? double.parse((generation.promptTokens * 1000 / generation.firstTokenMs)
          .toStringAsFixed(2))
      : 0;
  final Map<String, Object?> result = <String, Object?>{
    'probe': 'tools/ai_probe/ai_probe.dart',
    'engine': LlamaCppAbi.abi,
    'libraryPath': libraryPath,
    'modelFile': modelPath.split(Platform.pathSeparator).last,
    'modelBytesOnDisk': File(modelPath).lengthSync(),
    'modelMeta': <String, Object?>{
      'reportedBytes': session.modelBytes,
      'reportedParameters': session.modelParameters,
      'layers': session.modelLayers,
      'contextTrain': session.modelNCtxTrain,
      'contextAllocated': session.contextSize,
      'vocabSize': session.vocabSize,
      'chatTemplatePresent': session.chatTemplate != null,
    },
    'cpuThreads': threads,
    'loadMs': loadWatch.elapsedMilliseconds,
    'generationMs': generation.elapsedMs,
    'wallGenerationMs': genWatch.elapsedMilliseconds,
    'firstTokenMs': generation.firstTokenMs,
    'promptTokens': generation.promptTokens,
    'promptTokenCountFromDartTokenizer': promptTokenIds.length,
    'completionTokens': generation.completionTokens,
    'finishReason': generation.finishReason,
    'effectiveTokensPerSecond': effectiveTps,
    'decodeTokensPerSecond': decodeTps,
    'prefillTokensPerSecond': prefillTps,
    'rssMbAfterLoad':
        double.parse((ProcessInfo.currentRss / 1000000).toStringAsFixed(1)),
    'peakRssMb':
        double.parse((ProcessInfo.maxRss / 1000000).toStringAsFixed(1)),
    'output': generation.text,
  };
  // Write UTF-8 bytes explicitly: the Windows console code page is not UTF-8,
  // and stdout.writeln would replace Chinese text and produce invalid JSON.
  stdout.add(utf8.encode(jsonEncode(result)));
  stdout.add(const <int>[10]);
  session.dispose();
}
