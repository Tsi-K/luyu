import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'app_meta.dart';
import 'app_update_controller.dart'
    show
        ApkInstallBridge,
        ApkInstallResult,
        AppUpdateFailure,
        MethodChannelApkInstallBridge;
import 'json_store.dart';
import 'update_checker.dart';
import 'update_download_request.dart';
import 'update_http_client.dart';
import 'windows_update_bridge.dart';

/// 后台下载任务阶段。与应用内更新共用的失败分类见 [AppUpdateFailure]。
enum BackgroundUpdatePhase {
  idle,
  downloading,
  paused,
  verifying,
  ready,
  installing,
  waitingForPermission,
  installPrompted,
  failed,
  cancelled,
}

/// 可持久化的更新任务快照。所有字段都能从 `lvyu.update.task.v1` 还原。
@immutable
class BackgroundUpdateState {
  const BackgroundUpdateState({
    this.phase = BackgroundUpdatePhase.idle,
    this.version = '',
    this.tag = '',
    this.assetUrl = '',
    this.expectedSha256 = '',
    this.totalBytes = 0,
    this.receivedBytes = 0,
    this.partPath = '',
    this.finalPath = '',
    this.failure,
    this.detail = '',
    this.updatedAtMillis = 0,
  });

  final BackgroundUpdatePhase phase;
  final String version;
  final String tag;
  final String assetUrl;
  final String expectedSha256;
  final int totalBytes;
  final int receivedBytes;
  final String partPath;
  final String finalPath;
  final AppUpdateFailure? failure;
  final String detail;
  final int updatedAtMillis;

  double? get progress {
    if (totalBytes <= 0) {
      return null;
    }
    return (receivedBytes / totalBytes).clamp(0.0, 1.0).toDouble();
  }

  int get percent => ((progress ?? 0) * 100).round();

  bool get isActive =>
      phase == BackgroundUpdatePhase.downloading ||
      phase == BackgroundUpdatePhase.paused ||
      phase == BackgroundUpdatePhase.verifying ||
      phase == BackgroundUpdatePhase.ready ||
      phase == BackgroundUpdatePhase.installing ||
      phase == BackgroundUpdatePhase.waitingForPermission ||
      phase == BackgroundUpdatePhase.installPrompted ||
      phase == BackgroundUpdatePhase.failed;

  bool get isBusy =>
      phase == BackgroundUpdatePhase.downloading ||
      phase == BackgroundUpdatePhase.verifying ||
      phase == BackgroundUpdatePhase.installing;

  BackgroundUpdateState copyWith({
    BackgroundUpdatePhase? phase,
    String? version,
    String? tag,
    String? assetUrl,
    String? expectedSha256,
    int? totalBytes,
    int? receivedBytes,
    String? partPath,
    String? finalPath,
    Object? failure = _keep,
    String? detail,
    int? updatedAtMillis,
  }) {
    return BackgroundUpdateState(
      phase: phase ?? this.phase,
      version: version ?? this.version,
      tag: tag ?? this.tag,
      assetUrl: assetUrl ?? this.assetUrl,
      expectedSha256: expectedSha256 ?? this.expectedSha256,
      totalBytes: totalBytes ?? this.totalBytes,
      receivedBytes: receivedBytes ?? this.receivedBytes,
      partPath: partPath ?? this.partPath,
      finalPath: finalPath ?? this.finalPath,
      failure: failure == _keep ? this.failure : failure as AppUpdateFailure?,
      detail: detail ?? this.detail,
      updatedAtMillis: updatedAtMillis ?? this.updatedAtMillis,
    );
  }

  static const Object _keep = Object();

  Map<String, Object?> toJson() => <String, Object?>{
        'schema': 1,
        'phase': phase.name,
        'version': version,
        'tag': tag,
        'assetUrl': assetUrl,
        'expectedSha256': expectedSha256,
        'totalBytes': totalBytes,
        'receivedBytes': receivedBytes,
        'partPath': partPath,
        'finalPath': finalPath,
        'failure': failure?.name,
        'detail': detail,
        'updatedAt': updatedAtMillis,
      };

  static BackgroundUpdateState? fromJson(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return null;
    }
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return null;
      }
      final String phaseName = decoded['phase'] as String? ?? 'idle';
      final BackgroundUpdatePhase phase =
          BackgroundUpdatePhase.values.firstWhere(
        (BackgroundUpdatePhase p) => p.name == phaseName,
        orElse: () => BackgroundUpdatePhase.idle,
      );
      final String? failureName = decoded['failure'] as String?;
      AppUpdateFailure? failure;
      for (final AppUpdateFailure value in AppUpdateFailure.values) {
        if (value.name == failureName) {
          failure = value;
        }
      }
      return BackgroundUpdateState(
        phase: phase,
        version: decoded['version'] as String? ?? '',
        tag: decoded['tag'] as String? ?? '',
        assetUrl: decoded['assetUrl'] as String? ?? '',
        expectedSha256: decoded['expectedSha256'] as String? ?? '',
        totalBytes: (decoded['totalBytes'] as num?)?.toInt() ?? 0,
        receivedBytes: (decoded['receivedBytes'] as num?)?.toInt() ?? 0,
        partPath: decoded['partPath'] as String? ?? '',
        finalPath: decoded['finalPath'] as String? ?? '',
        failure: failure,
        detail: decoded['detail'] as String? ?? '',
        updatedAtMillis: (decoded['updatedAt'] as num?)?.toInt() ?? 0,
      );
    } catch (_) {
      return null;
    }
  }
}

