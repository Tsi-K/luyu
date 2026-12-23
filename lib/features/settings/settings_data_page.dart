import 'package:flutter/material.dart';

import '../../content/content_scope.dart';
import '../../core/app_meta.dart';
import '../../core/app_scope.dart';
import '../../design/app_density.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_button.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_dialog.dart';
import 'settings_blocks.dart';

/// 设置 → 数据与关于：清空跟读录音、重置学习记录、关于与版本信息。
///
/// 破坏性操作集中在这一页并保留二次确认；重置与清除录音的旧键
/// （`settings.resetAction` 等）沿用，便于测试与自动化稳定定位。
class SettingsDataPage extends StatelessWidget {
  const SettingsDataPage({super.key});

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

  Future<void> _confirmClearRecordings(BuildContext context) async {
    final bool ok = await AppDialog.show(
      context,
      title: context.t('settings.clearRecordings'),
      message: context.t('settings.clearRecordingsHint'),
      confirmLabel: context.t('common.confirm'),
      cancelLabel: context.t('common.cancel'),
      icon: Icons.mic_off_rounded,
      tone: AppDialogTone.danger,
    );
    if (!ok || !context.mounted) {
      return;
    }
    context.learning.clearRecordings();
    showAppToast(context, context.t('settings.clearRecordingsDone'));
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AppDensity density = AppDensity.of(context);
    final EdgeInsets cardPadding = EdgeInsets.all(density.cardPaddingTight);
    return SettingsSubpageScaffold(
      pageKey: const ValueKey<String>('settings.page.data'),
      title: context.localized(
        '数据与关于',
        'Data & about',
        'Data & tentang',
      ),
      subtitle: context.localized(
        '学习记录、录音与应用信息',
        'Learning records, recordings and app information',
        'Rekod pembelajaran, rakaman dan maklumat aplikasi',
      ),
      children: <Widget>[
        SettingsGroupLabel(
          context.localized('学习数据', 'Learning data', 'Data pembelajaran'),
        ),
        AppCard(
          padding: cardPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          context.t('settings.clearRecordings'),
                          style: context.tt.titleSmall,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          context.t('settings.clearRecordingsHint'),
                          style: context.tt.bodySmall?.copyWith(
                            color: p.inkSecondary,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpace.sm),
                  AppButton(
                    key: const Key('settings.clearRecordingsAction'),
                    label: context.t('settings.clearShort'),
                    icon: Icons.mic_off_rounded,
                    variant: AppButtonVariant.outline,
                    size: AppButtonSize.sm,
                    onPressed: () => _confirmClearRecordings(context),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.md),
              Container(height: AppStroke.hair, color: p.lineSoft),
              const SizedBox(height: AppSpace.md),
              Text(
                context.t('profile.reset'),
                style: context.tt.titleSmall,
              ),
              const SizedBox(height: 2),
              Text(
                context.localized(
                  '清空学习进度、生词本、徽章与练习记录，操作不可撤销。',
                  'Clears progress, saved words, badges and practice history. This cannot be undone.',
                  'Memadam kemajuan, perkataan disimpan, lencana dan sejarah latihan. Tidak boleh dibatalkan.',
                ),
                style: context.tt.bodySmall?.copyWith(
                  color: p.inkSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: AppSpace.md),
              AppButton(
                key: const Key('settings.resetAction'),
                label: context.t('profile.reset'),
                icon: Icons.restart_alt_rounded,
                variant: AppButtonVariant.danger,
                expand: true,
                onPressed: () => _confirmReset(context),
              ),
            ],
          ),
        ),
        SizedBox(height: density.blockGap),
        SettingsGroupLabel(
          context.localized('关于', 'About', 'Tentang'),
        ),
        AppCard(
          padding: cardPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                '${context.t('app.name')} · ${context.t('app.tagline')}',
                style: context.tt.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpace.xs),
              Text(
                context.t('profile.aboutBody'),
                style: context.tt.bodySmall?.copyWith(
                  color: p.inkSecondary,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: AppSpace.md),
              Container(height: AppStroke.hair, color: p.lineSoft),
              const SizedBox(height: AppSpace.md),
              SettingsMetaRow(
                label: context.t('profile.version'),
                value: AppMeta.version,
              ),
              const SizedBox(height: 6),
              const SettingsMetaRow(label: 'License', value: 'MIT'),
              const SizedBox(height: 6),
              SettingsMetaRow(
                label: context.t('settings.contentVersion'),
                value:
                    'schema ${ContentScope.maybeOf(context)?.bundle.version ?? '—'} · 2026.12.11',
              ),
              const SizedBox(height: 6),
              SettingsMetaRow(
                label: context.t('settings.assets'),
                value: context.t('settings.assetsValue'),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.lg),
        Center(
          child: Text(
            context.t('settings.persistHint'),
            textAlign: TextAlign.center,
            style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
          ),
        ),
        const SizedBox(height: AppSpace.sm),
        Center(
          child: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            runSpacing: 2,
            children: <Widget>[
              Icon(
                Icons.keyboard_outlined,
                size: 13,
                color: fade(p.inkMuted, 0.72),
              ),
              Text(
                context.t('settings.keyboardHint'),
                key: const Key('settings.keyboardHint'),
                textAlign: TextAlign.center,
                style: context.tt.labelSmall?.copyWith(
                  color: fade(p.inkMuted, 0.82),
                  fontSize: 11,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
