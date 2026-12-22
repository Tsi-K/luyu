/// End-to-end probe for the production engine + worker-isolate backend.
///
/// Unlike `ai_probe.dart` (which calls the synchronous FFI binding directly),
/// this probe exercises the same `AyouLocalAiEngine` and
/// `LlamaCppIsolateBackend` code the Flutter app uses, with a tiny file store
/// that reuses an already-downloaded GGUF (the probe never downloads models).
///
/// Build/run from lvyu-dev (after `python tools/fetch_ai_runtime.py`):
///   dart compile exe tools/ai_probe/engine_probe.dart -o build/ai-probe/engine_probe.exe
///   ./build/ai-probe/engine_probe.exe <model.gguf> <llama.dll> <prompt> \
///       [maxTokens=80] [mode=normal|timeout|cancel] [timeoutMs=12000]
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:lvyu/ai/ayou_chat_models.dart';
import 'package:lvyu/ai/ayou_local_ai_engine.dart';
import 'package:lvyu/ai/ayou_model_store.dart';
import 'package:lvyu/ai/ayou_prompt.dart';
import 'package:lvyu/ai/ayou_cancel_token.dart';
import 'package:lvyu/ai/llama_cpp_backend.dart';

Future<void> main(List<String> args) async {
  if (args.length < 3) {
    stderr.writeln(
        'usage: engine_probe <model.gguf> <llama.dll> <prompt> [maxTokens] [normal|timeout|cancel] [timeoutMs]');
    exitCode = 64;
    return;
  }
  final String modelPath = args[0];
  final String libraryPath = args[1];
  final String promptText = args[2];
  final int maxTokens = args.length > 3 ? int.parse(args[3]) : 80;
  final String mode = args.length > 4 ? args[4] : 'normal';
  final int timeoutMs = args.length > 5 ? int.parse(args[5]) : 12000;

  final String digest = await _sha256File(modelPath);
  final AyouChatModelSpec? matched = ayouChatModelCatalog
      .where((AyouChatModelSpec s) => modelPath.endsWith(s.fileName))
      .firstOrNull;
  if (matched == null || digest != matched.sha256) {
    stderr
        .writeln('model file is not a pinned catalogue GGUF (sha256=$digest)');
    exitCode = 65;
    return;
  }
  final AyouChatModelSpec spec = matched;

  final AyouLocalAiEngine engine = AyouLocalAiEngine(
    store: _ExistingFileStore(modelPath),
    backendFactory: () => LlamaCppIsolateBackend(libraryPath: libraryPath),
    model: spec,
    threads: 6,
    maxOutputTokens: maxTokens,
    generationTimeout: Duration(milliseconds: timeoutMs),
    seedGenerator: () => 42,
  );
  final List<String> states = <String>[];
  engine.statusStream.listen((AyouEngineStatus s) => states.add(s.state.name));

  final Stopwatch initWatch = Stopwatch()..start();
  await engine.initialize();
  initWatch.stop();
  if (engine.status.state != AyouEngineState.ready) {
    stderr.writeln(
        'engine not ready: ${engine.status.state} ${engine.status.detail}');
    await engine.dispose();
    exitCode = 66;
    return;
  }

  Timer? cancelTimer;
  if (mode == 'cancel') {
    cancelTimer =
        Timer(const Duration(milliseconds: 30), engine.cancelGeneration);
  }
  final AyouPromptRequest request = AyouPromptRequest(
    message: promptText,
    languageCode: 'zh',
    context: const AyouPromptContext(
      pageTitle: '情景对话 · 酒店前台',
      currentQuestion: '客人问附近有什么好吃的，怎样用中文推荐？',
      dueMistakePrompts: <String>['把“推荐”说成了“推选”', '忘记在推荐前加“可以试试”'],
      weakestNodeTitle: '酒店入住与礼宾',
      dueReviews: 2,
      doneTaskKeys: <String>{'vocab'},
      streakDays: 4,
      totalStars: 18,
      roleName: '酒店前台实习生',
      nextNodeTitle: '餐厅预订',
      nextStageTitle: '听懂客人的饮食禁忌',
      nextStageKind: '听力',
    ),
  );

  final Stopwatch genWatch = Stopwatch()..start();
  AyouEngineAnswer? answer;
  String? errorCode;
  String? errorMessage;
  try {
    answer = await engine.generate(request,
        timeout: Duration(milliseconds: timeoutMs));
  } on AyouEngineException catch (e) {
    errorCode = e.code;
    errorMessage = e.message;
  } catch (e) {
    errorCode = 'unexpected';
    errorMessage = '$e';
  }
  genWatch.stop();
  cancelTimer?.cancel();
  final String stateAfter = engine.status.state.name;
  final Map<String, Object?> result = <String, Object?>{
    'probe':
        'tools/ai_probe/engine_probe.dart + AyouLocalAiEngine + LlamaCppIsolateBackend',
    'mode': mode,
    'backend':
        '${engine.backendForDiagnostics?.backendId ?? '?'} ${engine.backendForDiagnostics?.backendVersion ?? '?'}',
    'model': spec.id,
    'initMs': initWatch.elapsedMilliseconds,
    'states': states,
    'wallMs': genWatch.elapsedMilliseconds,
    'stateAfter': stateAfter,
    'rssMbAfter':
        double.parse((ProcessInfo.currentRss / 1000000).toStringAsFixed(1)),
    'peakRssMb':
        double.parse((ProcessInfo.maxRss / 1000000).toStringAsFixed(1)),
    'ok': answer != null,
    'errorCode': errorCode,
    'errorMessage': errorMessage,
    'answer': answer == null
        ? null
        : <String, Object?>{
            'text': answer.text,
            'modelId': answer.modelSpec.id,
            'backendId': answer.backendId,
            'backendVersion': answer.backendVersion,
            'promptTokens': answer.promptTokens,
            'completionTokens': answer.completionTokens,
            'finishReason': answer.finishReason,
            'elapsedMs': answer.elapsedMs,
            'firstTokenMs': answer.firstTokenMs,
            'decodeTokensPerSecond':
                double.parse(answer.decodeTokensPerSecond.toStringAsFixed(2)),
            'contextFieldsUsed': answer.contextFieldsUsed,
            'promptTruncated': answer.promptTruncated,
          },
  };
  stdout.add(utf8.encode(jsonEncode(result)));
  stdout.add(const <int>[10]);
  await engine.dispose();
}

Future<String> _sha256File(String path) async {
  final Digest digest = await sha256.bind(File(path).openRead()).first;
  return digest.toString();
}

class _ExistingFileStore implements AyouModelStore {
  _ExistingFileStore(this.path);

  final String path;

  @override
  Future<bool> isInstalled(AyouChatModelSpec spec) async => true;

  @override
  Future<String?> resolve(AyouChatModelSpec spec) async => path;

  @override
  Future<String> download(
    AyouChatModelSpec spec, {
    required void Function(int received, int total) onProgress,
    required AyouCancellationToken cancelToken,
  }) async {
    throw UnsupportedError('probe store never downloads');
  }

  @override
  Future<void> remove(AyouChatModelSpec spec) async {}
}