class _Abort implements Exception {
  const _Abort();
}

class _DownloadTask {
  bool aborted = false;
  bool pauseRequested = false;
  bool cancelEmitted = false;
  void Function()? cancelStream;
  final Completer<void> finished = Completer<void>();
  final Completer<void> ended = Completer<void>();
}

/// 前台后台皆可继续的更新下载任务管理器。
///
/// 设计要点（与项目现有 http / shared_preferences / path_provider 栈一致）：
/// - 单例生命周期挂在应用根（[UpdateScope]），关闭更新弹窗或切换页面不会中断；
/// - 每写完一块即节流持久化元数据到 `lvyu.update.task.v1`，进程被杀后重启可恢复；
/// - `.part` 保留在应用缓存 `updates/`，暂停/失败/重启后从已有字节以 HTTP Range 续传；
/// - 服务器不支持 Range 时自动从头重下；校验摘要失败则删除残包从头再来；
/// - 「后台」是应用进程内的后台任务（非 Android 前台服务），系统挂起/杀进程后
///   下次打开应用会恢复为已暂停状态，由用户继续，绝不谎报仍在下载。
class BackgroundUpdateManager extends ChangeNotifier {
  BackgroundUpdateManager({
    http.Client? client,
    ApkInstallBridge? bridge,
    WindowsInstallerBridge? windowsBridge,
    UpdatePlatform? platform,
    Future<Directory> Function()? temporaryDirectory,
    JsonStore? store,
  })  : _client = client ?? createUpdateHttpClient(),
        _ownsClient = client == null,
        _bridge = bridge ?? const MethodChannelApkInstallBridge(),
        _windowsBridge = windowsBridge ?? WindowsAuthenticodeInstallerBridge(),
        _platform = platform ?? detectUpdatePlatform(),
        _temporaryDirectory = temporaryDirectory ?? getTemporaryDirectory,
        _store = store ?? const PrefsJsonStore(taskKey);

  static const String taskKey = 'lvyu.update.task.v1';

  final http.Client _client;
  final bool _ownsClient;
  final ApkInstallBridge _bridge;
  final WindowsInstallerBridge _windowsBridge;
  final UpdatePlatform _platform;
  final Future<Directory> Function() _temporaryDirectory;
  final JsonStore _store;

  BackgroundUpdateState _state = const BackgroundUpdateState();
  _DownloadTask? _task;
  bool _disposed = false;
  bool _persisting = false;
  String? _queuedSnapshot;
  DateTime _lastProgressSave = DateTime.fromMillisecondsSinceEpoch(0);
  Future<void> _artifactCleanup = Future<void>.value();

  BackgroundUpdateState get state => _state;

  bool get supportsInAppInstall =>
      _platform == UpdatePlatform.android ||
      _platform == UpdatePlatform.windows;

  bool get isWindows => _platform == UpdatePlatform.windows;

  void _emit(BackgroundUpdateState next, {bool persist = true}) {
    if (_disposed) {
      return;
    }
    _state =
        next.copyWith(updatedAtMillis: DateTime.now().millisecondsSinceEpoch);
    notifyListeners();
    if (persist) {
      _save();
    }
  }

  /// 串行写持久化，只保留最新快照，避免下载数据块把存储写队列撑爆。
  void _save() {
    final String raw = jsonEncode(_state.toJson());
    _queuedSnapshot = raw;
    if (_persisting) {
      return;
    }
    _persisting = true;
    unawaited(_drainSaves());
  }

  Future<void> _drainSaves() async {
    try {
      while (_queuedSnapshot != null) {
        final String snapshot = _queuedSnapshot!;
        _queuedSnapshot = null;
        await _store.write(snapshot);
      }
    } finally {
      _persisting = false;
    }
  }

