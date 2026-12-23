import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'update_checker.dart';
import 'update_download_request.dart';
import 'update_http_client.dart';
import 'windows_update_bridge.dart';

/// 应用内更新的阶段。下载进度与安装状态都通过 [AppUpdateController]
/// 暴露给更新弹窗，页面不直接接触 HTTP 或平台通道。
enum AppUpdatePhase {
  idle,
  downloading,
  verifying,
  installing,
  waitingForPermission,
  installPrompted,
  failed,
  cancelled,
}

/// 更新失败的分类，用于三语错误提示；[AppUpdateState.detail] 保留诊断信息。
enum AppUpdateFailure {
  unsupported,
  missingAsset,
  network,
  server,
  checksum,
  storage,
  permission,
  signatureMismatch,
  packageMismatch,
  notNewer,
  installerUnavailable,

  /// Windows：发布元数据缺少可用的 SHA-256 摘要，无法确认安装包完整性。
  missingDigest,

  /// Windows：安装器地址不是本仓库官方 GitHub Release 的 HTTPS 资产。
  untrustedSource,

  /// Windows：安装包 Authenticode 签名无效、不受信任或验签不可用。
  untrustedSignature,
  unknown,
}

/// 当前应用内更新状态（不可变快照）。
@immutable
class AppUpdateState {
  const AppUpdateState({
    this.phase = AppUpdatePhase.idle,
    this.receivedBytes = 0,
    this.totalBytes = 0,
    this.failure,
    this.detail = '',
  });

  final AppUpdatePhase phase;
  final int receivedBytes;

  /// 响应头给出的总字节数；服务端未提供时为 0（进度条呈不确定态）。
  final int totalBytes;
  final AppUpdateFailure? failure;
  final String detail;

  /// 0.0–1.0；总长度未知时返回 null。
  double? get progress {
    if (totalBytes <= 0) {
      return null;
    }
    return (receivedBytes / totalBytes).clamp(0.0, 1.0);
  }

  int get percent => ((progress ?? 0) * 100).round();

  bool get isDownloading => phase == AppUpdatePhase.downloading;
  bool get isBusy =>
      phase == AppUpdatePhase.downloading ||
      phase == AppUpdatePhase.verifying ||
      phase == AppUpdatePhase.installing;
}

/// 原生安装结果：成功表示已调起系统安装界面，并不代表用户已完成安装。
@immutable
class ApkInstallResult {
  const ApkInstallResult({
    required this.ok,
    required this.code,
    required this.message,
  });

  final bool ok;
  final String code;
  final String message;
}

/// Android 原生安装桥。抽成接口便于在单元/组件测试里注入 Fake。
abstract interface class ApkInstallBridge {
  /// Android 8+ 是否已允许本应用安装未知来源应用；更低版本恒为 true。
  Future<bool> canRequestPackageInstalls();

  /// 打开系统的「安装未知应用 → 旅语」授权页。
  Future<bool> openInstallPermissionSettings();

  /// 校验 APK 包名、版本、签名证书与当前安装一致且版本更高，然后用
  /// FileProvider 授权并调起系统安装界面。
  Future<ApkInstallResult> verifyAndInstall({
    required String apkPath,
    required String expectedVersionName,
  });
}

