import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/audio/asr/asr_engine.dart';
import 'package:luyu/audio/asr/asr_model_store.dart';
import 'package:luyu/audio/asr/asr_models.dart';
import 'package:luyu/audio/asr/asr_status.dart';
import 'package:luyu/audio/asr/on_device_recognizer.dart';
import 'package:luyu/audio/audio_port.dart';
import 'package:luyu/core/json_store.dart';

import 'asr_test_support.dart';

class _FakeStore implements AsrModelStore {
  _FakeStore({Iterable<String> installed = const <String>[]})
      : installed = <String>{...installed};

  final Set<String> installed;
  List<double> steps = const <double>[0.1, 0.5, 0.9];
  bool failDownload = false;
  AsrFailureKind downloadFailure = AsrFailureKind.download;
  bool failRemove = false;

  /// 模拟「已取消但还没收尾」的第一次下载：等到 isCancelled 后再卡在 cleanup 上。
  bool slowFirstCancel = false;
  Completer<void>? firstCallStarted;
  Completer<void>? cleanupGate;

  int downloadCalls = 0;
  int removeCalls = 0;
  int activeDownloads = 0;
  int maxActiveDownloads = 0;

  @override
  Future<bool> isInstalled(AsrModelSpec spec) async =>
      installed.contains(spec.id);

  @override
  Future<AsrInstalledModel?> resolve(AsrModelSpec spec) async {
    if (!installed.contains(spec.id)) {
      return null;
    }
    return AsrInstalledModel(
      spec: spec,
      paths: <String, String>{
        for (final AsrModelFile f in spec.files)
          f.name: '/fake/${spec.id}/${f.name}',
      },
    );
  }

  @override
  Future<AsrInstalledModel> download(
    AsrModelSpec spec, {
    required void Function(int received, int total) onProgress,
    required bool Function() isCancelled,
  }) async {
    downloadCalls++;
    activeDownloads++;
    if (activeDownloads > maxActiveDownloads) {
      maxActiveDownloads = activeDownloads;
    }
    try {
      return await _download(spec,
          onProgress: onProgress, isCancelled: isCancelled);
    } finally {
      activeDownloads--;
    }
  }

  Future<AsrInstalledModel> _download(
    AsrModelSpec spec, {
    required void Function(int received, int total) onProgress,
    required bool Function() isCancelled,
  }) async {
    final int call = downloadCalls;
    if (slowFirstCancel && call == 1) {
      firstCallStarted ??= Completer<void>();
      if (!firstCallStarted!.isCompleted) {
        firstCallStarted!.complete();
      }
      while (!isCancelled()) {
        await Future<void>.delayed(const Duration(milliseconds: 2));
      }
      // 旧任务收到取消后仍在清理临时文件；清理完成前不应有新下载开始。
      await cleanupGate!.future;
      throw const AsrException(AsrFailureKind.cancelled, 'old task cleaned up');
    }
    final int total = spec.totalBytes;
    for (final double fraction in steps) {
      if (isCancelled()) {
        throw const AsrException(AsrFailureKind.cancelled, 'cancelled');
      }
      onProgress((total * fraction).round(), total);
      await Future<void>.delayed(Duration.zero);
    }
    if (failDownload) {
      throw AsrException(downloadFailure, 'fake failure');
    }
    installed.add(spec.id);
    onProgress(total, total);
    return (await resolve(spec))!;
  }

  @override
  Future<void> remove(AsrModelSpec spec) async {
    removeCalls++;
    if (failRemove) {
      throw const AsrException(AsrFailureKind.storage, 'file in use');
    }
    installed.remove(spec.id);
  }
}

class _FakeEngine implements AsrEngine {
  _FakeEngine({this.replies = const <String>['欢迎来到吉隆坡']});

  /// 每次 transcribe 依次取一条；用完后重复最后一条。
  final List<String> replies;
  int _replyIndex = 0;

  int loadCalls = 0;
  int transcribeCalls = 0;
  int disposeCalls = 0;
  bool _loaded = false;
  String? loadedModelId;
  AsrInstalledModel? lastModel;

  /// 下一次 transcribe 要抛的错（只抛一次）。
  Object? nextError;

  @override
  bool get isLoaded => _loaded;

  @override
  Future<void> load(AsrInstalledModel model) async {
    loadCalls++;
    _loaded = true;
    loadedModelId = model.spec.id;
    lastModel = model;
  }