  /// 启动时恢复任务。仍处于「下载中/校验中」的任务不会假装还在运行，
  /// 而是恢复为「已暂停」，已落盘的字节保留供继续下载。
  Future<void> restore() async {
    final String? raw = await _store.read();
    final BackgroundUpdateState? saved = BackgroundUpdateState.fromJson(raw);
    if (saved == null || saved.phase == BackgroundUpdatePhase.idle) {
      return;
    }
    // 已经完成升级（或持久化的是更旧/损坏版本）的任务没有继续展示的意义：
    // 新版本重新打开应用时清掉旧「待安装 / 已唤起安装器」状态与缓存。
    if (compareVersions(saved.version, AppMeta.version) <= 0) {
      _state = const BackgroundUpdateState();
      _scheduleArtifactCleanup(saved.partPath, saved.finalPath);
      await _artifactCleanup;
      await _store.write(null);
      if (!_disposed) {
        notifyListeners();
      }
      return;
    }
    if (saved.phase == BackgroundUpdatePhase.downloading ||
        saved.phase == BackgroundUpdatePhase.verifying ||
        saved.phase == BackgroundUpdatePhase.installing) {
      final File part = File(saved.partPath);
      final File finalFile = File(saved.finalPath);
      if (saved.phase == BackgroundUpdatePhase.installing &&
          await finalFile.exists() &&
          await finalFile.length() > 0) {
        _state = saved.copyWith(
          phase: BackgroundUpdatePhase.ready,
          detail: 'restored-ready',
        );
      } else if (await part.exists()) {
        final int onDisk = await part.length();
        _state = saved.copyWith(
          phase: BackgroundUpdatePhase.paused,
          receivedBytes: onDisk,
          failure: null,
          detail: 'restored-after-restart',
        );
      } else if (await finalFile.exists() && await finalFile.length() > 0) {
        _state = saved.copyWith(
          phase: BackgroundUpdatePhase.ready,
          receivedBytes: await finalFile.length(),
          detail: 'restored-ready',
        );
      } else {
        _state = saved.copyWith(
          phase: BackgroundUpdatePhase.paused,
          receivedBytes: 0,
          totalBytes: 0,
          detail: 'restored-needs-restart',
        );
      }
    } else if (saved.phase == BackgroundUpdatePhase.ready ||
        saved.phase == BackgroundUpdatePhase.installPrompted ||
        saved.phase == BackgroundUpdatePhase.waitingForPermission) {
      final File finalFile = File(saved.finalPath);
      _state = await finalFile.exists()
          ? saved
          : saved.copyWith(
              phase: BackgroundUpdatePhase.paused,
              receivedBytes: 0,
              totalBytes: 0,
              detail: 'restored-needs-restart',
            );
    } else {
      _state = saved;
    }
    if (isWindows) {
      if (!isTrustedWindowsInstallerUrl(_state.assetUrl)) {
        _state = _state.copyWith(
          phase: BackgroundUpdatePhase.failed,
          failure: AppUpdateFailure.untrustedSource,
          detail: 'stored installer url is not trusted',
        );
      } else if (!isSha256Hex(_state.expectedSha256)) {
        _state = _state.copyWith(
          phase: BackgroundUpdatePhase.failed,
          failure: AppUpdateFailure.missingDigest,
          detail: 'stored task has no valid sha256 digest',
        );
      }
    }
    await _store.write(jsonEncode(_state.toJson()));
    if (!_disposed) {
      notifyListeners();
    }
  }

  BackgroundUpdateState _validateAndCreate(ReleaseInfo info) {
    if (!supportsInAppInstall) {
      return BackgroundUpdateState(
        phase: BackgroundUpdatePhase.failed,
        version: info.version,
        tag: info.tag,
        failure: AppUpdateFailure.unsupported,
        detail: 'platform=$_platform',
      );
    }
    if (compareVersions(info.version, AppMeta.version) <= 0) {
      return BackgroundUpdateState(
        phase: BackgroundUpdatePhase.failed,
        version: info.version,
        tag: info.tag,
        failure: AppUpdateFailure.notNewer,
        detail: 'latest=${info.version}, current=${AppMeta.version}',
      );
    }
    final bool windows = _platform == UpdatePlatform.windows;
    final String? url = windows
        ? info.windowsInstallerUrl
        : info.downloadFor(UpdatePlatform.android);
    if (url == null) {
      return BackgroundUpdateState(
        phase: BackgroundUpdatePhase.failed,
        version: info.version,
        tag: info.tag,
        failure: AppUpdateFailure.missingAsset,
        detail: 'release=${info.tag}',
      );
    }
    if (windows && !isTrustedWindowsInstallerUrl(url)) {
      return BackgroundUpdateState(
        phase: BackgroundUpdatePhase.failed,
        version: info.version,
        tag: info.tag,
        assetUrl: url,
        failure: AppUpdateFailure.untrustedSource,
        detail: 'untrusted installer url: $url',
      );
    }
    final String? digest = info.sha256ForUrl(url);
    if (windows && !isSha256Hex(digest)) {
      return BackgroundUpdateState(
        phase: BackgroundUpdatePhase.failed,
        version: info.version,
        tag: info.tag,
        assetUrl: url,
        failure: AppUpdateFailure.missingDigest,
        detail: 'release=${info.tag} has no valid sha256 digest',
      );
    }
    return BackgroundUpdateState(
      phase: BackgroundUpdatePhase.downloading,
      version: info.version,
      tag: info.tag,
      assetUrl: url,
      expectedSha256: digest?.toLowerCase() ?? '',
    );
  }