/// 生产实现：与 [MainActivity] 中的 `my.lvyu/updater` MethodChannel 通信。
class MethodChannelApkInstallBridge implements ApkInstallBridge {
  const MethodChannelApkInstallBridge({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel('my.lvyu/updater');

  final MethodChannel _channel;

  @override
  Future<bool> canRequestPackageInstalls() async {
    final bool? result =
        await _channel.invokeMethod<bool>('canRequestPackageInstalls');
    return result ?? false;
  }

  @override
  Future<bool> openInstallPermissionSettings() async {
    final bool? result =
        await _channel.invokeMethod<bool>('openInstallPermissionSettings');
    return result ?? false;
  }

  @override
  Future<ApkInstallResult> verifyAndInstall({
    required String apkPath,
    required String expectedVersionName,
  }) async {
    final Object? raw = await _channel.invokeMethod<Object?>(
      'verifyAndInstall',
      <String, Object>{
        'apkPath': apkPath,
        'expectedVersionName': expectedVersionName,
      },
    );
    if (raw is Map) {
      final Map<Object?, Object?> map = raw;
      return ApkInstallResult(
        ok: map['ok'] == true,
        code: map['code'] is String ? map['code']! as String : 'unknown',
        message: map['message'] is String ? map['message']! as String : '',
      );
    }
    return const ApkInstallResult(
      ok: false,
      code: 'unknown',
      message: 'invalid native response',
    );
  }
}

class _UpdateCancelled implements Exception {
  const _UpdateCancelled();
}

class _UpdateFailure implements Exception {
  const _UpdateFailure(this.failure, this.message);

  final AppUpdateFailure failure;
  final String message;
}

class _CancelToken {
  bool isCancelled = false;
  void Function()? onCancel;
  final Completer<void> done = Completer<void>();

  void cancel() {
    if (isCancelled) {
      return;
    }
    isCancelled = true;
    final void Function()? callback = onCancel;
    onCancel = null;
    callback?.call();
  }
}

class _DigestSink implements Sink<Digest> {
  Digest? value;

  @override
  void add(Digest data) {
    value = data;
  }

  @override
  void close() {}
}

/// 应用内更新控制器：流式下载安装包到临时目录、汇报进度、校验摘要，
/// 再交给对应平台的安装桥。
///
/// - Android：下载 APK，由 [ApkInstallBridge] 校验签名/包名并调起系统安装器。
/// - Windows：下载官方版本化 `lvyu-windows-setup-<version>.exe`，由 [WindowsInstallerBridge]
///   校验摘要与 Authenticode/可信来源后启动 Inno Setup 安装器。
/// - 其它平台 [supportsInAppInstall] 为 false，更新弹窗仍走浏览器下载。
class AppUpdateController extends ChangeNotifier {
  AppUpdateController({
    http.Client? client,
    ApkInstallBridge? bridge,
    WindowsInstallerBridge? windowsBridge,
    UpdatePlatform? platform,
    Future<Directory> Function()? temporaryDirectory,
  })  : _client = client ?? createUpdateHttpClient(),
        _ownsClient = client == null,
        _bridge = bridge ?? const MethodChannelApkInstallBridge(),
        _windowsBridge = windowsBridge ?? WindowsAuthenticodeInstallerBridge(),
        _platform = platform ?? detectUpdatePlatform(),
        _temporaryDirectory = temporaryDirectory ?? getTemporaryDirectory;

  final http.Client _client;
  final bool _ownsClient;
  final ApkInstallBridge _bridge;
  final WindowsInstallerBridge _windowsBridge;
  final UpdatePlatform _platform;
  final Future<Directory> Function() _temporaryDirectory;

  AppUpdateState _state = const AppUpdateState();
  _CancelToken? _token;
  String? _pendingApkPath;
  String? _pendingInstallerPath;
  String _pendingVersionName = '';
  String _pendingSha256 = '';
  String _pendingSourceUrl = '';
  bool _disposed = false;
  int _lifecycle = 0;
  static int _attemptSerial = 0;

  AppUpdateState get state => _state;

  bool get supportsInAppInstall =>
      _platform == UpdatePlatform.android ||
      _platform == UpdatePlatform.windows;

  bool get hasPendingInstall =>
      _pendingApkPath != null || _pendingInstallerPath != null;

  /// 当前仍由这次下载持有写入权：未被取消、未被新任务替换、控制器未销毁。
  bool _isCurrent(_CancelToken token) =>
      !_disposed && !token.isCancelled && identical(_token, token);

  void _emit(AppUpdateState next) {
    if (_disposed) {
      return;
    }
    _state = next;
    notifyListeners();
  }

  AppUpdateState _copy({
    required AppUpdatePhase phase,
    AppUpdateFailure? failure,
    String detail = '',
  }) {
    return AppUpdateState(
      phase: phase,
      receivedBytes: _state.receivedBytes,
      totalBytes: _state.totalBytes,
      failure: failure,
      detail: detail,
    );
  }

  void _fail(AppUpdateFailure failure, [String detail = '']) {
    _emit(
        _copy(phase: AppUpdatePhase.failed, failure: failure, detail: detail));
  }

  /// 下载当前 Release 的平台安装包并直接调起安装（Android 无权限时先引导授权）。
  Future<void> downloadAndInstall(ReleaseInfo info) async {
    if (!supportsInAppInstall) {
      _fail(AppUpdateFailure.unsupported, 'platform=$_platform');
      return;
    }
    if (_state.isBusy) {
      return;
    }
    final bool windows = _platform == UpdatePlatform.windows;
    final String? url = windows
        ? info.windowsInstallerUrl
        : info.downloadFor(UpdatePlatform.android);
    if (url == null) {
      _fail(AppUpdateFailure.missingAsset, 'release=${info.tag}');
      return;
    }
    if (windows) {
      // Windows 没有系统级包名/签名锚点可比对：启动前必须同时具备官方 Release
      // 来源与可信摘要，缺一不可；不满足时连下载都不开始。
      if (!isTrustedWindowsInstallerUrl(url)) {
        _fail(
            AppUpdateFailure.untrustedSource, 'untrusted installer url: $url');
        return;
      }
      final String? digest = info.sha256ForUrl(url);
      if (!isSha256Hex(digest)) {
        _fail(
          AppUpdateFailure.missingDigest,
          'release=${info.tag} has no valid sha256 digest for '
          '${info.windowsInstallerAssetName}',
        );
        return;
      }
      _pendingSha256 = digest!;
      _pendingSourceUrl = url;
    }

    _token?.cancel();
    final _CancelToken token = _CancelToken();
    _token = token;
    _lifecycle++;
    _pendingApkPath = null;
    _pendingInstallerPath = null;
    _pendingVersionName = info.version;
    _emit(const AppUpdateState(phase: AppUpdatePhase.downloading));

    Directory updatesDir;
    try {
      final Directory temp = await _temporaryDirectory();
      updatesDir = Directory(
        '${temp.path}${Platform.pathSeparator}updates',
      );
      await updatesDir.create(recursive: true);
      // 缓存目录只保留本次更新：清掉上次残留的安装包/.part，避免多版本占空间。
      // 本次尝试使用独立的 .part 文件名，清理旧文件失败不会挡住新下载。
      final String artifactExtension = windows ? '.exe' : '.apk';
      try {
        await for (final FileSystemEntity entity in updatesDir.list()) {
          if (entity is File &&
              (entity.path.endsWith(artifactExtension) ||
                  entity.path.endsWith('.part'))) {
            await _deleteQuietly(entity);
          }
        }
      } on Object {
        // 清理旧缓存失败不影响本次下载；旧任务只清理自己的独立 .part。
      }
    } on Object catch (e) {
      _fail(AppUpdateFailure.storage, '$e');
      return;
    }

    final String safeVersion =
        info.version.replaceAll(RegExp(r'[^0-9A-Za-z._-]'), '_');
    final File target = windows
        ? File(
            '${updatesDir.path}${Platform.pathSeparator}'
            '${info.windowsInstallerAssetName}',
          )
        : File(
            '${updatesDir.path}${Platform.pathSeparator}lvyu-$safeVersion.apk',
          );
    // 每次尝试独立的临时文件名：旧任务取消后的迟到清理只会删除自己的 .part，
    // 不会误删/写乱立刻重试的新任务正在写入的文件（同一版本重试也互不干扰）。
    final String attemptTag =
        '${DateTime.now().microsecondsSinceEpoch}-${_attemptSerial++}';
    final File part = File('${target.path}.$attemptTag.part');
    IOSink? sink;
    StreamSubscription<List<int>>? subscription;

    try {
      if (await part.exists()) {
        await part.delete();
      }
      if (!_isCurrent(token)) {
        throw const _UpdateCancelled();
      }
      final http.StreamedResponse response;
      try {
        // 显式逐跳跟随 GitHub 302（到 release-assets.githubusercontent.com），
        // 每一跳都带 Accept / 固定 UA / identity，避免依赖平台 HTTP 栈对
        // 跨域重定向的隐式处理。
        response = await sendUpdateDownloadRequest(
          _client,
          url: Uri.parse(url),
          responseTimeout: const Duration(seconds: 30),
        );
      } on TimeoutException catch (e) {
        if (token.isCancelled) {
          throw const _UpdateCancelled();
        }
        throw _UpdateFailure(AppUpdateFailure.network, 'connect timeout: $e');
      } on UpdateDownloadException catch (e) {
        if (token.isCancelled) {
          throw const _UpdateCancelled();
        }
        throw _UpdateFailure(AppUpdateFailure.server, e.message);
      } on IOException catch (e) {
        if (token.isCancelled) {
          throw const _UpdateCancelled();
        }
        throw _UpdateFailure(AppUpdateFailure.network, '$e');
      } on Object catch (e) {
        if (token.isCancelled) {
          throw const _UpdateCancelled();
        }
        throw _UpdateFailure(AppUpdateFailure.network, '$e');
      }
      if (token.isCancelled) {
        unawaited(response.stream.listen((_) {}).cancel());
        throw const _UpdateCancelled();
      }
      if (response.statusCode != HttpStatus.ok) {
        try {
          await response.stream.drain<void>().timeout(
                const Duration(seconds: 5),
              );
        } on Object {
          // 错误响应体不重要，读不掉也不影响失败提示。
        }
        if (!_isCurrent(token)) {
          throw const _UpdateCancelled();
        }
        throw _UpdateFailure(
          AppUpdateFailure.server,
          'HTTP ${response.statusCode} from $url',
        );
      }

      final int expectedTotal = response.contentLength ?? 0;
      final String? expectedSha = info.sha256ForUrl(url);
      _emit(AppUpdateState(
        phase: AppUpdatePhase.downloading,
        receivedBytes: 0,
        totalBytes: expectedTotal > 0 ? expectedTotal : 0,
      ));

      sink = part.openWrite();
      final _DigestSink capture = _DigestSink();
      final ByteConversionSink hasher = sha256.startChunkedConversion(capture);
      int received = 0;

      subscription =
          response.stream.timeout(const Duration(seconds: 45)).listen(
        (List<int> chunk) {
          if (token.isCancelled) {
            return;
          }
          try {
            received += chunk.length;
            if (expectedTotal > 0 && received > expectedTotal) {
              throw const _UpdateFailure(
                AppUpdateFailure.checksum,
                'payload is larger than Content-Length',
              );
            }
            sink!.add(chunk);
            hasher.add(chunk);
            _emit(AppUpdateState(
              phase: AppUpdatePhase.downloading,
              receivedBytes: received,
              totalBytes: expectedTotal > 0 ? expectedTotal : 0,
            ));
          } on Object catch (e) {
            subscription?.cancel();
            _completeStreamError(token, e);
          }
        },
        onError: (Object error, StackTrace stack) {
          _completeStreamError(token, error, stack);
        },
        onDone: () => _completeStream(token),
        cancelOnError: true,
      );
      token.onCancel = () {
        unawaited(subscription?.cancel());
        _completeStream(token);
      };
      await token.done.future;
      token.onCancel = null;

      await sink.flush();
      await sink.close();
      sink = null;
      hasher.close();

      if (!_isCurrent(token)) {
        throw const _UpdateCancelled();
      }
      if (expectedTotal > 0 && received != expectedTotal) {
        throw _UpdateFailure(
          AppUpdateFailure.checksum,
          'size mismatch: got $received, expected $expectedTotal',
        );
      }
      if (received <= 0) {
        throw const _UpdateFailure(AppUpdateFailure.checksum, 'empty payload');
      }
      if (expectedSha != null && expectedSha.isNotEmpty) {
        final String actual = (capture.value ?? sha256.convert(const <int>[]))
            .toString()
            .toLowerCase();
        if (actual != expectedSha.toLowerCase()) {
          throw _UpdateFailure(
            AppUpdateFailure.checksum,
            'sha256 mismatch: got $actual',
          );
        }
      }

      _emit(AppUpdateState(
        phase: AppUpdatePhase.verifying,
        receivedBytes: received,
        totalBytes: expectedTotal > 0 ? expectedTotal : received,
      ));
      if (!_isCurrent(token)) {
        throw const _UpdateCancelled();
      }
      if (await target.exists()) {
        await target.delete();
      }
      if (!_isCurrent(token)) {
        throw const _UpdateCancelled();
      }
      await part.rename(target.path);
      if (!_isCurrent(token)) {
        throw const _UpdateCancelled();
      }
      if (windows) {
        _pendingInstallerPath = target.path;
        await _promptWindowsInstall();
      } else {
        _pendingApkPath = target.path;
        await _promptInstall();
      }
    } on _UpdateCancelled {
      await _closeQuietly(sink);
      await _deleteQuietly(part);
      if (_token == token) {
        _emit(const AppUpdateState(phase: AppUpdatePhase.cancelled));
      }
    } on _UpdateFailure catch (e) {
      await _closeQuietly(sink);
      await _deleteQuietly(part);
      if (_token == token) {
        _fail(e.failure, e.message);
      }
    } on FileSystemException catch (e) {
      await _closeQuietly(sink);
      await _deleteQuietly(part);
      if (_token == token) {
        _fail(AppUpdateFailure.storage, e.message);
      }
    } on TimeoutException catch (e) {
      await _closeQuietly(sink);
      await _deleteQuietly(part);
      if (_token == token) {
        _fail(AppUpdateFailure.network, '$e');
      }
    } on Object catch (e) {
      await _closeQuietly(sink);
      await _deleteQuietly(part);
      if (_token == token) {
        _fail(
          e is IOException
              ? AppUpdateFailure.network
              : AppUpdateFailure.unknown,
          '$e',
        );
      }
    } finally {
      await subscription?.cancel();
      if (_token == token) {
        _token = null;
      }
    }
  }

  void _completeStream(_CancelToken token, [Object? error, StackTrace? stack]) {
    if (!token.done.isCompleted) {
      if (error != null) {
        token.done.completeError(error, stack ?? StackTrace.current);
      } else {
        token.done.complete();
      }
    }
  }

  void _completeStreamError(_CancelToken token, Object error,
      [StackTrace? stack]) {
    _completeStream(token, error, stack);
  }

  Future<void> _closeQuietly(IOSink? sink) async {
    if (sink == null) {
      return;
    }
    try {
      await sink.close();
    } on Object {
      // 清理路径上不再抛出二次异常。
    }
  }

  Future<void> _deleteQuietly(File file) async {
    try {
      if (await file.exists()) {
        await file.delete();
      }
    } on Object {
      // 忽略清理失败；这里只会删除本次尝试独立的 .part 文件。
    }
  }

  /// 用户主动取消下载：关闭流并清理未完成的 .part 文件。
  void cancel() {
    final _CancelToken? token = _token;
    if (token == null || token.isCancelled) {
      return;
    }
    token.cancel();
    if (_state.phase == AppUpdatePhase.downloading) {
      _emit(AppUpdateState(
        phase: AppUpdatePhase.cancelled,
        receivedBytes: _state.receivedBytes,
        totalBytes: _state.totalBytes,
      ));
    }
  }

  Future<void> _promptInstall() async {
    final int lifecycle = _lifecycle;
    final String? path = _pendingApkPath;
    if (path == null) {
      _fail(AppUpdateFailure.unknown, 'no downloaded apk');
      return;
    }
    bool stillCurrent() =>
        !_disposed && _lifecycle == lifecycle && _pendingApkPath == path;
    if (!stillCurrent()) {
      return;
    }
    _emit(_copy(phase: AppUpdatePhase.installing));
    bool allowed;
    try {
      allowed = await _bridge.canRequestPackageInstalls();
    } on Object catch (e) {
      if (stillCurrent()) {
        _fail(AppUpdateFailure.installerUnavailable, '$e');
      }
      return;
    }
    if (!stillCurrent()) {
      return;
    }
    if (!allowed) {
      _emit(_copy(phase: AppUpdatePhase.waitingForPermission));
      try {
        final bool opened = await _bridge.openInstallPermissionSettings();
        if (!opened) {
          if (stillCurrent()) {
            _fail(
              AppUpdateFailure.installerUnavailable,
              'cannot open install permission settings',
            );
          }
        }
      } on Object catch (e) {
        if (stillCurrent()) {
          _fail(AppUpdateFailure.installerUnavailable, '$e');
        }
      }
      return;
    }
    try {
      final ApkInstallResult result = await _bridge.verifyAndInstall(
        apkPath: path,
        expectedVersionName: _pendingVersionName,
      );
      if (!stillCurrent()) {
        return;
      }
      if (result.ok) {
        _emit(_copy(phase: AppUpdatePhase.installPrompted));
      } else {
        _fail(_failureForCode(result.code), result.message);
      }
    } on PlatformException catch (e) {
      if (stillCurrent()) {
        _fail(AppUpdateFailure.installerUnavailable, '${e.code}: ${e.message}');
      }
    } on MissingPluginException catch (e) {
      if (stillCurrent()) {
        _fail(AppUpdateFailure.installerUnavailable, '$e');
      }
    } on Object catch (e) {
      if (stillCurrent()) {
        _fail(AppUpdateFailure.installerUnavailable, '$e');
      }
    }
  }

  /// Windows：把摘要、版本与来源交给安装桥；桥会再次核对文件摘要与
  /// Authenticode/可信来源，然后启动 Inno Setup。启动失败时由这里清理残留。
  Future<void> _promptWindowsInstall() async {
    final int lifecycle = _lifecycle;
    final String? path = _pendingInstallerPath;
    if (path == null) {
      _fail(AppUpdateFailure.unknown, 'no downloaded windows installer');
      return;
    }
    bool stillCurrent() =>
        !_disposed && _lifecycle == lifecycle && _pendingInstallerPath == path;
    if (!stillCurrent()) {
      return;
    }
    _emit(_copy(phase: AppUpdatePhase.installing));
    final WindowsInstallerRequest request = WindowsInstallerRequest(
      installerPath: path,
      expectedVersion: _pendingVersionName,
      expectedSha256: _pendingSha256,
      sourceUrl: _pendingSourceUrl,
    );
    try {
      final WindowsInstallResult result =
          await _windowsBridge.verifyAndLaunch(request);
      if (!stillCurrent()) {
        return;
      }
      if (result.ok) {
        _emit(_copy(phase: AppUpdatePhase.installPrompted));
        return;
      }
      _pendingInstallerPath = null;
      _pendingSha256 = '';
      _pendingSourceUrl = '';
      await _deleteQuietly(File(path));
      _fail(_failureForWindowsCode(result.code), result.message);
    } on Object catch (e) {
      if (!stillCurrent()) {
        return;
      }
      _pendingInstallerPath = null;
      _pendingSha256 = '';
      _pendingSourceUrl = '';
      await _deleteQuietly(File(path));
      _fail(AppUpdateFailure.installerUnavailable, '$e');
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

  /// 重试调起安装：Android 等待权限时若仍未授权会再次打开系统设置；
  /// Windows 重新启动仍保留在临时目录且已通过校验的安装器。
  Future<void> retryInstall() async {
    if (!hasPendingInstall || _state.isBusy) {
      return;
    }
    if (_platform == UpdatePlatform.windows) {
      await _promptWindowsInstall();
    } else {
      await _promptInstall();
    }
  }

  /// 应用从系统授权页/安装界面回到前台时调用；已授权则自动继续安装。
  Future<void> onAppResumed() async {
    if (_state.phase != AppUpdatePhase.waitingForPermission ||
        _pendingApkPath == null) {
      return;
    }
    bool allowed;
    try {
      allowed = await _bridge.canRequestPackageInstalls();
    } on Object {
      return;
    }
    if (allowed && !_disposed) {
      await _promptInstall();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _lifecycle++;
    _token?.cancel();
    _token = null;
    _pendingApkPath = null;
    _pendingInstallerPath = null;
    _pendingSha256 = '';
    _pendingSourceUrl = '';
    if (_ownsClient) {
      _client.close();
    }
    super.dispose();
  }
}
