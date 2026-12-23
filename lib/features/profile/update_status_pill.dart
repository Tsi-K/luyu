import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/app_scope.dart';
import '../../core/app_update_controller.dart';
import '../../core/background_update_manager.dart';
import '../../design/tokens.dart';
import '../../design/travel_motifs.dart';

/// 更新失败分类的三语说明，供更新弹窗与后台任务胶囊共用。
String backgroundUpdateFailureText(
    BuildContext context, AppUpdateFailure? failure) {
  switch (failure) {
    case AppUpdateFailure.unsupported:
      return context.t('update.failure.unsupported');
    case AppUpdateFailure.missingAsset:
      return context.t('update.failure.missingAsset');
    case AppUpdateFailure.network:
      return context.t('update.failure.network');
    case AppUpdateFailure.server:
      return context.t('update.failure.server');
    case AppUpdateFailure.checksum:
      return context.t('update.failure.checksum');
    case AppUpdateFailure.storage:
      return context.t('update.failure.storage');
    case AppUpdateFailure.permission:
      return context.t('update.failure.permission');
    case AppUpdateFailure.signatureMismatch:
      return context.t('update.failure.signature');
    case AppUpdateFailure.untrustedSignature:
      return context.t('update.failure.untrustedSignature');
    case AppUpdateFailure.missingDigest:
      return context.t('update.failure.missingDigest');
    case AppUpdateFailure.untrustedSource:
      return context.t('update.failure.untrustedSource');
    case AppUpdateFailure.packageMismatch:
      return context.t('update.failure.package');
    case AppUpdateFailure.notNewer:
      return context.t('update.failure.notNewer');
    case AppUpdateFailure.installerUnavailable:
      return context.t('update.failure.installer');
    case AppUpdateFailure.unknown:
    case null:
      return context.t('update.failure.unknown');
  }
}

String updateMegabytes(int bytes) {
  if (bytes <= 0) {
    return '0.0';
  }
  return (bytes / (1024 * 1024)).toStringAsFixed(1);
}

String backgroundUpdateSummary(
  BuildContext context,
  BackgroundUpdateState state,
) {
  final String version = state.version.isEmpty ? '' : state.version;
  switch (state.phase) {
    case BackgroundUpdatePhase.downloading:
      final double? progress = state.progress;
      if (progress == null) {
        return context.tn('update.bg.downloadingUnknown', <String, String>{
          'version': version,
          'received': updateMegabytes(state.receivedBytes),
        });
      }
      return context.tn('update.bg.downloading', <String, String>{
        'version': version,
        'pct': '${state.percent}',
      });
    case BackgroundUpdatePhase.paused:
      if (state.detail == 'restored-after-restart') {
        return context.t('update.bg.restored');
      }
      if (state.detail == 'restored-needs-restart') {
        return context.t('update.bg.needsRestart');
      }
      return context.tn('update.bg.paused', <String, String>{
        'version': version,
        'pct': '${state.percent}',
      });
    case BackgroundUpdatePhase.verifying:
      return context.t('update.bg.verifying');
    case BackgroundUpdatePhase.ready:
      return context.tn('update.bg.ready', <String, String>{
        'version': version,
      });
    case BackgroundUpdatePhase.installing:
      return context.t('update.button.installing');
    case BackgroundUpdatePhase.waitingForPermission:
      return context.t('update.permissionHint');
    case BackgroundUpdatePhase.installPrompted:
      return context.t('update.bg.installedPrompt');
    case BackgroundUpdatePhase.failed:
      return '${context.t('update.bg.failed')} ${backgroundUpdateFailureText(context, state.failure)}';
    case BackgroundUpdatePhase.cancelled:
      return context.t('update.bg.cancelled');
    case BackgroundUpdatePhase.idle:
      return '';
  }
}

Color _phaseColor(BuildContext context, BackgroundUpdatePhase phase) {
  final AppPalette p = context.palette;
  switch (phase) {
    case BackgroundUpdatePhase.downloading:
    case BackgroundUpdatePhase.verifying:
    case BackgroundUpdatePhase.installing:
      return p.primary;
    case BackgroundUpdatePhase.paused:
    case BackgroundUpdatePhase.waitingForPermission:
      return p.warning;
    case BackgroundUpdatePhase.ready:
    case BackgroundUpdatePhase.installPrompted:
      return p.success;
    case BackgroundUpdatePhase.failed:
      return p.danger;
    case BackgroundUpdatePhase.cancelled:
    case BackgroundUpdatePhase.idle:
      return p.inkMuted;
  }
}