  Future<(Directory, File, File, File)> _preparePaths(String version) async {
    final Directory temp = await _temporaryDirectory();
    final String sep = Platform.pathSeparator;
    final Directory dir = Directory('${temp.path}${sep}updates');
    await dir.create(recursive: true);
    final String safeVersion =
        version.replaceAll(RegExp(r'[^0-9A-Za-z._-]'), '_');
    final File finalFile = isWindows
        ? File(
            '${dir.path}$sep'
            '${ReleaseInfo.windowsInstallerAssetNameFor(safeVersion)}',
          )
        : File('${dir.path}${sep}lvyu-$safeVersion.apk');
    final File part = File('${finalFile.path}.download.part');
    return (dir, finalFile, part, finalFile);
  }

  /// 从 ReleaseInfo 开始（或继续）后台下载。关闭弹窗后任务继续运行。
  Future<void> start(ReleaseInfo info) async {
    if (_state.isBusy) {
      return;
    }
    final _DownloadTask? previous = _task;
    if (previous != null) {
      // 取消立即对外显示 cancelled，但旧任务仍可能在关闭文件/清理残包；等它收尾再开新任务。
      await previous.ended.future
          .timeout(const Duration(seconds: 5), onTimeout: () {});
      if (_state.isBusy || _task != null) {
        return;
      }
    }
    await _artifactCleanup;
    final BackgroundUpdateState validated = _validateAndCreate(info);
    if (validated.phase == BackgroundUpdatePhase.failed) {
      _emit(validated);
      return;
    }
    Directory dir;
    File finalFile;
    File part;
    try {
      final (Directory d, File f, File p, File _) =
          await _preparePaths(info.version);
      dir = d;
      finalFile = f;
      part = p;
      // 同一版本已存在可续传的残包时复用；不同版本只清理旧的更新文件。
      final bool sameTask = _state.version == info.version &&
          _state.assetUrl == validated.assetUrl &&
          _state.expectedSha256 == validated.expectedSha256;
      if (!sameTask || !await part.exists()) {
        await _deleteOldArtifacts(dir,
            keep: <String>{finalFile.path, part.path});
        if (await part.exists()) {
          await part.delete();
        }
        if (await finalFile.exists()) {
          await finalFile.delete();
        }
      }
    } on Object catch (e) {
      _emit(_state.copyWith(
        phase: BackgroundUpdatePhase.failed,
        version: info.version,
        tag: info.tag,
        assetUrl: validated.assetUrl,
        expectedSha256: validated.expectedSha256,
        failure: AppUpdateFailure.storage,
        detail: '$e',
      ));
      return;
    }
    int existing = 0;
    if (await part.exists()) {
      existing = await part.length();
    }
    _emit(validated.copyWith(
      receivedBytes: existing,
      totalBytes: existing > 0 ? _state.totalBytes : 0,
      partPath: part.path,
      finalPath: finalFile.path,
      failure: null,
      detail: '',
    ));
    await _download(resumeOffset: existing);
  }

  Future<void> _deleteOldArtifacts(Directory dir,
      {required Set<String> keep}) async {
    try {
      await for (final FileSystemEntity e in dir.list()) {
        if (e is File &&
            !keep.contains(e.path) &&
            (e.path.endsWith('.part') ||
                e.path.endsWith('.apk') ||
                e.path.endsWith('.exe'))) {
          try {
            await e.delete();
          } on Object {
            // 旧缓存清理失败不阻断新任务。
          }
        }
      }
    } on Object {
      // 同上。
    }
  }

  Future<void> resume() async {
    await _artifactCleanup;
    if (_state.phase != BackgroundUpdatePhase.paused ||
        _state.assetUrl.isEmpty ||
        _task != null) {
      return;
    }
    if (!_canDownloadStoredTask()) {
      return;
    }
    final File part = File(_state.partPath);
    int offset = await part.exists() ? await part.length() : 0;
    if (_state.totalBytes > 0 && offset > _state.totalBytes) {
      await _deleteQuietly(part);
      offset = 0;
    }
    _emit(_state.copyWith(
      phase: BackgroundUpdatePhase.downloading,
      receivedBytes: offset,
      totalBytes: offset == 0 ? 0 : _state.totalBytes,
      failure: null,
      detail: '',
    ));
    await _download(resumeOffset: offset);
  }

