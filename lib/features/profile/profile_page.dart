import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/account.dart';
import '../../core/app_meta.dart';
import '../../core/update_checker.dart';

import '../../core/app_language.dart';
import '../../core/app_scope.dart';
import '../../core/router.dart';
import '../../data/mock_data.dart';
import '../../data/models.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_chrome.dart';
import '../../design/widgets/app_empty_state.dart';
import '../../design/widgets/app_frame.dart';
import '../../design/widgets/app_list_tile.dart';
import '../../design/widgets/app_tag.dart';
import '../../design/widgets/placeholders.dart';
import '../../design/widgets/section_header.dart';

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
    final List<Vocab> saved = context.learning.savedVocabIds.isEmpty
        ? const <Vocab>[]
        : MockData.vocab
            .where((Vocab v) => context.learning.isSaved(v.id))
            .toList(growable: false);

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        bottom: !embedded,
        child: Column(
          children: <Widget>[
            AppTopBar(
              eyebrow: context.t('profile.title'),
              title: account?.name ?? MockData.learnerName,
              border: false,
              back: !embedded,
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
                        const AvatarMark(
                            initials: 'NA', size: 58, toneIndex: 1),
                        const SizedBox(width: AppSpace.lg),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                account?.name ?? MockData.learnerName,
                                style: context.tt.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                MockData.learnerRole,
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
                                    label: context.t('profile.role'),
                                    dense: true,
                                  ),
                                  AppTag(
                                    label: 'HSK 1 · A1',
                                    dense: true,
                                    tone: AppTagTone.sand,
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
                            icon: Icons.person_outline_rounded,
                            size: 36,
                          ),
                          title: context.t('account.title'),
                          subtitle: account == null
                              ? context.t('account.missing')
                              : '${account.name} · ${account.city} · ${account.level}',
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
                              value: '${context.learning.completedSceneCount}',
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
                    title: '我的生词本',
                    subtitle: '${saved.length} ${context.t('common.words')}',
                    actionLabel: context.t('common.viewAll'),
                    onAction: () => Routes.openVocab(context),
                  ),
                  if (saved.isEmpty)
                    AppEmptyState(
                      title: '还没有收藏的生词',
                      message: '在场景课里点「认识了」，卡片就会收进这里。',
                      actionLabel: context.t('nav.courses'),
                      onAction: () => Routes.openCourses(context),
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
                              subtitle:
                                  '${saved[i].pinyin} · ${saved[i].meaning(context.language)}',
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
                              onTap: () => Routes.openVocab(
                                context,
                                sceneId: saved[i].sceneId,
                              ),
                            ),
                        ],
                      ),
                    ),

                  // --- 设置入口 ------------------------------------------
                  const SectionHeader(title: '偏好'),
                  AppCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.lg,
                    ),
                    child: Column(
                      children: <Widget>[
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
                          onTap: () => Routes.openSettings(context),
                        ),
                        AppListTile(
                          leading: AppTileGlyph(
                            icon: Icons.brightness_6_outlined,
                            size: 36,
                          ),
                          title: context.t('profile.theme'),
                          subtitle: context.settings.themeMode == ThemeMode.dark
                              ? context.t('profile.themeDark')
                              : context.settings.themeMode == ThemeMode.light
                                  ? context.t('profile.themeLight')
                                  : context.t('profile.themeSystem'),
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                            size: 20,
                          ),
                          showDivider: false,
                          onTap: () => Routes.openSettings(context),
                        ),
                      ],
                    ),
                  ),

                  // --- 关于 ---------------------------------------------
                  const SectionHeader(title: '关于'),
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
                        const SizedBox(height: AppSpace.md),
                        GestureDetector(
                          onTap: () => Routes.openSettings(context),
                          child: Text(
                            '${context.t('profile.reset')} →',
                            style: context.tt.labelMedium?.copyWith(
                              color: p.danger,
                            ),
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

  Future<void> _openAccountSheet(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (BuildContext ctx) => _AccountSheet(
        initial: context.account.account,
      ),
    );
  }

  Future<void> _openUpdateDialog(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => const _UpdateDialog(),
    );
  }
}

/// 首次使用时填写的学习档案（不联网、不注册）。
class _AccountSheet extends StatefulWidget {
  const _AccountSheet({this.initial});

  final LocalAccount? initial;

  @override
  State<_AccountSheet> createState() => _AccountSheetState();
}

class _AccountSheetState extends State<_AccountSheet> {
  late final TextEditingController _name =
      TextEditingController(text: widget.initial?.name ?? '');
  late final TextEditingController _city =
      TextEditingController(text: widget.initial?.city ?? '吉隆坡');
  late String _level = widget.initial?.level ?? 'A1';
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _city.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final String name = _name.text.trim();
    if (name.isEmpty || _saving) {
      return;
    }
    setState(() => _saving = true);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    await context.account.save(name: name, city: _city.text, level: _level);
    if (!mounted) {
      return;
    }
    Navigator.of(context).pop();
    messenger.showSnackBar(
      SnackBar(content: Text(context.t('account.saved'))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Padding(
      padding: EdgeInsets.only(
        left: AppSpace.page,
        right: AppSpace.page,
        top: AppSpace.lg,
        bottom: MediaQuery.of(context).viewInsets.bottom + AppSpace.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            context.t('account.create'),
            style: context.tt.titleLarge,
          ),
          const SizedBox(height: AppSpace.xs),
          Text(
            context.t('account.privacy'),
            style: context.tt.bodySmall?.copyWith(color: p.inkMuted),
          ),
          const SizedBox(height: AppSpace.lg),
          TextField(
            controller: _name,
            autofocus: widget.initial == null,
            style: context.tt.bodyLarge,
            decoration: InputDecoration(
              labelText: context.t('account.name'),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: AppSpace.md),
          TextField(
            controller: _city,
            style: context.tt.bodyLarge,
            decoration: InputDecoration(
              labelText: context.t('account.city'),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          Text(
            context.t('account.level'),
            style: context.tt.labelMedium?.copyWith(color: p.inkMuted),
          ),
          const SizedBox(height: AppSpace.sm),
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            children: <Widget>[
              for (final String level in <String>['A0', 'A1', 'A2'])
                ChoiceChip(
                  label: Text(level),
                  selected: _level == level,
                  onSelected: (_) => setState(() => _level = level),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.xl),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(context.t('account.save')),
            ),
          ),
        ],
      ),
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
