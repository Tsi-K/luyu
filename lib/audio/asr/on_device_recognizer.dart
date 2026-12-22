import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../core/json_store.dart';
import '../audio_port.dart';
import 'asr_audio.dart';
import 'asr_engine.dart';
import 'asr_model_store.dart';
import 'asr_models.dart';
import 'asr_status.dart';
import 'clip_recognizer.dart';

/// 端侧离线识别器：模型下载 / 校验 / 加载 + 录音 WAV 分窗转写 + 状态上报。
///
/// 它实现 [ClipRecognizer]，页面在录音结束后把 WAV 交给 [transcribeClip]：
///   1. 用 [AsrAudio.decodeWav] 解成 16 kHz 单声道 float32 并裁掉首尾静音；
///   2. 确认所选模型已加载（未下载则给出 noModel，不偷偷下载）；
///   3. 按能量切窗，逐窗送入 sherpa-onnx；每解完一窗先回调部分结果，
///      最后一窗回调 `isFinal: true` 并作为返回值。
///
/// 所有可预期的失败都收敛成 [status] 里的 [AsrFailureKind]，不向 UI 抛异常。
/// 识别文字与音频只在本机内存里流转，不写日志、不上传。
class OnDeviceRecognizer implements ClipRecognizer {
  OnDeviceRecognizer({
    AsrModelStore? store,
    AsrEngine? engine,
    JsonStore? configStore,
    String? initialModelId,
  })  : _store = store ?? createAsrModelStore(),
        _engine = engine ?? SherpaAsrEngine(),
        _configStore = configStore ?? const PrefsJsonStore('lvyu.asr.v1'),
        _selectedModelId = initialModelId ?? defaultAsrModelId,
        _status = ValueNotifier<AsrStatus>(
          AsrStatus(modelId: initialModelId ?? defaultAsrModelId),
        );

  final AsrModelStore _store;
  final AsrEngine _engine;
  final JsonStore _configStore;
  final ValueNotifier<AsrStatus> _status;

  String _selectedModelId;
  final Set<String> _installed = <String>{};
  String? _loadedModelId;

  Future<void>? _prefsFuture;
  Future<bool>? _loadFuture;
  String? _loadFutureModel;
  Future<void>? _downloadFuture;

  /// 取消后旧下载还在清理 `.part` 时，最多只允许一个「等收尾再重试」的请求。
  /// 它可被 cancel() / removeModel() / dispose() 撤销，避免排队请求在用户
  /// 取消后仍偷偷启动，也避免连续点击启动两个并行下载。
  AsrModelSpec? _pendingDownloadSpec;

  bool _disposed = false;
  bool _listening = false;
  bool _prefsLoaded = false;
  String? _finalText;

  /// 转写代号：每次新转写、取消、切换/卸载模型都会递增。
  /// 旧转写在同步 decode 返回后发现代号变了，就丢弃结果、不再回调。
  int _generation = 0;

  /// 下载代号：取消下载或卸载模型时递增，用于通知存储层尽快中止。
  int _downloadEpoch = 0;

  /// 在同步解码前让出一小段时间，让「正在加载 / 正在转写」状态先绘制出来。
  static const Duration _paintYield = Duration(milliseconds: 24);

  @override
  ValueListenable<AsrStatus> get status => _status;

  @override
  String get selectedModelId => _selectedModelId;

  @override
  bool get supported => true;

  @override
  bool get listening => _listening;

  void _setStatus(AsrStatus next) {
    if (_disposed) {
      return;
    }
    _status.value = next;
  }

  AsrStatus _idleStatus(
      {AsrFailureKind failure = AsrFailureKind.none, String? detail}) {
    return AsrStatus(
      phase: _loadedModelId == _selectedModelId && _engine.isLoaded
          ? AsrPhase.ready
          : AsrPhase.idle,
      modelId: _selectedModelId,
      failure: failure,
      detail: detail,
    );
  }

  // ---------------------------------------------------------------------------
  // 模型选择 / 安装状态
  // ---------------------------------------------------------------------------