  Future<void> retry() async {
    await _artifactCleanup;
    if (_state.phase != BackgroundUpdatePhase.failed &&
        _state.phase != BackgroundUpdatePhase.cancelled) {
      return;
    }
    if (_task != null) {
      return;
    }
    if (_state.assetUrl.isEmpty || !supportsInAppInstall) {
      return;
    }
    if (!_canDownloadStoredTask()) {
      return;
    }
    final File part = File(_state.partPath);
    final File finalFile = File(_state.finalPath);
    if (await finalFile.exists() && await finalFile.length() > 0) {
      _emit(_state.copyWith(
        phase: BackgroundUpdatePhase.ready,
        failure: null,
        detail: '',
      ));
      return;
    }
    final bool resumableFailure = _state.failure == AppUpdateFailure.network ||
        _state.failure == AppUpdateFailure.server;
    final int offset =
        resumableFailure && await part.exists() ? await part.length() : 0;
    if (!resumableFailure && await part.exists()) {
      await _deleteQuietly(part);
    }
    _emit(_state.copyWith(
      phase: BackgroundUpdatePhase.downloading,
      receivedBytes: offset,
      totalBytes: offset == 0 ? 0 : _state.totalBytes,
      failure: null,
      detail: '',
    ));
    await _download(resumeOffset: offset);
  }

  Future<void> pause() async {
    final _DownloadTask? task = _task;
    if (task == null || _state.phase != BackgroundUpdatePhase.downloading) {
      return;
    }
    task.pauseRequested = true;
    task.aborted = true;
    final void Function()? cancel = task.cancelStream;
    cancel?.call();
    if (!task.finished.isCompleted) {
      task.finished.complete();
    }
    // 等待下载循环 flush、关闭文件并写入暂停状态，避免 UI 读取到旧阶段。
    await task.ended.future
        .timeout(const Duration(seconds: 5), onTimeout: () {});
  }

  Future<void> cancel() async {
    final String version = _state.version;
    final String tag = _state.tag;
    final String partPath = _state.partPath;
    final String finalPath = _state.finalPath;
    final BackgroundUpdateState cancelledState = BackgroundUpdateState(
      phase: BackgroundUpdatePhase.cancelled,
      version: version,
      tag: tag,
      failure: null,
      detail: '',
    );
    final _DownloadTask? task = _task;
    if (task != null) {
      task.aborted = true;
      task.pauseRequested = false;
      task.cancelEmitted = true;
      final void Function()? cancel = task.cancelStream;
      cancel?.call();
      if (!task.finished.isCompleted) {
        task.finished.complete();
      }
      // 先同步更新状态并清空进度，界面点击后立即显示“已取消”；文件清理由下载循环收尾。
      _emit(cancelledState);
      await task.ended.future
          .timeout(const Duration(seconds: 5), onTimeout: () {});
      return;
    }
    // 无活动任务（例如重启恢复为暂停）：先同步清空进度并通知界面，再异步删除缓存文件。
    _emit(cancelledState);
    _scheduleArtifactCleanup(partPath, finalPath);
  }

  Future<void> dismiss() async {
    if (_state.isBusy) {
      return;
    }
    _emit(const BackgroundUpdateState());
  }

