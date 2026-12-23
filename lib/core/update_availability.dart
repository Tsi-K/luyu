import 'package:flutter/widgets.dart';

import 'app_meta.dart';
import 'update_checker.dart';

/// 「我的」顶栏更新图标所反映的版本检查结果。
enum UpdateAvailabilityStatus { idle, checking, upToDate, available, failed }

/// 应用级的新版本检查状态。
///
/// 与负责下载任务的后台更新管理器分开：这里只回答「有没有比当前
/// 构建更新的版本」，供顶栏快捷工具条在无任务时显示一个小圆点与读屏说明；
/// 真正的检查仍由现有 `UpdateDialog` / [UpdateChecker] 完成，本控制器只把结果
/// 记下来并在打开「我的」时预检一次，不接管下载、暂停或恢复。
class UpdateAvailabilityController extends ChangeNotifier {
  UpdateAvailabilityController({UpdateChecker? checker})
      : _checker = checker ?? UpdateChecker();

  final UpdateChecker _checker;
  UpdateAvailabilityStatus _status = UpdateAvailabilityStatus.idle;
  String _latestVersion = '';
  bool _disposed = false;
  Future<void>? _inFlight;

  UpdateAvailabilityStatus get status => _status;
  String get latestVersion => _latestVersion;
  bool get updateAvailable =>
      _status == UpdateAvailabilityStatus.available &&
      _latestVersion.isNotEmpty;

  void _set(UpdateAvailabilityStatus status, [String version = '']) {
    if (_disposed) {
      return;
    }
    if (_status == status && _latestVersion == version) {
      return;
    }
    _status = status;
    _latestVersion = version;
    notifyListeners();
  }

  /// 把一次真实检查结果（例如更新弹窗刚查到的 Release）同步给快捷工具条。
  ///
  /// `info == null` 表示这次没查到（离线/接口失败），不覆盖已知的可用版本；
  /// 否则按版本号比较，只有比当前构建更新才亮起「更新可用」。
  void reportLatest(ReleaseInfo? info) {
    if (info == null) {
      if (_status == UpdateAvailabilityStatus.idle ||
          _status == UpdateAvailabilityStatus.checking) {
        _set(UpdateAvailabilityStatus.failed);
      }
      return;
    }
    if (info.version.isNotEmpty &&
        compareVersions(info.version, AppMeta.version) > 0) {
      _set(UpdateAvailabilityStatus.available, info.version);
    } else {
      _set(UpdateAvailabilityStatus.upToDate);
    }
  }

  /// 还没查过时后台检查一次；正在查或已有结果则直接复用。
  Future<void> ensureChecked() {
    if (_status == UpdateAvailabilityStatus.available ||
        _status == UpdateAvailabilityStatus.upToDate ||
        _status == UpdateAvailabilityStatus.checking) {
      return _inFlight ?? Future<void>.value();
    }
    return _inFlight ??= _runCheck();
  }

  Future<void> _runCheck() async {
    _set(UpdateAvailabilityStatus.checking);
    ReleaseInfo? info;
    try {
      info = await _checker.latest();
    } catch (_) {
      info = null;
    }
    _inFlight = null;
    reportLatest(info);
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// 把 [UpdateAvailabilityController] 注入整棵页面树。
class UpdateAvailabilityScope
    extends InheritedNotifier<UpdateAvailabilityController> {
  const UpdateAvailabilityScope({
    super.key,
    required UpdateAvailabilityController controller,
    required super.child,
  }) : super(notifier: controller);

  static UpdateAvailabilityController? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<UpdateAvailabilityScope>()
        ?.notifier;
  }
}
