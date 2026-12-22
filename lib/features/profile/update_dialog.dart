import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_meta.dart';
import '../../core/app_scope.dart';
import '../../core/app_update_controller.dart';
import '../../core/update_checker.dart';
import '../../design/tokens.dart';
import 'release_notes_view.dart';
import 'whats_new_dialog.dart';

/// 「检查更新」弹窗。
///
/// - Android：检测到新版本后在应用内下载 APK，展示进度与校验状态；下载完成后
///   由原生桥验证签名/包名/版本并调起系统安装。没有「安装未知应用」权限时
///   先引导到系统授权页，回到应用后自动继续。
/// - Windows：同一套进度/取消/校验/失败界面，下载官方 `luyu-windows-setup.exe`，
///   由 [WindowsInstallerBridge] 复核摘要与 Authenticode/可信来源后启动 Inno Setup
///   安装器；只有发布没有固定命名的安装器时才回退到浏览器下载。
/// - 其它平台：保留原有行为（打开 Releases 或下载页）。
class UpdateDialog extends StatefulWidget {
  const UpdateDialog({
    super.key,
    this.checker,
    this.controller,
    this.openUrl,
  });

  /// 测试可注入假的 GitHub 响应。
  final UpdateChecker? checker;

  /// 测试可注入假的下载/安装控制器；Android / Windows 正式运行时自动创建。
  final AppUpdateController? controller;

  /// 测试可注入打开外链的行为。
  final Future<bool> Function(Uri uri)? openUrl;

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog>
    with WidgetsBindingObserver {
  late final UpdateChecker _checker = widget.checker ?? UpdateChecker();
  late final Future<ReleaseInfo?> _future = _checker.latest();
  AppUpdateController? _controller;
  bool _ownsController = false;
  late final Future<bool> Function(Uri) _openUrl =
      widget.openUrl ?? _launchExternally;

  static Future<bool> _launchExternally(Uri uri) {
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.controller != null) {
      _controller = widget.controller;
    } else if (detectUpdatePlatform() == UpdatePlatform.android ||
        detectUpdatePlatform() == UpdatePlatform.windows) {
      _controller = AppUpdateController();
      _ownsController = true;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_ownsController) {
      _controller?.dispose();
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final AppUpdateController? controller = _controller;
      if (controller != null) {
        unawaited(controller.onAppResumed());
      }
    }
  }

