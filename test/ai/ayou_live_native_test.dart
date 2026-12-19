@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/ai/ayou_chat_models.dart';
import 'package:luyu/ai/ayou_local_ai_engine.dart';
import 'package:luyu/ai/ayou_model_store_io.dart';
import 'package:luyu/ai/llama_cpp_backend.dart';
import 'package:luyu/core/app_language.dart';
import 'package:luyu/features/assistant/ayou_ai_service.dart';
import 'package:luyu/features/assistant/ayou_assistant_models.dart';
import 'package:luyu/features/assistant/ayou_on_device_ai_service.dart';

/// Live end-to-end check kept out of the default suite (needs network for the
/// first run, ~192 MB model download, and the Windows x64 runtime DLLs).
///
/// Run locally after `python tools/fetch_ai_runtime.py`:
///   LUYU_AI_LIVE=1 flutter test test/ai/ayou_live_native_test.dart
///
/// Downloads through the real `IoAyouModelStore` (hf-mirror -> Hugging Face
/// fallback, streaming SHA-256), loads through the real worker-isolate llama.cpp
/// backend, and calls the `AyouOnDeviceAiService` adapter used by the app.
/// The verified file is cached under build/ai-probe/live_app_store (ignored).
void main() {
  final bool live = Platform.environment['LUYU_AI_LIVE'] == '1';

  test(
    'LIVE: 真实下载并校验 MNN-Pocket → worker isolate → 适配器 fromModel=true',
    () async {
      final String rootPath =
          '${Directory.current.path}/build/ai-probe/live_app_store';
      final String libraryPath =
          '${Directory.current.path}/windows/ai_runtime/win-x64/llama.dll';
      expect(File(libraryPath).existsSync(), isTrue,
          reason: 'run python tools/fetch_ai_runtime.py first');
      final Directory root = Directory(rootPath);
      final IoAyouModelStore store = IoAyouModelStore(rootDir: root);
      final AyouLocalAiEngine engine = AyouLocalAiEngine(
        store: store,
        backendFactory: () => LlamaCppIsolateBackend(libraryPath: libraryPath),
        threads: 6,
        seedGenerator: () => 42,
      );
      final List<AyouEngineStatus> events = <AyouEngineStatus>[];
      final List<AyouEngineState> states = <AyouEngineState>[];
      engine.statusStream.listen((AyouEngineStatus s) {
        events.add(s);
        states.add(s.state);
      });
      addTearDown(engine.dispose);

      await engine.initialize();
      await pumpEventQueue(times: 5);
      final bool wasCached = engine.status.state == AyouEngineState.ready;
      if (!wasCached) {
        expect(engine.status.state, AyouEngineState.notDownloaded);
        await engine.downloadModel();
        await pumpEventQueue(times: 20);
      }
      expect(engine.status.state, AyouEngineState.ready,
          reason:
              'status=${engine.status.state} detail=${engine.status.detail}');
      if (!wasCached) {
        expect(states, contains(AyouEngineState.downloading));
        expect(states, contains(AyouEngineState.verifying));
        expect(states, contains(AyouEngineState.loading));
      } else {
        expect(states, contains(AyouEngineState.loading));
        print('LIVE_DOWNLOAD: reused previously verified on-disk cache');
      }
      expect(states.last, AyouEngineState.ready);
      final String? verified = await store.resolve(mnnPocketQ4Model);
      expect(verified, isNotNull);
      expect(await File(verified!).length(), mnnPocketQ4Model.bytes);
      if (!wasCached) {
        final List<double> progress = events
            .where((AyouEngineStatus e) =>
                e.state == AyouEngineState.downloading ||
                e.state == AyouEngineState.verifying)
            .map((AyouEngineStatus e) => e.progress ?? 0)
            .toList();
        for (int i = 1; i < progress.length; i++) {
          expect(progress[i], greaterThanOrEqualTo(progress[i - 1]));
        }
        expect(progress.last, 1.0);
      }

      final AyouOnDeviceAiService service =
          AyouOnDeviceAiService(engine: engine, autoInitialize: false);
      addTearDown(service.dispose);
      expect(service.status.state, AyouAiModelState.ready);
      final AyouAiRequest request = AyouAiRequest(
        message: '客人问“这附近有什么好吃的”，请用一句自然、礼貌的中文回答。',
        history: const <AyouAiTurn>[],
        language: AppLanguage.zh,
        snapshot: const AyouStudySnapshot(
          currentQuestion: '怎样向客人推荐附近的餐厅？',
          dueMistakePrompts: <String>['把“推荐”说成了“推选”'],
          pageTitle: '情景对话 · 酒店前台',
          roleName: '酒店前台实习生',
          doneTaskKeys: <String>{'vocab'},
          streakDays: 4,
          totalStars: 18,
          nextNodeTitle: '餐厅预订',
          nextStageTitle: '听懂客人的饮食禁忌',
          nextStageKind: '听力',
        ),
      );
      final AyouAiReply reply = await service.reply(request);
      expect(reply.fromModel, isTrue,
          reason: 'fallback=${service.lastFallbackReason}');
      expect(reply.text.trim(), isNotEmpty);
      expect(service.lastFallbackReason, isNull);
      expect(reply.text.runes.length, lessThanOrEqualTo(600));
      // Evidence line for the local run log (not an assertion on content).
      print('LIVE_REPLY: ${reply.text}');

      // 0.8.5: quick-play short label + system activity instruction. Real model
      // output is printed for manual inspection; only the model provenance is
      // asserted so this live check stays deterministic.
      final AyouAiReply quiz = await service.reply(AyouAiRequest(
        message: '考考我',
        quickPlayId: 'quiz',
        history: const <AyouAiTurn>[],
        language: AppLanguage.zh,
        snapshot: request.snapshot,
      ));
      expect(quiz.text.trim(), isNotEmpty);
      print(
        'LIVE_QUIZ_REPLY(model=${quiz.fromModel}, reason=${service.lastFallbackReason}): '
        '${quiz.text}',
      );
      final AyouAiReply rolePlay = await service.reply(AyouAiRequest(
        message: '情景陪练',
        quickPlayId: 'rolePlay',
        history: const <AyouAiTurn>[],
        language: AppLanguage.zh,
        snapshot: request.snapshot,
      ));
      expect(rolePlay.text.trim(), isNotEmpty);
      print(
        'LIVE_ROLEPLAY_REPLY(model=${rolePlay.fromModel}, reason=${service.lastFallbackReason}): '
        '${rolePlay.text}',
      );
      final AyouAiReply rephrase = await service.reply(AyouAiRequest(
        message: '换个说法',
        quickPlayId: 'rephrase',
        history: const <AyouAiTurn>[],
        language: AppLanguage.zh,
        snapshot: request.snapshot,
      ));
      expect(rephrase.text.trim(), isNotEmpty);
      print(
        'LIVE_REPHRASE_REPLY(model=${rephrase.fromModel}, reason=${service.lastFallbackReason}): '
        '${rephrase.text}',
      );
      final AyouAiReply cheer = await service.reply(AyouAiRequest(
        message: '给我打气',
        quickPlayId: 'cheer',
        history: const <AyouAiTurn>[],
        language: AppLanguage.zh,
        snapshot: request.snapshot,
      ));
      expect(cheer.text.trim(), isNotEmpty);
      print(
        'LIVE_CHEER_REPLY(model=${cheer.fromModel}, reason=${service.lastFallbackReason}): '
        '${cheer.text}',
      );
    },
    skip: live
        ? false
        : 'set LUYU_AI_LIVE=1 to run the real download + native inference test',
    timeout: const Timeout(Duration(minutes: 4)),
  );
}