  Future<void> _download({required int resumeOffset}) async {
    final _DownloadTask task = _DownloadTask();
    _task = task;
    final File part = File(_state.partPath);
    final File finalFile = File(_state.finalPath);
    IOSink? sink;
    StreamSubscription<List<int>>? subscription;
    bool keepPartial = false;
    try {
      if (resumeOffset > 0 && !await part.exists()) {
        resumeOffset = 0;
      }
      // 显式逐跳跟随 GitHub 302（到 release-assets.githubusercontent.com）：
      // 续传时每一跳都必须重新带上 Range；底层客户端若在跨域重定向时丢掉
      // Range，会退化成整包重下甚至返回不符合预期的状态码。
      final http.StreamedResponse response;
      try {
        response = await sendUpdateDownloadRequest(
          _client,
          url: Uri.parse(_state.assetUrl),
          rangeStart: resumeOffset > 0 ? resumeOffset : null,
          responseTimeout: const Duration(seconds: 30),
        );
      } on UpdateDownloadException catch (e) {
        throw _UpdateError(AppUpdateFailure.server, e.message);
      }
      if (task.aborted) {
        unawaited(response.stream.listen((_) {}).cancel());
        throw const _Abort();
      }
      final int status = response.statusCode;
      bool append = false;
      int expectedTotal = 0;
      int received = 0;
      if (status == HttpStatus.partialContent && resumeOffset > 0) {
        final String range = response.headers['content-range'] ?? '';
        final RegExpMatch? m =
            RegExp(r'bytes\s+(\d+)-(\d+)/(\d+|\*)').firstMatch(range);
        if (m == null || int.parse(m.group(1)!) != resumeOffset) {
          throw const _UpdateError(
              AppUpdateFailure.server, 'invalid Content-Range');
        }
        expectedTotal = m.group(3) == '*' ? 0 : int.parse(m.group(3)!);
        append = true;
        received = resumeOffset;
      } else if (status == HttpStatus.ok) {
        // 服务器忽略 Range 或首次下载：从头覆盖 .part。
        expectedTotal = response.contentLength ?? 0;
        append = false;
        received = 0;
        if (resumeOffset > 0) {
          // 服务端不支持续传，重置已下载字节并持久化，避免进度虚高。
          _lastProgressSave = DateTime.fromMillisecondsSinceEpoch(0);
        }
      } else if (status == HttpStatus.requestedRangeNotSatisfiable &&
          resumeOffset > 0 &&
          _state.totalBytes > 0 &&
          resumeOffset == _state.totalBytes) {
        unawaited(response.stream.listen((_) {}).cancel());
        await _verifyAndPromote(part, finalFile, received: resumeOffset);
        return;
      } else {
        unawaited(response.stream.drain<void>().catchError((_) {}));
        throw _UpdateError(
            AppUpdateFailure.server, 'HTTP $status from ${_state.assetUrl}');
      }
      sink = part.openWrite(mode: append ? FileMode.append : FileMode.write);
      _emit(
        _state.copyWith(
          phase: BackgroundUpdatePhase.downloading,
          receivedBytes: received,
          totalBytes: expectedTotal,
          failure: null,
          detail: '',
        ),
      );
      final Completer<void> done = Completer<void>();
      void complete([Object? error, StackTrace? stack]) {
        if (!done.isCompleted) {
          error == null
              ? done.complete()
              : done.completeError(error, stack ?? StackTrace.current);
        }
      }

      subscription =
          response.stream.timeout(const Duration(seconds: 45)).listen(
        (List<int> chunk) {
          if (task.aborted) {
            return;
          }
          try {
            received += chunk.length;
            if (expectedTotal > 0 && received > expectedTotal) {
              throw const _UpdateError(AppUpdateFailure.checksum,
                  'payload is larger than declared length');
            }
            sink!.add(chunk);
            final int now = DateTime.now().millisecondsSinceEpoch;
            final bool save =
                now - _lastProgressSave.millisecondsSinceEpoch >= 400 ||
                    (expectedTotal > 0 && received >= expectedTotal);
            if (save) {
              _lastProgressSave = DateTime.fromMillisecondsSinceEpoch(now);
              _emit(
                _state.copyWith(
                    receivedBytes: received, totalBytes: expectedTotal),
              );
            } else {
              _state = _state.copyWith(
                  receivedBytes: received, totalBytes: expectedTotal);
              if (!_disposed) {
                notifyListeners();
              }
            }
          } on Object catch (e, s) {
            subscription?.cancel();
            complete(e, s);
          }
        },
        onError: (Object e, StackTrace s) {
          subscription?.cancel();
          complete(e, s);
        },
        onDone: () => complete(),
        cancelOnError: true,
      );
      task.cancelStream = () {
        unawaited(subscription?.cancel());
        complete();
      };
      await done.future;
      task.cancelStream = null;
      await sink.flush();
      await sink.close();
      sink = null;
      if (task.aborted) {
        throw const _Abort();
      }
      if (expectedTotal > 0 && received != expectedTotal) {
        keepPartial = true;
        throw _UpdateError(
          AppUpdateFailure.network,
          'connection closed early: got $received of $expectedTotal bytes',
        );
      }
      if (received <= 0) {
        throw const _UpdateError(AppUpdateFailure.checksum, 'empty payload');
      }
      await _verifyAndPromote(part, finalFile, received: received);
    } on _Abort {
      await _closeQuietly(sink);
      if (task.pauseRequested) {
        final int onDisk = await part.exists() ? await part.length() : 0;
        _emit(_state.copyWith(
          phase: BackgroundUpdatePhase.paused,
          receivedBytes: onDisk,
          failure: null,
          detail: '',
        ));
      } else {
        if (!task.cancelEmitted && !_disposed) {
          _emit(_state.copyWith(
            phase: BackgroundUpdatePhase.cancelled,
            receivedBytes: 0,
            failure: null,
            detail: '',
          ));
        }
        _scheduleArtifactCleanup(part.path, finalFile.path);
        await _artifactCleanup;
      }
    } on _UpdateError catch (e) {
      await _closeQuietly(sink);
      if (!keepPartial && (e.failure == AppUpdateFailure.checksum)) {
        await _deleteQuietly(part);
      } else if (e.failure == AppUpdateFailure.server &&
          await part.exists() &&
          await part.length() == 0) {
        await _deleteQuietly(part);
      }
      final int onDisk = await part.exists() ? await part.length() : 0;
      _emit(_state.copyWith(
        phase: BackgroundUpdatePhase.failed,
        receivedBytes: onDisk,
        failure: e.failure,
        detail: e.message,
      ));
    } on FileSystemException catch (e) {
      await _closeQuietly(sink);
      _emit(_state.copyWith(
        phase: BackgroundUpdatePhase.failed,
        failure: AppUpdateFailure.storage,
        detail: e.message,
      ));
    } on TimeoutException catch (e) {
      await _closeQuietly(sink);
      final int onDisk = await part.exists() ? await part.length() : 0;
      _emit(_state.copyWith(
        phase: BackgroundUpdatePhase.failed,
        receivedBytes: onDisk,
        failure: AppUpdateFailure.network,
        detail: '$e',
      ));
    } on Object catch (e) {
      await _closeQuietly(sink);
      final int onDisk = await part.exists() ? await part.length() : 0;
      _emit(_state.copyWith(
        phase: BackgroundUpdatePhase.failed,
        receivedBytes: onDisk,
        failure: e is IOException
            ? AppUpdateFailure.network
            : AppUpdateFailure.unknown,
        detail: '$e',
      ));
    } finally {
      await subscription?.cancel();
      if (identical(_task, task)) {
        _task = null;
      }
      if (!task.ended.isCompleted) {
        task.ended.complete();
      }
    }
  }

