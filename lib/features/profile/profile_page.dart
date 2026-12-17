import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/account.dart';
import 'account_sheet.dart';
import '../../core/app_meta.dart';
import '../../core/level_guide.dart';
import '../../core/update_checker.dart';
import '../../data/mock_data.dart';

import '../../core/app_language.dart';
import '../../core/app_scope.dart';
import '../../content/content_models.dart';
import '../../content/content_repository.dart';
import '../../content/content_scope.dart';
import '../../core/router.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_button.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_chrome.dart';
import '../../design/widgets/app_empty_state.dart';
import '../../design/widgets/app_frame.dart';
import '../../design/widgets/app_list_tile.dart';
import '../../design/widgets/app_tag.dart';
import '../../design/widgets/placeholders.dart';
import '../../design/widgets/section_header.dart';
import '../../design/widgets/text_scale_picker.dart';
import '../../design/widgets/theme_preset_picker.dart';

/// 我的：身份、学习概览、收藏与入口。
///
/// 排版取舍：顶部用一个「身份卡」替代常见的大头像 + 昵称堆叠，
/// 让岗位与等级成为信息主体 —— 学习者关心的是「我是不是在学对的东西」。
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key, this.embedded = true});

  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final LocalAccount? account = context.account.account;
    final ContentLoadResult content = ContentScope.of(context);
    final String roleId = account != null && account.roleId.isNotEmpty
        ? account.roleId
        : context.settings.onboardingRoleId;
    final String roleName =
        MockData.roleById(roleId)?.name.of(context.language) ?? roleId;
    final int rolePhraseCount = content.bundle.expressions.groups
        .where((ExpressionGroup g) => g.roleId == roleId)
        .fold(0, (int sum, ExpressionGroup g) => sum + g.items.length);
    final List<LexiconEntry> saved = content.bundle.lexicon.entries
        .where((LexiconEntry e) => context.learning.isSaved(e.id))
        .toList(growable: false);

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        bottom: !embedded,
        child: Column(
          children: <Widget>[
            AppTopBar(
              eyebrow: context.t('profile.title'),
              title: account?.name ?? context.t('account.none'),
              border: false,
              back: !embedded,
              actions: <Widget>[
                AppIconButton(
                  key: const Key('profile.settingsAction'),
                  icon: Icons.settings_outlined,
                  tooltip: context.t('settings.title'),
                  onPressed: () => Routes.openSettings(context),
                ),
              ],
            ),
            Expanded(
              child: AppScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.page,
                  AppSpace.xs,
                  AppSpace.page,
                  AppSpace.x3l + 48,
                ),
                children: <Widget>[
                  // --- 身份卡 -------------------------------------------
                  AppCard(
                    padding: const EdgeInsets.all(AppSpace.lg),
                    elevated: true,
                    child: Row(
                      children: <Widget>[
                        AvatarMark(
                          initials:
                              account?.name.characters.take(2).toString() ??
                                  '旅',
                          size: 58,
                          toneIndex: 1,
                        ),
                        const SizedBox(width: AppSpace.lg),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                account?.name ?? context.t('account.none'),
                                style: context.tt.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                account == null || account.city.isEmpty
                                    ? context.t('account.missing')
                                    : '$roleName · ${account.city} · '
                                        '${levelLabel(context, account.level)}',
                                style: context.tt.bodySmall?.copyWith(
                                  color: p.inkSecondary,
                                ),
                              ),
                              const SizedBox(height: AppSpace.sm),
                              Wrap(
                                spacing: AppSpace.xs,
                                runSpacing: AppSpace.xs,
                                children: <Widget>[
                                  AppTag(
                                    label: roleName,
                                    tone: AppTagTone.primary,
                                    dense: true,
                                  ),
                                  AppTag(
                                    label: levelShort(
                                      context,
                                      account?.level ??
                                          context.settings.onboardingLevel,
                                    ),
                                    dense: true,
                                  ),
                                  AppTag(
                                    label:
                                        '${context.learning.streakDays} ${context.t('home.days')}',
                                    dense: true,
                                    tone: AppTagTone.success,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // --- 账号与更新 ----------------------------------------
                  const SizedBox(height: AppSpace.md),
                  AppCard(
                    padding:
                        const EdgeInsets.symmetric(horizontal: AppSpace.lg),
                    child: Column(
                      children: <Widget>[
                        AppListTile(
                          leading: AppTileGlyph(
                            icon: Icons.record_voice_over_outlined,
                            size: 36,
                          ),
                          title: context.t('profile.rolePhrases'),
                          subtitle:
                              '$roleName · ${context.tn('rolePhrases.count', <String, String>{'n': '$rolePhraseCount'})}',
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                            size: 20,
                          ),
                          showDivider: true,
                          onTap: () => Routes.openRolePhrases(
                            context,
                            roleId: roleId,
                          ),
                        ),
                        AppListTile(
                          leading: AppTileGlyph(
                            icon: Icons.person_outline_rounded,
                            size: 36,
                          ),
                          title: context.t('account.title'),
                          subtitle: account == null
                              ? context.t('account.missing')
                              : '${account.name} · ${account.city} · '
                                  '${levelShort(context, account.level)}',
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                            size: 20,
                          ),
                          showDivider: true,
                          onTap: () => _openAccountSheet(context),
                        ),
                        AppListTile(
                          leading: AppTileGlyph(
                            icon: Icons.system_update_alt_rounded,
                            size: 36,
                          ),
                          title: context.t('update.title'),
                          subtitle:
                              '${context.t('update.current')} v${AppMeta.version}',
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                            size: 20,
                          ),
                          onTap: () => _openUpdateDialog(context),
                        ),
                      ],
                    ),
                  ),

                  // --- 概览 ---------------------------------------------
                  const SizedBox(height: AppSpace.md),
                  AppCard(
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: MetricBlock(
                            value: '${context.learning.streakDays}',
                            unit: context.t('home.days'),
                            label: context.t('home.streak'),
                            color: p.accent,
                          ),
                        ),
                        _Dash(color: p.line),
                        Expanded(
                          child: Center(
                            child: MetricBlock(
                              value: '${context.learning.savedCount}',
                              unit: context.t('common.words'),
                              label: context.t('progress.wordsLearned'),
                              color: p.primary,
                            ),
                          ),
                        ),
                        _Dash(color: p.line),
                        Expanded(
                          child: Center(
                            child: MetricBlock(
                              value:
                                  '${context.learning.doneItemsUnder('dlg.')}',
                              unit: '',
                              label: context.t('progress.scenesDone'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // --- 收藏的生词 ----------------------------------------
                  SectionHeader(
                    title: context.t('profile.savedWords'),
                    subtitle: '${saved.length} ${context.t('common.words')}',
                    actionLabel: context.t('common.viewAll'),
                    onAction: () => Routes.openVocab(context),
                  ),
                  if (saved.isEmpty)
                    AppEmptyState(
                      title: context.t('profile.emptyTitle'),
                      message: context.t('profile.emptyMessage'),
                      actionLabel: context.t('profile.emptyAction'),
                      onAction: () => Routes.openVocab(context),
                      illustrationHeight: 104,
                    )
                  else
                    AppCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.lg,
                      ),
                      child: Column(
                        children: <Widget>[
                          for (int i = 0; i < saved.length && i < 4; i++)
                            AppListTile(
                              title: saved[i].zh,
                              subtitle: <String>[
                                if (saved[i].pinyin.isNotEmpty) saved[i].pinyin,
                                _meaning(saved[i], context.language),
                              ].where((String e) => e.isNotEmpty).join(' · '),
                              leading: AppTileGlyph(
                                icon: Icons.style_outlined,
                                size: 36,
                              ),
                              trailing: const Icon(
                                Icons.chevron_right_rounded,
                                size: 20,
                              ),
                              showDivider: i < saved.length - 1 && i < 3,
                              padding: const EdgeInsets.symmetric(
                                vertical: AppSpace.md,
                              ),
                              onTap: () => Routes.openVocab(context),
                            ),
                        ],
                      ),
                    ),

                  // --- 偏好设置（轻量控件直达，设置页由右上角齿轮进入）---
                  SectionHeader(title: context.t('profile.preferences')),
                  AppCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.lg,
                    ),
                    child: Column(
                      children: <Widget>[
                        AppListTile(
                          key: const Key('profile.textSizeTile'),
                          leading: AppTileGlyph(
                            icon: Icons.format_size_rounded,
                            size: 36,
                          ),
                          title: context.t('profile.textSize'),
                          subtitle: textScaleLabel(
                            context,
                            context.settings.textScale,
                          ),
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                            size: 20,
                          ),
                          showDivider: true,
                          onTap: () => _pickTextScale(context),
                        ),
                        AppListTile(
                          leading: AppTileGlyph(
                            icon: Icons.language_rounded,
                            size: 36,
                          ),
                          title: context.t('profile.language'),
                          subtitle: context.language.nativeLabel,
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                            size: 20,
                          ),
                          showDivider: true,
                          onTap: () => _pickLanguage(context),
                        ),
                        AppListTile(
                          leading: AppTileGlyph(
                            icon: Icons.brightness_6_outlined,
                            size: 36,
                          ),
                          title: context.t('profile.theme'),
                          subtitle:
                              '${context.t('theme.preset.${context.settings.themePreset}')} · '
                              '${context.settings.themeMode == ThemeMode.dark ? context.t('profile.themeDark') : context.settings.themeMode == ThemeMode.light ? context.t('profile.themeLight') : context.t('profile.themeSystem')}',
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                            size: 20,
                          ),
                          showDivider: false,
                          onTap: () => _pickTheme(context),
                        ),
                      ],
                    ),
                  ),

                  // --- 关于 ---------------------------------------------
                  SectionHeader(title: context.t('profile.about')),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            const BrandMark(size: 40),
                            const SizedBox(width: AppSpace.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    context.t('app.name'),
                                    style: context.tt.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    context.t('app.tagline'),
                                    style: context.tt.labelSmall?.copyWith(
                                      color: p.inkMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              'v${AppMeta.version}',
                              style: context.tt.labelSmall?.copyWith(
                                color: p.inkMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpace.md),
                        Text(
                          context.t('profile.aboutBody'),
                          style: context.tt.bodySmall?.copyWith(
                            color: p.inkSecondary,
                            height: 1.75,
                          ),
                        ),
                      ],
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

  Future<void> _pickLanguage(BuildContext context) {
    final AppPalette p = context.palette;
    final AppLanguage current = context.language;
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      builder: (BuildContext ctx) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.lg,
              AppSpace.lg,
              AppSpace.lg,
              AppSpace.md,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  context.t('profile.language'),
                  style: context.tt.titleSmall,
                ),
                const SizedBox(height: AppSpace.xs),
                for (final AppLanguage lang in AppLanguage.values)
                  AppListTile(
                    title: lang.nativeLabel,
                    trailing: lang == current
                        ? Icon(
                            Icons.check_circle_rounded,
                            size: 20,
                            color: p.primary,
                          )
                        : null,
                    showDivider: lang != AppLanguage.values.last,
                    onTap: () {
                      context.settings.setLanguage(lang);
                      Navigator.of(ctx).pop();
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickTheme(BuildContext context) {
    final AppPalette p = context.palette;
    final ThemeMode current = context.settings.themeMode;
    final List<(ThemeMode, String)> options = <(ThemeMode, String)>[
      (ThemeMode.system, context.t('profile.themeSystem')),
      (ThemeMode.light, context.t('profile.themeLight')),
      (ThemeMode.dark, context.t('profile.themeDark')),
    ];
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      builder: (BuildContext ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.lg,
              AppSpace.lg,
              AppSpace.lg,
              AppSpace.md,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(context.t('profile.theme'), style: context.tt.titleSmall),
                const SizedBox(height: AppSpace.xs),
                for (int i = 0; i < options.length; i++)
                  AppListTile(
                    title: options[i].$2,
                    trailing: options[i].$1 == current
                        ? Icon(
                            Icons.check_circle_rounded,
                            size: 20,
                            color: p.primary,
                          )
                        : null,
                    showDivider: i < options.length - 1,
                    onTap: () {
                      context.settings.setThemeMode(options[i].$1);
                      Navigator.of(ctx).pop();
                    },
                  ),
                const SizedBox(height: AppSpace.md),
                Text(
                  context.t('theme.presetTitle'),
                  style: context.tt.labelSmall?.copyWith(
                    color: p.inkMuted,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: AppSpace.sm),
                const ThemePresetPicker(),
              ],
            ),
          ),
        );
      },
    );
  }

  /// 「正文字号」快捷面板：与设置页共用 [TextScalePicker] 和同一份持久化偏好。
  Future<void> _pickTextScale(BuildContext context) {
    final AppPalette p = context.palette;
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      builder: (BuildContext ctx) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.lg,
              AppSpace.lg,
              AppSpace.lg,
              AppSpace.md,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  context.t('profile.textSize'),
                  style: context.tt.titleSmall,
                ),
                const SizedBox(height: AppSpace.xs),
                Text(
                  context.t('settings.textSizeHint'),
                  style: context.tt.bodySmall?.copyWith(
                    color: p.inkSecondary,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: AppSpace.md),
                const TextScalePicker(showPreview: true),
                const SizedBox(height: AppSpace.lg),
                AppButton(
                  key: const Key('profile.textSizeDone'),
                  label: context.t('common.done'),
                  expand: true,
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _openAccountSheet(BuildContext context) {
    return showAccountSheet(context, initial: context.account.account);
  }

  Future<void> _openUpdateDialog(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => const _UpdateDialog(),
    );
  }
}

/// 「检查更新」：比较 GitHub Releases 最新 tag 与 [AppMeta.version]。
///
/// 原生端给出对应安装包直链；网页版没有可替换的包，只提示刷新或下载 zip。
class _UpdateDialog extends StatefulWidget {
  const _UpdateDialog();

  @override
  State<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<_UpdateDialog> {
  late final Future<ReleaseInfo?> _future = UpdateChecker().latest();

  Future<void> _open(String url) async {
    final Uri uri = Uri.parse(url);
    final bool ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(url)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final UpdatePlatform platform = detectUpdatePlatform();
    return AlertDialog(
      title: Text(context.t('update.title')),
      content: FutureBuilder<ReleaseInfo?>(
        future: _future,
        builder: (BuildContext context, AsyncSnapshot<ReleaseInfo?> snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const SizedBox(
              height: 72,
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final ReleaseInfo? info = snap.data;
          if (info == null) {
            return Text(
              context.t('update.unreachable'),
              style: context.tt.bodyMedium?.copyWith(color: p.inkSecondary),
            );
          }
          final bool newer = compareVersions(info.version, AppMeta.version) > 0;
          final String? download = info.downloadFor(platform);
          return Column(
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
                Text(
                  info.notes.trim(),
                  maxLines: 5,
                  overflow: TextOverflow.ellipsis,
                  style: context.tt.bodySmall?.copyWith(color: p.inkSecondary),
                ),
              ],
              if (newer && download == null) ...<Widget>[
                const SizedBox(height: AppSpace.sm),
                Text(
                  context.t('update.webHint'),
                  style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
                ),
              ],
            ],
          );
        },
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => _open(AppMeta.releasesUrl),
          child: Text(context.t('update.openReleases')),
        ),
        FutureBuilder<ReleaseInfo?>(
          future: _future,
          builder: (BuildContext context, AsyncSnapshot<ReleaseInfo?> snap) {
            final ReleaseInfo? info = snap.data;
            final bool newer = info != null &&
                compareVersions(info.version, AppMeta.version) > 0;
            final String? url = info?.downloadFor(detectUpdatePlatform());
            return FilledButton(
              onPressed: newer && url != null ? () => _open(url) : null,
              child: Text(context.t('update.download')),
            );
          },
        ),
      ],
    );
  }
}

class _Dash extends StatelessWidget {
  const _Dash({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(width: AppStroke.hair, height: 36, color: color);
  }
}

String _meaning(LexiconEntry entry, AppLanguage language) {
  switch (language) {
    case AppLanguage.zh:
      return entry.en.isNotEmpty ? entry.en : entry.ms;
    case AppLanguage.en:
      return entry.en.isNotEmpty ? entry.en : entry.ms;
    case AppLanguage.ms:
      return entry.ms.isNotEmpty
          ? entry.ms
          : (entry.en.isNotEmpty ? entry.en : entry.zh);
  }
}