IconData _phaseIcon(BackgroundUpdatePhase phase) {
  switch (phase) {
    case BackgroundUpdatePhase.downloading:
      return Icons.downloading_rounded;
    case BackgroundUpdatePhase.paused:
      return Icons.pause_circle_outline_rounded;
    case BackgroundUpdatePhase.verifying:
      return Icons.verified_user_outlined;
    case BackgroundUpdatePhase.ready:
      return Icons.check_circle_rounded;
    case BackgroundUpdatePhase.installing:
      return Icons.settings_rounded;
    case BackgroundUpdatePhase.waitingForPermission:
      return Icons.security_update_warning_rounded;
    case BackgroundUpdatePhase.installPrompted:
      return Icons.task_alt_rounded;
    case BackgroundUpdatePhase.failed:
      return Icons.error_outline_rounded;
    case BackgroundUpdatePhase.cancelled:
      return Icons.cancel_outlined;
    case BackgroundUpdatePhase.idle:
      return Icons.system_update_alt_rounded;
  }
}

/// 让其他界面（例如「我的」顶栏更新图标）请求重新显示并展开更新浮窗。
///
/// 浮窗本身只在 [UpdateStatusOverlay] 里；下载任务仍完全由
/// [BackgroundUpdateManager] 持有。这里只发一个「请恢复浮窗」的信号，
/// 不会开始、暂停、重试或取消下载。
abstract final class UpdateOverlayController {
  static final ValueNotifier<int> _restoreRequests = ValueNotifier<int>(0);

  static void restore() {
    _restoreRequests.value++;
  }

  static void addRestoreListener(VoidCallback listener) {
    _restoreRequests.addListener(listener);
  }

  static void removeRestoreListener(VoidCallback listener) {
    _restoreRequests.removeListener(listener);
  }
}

/// 全应用浮层：后台更新浮窗。
///
/// - 默认停在底部导航上方（窄屏让出阿游位置）/ 底部居中（宽屏）；
/// - 可拖动到安全区内任意位置，归一化坐标写入本机偏好；
/// - 闲置后自动收成带进度环的小状态，点击 / 悬停 / 阶段变化时重新展开；
/// - 「关闭」只隐藏浮窗，下载任务仍由 [BackgroundUpdateManager] 继续，
///   并在右下角保留带进度的恢复入口。
class UpdateStatusOverlay extends StatefulWidget {
  const UpdateStatusOverlay({
    super.key,
    required this.manager,
    required this.navigatorKey,
    required this.child,
  });

  final BackgroundUpdateManager manager;

  /// 应用根 Navigator：本浮层在 MaterialApp.builder 中，位于 Navigator 之外，
  /// 弹窗必须经根导航器的 Overlay 上下文打开，不能使用本层 context 调 showDialog。
  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;

  /// 闲置多久后自动收起。
  static const Duration idleDelay = Duration(milliseconds: 4500);

  /// 浮窗归一化位置（0~1）的持久化键；值形如 `{"fx":0.5,"fy":0.9}`。
  static const String positionKey = 'lvyu.update.overlay.v1';

  @override
  State<UpdateStatusOverlay> createState() => _UpdateStatusOverlayState();
}

class _UpdateStatusOverlayState extends State<UpdateStatusOverlay> {
  bool _hidden = false;
  bool _expanded = true;
  bool _hovering = false;
  bool _dragging = false;
  Timer? _idleTimer;
  BackgroundUpdatePhase? _lastPhase;
  bool _wasActive = false;
  double? _fx;
  double? _fy;
  Offset _dragStartPx = Offset.zero;
  final GlobalKey _boxKey = GlobalKey();
  final GlobalKey _cardKey = GlobalKey();

  BackgroundUpdateManager get manager => widget.manager;

  @override
  void initState() {
    super.initState();
    final BackgroundUpdateState state = manager.state;
    _lastPhase = state.phase;
    _wasActive = state.isActive;
    manager.addListener(_onManagerChanged);
    UpdateOverlayController.addRestoreListener(_onRestoreRequested);
    unawaited(_loadPosition());
    _scheduleIdle();
  }