  Future<void> _verifyAndPromote(File part, File finalFile,
      {required int received}) async {
    _emit(_state.copyWith(
      phase: BackgroundUpdatePhase.verifying,
      receivedBytes: received,
      totalBytes: _state.totalBytes > 0 ? _state.totalBytes : received,
    ));
    if (_state.totalBytes > 0 && received != _state.totalBytes) {
      throw _UpdateError(
        AppUpdateFailure.network,
        'size mismatch: got $received, expected ${_state.totalBytes}',
      );
    }
    if (received <= 0) {
      throw const _UpdateError(AppUpdateFailure.checksum, 'empty payload');
    }
    if (_state.expectedSha256.isNotEmpty) {
      final Digest digest = await sha256.bind(part.openRead()).first;
      final String actual = digest.toString().toLowerCase();
      if (actual != _state.expectedSha256.toLowerCase()) {
        throw _UpdateError(
            AppUpdateFailure.checksum, 'sha256 mismatch: got $actual');
      }
    }
    if (await finalFile.exists()) {
      await finalFile.delete();
    }
    await part.rename(finalFile.path);
    _emit(_state.copyWith(
      phase: BackgroundUpdatePhase.ready,
      receivedBytes: received,
      totalBytes: _state.totalBytes > 0 ? _state.totalBytes : received,
      failure: null,
      detail: '',
    ));
  }

  Future<void> install() async {
    if (_state.isBusy || _task != null) {
      return;
    }
    if (_state.phase != BackgroundUpdatePhase.ready &&
        _state.phase != BackgroundUpdatePhase.waitingForPermission &&
        _state.phase != BackgroundUpdatePhase.installPrompted &&
        _state.phase != BackgroundUpdatePhase.failed) {
      return;
    }
    final File finalFile = File(_state.finalPath);
    if (!await finalFile.exists()) {
      _emit(_state.copyWith(
        phase: BackgroundUpdatePhase.paused,
        failure: null,
        detail: 'restored-needs-restart',
      ));
      return;
    }
    if (isWindows) {
      await _installWindows(finalFile.path);
    } else {
      await _installAndroid(finalFile.path);
    }
  }

  Future<void> _installWindows(String path) async {
    _emit(_state.copyWith(
        phase: BackgroundUpdatePhase.installing, failure: null));
    try {
      final WindowsInstallResult result = await _windowsBridge.verifyAndLaunch(
        WindowsInstallerRequest(
          installerPath: path,
          expectedVersion: _state.version,
          expectedSha256: _state.expectedSha256,
          sourceUrl: _state.assetUrl,
        ),
      );
      if (result.ok) {
        _emit(_state.copyWith(
          phase: BackgroundUpdatePhase.installPrompted,
          failure: null,
          detail: result.message,
        ));
      } else {
        await _deleteQuietly(File(path));
        _emit(_state.copyWith(
          phase: BackgroundUpdatePhase.failed,
          failure: _failureForWindowsCode(result.code),
          detail: result.message,
        ));
      }
    } on Object catch (e) {
      _emit(_state.copyWith(
        phase: BackgroundUpdatePhase.failed,
        failure: AppUpdateFailure.installerUnavailable,
        detail: '$e',
      ));
    }
  }

  Future<void> _installAndroid(String path) async {
    _emit(_state.copyWith(
        phase: BackgroundUpdatePhase.installing, failure: null));
    bool allowed;
    try {
      allowed = await _bridge.canRequestPackageInstalls();
    } on Object catch (e) {
      _emit(_state.copyWith(
        phase: BackgroundUpdatePhase.failed,
        failure: AppUpdateFailure.installerUnavailable,
        detail: '$e',
      ));
      return;
    }
    if (!allowed) {
      _emit(_state.copyWith(
          phase: BackgroundUpdatePhase.waitingForPermission, detail: ''));
      try {
        final bool opened = await _bridge.openInstallPermissionSettings();
        if (!opened) {
          _emit(_state.copyWith(
            phase: BackgroundUpdatePhase.failed,
            failure: AppUpdateFailure.installerUnavailable,
            detail: 'cannot open install permission settings',
          ));
        }
      } on Object catch (e) {
        _emit(_state.copyWith(
          phase: BackgroundUpdatePhase.failed,
          failure: AppUpdateFailure.installerUnavailable,
          detail: '$e',
        ));
      }
      return;
    }
    try {
      final ApkInstallResult result = await _bridge.verifyAndInstall(
        apkPath: path,
        expectedVersionName: _state.version,
      );
      if (result.ok) {
        _emit(_state.copyWith(
          phase: BackgroundUpdatePhase.installPrompted,
          failure: null,
          detail: result.message,
        ));
      } else {
        _emit(_state.copyWith(
          phase: BackgroundUpdatePhase.failed,
          failure: _failureForCode(result.code),
          detail: result.message,
        ));
      }
    } on PlatformException catch (e) {
      _emit(_state.copyWith(
        phase: BackgroundUpdatePhase.failed,
        failure: AppUpdateFailure.installerUnavailable,
        detail: '${e.code}: ${e.message}',
      ));
    } on Object catch (e) {
      _emit(_state.copyWith(
        phase: BackgroundUpdatePhase.failed,
        failure: AppUpdateFailure.installerUnavailable,
        detail: '$e',
      ));
    }
  }

