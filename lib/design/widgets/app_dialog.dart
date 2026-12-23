import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../app_density.dart';
import '../tokens.dart';

enum AppDialogTone { neutral, primary, danger }

/// 统一的应用内对话框。用 showGeneralDialog 自己做淡入+缩放，
/// 比默认 Dialog 更有「卡片落下」的质感，且完全受 tokens 控制。
class AppDialog extends StatelessWidget {
  const AppDialog({
    super.key,
    required this.title,
    this.message,
    this.confirmLabel,
    this.cancelLabel,
    this.icon,
    this.tone = AppDialogTone.neutral,
  });

  final String title;
  final String? message;
  final String? confirmLabel;
  final String? cancelLabel;
  final IconData? icon;
  final AppDialogTone tone;

  /// 返回 true 表示用户确认。
  static Future<bool> show(
    BuildContext context, {
    required String title,
    String? message,
    String? confirmLabel,
    String? cancelLabel,
    IconData? icon,
    AppDialogTone tone = AppDialogTone.neutral,
  }) async {
    final bool? result = await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: title,
      barrierColor: const Color(0x66000000),
      transitionDuration: AppMotion.base,
      pageBuilder:
          (BuildContext ctx, Animation<double> a1, Animation<double> a2) {
        return AppDialog(
          title: title,
          message: message,
          confirmLabel: confirmLabel,
          cancelLabel: cancelLabel,
          icon: icon,
          tone: tone,
        );
      },
      transitionBuilder: (
        BuildContext ctx,
        Animation<double> animation,
        Animation<double> secondary,
        Widget child,
      ) {
        final CurvedAnimation curved = CurvedAnimation(
          parent: animation,
          curve: AppMotion.enter,
          reverseCurve: AppMotion.exit,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.96, end: 1).animate(curved),
            child: child,
          ),
        );
      },
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AppDensity density = AppDensity.of(context);
    final String resolvedConfirm =
        confirmLabel ?? context.localized('好的', 'OK', 'OK');

    Color accentColor;
    switch (tone) {
      case AppDialogTone.primary:
        accentColor = p.primary;
        break;
      case AppDialogTone.danger:
        accentColor = p.danger;
        break;
      case AppDialogTone.neutral:
        accentColor = p.inkSecondary;
        break;
    }

    return AppCompactScope(
      child: Center(
        child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: density.compact ? 20 : AppSpace.x3l,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Material(
            color: Colors.transparent,
            child: Container(
              padding: EdgeInsets.all(density.compact ? 18 : AppSpace.x2l),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(color: p.lineSoft, width: AppStroke.hair),
                boxShadow: AppShadow.of(context, level: 2),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      if (icon != null)
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: fade(accentColor, 0.10),
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                          ),
                          child: Icon(icon, size: 20, color: accentColor),
                        ),
                      if (icon != null) const SizedBox(width: AppSpace.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const SizedBox(height: 4),
                            Text(
                              title,
                              style: context.tt.headlineSmall?.copyWith(
                                color: p.ink,
                              ),
                            ),
                            if (message != null) ...<Widget>[
                              const SizedBox(height: AppSpace.sm),
                              Text(message!, style: context.tt.bodyMedium),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: density.compact ? AppSpace.md : AppSpace.xl),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: <Widget>[
                      if (cancelLabel != null) ...<Widget>[
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(false),
                          style: TextButton.styleFrom(
                            foregroundColor: p.inkSecondary,
                            minimumSize: const Size(0, 44),
                            tapTargetSize: MaterialTapTargetSize.padded,
                            padding: EdgeInsets.symmetric(
                              horizontal: density.compact
                                  ? AppSpace.md
                                  : AppSpace.lg,
                              vertical: density.compact
                                  ? AppSpace.sm
                                  : AppSpace.md,
                            ),
                          ),
                          child: Text(cancelLabel!),
                        ),
                        SizedBox(width: density.compact ? AppSpace.xs : AppSpace.sm),
                      ],
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        style: TextButton.styleFrom(
                          foregroundColor: tone == AppDialogTone.danger
                              ? p.danger
                              : p.primary,
                          minimumSize: const Size(0, 44),
                          tapTargetSize: MaterialTapTargetSize.padded,
                          padding: EdgeInsets.symmetric(
                            horizontal: density.compact
                                ? AppSpace.md
                                : AppSpace.lg,
                            vertical: density.compact
                                ? AppSpace.sm
                                : AppSpace.md,
                          ),
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                        ),
                        child: Text(resolvedConfirm),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }
}

/// 轻量提示条（替代 SnackBar 的默认外观）。
void showAppToast(BuildContext context, String message) {
  final AppPalette p = context.palette;
  ScaffoldMessenger.of(context).hideCurrentSnackBar();
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: p.isDark ? p.surfaceRaised : p.ink,
      elevation: 0,
      duration: const Duration(milliseconds: 2200),
      margin: const EdgeInsets.fromLTRB(
        AppSpace.xl,
        0,
        AppSpace.xl,
        AppSpace.xl,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      content: Text(
        message,
        style: TextStyle(
          fontSize: 14.5,
          height: 1.4,
          letterSpacing: 0.3,
          color: p.isDark ? p.ink : p.inkInverse,
        ),
      ),
    ),
  );
}
