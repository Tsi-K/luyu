import 'dart:async';

import 'package:flutter/material.dart';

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

/// 全应用浮层：底部导航上方（窄屏）/ 底部居中（宽屏）的后台更新胶囊。
/// 不改动主框架布局，不遮挡底部阿游浮标与侧栏小字，并且只在有活动任务时出现。
class UpdateStatusOverlay extends StatelessWidget {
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

  @override
  Widget build(BuildContext context) {
    final bool wide =
        MediaQuery.sizeOf(context).width >= AppLayout.sidebarBreakpoint;
    return Stack(
      children: <Widget>[
        Positioned.fill(child: child),
        Positioned(
          left: AppSpace.lg,
          // 窄屏右侧为阿游浮标留出 76px，避免更新胶囊遮住它。
          right: wide ? AppSpace.lg : 92,
          bottom: wide ? AppSpace.lg + 4 : 82,
          child: IgnorePointer(
            ignoring: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 540),
                child: AnimatedBuilder(
                  animation: manager,
                  builder: (BuildContext context, Widget? _) {
                    final BackgroundUpdateState state = manager.state;
                    if (!state.isActive) {
                      return const SizedBox.shrink();
                    }
                    return _UpdateStatusPill(
                      manager: manager,
                      navigatorKey: navigatorKey,
                      state: state,
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _UpdateStatusPill extends StatelessWidget {
  const _UpdateStatusPill({
    required this.manager,
    required this.navigatorKey,
    required this.state,
  });

  final BackgroundUpdateManager manager;
  final GlobalKey<NavigatorState> navigatorKey;
  final BackgroundUpdateState state;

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
            child: Row(
              children: <Widget>[
                Container(
                  width: 5,
                  height: 68,
                  color: status,
                ),
                const SizedBox(width: AppSpace.md),
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: fade(status, 0.14),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Icon(_phaseIcon(state.phase), size: 20, color: status),
                ),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Semantics(
                        liveRegion:
                            state.phase != BackgroundUpdatePhase.downloading ||
                                state.percent % 10 == 0,
                        child: Text(
                          summary,
                          key: const ValueKey<String>('update.bg.summary'),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: context.tt.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: p.ink,
                            height: 1.4,
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      if (state.phase == BackgroundUpdatePhase.downloading ||
                          state.phase == BackgroundUpdatePhase.paused ||
                          state.phase == BackgroundUpdatePhase.verifying)
                        _MiniProgress(state: state, color: status),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                _PillAction(manager: manager, state: state, status: status),
                const SizedBox(width: AppSpace.sm),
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