  @override
  void didUpdateWidget(covariant UpdateStatusOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.manager, widget.manager)) {
      oldWidget.manager.removeListener(_onManagerChanged);
      widget.manager.addListener(_onManagerChanged);
      _lastPhase = widget.manager.state.phase;
      _wasActive = widget.manager.state.isActive;
      _hidden = false;
      _expanded = true;
      _scheduleIdle();
    }
  }

  @override
  void dispose() {
    _idleTimer?.cancel();
    manager.removeListener(_onManagerChanged);
    UpdateOverlayController.removeRestoreListener(_onRestoreRequested);
    super.dispose();
  }

  Future<void> _loadPosition() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? raw = prefs.getString(UpdateStatusOverlay.positionKey);
      if (raw == null || raw.isEmpty) {
        return;
      }
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return;
      }
      final double? fx = (decoded['fx'] as num?)?.toDouble();
      final double? fy = (decoded['fy'] as num?)?.toDouble();
      if (!mounted || fx == null || fy == null) {
        return;
      }
      setState(() {
        _fx = fx.clamp(0.0, 1.0).toDouble();
        _fy = fy.clamp(0.0, 1.0).toDouble();
      });
    } catch (_) {
      // 存档损坏时回到默认停靠位置，不影响更新任务。
    }
  }

  Future<void> _savePosition() async {
    final double? fx = _fx;
    final double? fy = _fy;
    if (fx == null || fy == null) {
      return;
    }
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        UpdateStatusOverlay.positionKey,
        jsonEncode(<String, double>{'fx': fx, 'fy': fy}),
      );
    } catch (_) {
      // 位置只是体验偏好，写失败不打断下载。
    }
  }

  void _onManagerChanged() {
    if (!mounted) {
      return;
    }
    final BackgroundUpdateState state = manager.state;
    final bool active = state.isActive;
    bool dirty = false;
    if (active && (!_wasActive || _lastPhase != state.phase)) {
      _wasActive = true;
      _lastPhase = state.phase;
      // 阶段变化（开始 / 暂停 / 需要授权 / 就绪 / 失败等）按需展开；
      // 用户点关闭后只更新恢复入口上的进度，不强行弹回。
      if (!_hidden && !_expanded) {
        _expanded = true;
        dirty = true;
      }
    } else if (!active && _wasActive) {
      _wasActive = false;
      _lastPhase = state.phase;
      _hidden = false;
      _expanded = true;
      dirty = true;
    } else {
      _lastPhase = state.phase;
    }
    if (!active) {
      _idleTimer?.cancel();
    } else if (!_hidden) {
      _scheduleIdle();
    }
    if (dirty) {
      setState(() {});
    }
  }

  void _scheduleIdle() {
    _idleTimer?.cancel();
    if (_hidden ||
        !_expanded ||
        _hovering ||
        _dragging ||
        !manager.state.isActive) {
      return;
    }
    _idleTimer = Timer(UpdateStatusOverlay.idleDelay, () {
      if (!mounted || _hidden || !_expanded || _hovering || _dragging) {
        return;
      }
      setState(() => _expanded = false);
    });
  }

  void _expand() {
    _idleTimer?.cancel();
    setState(() {
      _hidden = false;
      _expanded = true;
    });
    _scheduleIdle();
  }

  void _collapse() {
    _idleTimer?.cancel();
    setState(() => _expanded = false);
  }

  void _hide() {
    _idleTimer?.cancel();
    setState(() => _hidden = true);
  }

  void _restore() {
    _idleTimer?.cancel();
    setState(() {
      _hidden = false;
      _expanded = true;
    });
    _scheduleIdle();
  }

  /// 顶栏更新图标被点击：只恢复/展开浮窗，不改变后台任务阶段。
  void _onRestoreRequested() {
    if (!mounted || !manager.state.isActive) {
      return;
    }
    _restore();
  }

  void _onHoverChanged(bool hovering) {
    if (_hovering == hovering) {
      return;
    }
    _hovering = hovering;
    if (hovering) {
      _idleTimer?.cancel();
      if (!_hidden && !_expanded) {
        setState(() => _expanded = true);
      }
    } else {
      _scheduleIdle();
    }
  }

  void _onPanStart(DragStartDetails details) {
    if (_hidden) {
      return;
    }
    final RenderBox? box =
        _boxKey.currentContext?.findRenderObject() as RenderBox?;
    final RenderBox? card =
        _cardKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || card == null || !box.hasSize || !card.hasSize) {
      return;
    }
    final Offset local = box.globalToLocal(card.localToGlobal(Offset.zero));
    final double freeX = box.size.width - card.size.width;
    final double freeY = box.size.height - card.size.height;
    _fx = freeX > 0 ? (local.dx / freeX).clamp(0.0, 1.0).toDouble() : 0.5;
    _fy = freeY > 0 ? (local.dy / freeY).clamp(0.0, 1.0).toDouble() : 0.5;
    _dragStartPx =
        Offset(_fx! * (freeX > 0 ? freeX : 0), _fy! * (freeY > 0 ? freeY : 0));
    _dragging = true;
    _idleTimer?.cancel();
    setState(() {});
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_hidden || !_dragging) {
      return;
    }
    final RenderBox? box =
        _boxKey.currentContext?.findRenderObject() as RenderBox?;
    final RenderBox? card =
        _cardKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || card == null || !box.hasSize || !card.hasSize) {
      return;
    }
    final double freeX =
        (box.size.width - card.size.width).clamp(0.0, double.infinity);
    final double freeY =
        (box.size.height - card.size.height).clamp(0.0, double.infinity);
    _dragStartPx += details.delta;
    setState(() {
      _fx = freeX > 0
          ? (_dragStartPx.dx / freeX).clamp(0.0, 1.0).toDouble()
          : 0.5;
      _fy = freeY > 0
          ? (_dragStartPx.dy / freeY).clamp(0.0, 1.0).toDouble()
          : 0.5;
    });
  }

  void _onPanEnd(DragEndDetails details) {
    if (!_dragging) {
      return;
    }
    _dragging = false;
    unawaited(_savePosition());
    _scheduleIdle();
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: manager,
      builder: (BuildContext context, Widget? _) {
        final BackgroundUpdateState state = manager.state;
        final bool wide =
            MediaQuery.sizeOf(context).width >= AppLayout.sidebarBreakpoint;
        return Stack(
          children: <Widget>[
            Positioned.fill(child: widget.child),
            if (state.isActive)
              Positioned.fill(
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpace.lg),
                    child: SizedBox.expand(
                      key: _boxKey,
                      child: LayoutBuilder(
                        builder: (
                          BuildContext context,
                          BoxConstraints constraints,
                        ) {
                          final bool custom = _fx != null && _fy != null;
                          Widget floating;
                          if (_hidden) {
                            floating = _UpdateRestoreChip(
                              state: state,
                              onRestore: _restore,
                            );
                          } else if (_expanded) {
                            floating = _UpdateStatusPill(
                              manager: manager,
                              navigatorKey: widget.navigatorKey,
                              state: state,
                              onHide: _hide,
                              onCollapse: _collapse,
                            );
                          } else {
                            floating = _UpdateMiniPill(
                              state: state,
                              onExpand: _expand,
                            );
                          }
                          final double maxCardW = wide
                              ? 540
                              : math.max(180.0,
                                  math.min(540.0, constraints.maxWidth - 76));
                          final Widget bounded = ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: maxCardW),
                            child: KeyedSubtree(
                              key: _cardKey,
                              child: floating,
                            ),
                          );
                          // 手势与悬停只覆盖浮窗自身，不能铺满全屏挡住下层弹窗。
                          final Widget interactive = MouseRegion(
                            onEnter: (_) => _onHoverChanged(true),
                            onExit: (_) => _onHoverChanged(false),
                            child: GestureDetector(
                              behavior: HitTestBehavior.translucent,
                              onPanStart: _hidden ? null : _onPanStart,
                              onPanUpdate: _hidden ? null : _onPanUpdate,
                              onPanEnd: _hidden ? null : _onPanEnd,
                              child: bounded,
                            ),
                          );
                          final Widget positioned;
                          if (_hidden || (!custom && !_expanded)) {
                            // 收起后的迷你状态与恢复入口固定在右下角，不挡内容。
                            positioned = Padding(
                              padding: EdgeInsets.only(
                                bottom: wide ? 4 : 66,
                              ),
                              child: Align(
                                alignment: Alignment.bottomRight,
                                child: interactive,
                              ),
                            );
                          } else if (!custom) {
                            // 初始展开位置保持旧版布局：宽屏底部居中，
                            // 窄屏让出右侧阿游与底部导航。
                            positioned = Padding(
                              padding: EdgeInsets.only(
                                right: wide ? 0 : 76,
                                bottom: wide ? 4 : 66,
                              ),
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: interactive,
                              ),
                            );
                          } else {
                            positioned = Align(
                              alignment: Alignment(
                                _fx! * 2 - 1,
                                _fy! * 2 - 1,
                              ),
                              child: interactive,
                            );
                          }
                          return positioned;
                        },
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _UpdateStatusPill extends StatelessWidget {
  const _UpdateStatusPill({
    required this.manager,
    required this.navigatorKey,
    required this.state,
    required this.onHide,
    required this.onCollapse,
  });

  final BackgroundUpdateManager manager;
  final GlobalKey<NavigatorState> navigatorKey;
  final BackgroundUpdateState state;
  final VoidCallback onHide;
  final VoidCallback onCollapse;

  void _openDetails() {
    final NavigatorState? navigator = navigatorKey.currentState;
    final BuildContext? overlayContext = navigator?.overlay?.context;
    if (navigator == null || overlayContext == null) {
      return;
    }
    // Overlay 是根 Navigator 的后代：showDialog 能从它找到 Navigator 并捕获主题。
    unawaited(showDialog<void>(
      context: overlayContext,
      builder: (_) => BackgroundUpdateDialog(manager: manager),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color status = _phaseColor(context, state.phase);
    final String summary = backgroundUpdateSummary(context, state);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool compact = constraints.maxWidth < 300;
        return Semantics(
          container: true,
          label: context.t('update.bg.title'),
          child: Material(
            key: const ValueKey<String>('update.bg.pill'),
            color: p.surfaceRaised,
            elevation: 8,
            shadowColor: fade(p.shadow, 0.30),
            borderRadius: BorderRadius.circular(AppRadius.lg),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: _openDetails,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(color: p.line),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(9, 8, 2, 8),
                  child: Row(
                    children: <Widget>[
                      Container(
                        width: 4,
                        height: 52,
                        decoration: BoxDecoration(
                          color: status,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (!compact) ...<Widget>[
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: fade(status, 0.14),
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                          ),
                          child: Icon(_phaseIcon(state.phase),
                              size: 19, color: status),
                        ),
                        const SizedBox(width: AppSpace.sm),
                      ],
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Semantics(
                              liveRegion: state.phase !=
                                      BackgroundUpdatePhase.downloading ||
                                  state.percent % 10 == 0,
                              child: Text(
                                summary,
                                key:
                                    const ValueKey<String>('update.bg.summary'),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: context.tt.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: p.ink,
                                  height: 1.35,
                                ),
                              ),
                            ),
                            const SizedBox(height: 5),
                            if (state.phase ==
                                    BackgroundUpdatePhase.downloading ||
                                state.phase == BackgroundUpdatePhase.paused ||
                                state.phase == BackgroundUpdatePhase.verifying)
                              _MiniProgress(state: state, color: status),
                          ],
                        ),
                      ),
                      const SizedBox(width: 4),
                      _PillAction(
                          manager: manager, state: state, status: status),
                      IconButton(
                        key: const ValueKey<String>('update.bg.hide'),
                        onPressed: onHide,
                        icon: const Icon(Icons.close_rounded, size: 17),
                        color: p.inkMuted,
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 32,
                          minHeight: 36,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// 自动收起后的迷你状态：只保留阶段图标、进度环与百分比，不遮挡正文。
class _UpdateMiniPill extends StatelessWidget {
  const _UpdateMiniPill({required this.state, required this.onExpand});

  final BackgroundUpdateState state;
  final VoidCallback onExpand;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color status = _phaseColor(context, state.phase);
    final double? progress = state.progress;
    final String label = backgroundUpdateSummary(context, state);
    return Semantics(
      button: true,
      container: true,
      label: '${context.t('update.bg.title')} · $label',
      hint: context.t('update.bg.expandHint'),
      child: Material(
        key: const ValueKey<String>('update.bg.mini'),
        color: p.surfaceRaised,
        elevation: 6,
        shadowColor: fade(p.shadow, 0.28),
        shape: StadiumBorder(
          side: BorderSide(color: p.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onExpand,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 6, 10, 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                SizedBox(
                  width: 32,
                  height: 32,
                  child: Stack(
                    alignment: Alignment.center,
                    children: <Widget>[
                      Positioned.fill(
                        child: CircularProgressIndicator(
                          value: progress,
                          strokeWidth: 3,
                          backgroundColor: fade(status, 0.18),
                          valueColor: AlwaysStoppedAnimation<Color>(status),
                        ),
                      ),
                      Icon(_phaseIcon(state.phase), size: 15, color: status),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                Text(
                  progress != null
                      ? '${state.percent}%'
                      : context.t('update.bg.open'),
                  key: const ValueKey<String>('update.bg.miniProgress'),
                  style: context.tt.labelMedium?.copyWith(
                    color: p.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.keyboard_arrow_up_rounded,
                    size: 17, color: p.inkMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 关闭浮窗后保留在右下角的恢复入口：持续展示阶段图标、进度环与百分比。
class _UpdateRestoreChip extends StatelessWidget {
  const _UpdateRestoreChip({required this.state, required this.onRestore});

  final BackgroundUpdateState state;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color status = _phaseColor(context, state.phase);
    final double? progress = state.progress;
    final String summary = backgroundUpdateSummary(context, state);
    return Semantics(
      button: true,
      container: true,
      label: '${context.t('update.bg.title')} · $summary',
      hint: context.t('update.bg.restoreHint'),
      child: Material(
        key: const ValueKey<String>('update.bg.restore'),
        color: p.surfaceRaised,
        elevation: 6,
        shadowColor: fade(p.shadow, 0.28),
        shape: StadiumBorder(
          side: BorderSide(color: p.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onRestore,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 6, 10, 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                SizedBox(
                  width: 30,
                  height: 30,
                  child: Stack(
                    alignment: Alignment.center,
                    children: <Widget>[
                      Positioned.fill(
                        child: CircularProgressIndicator(
                          value: progress,
                          strokeWidth: 3,
                          backgroundColor: fade(status, 0.18),
                          valueColor: AlwaysStoppedAnimation<Color>(status),
                        ),
                      ),
                      Icon(_phaseIcon(state.phase), size: 14, color: status),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                Text(
                  progress != null
                      ? '${state.percent}%'
                      : context.t('update.bg.open'),
                  key: const ValueKey<String>('update.bg.restoreProgress'),
                  style: context.tt.labelMedium?.copyWith(
                    color: p.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.open_in_full_rounded, size: 13, color: p.inkMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniProgress extends StatelessWidget {
  const _MiniProgress({required this.state, required this.color});

  final BackgroundUpdateState state;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final double? value =
        state.phase == BackgroundUpdatePhase.verifying ? null : state.progress;
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: LinearProgressIndicator(
        key: const ValueKey<String>('update.bg.progress'),
        value: value,
        minHeight: 4,
        backgroundColor: p.surfaceMuted,
        valueColor: AlwaysStoppedAnimation<Color>(color),
      ),
    );
  }
}

class _PillAction extends StatelessWidget {
  const _PillAction({
    required this.manager,
    required this.state,
    required this.status,
  });

  final BackgroundUpdateManager manager;
  final BackgroundUpdateState state;
  final Color status;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    String? label;
    VoidCallback? action;
    bool primary = true;
    switch (state.phase) {
      case BackgroundUpdatePhase.downloading:
        label = context.t('update.bg.pause');
        action = () => unawaited(manager.pause());
      case BackgroundUpdatePhase.paused:
        label = context.t('update.bg.resume');
        action = () => unawaited(manager.resume());
      case BackgroundUpdatePhase.verifying:
      case BackgroundUpdatePhase.installing:
        label = null;
      case BackgroundUpdatePhase.ready:
        label = context.t('update.bg.install');
        action = () => unawaited(manager.install());
      case BackgroundUpdatePhase.waitingForPermission:
        label = context.t('update.bg.authorize');
        action = () => unawaited(manager.install());
      case BackgroundUpdatePhase.installPrompted:
        label = context.t('update.bg.dismiss');
        action = () => unawaited(manager.dismiss());
        primary = false;
      case BackgroundUpdatePhase.failed:
        if (state.assetUrl.isEmpty) {
          // 缺少资产地址时 retry() 无法恢复，改为收起提示，避免出现无响应按钮。
          label = context.t('update.bg.dismiss');
          action = () => unawaited(manager.dismiss());
        } else {
          label = context.t('update.bg.retry');
          action = () => unawaited(manager.retry());
        }
        primary = false;
      case BackgroundUpdatePhase.cancelled:
        label = context.t('update.bg.dismiss');
        action = () => unawaited(manager.dismiss());
        primary = false;
      case BackgroundUpdatePhase.idle:
        label = null;
    }
    if (label == null) {
      return const SizedBox(width: 8);
    }
    return primary
        ? FilledButton(
            key: const ValueKey<String>('update.bg.action'),
            onPressed: action,
            style: FilledButton.styleFrom(
              backgroundColor: status == p.success || status == p.primary
                  ? p.primary
                  : status,
              foregroundColor: p.onPrimary,
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              minimumSize: const Size(0, 36),
            ),
            child: Text(label, maxLines: 1),
          )
        : OutlinedButton(
            key: const ValueKey<String>('update.bg.action'),
            onPressed: action,
            style: OutlinedButton.styleFrom(
              foregroundColor: p.ink,
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              minimumSize: const Size(0, 36),
            ),
            child: Text(label, maxLines: 1),
          );
  }
}

/// 点击胶囊打开的后台任务明细与操作弹窗。
class BackgroundUpdateDialog extends StatelessWidget {
  const BackgroundUpdateDialog({super.key, required this.manager});

  final BackgroundUpdateManager manager;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: manager,
      builder: (BuildContext context, Widget? _) {
        final BackgroundUpdateState state = manager.state;
        final AppPalette p = context.palette;
        final Color status = _phaseColor(context, state.phase);
        final double? progress = state.phase == BackgroundUpdatePhase.verifying
            ? null
            : state.progress;
        final bool canDismiss = !state.isBusy;
        return AlertDialog(
          key: const ValueKey<String>('update.bg.dialog'),
          backgroundColor: p.surface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            side: BorderSide(color: p.lineSoft),
          ),
          titlePadding: const EdgeInsets.fromLTRB(24, 22, 24, 4),
          contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
          title: Row(
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: fade(status, 0.14),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(_phaseIcon(state.phase), size: 21, color: status),
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(context.t('update.bg.title'),
                        style: context.tt.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    if (state.version.isNotEmpty)
                      Text('v${state.version}',
                          style: context.tt.labelSmall
                              ?.copyWith(color: p.inkMuted)),
                  ],
                ),
              ),
            ],
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const NyonyaTileBand(height: 6),
                const SizedBox(height: AppSpace.lg),
                if (state.phase == BackgroundUpdatePhase.downloading ||
                    state.phase == BackgroundUpdatePhase.paused ||
                    state.phase == BackgroundUpdatePhase.verifying ||
                    state.phase == BackgroundUpdatePhase.installing ||
                    state.phase == BackgroundUpdatePhase.ready ||
                    state.phase == BackgroundUpdatePhase.waitingForPermission)
                  LinearProgressIndicator(
                    value: progress,
                    minHeight: 7,
                    borderRadius: BorderRadius.circular(99),
                    backgroundColor: p.surfaceMuted,
                    valueColor: AlwaysStoppedAnimation<Color>(status),
                  ),
                if (state.phase != BackgroundUpdatePhase.installPrompted)
                  const SizedBox(height: AppSpace.md),
                Text(
                  backgroundUpdateSummary(context, state),
                  key: const ValueKey<String>('update.bg.dialogSummary'),
                  style: context.tt.bodyMedium?.copyWith(
                    color: state.phase == BackgroundUpdatePhase.failed
                        ? p.danger
                        : p.ink,
                    height: 1.65,
                  ),
                ),
                if (state.phase == BackgroundUpdatePhase.downloading ||
                    state.phase == BackgroundUpdatePhase.paused) ...<Widget>[
                  const SizedBox(height: AppSpace.sm),
                  Text(
                    '${updateMegabytes(state.receivedBytes)} / '
                    '${state.totalBytes > 0 ? updateMegabytes(state.totalBytes) : '?'} MB',
                    style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
                  ),
                  const SizedBox(height: AppSpace.md),
                  Text(
                    context.t('update.bg.backgroundHint'),
                    style: context.tt.bodySmall?.copyWith(
                      color: p.inkSecondary,
                      height: 1.6,
                    ),
                  ),
                ],
                if (state.phase == BackgroundUpdatePhase.paused ||
                    state.phase == BackgroundUpdatePhase.failed) ...<Widget>[
                  const SizedBox(height: AppSpace.sm),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Icon(Icons.info_outline_rounded,
                          size: 15, color: p.inkMuted),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          context.t('update.bg.progressRules'),
                          style: context.tt.labelSmall
                              ?.copyWith(color: p.inkMuted, height: 1.5),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          actionsPadding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
          actions: _dialogActions(context, manager, state, canDismiss),
        );
      },
    );
  }

  List<Widget> _dialogActions(
    BuildContext context,
    BackgroundUpdateManager manager,
    BackgroundUpdateState state,
    bool canDismiss,
  ) {
    final List<Widget> actions = <Widget>[];
    switch (state.phase) {
      case BackgroundUpdatePhase.downloading:
        actions.add(TextButton(
          key: const ValueKey<String>('update.bg.cancelButton'),
          onPressed: () => unawaited(manager.cancel()),
          child: Text(context.t('update.bg.cancel')),
        ));
        actions.add(FilledButton(
          key: const ValueKey<String>('update.bg.pauseButton'),
          onPressed: () => unawaited(manager.pause()),
          child: Text(context.t('update.bg.pause')),
        ));
      case BackgroundUpdatePhase.paused:
        actions.add(TextButton(
          key: const ValueKey<String>('update.bg.cancelButton'),
          onPressed: () => unawaited(manager.cancel()),
          child: Text(context.t('update.bg.cancel')),
        ));
        actions.add(FilledButton(
          key: const ValueKey<String>('update.bg.resumeButton'),
          onPressed: () => unawaited(manager.resume()),
          child: Text(context.t('update.bg.resume')),
        ));
      case BackgroundUpdatePhase.failed:
        actions.add(TextButton(
          key: const ValueKey<String>('update.bg.dismissButton'),
          onPressed: () {
            unawaited(manager.dismiss());
            Navigator.of(context).maybePop();
          },
          child: Text(context.t('update.bg.dismiss')),
        ));
        actions.add(FilledButton(
          key: const ValueKey<String>('update.bg.retryButton'),
          onPressed: () => unawaited(manager.retry()),
          child: Text(context.t('update.bg.retry')),
        ));
      case BackgroundUpdatePhase.ready:
        actions.add(TextButton(
          key: const ValueKey<String>('update.bg.laterButton'),
          onPressed: () => Navigator.of(context).maybePop(),
          child: Text(context.t('update.bg.later')),
        ));
        actions.add(FilledButton(
          key: const ValueKey<String>('update.bg.installButton'),
          onPressed: () => unawaited(manager.install()),
          child: Text(context.t('update.bg.install')),
        ));
      case BackgroundUpdatePhase.waitingForPermission:
        actions.add(FilledButton(
          key: const ValueKey<String>('update.bg.authorizeButton'),
          onPressed: () => unawaited(manager.install()),
          child: Text(context.t('update.bg.authorize')),
        ));
      case BackgroundUpdatePhase.installPrompted:
        actions.add(FilledButton(
          key: const ValueKey<String>('update.bg.doneButton'),
          onPressed: () {
            unawaited(manager.dismiss());
            Navigator.of(context).maybePop();
          },
          child: Text(context.t('update.bg.dismiss')),
        ));
      case BackgroundUpdatePhase.verifying:
      case BackgroundUpdatePhase.installing:
        actions.add(Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(mainAxisSize: MainAxisSize.min, children: <Widget>[
            const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 8),
            Text(context.t('update.bg.verifying')),
          ]),
        ));
      case BackgroundUpdatePhase.cancelled:
        actions.add(FilledButton(
          key: const ValueKey<String>('update.bg.doneButton'),
          onPressed: () {
            unawaited(manager.dismiss());
            Navigator.of(context).maybePop();
          },
          child: Text(context.t('update.bg.dismiss')),
        ));
      case BackgroundUpdatePhase.idle:
        actions.add(FilledButton(
          onPressed: () => Navigator.of(context).maybePop(),
          child: Text(context.t('update.bg.dismiss')),
        ));
    }
    return actions;
  }
}