  Future<void> onAppResumed() async {
    if (_state.phase == BackgroundUpdatePhase.waitingForPermission) {
      bool allowed = false;
      try {
        allowed = await _bridge.canRequestPackageInstalls();
      } on Object {
        return;
      }
      if (allowed) {
        await install();
      }
    }
  }

  static AppUpdateFailure _failureForWindowsCode(String code) {
    switch (code) {
      case 'signature_invalid':
      case 'signature_unavailable':
      case 'signature_check_unavailable':
        return AppUpdateFailure.untrustedSignature;
      case 'hash_mismatch':
        return AppUpdateFailure.checksum;
      case 'untrusted_source':
        return AppUpdateFailure.untrustedSource;
      case 'missing_digest':
        return AppUpdateFailure.missingDigest;
      case 'file_invalid':
      case 'storage_error':
        return AppUpdateFailure.storage;
      case 'launch_failed':
      case 'installer_unavailable':
        return AppUpdateFailure.installerUnavailable;
      default:
        return AppUpdateFailure.unknown;
    }
  }

  static AppUpdateFailure _failureForCode(String code) {
    switch (code) {
      case 'permission_required':
        return AppUpdateFailure.permission;
      case 'signature_mismatch':
        return AppUpdateFailure.signatureMismatch;
      case 'package_mismatch':
      case 'version_name_mismatch':
      case 'package_invalid':
        return AppUpdateFailure.packageMismatch;
      case 'version_not_newer':
        return AppUpdateFailure.notNewer;
      case 'file_invalid':
      case 'storage_error':
        return AppUpdateFailure.storage;
      case 'no_installer':
      case 'launch_failed':
        return AppUpdateFailure.installerUnavailable;
      default:
        return AppUpdateFailure.unknown;
    }
  }

  Future<void> _closeQuietly(IOSink? sink) async {
    if (sink == null) {
      return;
    }
    try {
      await sink.close();
    } on Object {
      // 清理不再抛出二次异常。
    }
  }

  /// 持久化的 Windows 下载任务在继续请求网络前重新检查来源与摘要。
  /// 缺失摘要或非官方来源的失败态（即使被 UI 的「重试」触发）也不得绕过。
  bool _canDownloadStoredTask() {
    if (!isWindows) {
      return true;
    }
    if (!isTrustedWindowsInstallerUrl(_state.assetUrl)) {
      _emit(_state.copyWith(
        phase: BackgroundUpdatePhase.failed,
        failure: AppUpdateFailure.untrustedSource,
        detail: 'stored installer url is not trusted',
      ));
      return false;
    }
    if (!isSha256Hex(_state.expectedSha256)) {
      _emit(_state.copyWith(
        phase: BackgroundUpdatePhase.failed,
        failure: AppUpdateFailure.missingDigest,
        detail: 'stored task has no valid sha256 digest',
      ));
      return false;
    }
    return true;
  }

  Future<void> _deleteQuietly(File file) async {
    try {
      if (await file.exists()) {
        await file.delete();
      }
    } on Object {
      // 忽略清理失败。
    }
  }

  /// 串行后台清理旧残包/终包，不阻塞 UI 状态切换；下一次 start/resume/retry 会先等待它。
  void _scheduleArtifactCleanup(String partPath, String finalPath) {
    _artifactCleanup = _artifactCleanup.then((_) async {
      if (partPath.isNotEmpty) {
        await _deleteQuietly(File(partPath));
      }
      if (finalPath.isNotEmpty) {
        await _deleteQuietly(File(finalPath));
      }
    });
    unawaited(_artifactCleanup);
  }

  @override
  void dispose() {
    _disposed = true;
    final _DownloadTask? task = _task;
    if (task != null) {
      task.aborted = true;
      task.cancelStream?.call();
      if (!task.finished.isCompleted) {
        task.finished.complete();
      }
    }
    if (_ownsClient) {
      _client.close();
    }
    super.dispose();
  }
}

class _UpdateError implements Exception {
  const _UpdateError(this.failure, this.message);

  final AppUpdateFailure failure;
  final String message;
}
