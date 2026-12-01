import 'package:flutter/material.dart';

import '../../core/app_language.dart';
import '../../core/app_scope.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_button.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_chrome.dart';
import '../../design/widgets/app_dialog.dart';
import '../../design/widgets/app_frame.dart';
import '../../design/widgets/app_tag.dart';
import '../../design/widgets/section_header.dart';

/// 设置：语言、外观、字号（占位）、关于与重置。
///
/// 三语文案全部走 [Strings]，切换语言即时重建 —— 没有重启应用这一步。
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  Future<void> _confirmReset(BuildContext context) async {
    final bool ok = await AppDialog.show(
      context,
      title: context.t('profile.reset'),
      message: context.t('profile.resetBody'),
      confirmLabel: context.t('common.confirm'),
      cancelLabel: context.t('common.cancel'),
      icon: Icons.restart_alt_rounded,
      tone: AppDialogTone.danger,
    );
    if (!ok || !context.mounted) {
      return;
    }
    context.learning.resetAll();
    showAppToast(context, context.t('profile.resetDone'));
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AppScopeSettings settings = context.settings;

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            AppTopBar(
              title: context.t('profile.title'),
              subtitle: '设置 · Settings · Tetapan',
              back: true,
              border: false,
            ),
            Expanded(
              child: AppScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.page,
                  AppSpace.xs,
                  AppSpace.page,
                  AppSpace.x3l,
                ),
                children: <Widget>[
                  // --- 语言 -------------------------------------------------
                  SectionHeader(
                    title: context.t('profile.language'),
                    subtitle: context.t('profile.languageHint'),
                  ),
                  AppCard(
                    padding: const EdgeInsets.all(AppSpace.sm),
                    child: Column(
                      children: <Widget>[
                        for (final AppLanguage lang in AppLanguage.values)
                          _PickRow(
                            label: lang.nativeLabel,
                            caption: _languageCaption(lang),
                            selected: settings.language == lang,
                            onTap: () => settings.setLanguage(lang),
                          ),
                      ],
                    ),
                  ),

                  // --- 外观 -------------------------------------------------
                  const SectionHeader(title: '外观 · Appearance'),
                  AppCard(
                    padding: const EdgeInsets.all(AppSpace.sm),
                    child: Column(
                      children: <Widget>[
                        _PickRow(
                          label: context.t('profile.themeSystem'),
                          caption: '跟随系统明暗',
                          icon: Icons.brightness_auto_outlined,
                          selected: settings.themeMode == ThemeMode.system,
                          onTap: () =>
                              settings.setThemeMode(ThemeMode.system),
                        ),
                        _PickRow(
                          label: context.t('profile.themeLight'),
                          caption: '暖砂底色 · 适合白天与户外',
                          icon: Icons.light_mode_outlined,
                          selected: settings.themeMode == ThemeMode.light,
                          onTap: () => settings.setThemeMode(ThemeMode.light),
                        ),
                        _PickRow(
                          label: context.t('profile.themeDark'),
                          caption: '低照度 · 夜班与前厅夜间值班',
                          icon: Icons.dark_mode_outlined,
                          selected: settings.themeMode == ThemeMode.dark,
                          onTap: () => settings.setThemeMode(ThemeMode.dark),
                        ),
                      ],
                    ),
                  ),

                  // --- 字号（占位） -------------------------------------------
                  const SectionHeader(title: '阅读 · Reading'),
                  AppCard(
                    padding: const EdgeInsets.all(AppSpace.lg),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                context.t('profile.textSize'),
                                style: context.tt.titleSmall,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '首版固定 16.5px / 行高 1.75，可读性已按非母语读者调过。',
                                style: context.tt.bodySmall?.copyWith(
                                  color: p.inkSecondary,
                                  height: 1.6,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpace.md),
                        AppTag(
                          label: context.t('common.pending'),
                          tone: AppTagTone.sand,
                          dense: true,
                        ),
                      ],
                    ),
                  ),

                  // --- 关于 -------------------------------------------------
                  const SectionHeader(title: '关于 · About'),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '${context.t('app.name')} · ${context.t('app.tagline')}',
                          style: context.tt.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: AppSpace.sm),
                        Text(
                          context.t('profile.aboutBody'),
                          style: context.tt.bodySmall?.copyWith(
                            color: p.inkSecondary,
                            height: 1.8,
                          ),
                        ),
                        const SizedBox(height: AppSpace.md),
                        Container(height: AppStroke.hair, color: p.line),
                        const SizedBox(height: AppSpace.md),
                        _MetaRow(
                          label: context.t('profile.version'),
                          value: '0.1.0 (framework)',
                        ),
                        const SizedBox(height: 6),
                        _MetaRow(label: 'License', value: 'MIT'),
                        const SizedBox(height: 6),
                        _MetaRow(
                          label: '素材',
                          value: '全部为代码绘制占位，无外链资源',
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppSpace.xl),
                  AppButton(
                    label: context.t('profile.reset'),
                    icon: Icons.restart_alt_rounded,
                    variant: AppButtonVariant.danger,
                    expand: true,
                    onPressed: () => _confirmReset(context),
                  ),
                  const SizedBox(height: AppSpace.sm),
                  Center(
                    child: Text(
                      '学习记录仅保存在本次运行的内存中，重启即清空。',
                      style: context.tt.labelSmall?.copyWith(
                        color: p.inkMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _languageCaption(AppLanguage lang) {
    switch (lang) {
      case AppLanguage.zh:
        return '界面与释义默认中文';
      case AppLanguage.en:
        return 'Interface in English';
      case AppLanguage.ms:
        return 'Antara muka dalam Bahasa Melayu';
    }
  }
}

/// `context.settings` 的类型别名，避免与 Flutter 的 Settings 概念混淆。
typedef AppScopeSettings = SettingsController;

class _PickRow extends StatelessWidget {
  const _PickRow({
    required this.label,
    required this.caption,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final String caption;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: AppMotion.fast,
        curve: AppMotion.enter,
        margin: const EdgeInsets.only(bottom: AppSpace.xs),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.md,
          vertical: AppSpace.md,
        ),
        decoration: BoxDecoration(
          color: selected ? p.primarySoft : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          border: Border.all(
            color: selected ? fade(p.primary, 0.35) : Colors.transparent,
            width: AppStroke.hair,
          ),
        ),
        child: Row(
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(
                icon,
                size: 18,
                color: selected ? p.primary : p.inkMuted,
              ),
              const SizedBox(width: AppSpace.md),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    label,
                    style: context.tt.titleSmall?.copyWith(
                      fontSize: 15.5,
                      color: selected ? p.primary : p.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    caption,
                    style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
                  ),
                ],
              ),
            ),
            AnimatedOpacity(
              duration: AppMotion.fast,
              opacity: selected ? 1 : 0,
              child: Icon(
                Icons.check_circle_rounded,
                size: 20,
                color: p.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          width: 96,
          child: Text(
            label,
            style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: context.tt.bodySmall?.copyWith(color: p.inkSecondary),
          ),
        ),
      ],
    );
  }
}