  Future<void> _open(String url) async {
    final bool ok = await _openUrl(Uri.parse(url));
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(url)),
      );
    }
  }

  static String _mb(int bytes) {
    if (bytes <= 0) {
      return '0.0';
    }
    return (bytes / (1024 * 1024)).toStringAsFixed(1);
  }

  String _failureText(BuildContext context, AppUpdateFailure? failure) {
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

  String _primaryLabel(BuildContext context, AppUpdateState state) {
    switch (state.phase) {
      case AppUpdatePhase.downloading:
        return context.tn('update.button.downloading', <String, String>{
          'pct': '${state.percent}',
        });
      case AppUpdatePhase.verifying:
        return context.t('update.button.verifying');
      case AppUpdatePhase.installing:
        return context.t('update.button.installing');
      case AppUpdatePhase.waitingForPermission:
        return context.t('update.continueInstall');
      case AppUpdatePhase.installPrompted:
        return context.t('update.installAgain');
      case AppUpdatePhase.idle:
      case AppUpdatePhase.cancelled:
      case AppUpdatePhase.failed:
        return context.t('update.downloadInstall');
    }
  }

  Widget _updateStatus(
    BuildContext context,
    AppUpdateState state,
    AppPalette p,
    UpdatePlatform platform,
  ) {
    switch (state.phase) {
      case AppUpdatePhase.idle:
        return const SizedBox.shrink();
      case AppUpdatePhase.downloading:
        final double? progress = state.progress;
        final String label = progress == null
            ? context.tn('update.downloadingUnknown', <String, String>{
                'received': _mb(state.receivedBytes),
              })
            : context.tn('update.downloading', <String, String>{
                'pct': '${state.percent}',
                'received': _mb(state.receivedBytes),
                'total': _mb(state.totalBytes),
              });
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                key: const Key('update.progress'),
                value: progress,
                minHeight: 6,
                backgroundColor: p.surfaceMuted,
                valueColor: AlwaysStoppedAnimation<Color>(p.primary),
              ),
            ),
            const SizedBox(height: AppSpace.sm),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    label,
                    key: const Key('update.status'),
                    style: context.tt.bodySmall?.copyWith(
                      color: p.inkSecondary,
                    ),
                  ),
                ),
                TextButton(
                  key: const Key('update.cancelDownload'),
                  onPressed: () => _controller?.cancel(),
                  child: Text(context.t('update.cancelDownload')),
                ),
              ],
            ),
          ],
        );
      case AppUpdatePhase.verifying:
      case AppUpdatePhase.installing:
        return Row(
          children: <Widget>[
            SizedBox(
              width: 15,
              height: 15,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: p.primary,
              ),
            ),
            const SizedBox(width: AppSpace.sm),
            Expanded(
              child: Text(
                context.t(state.phase == AppUpdatePhase.verifying
                    ? 'update.verifying'
                    : 'update.installing'),
                key: const Key('update.status'),
                style: context.tt.bodySmall?.copyWith(color: p.inkSecondary),
              ),
            ),
          ],
        );
      case AppUpdatePhase.waitingForPermission:
        return _StatusNote(
          icon: Icons.security_update_warning_rounded,
          color: p.primary,
          text: context.t('update.permissionHint'),
          textKey: const Key('update.status'),
        );
      case AppUpdatePhase.installPrompted:
        return _StatusNote(
          icon: Icons.check_circle_rounded,
          color: p.success,
          text: context.t(platform == UpdatePlatform.windows
              ? 'update.installPromptedWindows'
              : 'update.installPrompted'),
          textKey: const Key('update.status'),
        );
      case AppUpdatePhase.cancelled:
        return _StatusNote(
          icon: Icons.cancel_outlined,
          color: p.inkMuted,
          text: context.t('update.cancelled'),
          textKey: const Key('update.status'),
        );
      case AppUpdatePhase.failed:
        return _StatusNote(
          icon: Icons.error_outline_rounded,
          color: p.danger,
          text: _failureText(context, state.failure),
          textKey: const Key('update.status'),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final UpdatePlatform platform = detectUpdatePlatform();
    return FutureBuilder<ReleaseInfo?>(
      future: _future,
      builder: (BuildContext context, AsyncSnapshot<ReleaseInfo?> snap) {
        final ReleaseInfo? info = snap.data;
        final bool newer =
            info != null && compareVersions(info.version, AppMeta.version) > 0;
        final String? download = info?.downloadFor(platform);
        final bool hasInAppAsset = platform == UpdatePlatform.android
            ? download != null
            : platform == UpdatePlatform.windows &&
                info?.windowsInstallerUrl != null;
        final bool canInApp = _controller != null && newer && hasInAppAsset;

        Widget content;
        if (snap.connectionState == ConnectionState.waiting) {
          content = const SizedBox(
            height: 72,
            child: Center(child: CircularProgressIndicator()),
          );
        } else if (info == null) {
          content = Text(
            context.t('update.unreachable'),
            style: context.tt.bodyMedium?.copyWith(color: p.inkSecondary),
          );
        } else {
          content = Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                '${context.t('update.current')} v${AppMeta.version}',
                style: context.tt.bodySmall?.copyWith(color: p.inkMuted),
              ),
              const SizedBox(height: 6),
              Text(
                newer
                    ? '${context.t('update.latest')} v${info.version}'
                    : context.t('update.upToDate'),
                style: context.tt.titleSmall,
              ),
              if (info.notes.trim().isNotEmpty) ...<Widget>[
                const SizedBox(height: AppSpace.sm),
                ReleaseNotesView(
                  notes: info.notes.trim(),
                  initialLanguage: context.language,
                  onOpenUrl: (String url) => unawaited(_open(url)),
                  maxHeight: (MediaQuery.sizeOf(context).height * 0.4)
                      .clamp(180.0, 320.0)
                      .toDouble(),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    key: const ValueKey<String>('update.viewFullNotes'),
                    onPressed: () {
                      showDialog<void>(
                        context: context,
                        builder: (BuildContext ctx) => WhatsNewDialog(
                          initialNotes: info.notes.trim(),
                          displayVersion: info.version,
                          openUrl: widget.openUrl,
                        ),
                      );
                    },
                    icon: const Icon(Icons.open_in_full_rounded, size: 15),
                    label: Text(context.t('update.whatsNewLink')),
                  ),
                ),
              ],
              if (newer && download == null) ...<Widget>[
                const SizedBox(height: AppSpace.sm),
                Text(
                  context.t(platform == UpdatePlatform.android
                      ? 'update.noAssetHint'
                      : 'update.webHint'),
                  style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
                ),
              ],
              if (canInApp)
                AnimatedBuilder(
                  animation: _controller!,
                  builder: (BuildContext context, Widget? _) {
                    final Widget status = _updateStatus(
                      context,
                      _controller!.state,
                      p,
                      platform,
                    );
                    if (_controller!.state.phase == AppUpdatePhase.idle) {
                      return const SizedBox.shrink();
                    }
                    return Padding(
                      padding: const EdgeInsets.only(top: AppSpace.md),
                      child: status,
                    );
                  },
                ),
            ],
          );
        }

        final Widget primaryAction;
        if (canInApp) {
          primaryAction = AnimatedBuilder(
            animation: _controller!,
            builder: (BuildContext context, Widget? _) {
              final AppUpdateState state = _controller!.state;
              final VoidCallback? onPressed = state.isBusy
                  ? null
                  : () {
                      if (state.phase == AppUpdatePhase.waitingForPermission ||
                          state.phase == AppUpdatePhase.installPrompted) {
                        unawaited(_controller!.retryInstall());
                      } else {
                        unawaited(_controller!.downloadAndInstall(info));
                      }
                    };
              return FilledButton(
                key: const Key('update.primaryAction'),
                onPressed: onPressed,
                child: Text(_primaryLabel(context, state)),
              );
            },
          );
        } else {
          primaryAction = FilledButton(
            key: const Key('update.primaryAction'),
            onPressed: newer && download != null ? () => _open(download) : null,
            child: Text(context.t('update.download')),
          );
        }

        return AlertDialog(
          scrollable: true,
          title: Text(context.t('update.title')),
          content: content,
          actions: <Widget>[
            TextButton(
              key: const Key('update.openReleases'),
              onPressed: () => _open(AppMeta.releasesUrl),
              child: Text(context.t('update.openReleases')),
            ),
            primaryAction,
          ],
        );
      },
    );
  }
}

class _StatusNote extends StatelessWidget {
  const _StatusNote({
    required this.icon,
    required this.color,
    required this.text,
    required this.textKey,
  });

  final IconData icon;
  final Color color;
  final String text;
  final Key textKey;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, size: 17, color: color),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            key: textKey,
            style: context.tt.bodySmall?.copyWith(
              color: color == context.palette.danger
                  ? context.palette.danger
                  : context.palette.inkSecondary,
              height: 1.55,
            ),
          ),
        ),
      ],
    );
  }
}