  @override
  Future<void> loadPreferences() {
    return _prefsFuture ??= _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    try {
      final String? raw = await _configStore.read();
      if (raw != null && raw.isNotEmpty) {
        final Object? decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          final String? id = decoded['selectedModelId'] as String?;
          if (id != null && asrModelById(id) != null) {
            _selectedModelId = id;
          }
        }
      }
    } on Object {
      // 设置损坏：回到默认模型，不阻断使用。
    }
    await _refreshInstalled();
    _prefsLoaded = true;
    if (!_status.value.busy && !_status.value.hasFailure) {
      _setStatus(AsrStatus(
        modelId: _selectedModelId,
        failure: _installed.contains(_selectedModelId) ||
                _loadedModelId == _selectedModelId
            ? AsrFailureKind.none
            : AsrFailureKind.noModel,
      ));
    }
  }

  Future<void> _refreshInstalled() async {
    for (final AsrModelSpec spec in asrModelCatalog) {
      try {
        final bool ok = await _store.isInstalled(spec);
        if (ok) {
          _installed.add(spec.id);
        } else if (_loadedModelId != spec.id) {
          _installed.remove(spec.id);
        }
      } on Object {
        _installed.remove(spec.id);
      }
    }
  }

  Future<void> _persistSelection() async {
    try {
      await _configStore.write(
          jsonEncode(<String, String>{'selectedModelId': _selectedModelId}));
    } on Object {
      // 写设置失败不影响本次会话使用。
    }
  }

  @override
  bool isInstalled(String modelId) => _installed.contains(modelId);

  @override
  Future<void> selectModel(String modelId) async {
    final AsrModelSpec? spec = asrModelById(modelId);
    if (spec == null) {
      return;
    }
    if (!_prefsLoaded) {
      await loadPreferences();
    }
    if (_selectedModelId == modelId) {
      if (_installed.contains(modelId) && !_status.value.busy) {
        await prepare();
      }
      return;
    }
    _generation++;
    _selectedModelId = modelId;
    await _persistSelection();
    if (_loadedModelId != modelId || _loadFuture != null) {
      await _unloadEngine();
    }
    _setStatus(AsrStatus(
      modelId: modelId,
      failure: _installed.contains(modelId)
          ? AsrFailureKind.none
          : AsrFailureKind.noModel,
    ));
    if (_installed.contains(modelId)) {
      await prepare();
    }
  }

  @override
  Future<void> downloadModel(String modelId, {bool select = true}) async {
    final AsrModelSpec? spec = asrModelById(modelId);
    if (spec == null) {
      return;
    }
    if (!_prefsLoaded) {
      await loadPreferences();
    }
    if (_disposed) {
      return;
    }
    // 取消下载只是先改状态、通知存储层尽快退出；旧任务的 socket 读取可能还要
    // 几十毫秒到几秒才真正收尾并清理 .part。新的下载必须等旧任务彻底结束再
    // 开始，避免两次写入 / 删除同一个临时文件。
    final Future<void>? previous = _downloadFuture;
    if (previous != null) {
      if (_pendingDownloadSpec != null ||
          _status.value.phase == AsrPhase.downloading) {
        return; // 已有下载或已有一个等待收尾的重试请求。
      }
      _pendingDownloadSpec = spec;
      // 等待旧任务清理临时文件期间保持 busy，避免用户再次点击；不显示下载百分比。
      _setStatus(AsrStatus(phase: AsrPhase.preparing, modelId: spec.id));
      try {
        await previous;
      } on Object {}
      if (_disposed || !identical(_pendingDownloadSpec, spec)) {
        return; // 等待期间被取消 / 删除 / 销毁：不再启动。
      }
      _pendingDownloadSpec = null;
      if (_downloadFuture != null) {
        return;
      }
    } else if (_status.value.phase == AsrPhase.downloading) {
      return; // 同一时间只跑一个下载任务；进度由 status 汇报。
    }
    await _startDownload(spec, select: select);
  }

  Future<void> _startDownload(AsrModelSpec spec, {required bool select}) async {
    late final Future<void> future;
    future = _runDownload(spec, select: select).whenComplete(() {
      if (identical(_downloadFuture, future)) {
        _downloadFuture = null;
      }
    });
    _downloadFuture = future;
    try {
      await future;
    } on Object {
      // _runDownload 自己把可预期失败收敛成 status，不向调用方抛异常。
    }
  }

  Future<void> _runDownload(AsrModelSpec spec, {required bool select}) async {
    final int epoch = ++_downloadEpoch;
    _setStatus(
        AsrStatus(phase: AsrPhase.downloading, modelId: spec.id, progress: 0));
    try {
      await _store.download(
        spec,
        onProgress: (int received, int total) {
          if (epoch != _downloadEpoch ||
              _status.value.phase != AsrPhase.downloading) {
            return;
          }
          _setStatus(AsrStatus(
            phase: AsrPhase.downloading,
            modelId: spec.id,
            progress: total > 0 ? (received / total).clamp(0.0, 1.0) : null,
          ));
        },
        isCancelled: () => epoch != _downloadEpoch,
      );
      if (epoch != _downloadEpoch || _disposed) {
        // 刚好在收尾时被取消：不再自动切换 / 加载模型。
        if (!_disposed) {
          _setStatus(AsrStatus(
              modelId: _selectedModelId, failure: AsrFailureKind.cancelled));
        }
        return;
      }
      _installed.add(spec.id);
      if (select) {
        _generation++;
        _selectedModelId = spec.id;
        await _persistSelection();
        await _unloadEngine();
        _setStatus(AsrStatus(modelId: spec.id));
        await prepare();
      } else {
        _setStatus(AsrStatus(
          modelId: _selectedModelId,
          phase: _loadedModelId == _selectedModelId && _engine.isLoaded
              ? AsrPhase.ready
              : AsrPhase.idle,
          failure: _selectedModelId == spec.id ||
                  _installed.contains(_selectedModelId)
              ? AsrFailureKind.none
              : AsrFailureKind.noModel,
        ));
      }
    } on AsrException catch (e) {
      _setStatus(AsrStatus(
        modelId:
            e.kind == AsrFailureKind.cancelled ? _selectedModelId : spec.id,
        failure: e.kind,
        detail: e.message,
      ));
    } on Object catch (e) {
      _setStatus(AsrStatus(
          modelId: spec.id,
          failure: AsrFailureKind.download,
          detail: _short(e)));
    }
  }

  @override
  Future<void> removeModel(String modelId) async {
    final AsrModelSpec? spec = asrModelById(modelId);
    if (spec == null) {
      return;
    }
    final int epoch = ++_downloadEpoch;
    // 撤销排队中的重试，并等正在收尾的旧下载清理完 .part 再删目录。
    _pendingDownloadSpec = null;
    final Future<void>? inflight = _downloadFuture;
    if (inflight != null) {
      try {
        await inflight;
      } on Object {}
    }
    if (_disposed) {
      return;
    }
    if (!_prefsLoaded) {
      await loadPreferences();
    }
    if (epoch != _downloadEpoch) {
      return;
    }
    if (_selectedModelId == modelId) {
      // 先释放引擎句柄；否则 Windows 上已加载的 .onnx 被占用，目录删不掉。
      _generation++;
      await _unloadEngine();
    }
    AsrFailureKind failure = AsrFailureKind.none;
    String? detail;
    try {
      await _store.remove(spec);
    } on AsrException catch (e) {
      failure = e.kind;
      detail = e.message;
    } on Object catch (e) {
      failure = AsrFailureKind.storage;
      detail = _short(e);
    }
    // 以存储层的真实状态为准复核，删不掉就保留「已安装」标记并报错。
    bool stillInstalled = false;
    try {
      stillInstalled = await _store.isInstalled(spec);
    } on Object {
      stillInstalled =
          failure != AsrFailureKind.none && _installed.contains(modelId);
    }
    if (stillInstalled) {
      _installed.add(modelId);
      _setStatus(AsrStatus(
          modelId: _selectedModelId,
          failure:
              failure == AsrFailureKind.none ? AsrFailureKind.storage : failure,
          detail: detail ?? 'model files are still present'));
      return;
    }
    _installed.remove(modelId);
    if (_selectedModelId == modelId) {
      _setStatus(AsrStatus(modelId: modelId, failure: AsrFailureKind.noModel));
    } else if (failure != AsrFailureKind.none) {
      _setStatus(AsrStatus(
          modelId: _selectedModelId, failure: failure, detail: detail));
    }
  }

  // ---------------------------------------------------------------------------
  // 加载模型
  // ---------------------------------------------------------------------------

  @override
  Future<bool> prepare() async {
    if (_disposed) {
      return false;
    }
    if (!_prefsLoaded) {
      await loadPreferences();
    }
    final AsrModelSpec? spec = asrModelById(_selectedModelId);
    if (spec == null) {
      _setStatus(AsrStatus(
          modelId: _selectedModelId,
          failure: AsrFailureKind.unsupported,
          detail: 'unknown model id'));
      return false;
    }
    if (_loadedModelId == spec.id && _engine.isLoaded) {
      if (_status.value.phase != AsrPhase.transcribing &&
          _status.value.phase != AsrPhase.downloading) {
        _setStatus(AsrStatus(phase: AsrPhase.ready, modelId: spec.id));
      }
      return true;
    }
    if (!_installed.contains(spec.id)) {
      bool installed = false;
      try {
        installed = await _store.isInstalled(spec);
      } on Object {
        installed = false;
      }
      if (installed) {
        _installed.add(spec.id);
      }
    }
    if (!_installed.contains(spec.id)) {
      _setStatus(AsrStatus(modelId: spec.id, failure: AsrFailureKind.noModel));
      return false;
    }
    final Future<bool>? inflight = _loadFuture;
    if (inflight != null && _loadFutureModel == spec.id) {
      return inflight;
    }
    final Future<bool> future = _load(spec);
    _loadFuture = future;
    _loadFutureModel = spec.id;
    try {
      return await future;
    } finally {
      if (identical(_loadFuture, future)) {
        _loadFuture = null;
        _loadFutureModel = null;
      }
    }
  }

  Future<bool> _load(AsrModelSpec spec) async {
    AsrInstalledModel? installed;
    try {
      installed = await _store.resolve(spec);
    } on Object {
      installed = null;
    }
    if (installed == null) {
      _installed.remove(spec.id);
      _setStatus(AsrStatus(modelId: spec.id, failure: AsrFailureKind.noModel));
      return false;
    }
    _setStatus(AsrStatus(phase: AsrPhase.loading, modelId: spec.id));
    await Future<void>.delayed(_paintYield);
    try {
      if (_loadedModelId != null && _loadedModelId != spec.id) {
        await _engine.dispose();
        _loadedModelId = null;
      }
      await _engine.load(installed);
      if (_disposed || _selectedModelId != spec.id) {
        // 加载期间切换了模型或被销毁：结果不归当前选择，留给后续卸载处理。
        return false;
      }
      _loadedModelId = spec.id;
      _setStatus(AsrStatus(phase: AsrPhase.ready, modelId: spec.id));
      return true;
    } on AsrException catch (e) {
      // 仅记录错误类型与引擎消息，不记录音频或识别文本。
      debugPrint('[lvyu-asr] load failed (${e.kind.name}): ${e.message}');
      if (!_disposed && _selectedModelId == spec.id) {
        _setStatus(AsrStatus(
          modelId: spec.id,
          failure: e.kind == AsrFailureKind.cancelled
              ? AsrFailureKind.engineLoad
              : e.kind,
          detail: e.message,
        ));
      }
      return false;
    } on Object catch (e) {
      debugPrint('[lvyu-asr] load failed: ${_short(e)}');
      if (!_disposed && _selectedModelId == spec.id) {
        _setStatus(AsrStatus(
            modelId: spec.id,
            failure: AsrFailureKind.engineLoad,
            detail: _short(e)));
      }
      return false;
    }
  }

  Future<void> _unloadEngine() async {
    final Future<bool>? inflight = _loadFuture;
    if (inflight != null) {
      try {
        await inflight;
      } on Object {}
    }
    _loadFuture = null;
    _loadFutureModel = null;
    if (_loadedModelId != null || _engine.isLoaded) {
      try {
        await _engine.dispose();
      } on Object {}
    }
    _loadedModelId = null;
  }

  // ---------------------------------------------------------------------------
  // RecognizerPort：薄适配，真正的转写在 transcribeClip
  // ---------------------------------------------------------------------------

  @override
  Future<bool> probe() async {
    await loadPreferences();
    return prepare();
  }

  /// 页面开始录音时可先调用：登记回调并让模型预加载（不阻塞录音）。
  @override
  Future<bool> start({
    required void Function(String text, bool isFinal) onText,
  }) async {
    if (_disposed) {
      return false;
    }
    _listening = true;
    _finalText = null;
    return true;
  }

  /// 录音已结束时调用 [transcribeClip]；这里沿用端口语义只返回最近一次完整结果。
  @override
  Future<String?> stop() async {
    _listening = false;
    final String? text = _finalText?.trim();
    return text == null || text.isEmpty ? null : text;
  }

  @override
  Future<void> cancel() async {
    _generation++;
    _listening = false;
    final AsrPhase phase = _status.value.phase;
    if (_downloadFuture != null &&
        (phase == AsrPhase.downloading ||
            phase == AsrPhase.preparing ||
            _pendingDownloadSpec != null)) {
      _downloadEpoch++;
      _pendingDownloadSpec = null;
      _setStatus(AsrStatus(
          modelId: _selectedModelId, failure: AsrFailureKind.cancelled));
    } else if (phase == AsrPhase.transcribing) {
      _setStatus(_idleStatus());
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _generation++;
    _downloadEpoch++;
    _pendingDownloadSpec = null;
    _listening = false;
    final Future<void>? inflight = _downloadFuture;
    if (inflight != null) {
      try {
        await inflight;
      } on Object {}
    }
    await _unloadEngine();
    _status.dispose();
  }

  // ---------------------------------------------------------------------------
  // 转写
  // ---------------------------------------------------------------------------

  @override
  Future<String?> transcribeClip(
    RecordingClip clip, {
    required void Function(String text, bool isFinal) onText,
    String? language,
  }) async {
    if (_disposed) {
      return null;
    }
    final int token = ++_generation;
    _listening = false;

    // 1. 解 WAV + 裁静音。只接受 App 录音端口产出的 PCM16 WAV。
    Float32List speech;
    try {
      if (clip.bytes.isEmpty) {
        throw const FormatException('empty recording');
      }
      if (!clip.mime.toLowerCase().contains('wav')) {
        throw FormatException('unsupported recording format ${clip.mime}');
      }
      final Float32List samples = AsrAudio.decodeWav(clip.byteData);
      speech = AsrAudio.trimSilence(samples);
    } on Object catch (e) {
      if (token == _generation) {
        _setStatus(_idleStatus(
          failure: e is AsrException ? e.kind : AsrFailureKind.unsupported,
          detail: 'audio: ${_short(e)}',
        ));
      }
      return null;
    }
    if (speech.isEmpty) {
      if (token == _generation) {
        _setStatus(_idleStatus(
            failure: AsrFailureKind.noSpeech, detail: 'silence or too quiet'));
      }
      return null;
    }

    // 2. 确保模型已加载；没下载 / 加载失败时 prepare() 已写好状态。
    final bool ready = await prepare();
    if (token != _generation) {
      return null;
    }
    if (!ready || !_engine.isLoaded) {
      return null;
    }

    // 3. 分窗解码，逐窗回调。
    _setStatus(
        AsrStatus(phase: AsrPhase.transcribing, modelId: _selectedModelId));
    await Future<void>.delayed(_paintYield);
    if (token != _generation) {
      return null;
    }
    final List<AsrWindow> windows = AsrAudio.planWindows(speech);
    final List<String> parts = <String>[];
    String joined = '';
    bool finalDelivered = false;
    try {
      for (int i = 0; i < windows.length; i++) {
        final AsrWindow window = windows[i];
        // 复制成独立 buffer 的 Float32List：sherpa_onnx 的 Web 绑定用
        // `new Float32Array(samples.buffer)` 传样本，若传的是带偏移的视图，
        // 会把整段原始录音重复送进每一窗。复制后 buffer 恰好等于本窗采样。
        final Float32List slice =
            Float32List.fromList(speech.sublist(window.start, window.end));
        final AsrDecodeResult result =
            _engine.transcribe(slice, sampleRate: AsrAudio.sampleRate);
        if (token != _generation) {
          return null; // 解码期间被取消 / 新录音开始：丢弃结果，不回调。
        }
        final String text = AsrAudio.normalize(result.text);
        if (text.isNotEmpty) {
          parts.add(text);
        }
        joined = AsrAudio.joinTranscripts(parts);
        final bool isLast = i == windows.length - 1;
        if (joined.isNotEmpty) {
          onText(joined, isLast);
          finalDelivered = isLast;
        }
        if (!isLast) {
          // 让出事件循环：部分结果有机会渲染，也响应取消。
          await Future<void>.delayed(Duration.zero);
          if (token != _generation) {
            return null;
          }
        }
      }
    } on AsrException catch (e) {
      if (token == _generation) {
        _setStatus(_idleStatus(failure: e.kind, detail: e.message));
      }
      return null;
    } on Object catch (e) {
      if (token == _generation) {
        _setStatus(
            _idleStatus(failure: AsrFailureKind.decode, detail: _short(e)));
      }
      return null;
    }
    if (token != _generation) {
      return null;
    }
    if (joined.isEmpty) {
      _setStatus(_idleStatus(
          failure: AsrFailureKind.noSpeech, detail: 'empty transcript'));
      return null;
    }
    _finalText = joined;
    _setStatus(AsrStatus(phase: AsrPhase.ready, modelId: _selectedModelId));
    if (!finalDelivered) {
      onText(joined, true);
    }
    return joined;
  }

  static String _short(Object e) {
    final String s = e.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
    return s.length <= 200 ? s : '${s.substring(0, 200)}…';
  }
}