  @override
  AsrDecodeResult transcribe(Float32List samples, {required int sampleRate}) {
    transcribeCalls++;
    expect(sampleRate, 16000);
    expect(samples, isNotEmpty);
    final int index = _replyIndex.clamp(0, replies.length - 1);
    _replyIndex++;
    final Object? error = nextError;
    if (error != null) {
      nextError = null;
      throw error;
    }
    return AsrDecodeResult(text: replies[index]);
  }

  @override
  Future<void> dispose() async {
    disposeCalls++;
    _loaded = false;
    loadedModelId = null;
  }
}

RecordingClip _clipOf(Float32List samples, {String mime = 'audio/wav'}) {
  return RecordingClip(
    id: 'test-clip',
    mime: mime,
    duration: Duration(milliseconds: samples.length ~/ 16),
    bytes: wavFromSamples(samples),
  );
}

void main() {
  test('未下载模型：prepare 返回 false 并报 noModel，不会调用引擎或偷偷下载', () async {
    final _FakeStore store = _FakeStore();
    final _FakeEngine engine = _FakeEngine();
    final OnDeviceRecognizer recognizer = OnDeviceRecognizer(
      store: store,
      engine: engine,
      configStore: MemoryJsonStore(),
    );
    await recognizer.loadPreferences();
    expect(recognizer.selectedModelId, defaultAsrModelId);
    expect(recognizer.isInstalled(defaultAsrModelId), isFalse);
    expect(recognizer.status.value.failure, AsrFailureKind.noModel);

    expect(await recognizer.prepare(), isFalse);
    expect(engine.loadCalls, 0);
    expect(store.downloadCalls, 0);

    final List<String> events = <String>[];
    final String? text = await recognizer.transcribeClip(
      _clipOf(fakeSpeech(2)),
      onText: (String t, bool f) => events.add('$t|$f'),
    );
    expect(text, isNull);
    expect(events, isEmpty);
    expect(engine.transcribeCalls, 0);
    expect(recognizer.status.value.failure, AsrFailureKind.noModel);
  });

  test('下载 → 进度 → 加载 → 转写回填：状态与结果完整', () async {
    final _FakeStore store = _FakeStore();
    final _FakeEngine engine = _FakeEngine();
    final OnDeviceRecognizer recognizer = OnDeviceRecognizer(
      store: store,
      engine: engine,
      configStore: MemoryJsonStore(),
    );
    final List<AsrStatus> seen = <AsrStatus>[];
    recognizer.status.addListener(() => seen.add(recognizer.status.value));

    await recognizer.downloadModel('paraformer-small');
    expect(store.downloadCalls, 1);
    expect(recognizer.isInstalled('paraformer-small'), isTrue);
    expect(recognizer.selectedModelId, 'paraformer-small');
    expect(engine.loadedModelId, 'paraformer-small');
    expect(engine.lastModel!.paths['tokens.txt'],
        '/fake/paraformer-small/tokens.txt');
    expect(recognizer.status.value.phase, AsrPhase.ready);
    expect(recognizer.status.value.failure, AsrFailureKind.none);

    final List<AsrStatus> downloading =
        seen.where((AsrStatus s) => s.phase == AsrPhase.downloading).toList();
    final List<double> progresses = downloading
        .map((AsrStatus s) => s.progress ?? -1)
        .where((double p) => p >= 0)
        .toList();
    expect(downloading.first.modelId, 'paraformer-small');
    expect(progresses.any((double p) => p > 0 && p < 1), isTrue);
    expect(seen.any((AsrStatus s) => s.phase == AsrPhase.loading), isTrue);

    final List<String> events = <String>[];
    final String? text = await recognizer.transcribeClip(
      _clipOf(fakeSpeech(2)),
      onText: (String t, bool f) => events.add('$t|$f'),
    );
    expect(text, '欢迎来到吉隆坡');
    expect(events, <String>['欢迎来到吉隆坡|true']);
    expect(engine.transcribeCalls, 1);
    expect(recognizer.status.value.phase, AsrPhase.ready);
    expect(recognizer.status.value.failure, AsrFailureKind.none);
  });

  test('长录音分窗：先回调部分结果（isFinal=false），最后给终稿', () async {
    final _FakeStore store =
        _FakeStore(installed: <String>['paraformer-small']);
    final _FakeEngine engine =
        _FakeEngine(replies: const <String>['欢迎来到', '吉隆坡']);
    final OnDeviceRecognizer recognizer = OnDeviceRecognizer(
      store: store,
      engine: engine,
      configStore: MemoryJsonStore(),
    );
    final List<String> texts = <String>[];
    final List<bool> finals = <bool>[];
    final String? text = await recognizer.transcribeClip(
      _clipOf(fakeSpeech(20)),
      onText: (String t, bool f) {
        texts.add(t);
        finals.add(f);
      },
    );
    expect(engine.transcribeCalls, 2);
    expect(texts, <String>['欢迎来到', '欢迎来到吉隆坡']);
    expect(finals, <bool>[false, true]);
    expect(text, '欢迎来到吉隆坡');
  });

  test('引擎抛错：收敛为 decode 失败并返回 null，下一次可重试成功', () async {
    final _FakeStore store =
        _FakeStore(installed: <String>['paraformer-small']);
    final _FakeEngine engine =
        _FakeEngine(replies: const <String>['第一次失败', '重试成功']);
    engine.nextError = const AsrException(AsrFailureKind.decode, 'boom');
    final OnDeviceRecognizer recognizer = OnDeviceRecognizer(
      store: store,
      engine: engine,
      configStore: MemoryJsonStore(),
    );
    final List<String> events = <String>[];
    final String? first = await recognizer.transcribeClip(
      _clipOf(fakeSpeech(2)),
      onText: (String t, bool f) => events.add(t),
    );
    expect(first, isNull);
    expect(events, isEmpty);
    expect(recognizer.status.value.failure, AsrFailureKind.decode);
    expect(recognizer.status.value.phase, AsrPhase.ready);
    expect(recognizer.status.value.detail, contains('boom'));

    final String? second = await recognizer.transcribeClip(
      _clipOf(fakeSpeech(2)),
      onText: (String t, bool f) => events.add(t),
    );
    expect(second, '重试成功');
    expect(events, <String>['重试成功']);
    expect(recognizer.status.value.failure, AsrFailureKind.none);
  });

  test('全静音 / 非 WAV / 空字节：分别报 noSpeech / unsupported，不调用引擎', () async {
    final _FakeStore store =
        _FakeStore(installed: <String>['paraformer-small']);
    final _FakeEngine engine = _FakeEngine();
    final OnDeviceRecognizer recognizer = OnDeviceRecognizer(
      store: store,
      engine: engine,
      configStore: MemoryJsonStore(),
    );
    Future<String?> run(RecordingClip clip) =>
        recognizer.transcribeClip(clip, onText: (String t, bool f) {});

    expect(await run(_clipOf(silence(2))), isNull);
    expect(recognizer.status.value.failure, AsrFailureKind.noSpeech);

    expect(await run(_clipOf(fakeSpeech(2), mime: 'audio/webm')), isNull);
    expect(recognizer.status.value.failure, AsrFailureKind.unsupported);

    expect(
      await run(const RecordingClip(
          id: 'empty', mime: 'audio/wav', duration: Duration(seconds: 1))),
      isNull,
    );
    expect(recognizer.status.value.failure, AsrFailureKind.unsupported);
    expect(engine.transcribeCalls, 0);
  });

  test('转写中途取消：不再送出后续结果，返回 null，状态回到 ready', () async {
    final _FakeStore store =
        _FakeStore(installed: <String>['paraformer-small']);
    final _FakeEngine engine =
        _FakeEngine(replies: const <String>['第一段', '第二段', '第三段']);
    final OnDeviceRecognizer recognizer = OnDeviceRecognizer(
      store: store,
      engine: engine,
      configStore: MemoryJsonStore(),
    );
    final List<String> events = <String>[];
    final Float32List constant = Float32List(30 * 16000)
      ..fillRange(0, 30 * 16000, 0.2);
    final String? text = await recognizer.transcribeClip(
      _clipOf(constant),
      onText: (String t, bool f) {
        events.add('$t|$f');
        if (!f && events.length == 1) {
          unawaited(recognizer.cancel());
        }
      },
    );
    expect(text, isNull);
    expect(events, <String>['第一段|false']);
    expect(engine.transcribeCalls, 1);
    expect(recognizer.status.value.phase, AsrPhase.ready);
    expect(recognizer.status.value.failure, AsrFailureKind.none);
  });

  test('模型选择写入设置并可被新实例读回；切换模型会卸载旧引擎再加载新模型', () async {
    final MemoryJsonStore config = MemoryJsonStore();
    await config.write(
        jsonEncode(<String, String>{'selectedModelId': 'sensevoice-small'}));
    final _FakeStore store = _FakeStore(
      installed: <String>['paraformer-small', 'sensevoice-small'],
    );
    final _FakeEngine engine = _FakeEngine();
    final OnDeviceRecognizer recognizer = OnDeviceRecognizer(
      store: store,
      engine: engine,
      configStore: config,
    );
    await recognizer.loadPreferences();
    expect(recognizer.selectedModelId, 'sensevoice-small');
    expect(recognizer.isInstalled('sensevoice-small'), isTrue);
    expect(await recognizer.prepare(), isTrue);
    expect(engine.loadedModelId, 'sensevoice-small');
    expect(engine.loadCalls, 1);

    await recognizer.selectModel('paraformer-small');
    expect(recognizer.selectedModelId, 'paraformer-small');
    expect(jsonDecode(config.value!)['selectedModelId'], 'paraformer-small');
    expect(engine.loadedModelId, 'paraformer-small');
    expect(engine.loadCalls, 2);
    expect(engine.disposeCalls, greaterThanOrEqualTo(1));
    expect(recognizer.status.value.phase, AsrPhase.ready);

    final OnDeviceRecognizer restored = OnDeviceRecognizer(
      store: store,
      engine: _FakeEngine(),
      configStore: config,
    );
    await restored.loadPreferences();
    expect(restored.selectedModelId, 'paraformer-small');
  });

  test('下载失败保留失败类型，不加载引擎、不标记已安装', () async {
    final _FakeStore store = _FakeStore()
      ..failDownload = true
      ..downloadFailure = AsrFailureKind.checksum;
    final _FakeEngine engine = _FakeEngine();
    final OnDeviceRecognizer recognizer = OnDeviceRecognizer(
      store: store,
      engine: engine,
      configStore: MemoryJsonStore(),
    );
    await recognizer.downloadModel('paraformer-small');
    expect(recognizer.status.value.failure, AsrFailureKind.checksum);
    expect(recognizer.isInstalled('paraformer-small'), isFalse);
    expect(engine.loadCalls, 0);
  });

  test('取消后立刻重试下载：新任务等旧任务收尾后才开始，不会并行写同一文件', () async {
    final _FakeStore store = _FakeStore()
      ..slowFirstCancel = true
      ..cleanupGate = Completer<void>();
    store.firstCallStarted = Completer<void>();
    final _FakeEngine engine = _FakeEngine();
    final OnDeviceRecognizer recognizer = OnDeviceRecognizer(
      store: store,
      engine: engine,
      configStore: MemoryJsonStore(),
    );
    final Future<void> first = recognizer.downloadModel('paraformer-small');
    await store.firstCallStarted!.future;
    await recognizer.cancel();
    expect(recognizer.status.value.failure, AsrFailureKind.cancelled);
    expect(recognizer.status.value.busy, isFalse);

    final Future<void> second = recognizer.downloadModel('paraformer-small');
    await Future<void>.delayed(const Duration(milliseconds: 30));
    // 旧任务的清理还没结束：第二次下载必须还在等，不能已经发起请求。
    expect(store.downloadCalls, 1);
    expect(recognizer.status.value.busy, isTrue);

    store.cleanupGate!.complete();
    await first;
    await second;
    expect(store.downloadCalls, 2);
    expect(recognizer.isInstalled('paraformer-small'), isTrue);
    expect(engine.loadedModelId, 'paraformer-small');
    expect(recognizer.status.value.phase, AsrPhase.ready);
  });

  test('删除失败（文件被占用）保留已安装标记并报 storage，释放后重试可删掉', () async {
    final _FakeStore store =
        _FakeStore(installed: <String>['paraformer-small']);
    final _FakeEngine engine = _FakeEngine();
    final OnDeviceRecognizer recognizer = OnDeviceRecognizer(
      store: store,
      engine: engine,
      configStore: MemoryJsonStore(),
    );
    expect(await recognizer.prepare(), isTrue);
    store.failRemove = true;
    await recognizer.removeModel('paraformer-small');
    expect(engine.isLoaded, isFalse, reason: '删除前必须先卸载引擎释放句柄');
    expect(store.installed.contains('paraformer-small'), isTrue);
    expect(recognizer.isInstalled('paraformer-small'), isTrue);
    expect(recognizer.status.value.failure, AsrFailureKind.storage);

    store.failRemove = false;
    await recognizer.removeModel('paraformer-small');
    expect(store.installed.contains('paraformer-small'), isFalse);
    expect(recognizer.isInstalled('paraformer-small'), isFalse);
    expect(recognizer.status.value.failure, AsrFailureKind.noModel);
  });

  test('取消后排队等旧任务收尾时再点取消：排队的重试不会偷偷启动', () async {
    final _FakeStore store = _FakeStore()
      ..slowFirstCancel = true
      ..cleanupGate = Completer<void>();
    store.firstCallStarted = Completer<void>();
    final _FakeEngine engine = _FakeEngine();
    final OnDeviceRecognizer recognizer = OnDeviceRecognizer(
      store: store,
      engine: engine,
      configStore: MemoryJsonStore(),
    );
    final Future<void> first = recognizer.downloadModel('paraformer-small');
    await store.firstCallStarted!.future;
    await recognizer.cancel();
    expect(recognizer.status.value.failure, AsrFailureKind.cancelled);

    final Future<void> retry = recognizer.downloadModel('paraformer-small');
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(recognizer.status.value.phase, AsrPhase.preparing);
    expect(store.downloadCalls, 1);

    // 旧任务还在清理 .part：此时用户再次取消，排队的重试必须一并撤销。
    await recognizer.cancel();
    expect(recognizer.status.value.failure, AsrFailureKind.cancelled);
    expect(recognizer.status.value.busy, isFalse);

    store.cleanupGate!.complete();
    await first;
    await retry;
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(store.downloadCalls, 1);
    expect(store.maxActiveDownloads, 1);
    expect(recognizer.isInstalled('paraformer-small'), isFalse);
    expect(engine.loadCalls, 0);
    expect(recognizer.status.value.failure, AsrFailureKind.cancelled);
  });

  test('取消后连续点两次重试：只发起一个新下载，不会并行写同一模型', () async {
    final _FakeStore store = _FakeStore()
      ..slowFirstCancel = true
      ..cleanupGate = Completer<void>();
    store.firstCallStarted = Completer<void>();
    final _FakeEngine engine = _FakeEngine();
    final OnDeviceRecognizer recognizer = OnDeviceRecognizer(
      store: store,
      engine: engine,
      configStore: MemoryJsonStore(),
    );
    final Future<void> first = recognizer.downloadModel('paraformer-small');
    await store.firstCallStarted!.future;
    await recognizer.cancel();

    final Future<void> retry1 = recognizer.downloadModel('paraformer-small');
    final Future<void> retry2 = recognizer.downloadModel('paraformer-small');
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(store.downloadCalls, 1);
    expect(recognizer.status.value.busy, isTrue);

    store.cleanupGate!.complete();
    await Future.wait<void>(<Future<void>>[first, retry1, retry2]);
    expect(store.downloadCalls, 2);
    expect(store.maxActiveDownloads, 1);
    expect(recognizer.isInstalled('paraformer-small'), isTrue);
    expect(recognizer.status.value.phase, AsrPhase.ready);
  });

  test('下载进行中删除模型：先取消并等旧任务收尾，再删除目录', () async {
    final _FakeStore store = _FakeStore()
      ..slowFirstCancel = true
      ..cleanupGate = Completer<void>();
    store.firstCallStarted = Completer<void>();
    final _FakeEngine engine = _FakeEngine();
    final OnDeviceRecognizer recognizer = OnDeviceRecognizer(
      store: store,
      engine: engine,
      configStore: MemoryJsonStore(),
    );
    final Future<void> download = recognizer.downloadModel('paraformer-small');
    await store.firstCallStarted!.future;

    final Future<void> removal = recognizer.removeModel('paraformer-small');
    await Future<void>.delayed(const Duration(milliseconds: 30));
    // 旧下载还在清理 .part：删除不能抢跑，否则会和下载互相删文件。
    expect(store.removeCalls, 0);

    store.cleanupGate!.complete();
    await download;
    await removal;
    expect(store.removeCalls, 1);
    expect(recognizer.isInstalled('paraformer-small'), isFalse);
    expect(engine.loadCalls, 0);
    expect(recognizer.status.value.failure, AsrFailureKind.noModel);
  });
}
