import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/account.dart';
import 'account_sheet.dart';
import 'update_dialog.dart';
import 'whats_new_dialog.dart';
import '../../core/app_meta.dart';
import '../../core/level_guide.dart';
import '../../data/mock_data.dart';

import '../../core/app_language.dart';
import '../../core/app_scope.dart';
import '../../content/content_models.dart';
import '../../content/content_repository.dart';
import '../../content/content_scope.dart';
import '../../core/router.dart';
import '../../core/tab_scroll_registry.dart';
import '../../design/app_density.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_button.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_chrome.dart';
import '../../design/widgets/app_frame.dart';
import '../../design/widgets/app_list_tile.dart';
import '../../design/widgets/daily_goal_select.dart';
import '../../design/widgets/app_tag.dart';
import '../../design/widgets/fizz_decor.dart';
import '../../design/widgets/placeholders.dart';
import '../../design/widgets/section_header.dart';
import '../../design/widgets/font_picker.dart';
import '../../design/widgets/speech_rate_select.dart';
import '../../design/widgets/text_scale_picker.dart';
import '../../design/widgets/typography_settings_panel.dart';
import '../../design/travel_motifs.dart';
import '../assistant/ayou_assistant_scope.dart';
import '../assistant/ayou_assistant_controller.dart';
import '../home/home_guide_card.dart';
import '../guide/guided_tour.dart';
import '../guide/tour_targets.dart';
import '../shell/app_shell_navigation.dart';
import '../vocab/vocab_l10n.dart';
import '../vocab/vocab_study_entry.dart';
import 'avatar_media.dart';
import 'profile_avatar_cropper.dart';
import 'profile_avatar.dart';
import 'profile_quick_tools.dart';

/// 我的：身份、学习概览、收藏与入口。
///
/// 排版取舍：顶部用一个「身份卡」替代常见的大头像 + 昵称堆叠，
/// 让岗位与等级成为信息主体 —— 学习者关心的是「我是不是在学对的东西」。
class ProfilePage extends StatefulWidget {
  /// 默认按独立页面处理（顶栏带返回）；只有主框架标签使用 `embedded: true`。
  const ProfilePage({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final ScrollController _scrollController = ScrollController();

  bool get embedded => widget.embedded;

  @override
  void initState() {
    super.initState();
    if (embedded) {
      TabScrollRegistry.register(4, _scrollController);
    }
  }

  @override
  void didUpdateWidget(covariant ProfilePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (embedded != oldWidget.embedded) {
      if (embedded) {
        TabScrollRegistry.register(4, _scrollController);
      } else {
        TabScrollRegistry.unregister(4, _scrollController);
      }
    }
  }

  @override
  void dispose() {
    if (embedded) {
      TabScrollRegistry.unregister(4, _scrollController);
    }
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AppDensity density = AppDensity.of(context);
    final bool compact = density.compact;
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
    final AppLanguage language = context.language;
    final SettingsController settings = context.settings;
    final String avatarId = account?.avatarId ?? LocalAccount.defaultAvatarId;
    final int joinedDays = account == null
        ? 0
        : (DateTime.now().difference(account.createdAt).inDays + 1)
            .clamp(1, 99999)
            .toInt();
    final AyouAssistantController? ayou = AyouAssistantScope.maybeOf(context);
    final bool ayouMuted = ayou?.muted ?? false;
    final String typographySummary =
        '${textScaleLabel(context, settings.textScale)} · '
        '${fontLabel(context, language, settings.fontIdFor(language))}';

    return AppCompactScope(
      child: Scaffold(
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
              actionsBuilder: (
                BuildContext context,
                double maxActionsWidth,
              ) =>
                  tourAnchorIf(
                embedded,
                TourTargets.profileSettings,
                ProfileQuickBar(
                  availableWidth: maxActionsWidth,
                  onSettings: () => Routes.openSettings(context),
                  onStudyGoal: () {
                    unawaited(_pickDailyGoal(context));
                  },
                  onCheckUpdate: () {
                    unawaited(_openUpdateDialog(context));
                  },
                ),
              ),
            ),
            Expanded(
              child: AppScrollView(
                controller: _scrollController,
                tourTab: embedded ? 4 : null,
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.page,
                  AppSpace.xs,
                  AppSpace.page,
                  AppLayout.assistantDockClearance,
                ),
                children: <Widget>[
                  // --- 身份卡 -------------------------------------------
                  tourAnchorIf(
                    embedded,
                    TourTargets.profileIdentity,
                    AppCard(
                      key: const Key('profile.identityCard'),
                      padding: EdgeInsets.all(
                        compact ? AppSpace.md : AppSpace.lg,
                      ),
                      elevated: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          if (p.isFizz) ...<Widget>[
                            const FizzRibbon(height: 6),
                            const SizedBox(height: AppSpace.md),
                          ],
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              ProfileAvatar(
                                key: const Key('profile.avatar'),
                                presetId: avatarId,
                                imageBytes:
                                    avatarId == LocalAccount.customAvatarId
                                        ? account?.customAvatarBytes
                                        : null,
                                size: compact ? 56 : 64,
                                showEditBadge: account != null,
                                tooltip: context.t('profile.changeAvatar'),
                                onTap: () => _pickAvatar(context),
                              ),
                              SizedBox(
                                width: compact ? AppSpace.md : AppSpace.lg,
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Row(
                                      children: <Widget>[
                                        Expanded(
                                          child: Text(
                                            account?.name ??
                                                context.t('account.none'),
                                            style: context.tt.titleMedium
                                                ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          key: const Key('profile.editProfile'),
                                          tooltip: context.t('account.edit'),
                                          padding: EdgeInsets.zero,
                                          constraints: BoxConstraints(
                                            minWidth: compact ? 44 : 40,
                                            minHeight: compact ? 44 : 40,
                                          ),
                                          onPressed: () =>
                                              _openAccountSheet(context),
                                          icon: Icon(
                                            Icons.edit_outlined,
                                            size: 19,
                                            color: p.inkMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Text(
                                      account == null || account.city.isEmpty
                                          ? context.t('account.missing')
                                          : '$roleName · ${account.city} · '
                                              '${levelLabel(context, account.level)}',
                                      style: context.tt.bodySmall?.copyWith(
                                        color: p.inkSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: AppSpace.xs),
                                    Text(
                                      account == null
                                          ? context.t('account.privacy')
                                          : account.bio.isEmpty
                                              ? context.t('profile.bioEmpty')
                                              : account.bio,
                                      key: const Key('profile.bio'),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: context.tt.bodySmall?.copyWith(
                                        color: account == null ||
                                                account.bio.isEmpty
                                            ? p.inkMuted
                                            : p.inkSecondary,
                                        height: 1.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: compact ? 6 : AppSpace.sm),
                          Wrap(
                            spacing: AppSpace.xs,
                            runSpacing: AppSpace.xs,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              AppTag(
                                label: roleName,
                                tone: AppTagTone.primary,
                                dense: true,
                              ),
                              AppTag(
                                label: levelShort(
                                  context,
                                  account?.level ?? settings.onboardingLevel,
                                ),
                                dense: true,
                              ),
                              AppTag(
                                label:
                                    '${context.learning.streakDays} ${context.t('home.days')}',
                                dense: true,
                                tone: AppTagTone.success,
                              ),
                              AppTag(
                                label: context.tn(
                                  'profile.goalMinutes',
                                  <String, String>{
                                    'n': '${settings.dailyGoalMinutes}',
                                  },
                                ),
                                dense: true,
                                tone: AppTagTone.sand,
                                icon: Icons.flag_outlined,
                              ),
                              if (account != null)
                                Text(
                                  context.tn(
                                    'profile.joinedDays',
                                    <String, String>{'n': '$joinedDays'},
                                  ),
                                  style: context.tt.labelSmall
                                      ?.copyWith(color: p.inkMuted),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  // --- 账号与更新 ----------------------------------------
                  SizedBox(height: compact ? AppSpace.sm : AppSpace.md),
                  AppCard(
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? AppSpace.sm : AppSpace.lg,
                    ),
                    child: Column(
                      children: <Widget>[
                        AppListTile(
                          key: const Key('profile.rolePhrasesTile'),
                          leading: AppTileGlyph(
                            icon: Icons.record_voice_over_outlined,
                            size: 36,
                          ),
                          title: context.t('profile.rolePhrases'),
                          subtitle:
                              '$roleName · ${context.tn('rolePhrases.count', <String, String>{
                                'n': '$rolePhraseCount'
                              })}',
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
                          key: const Key('profile.accountTile'),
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
                          showDivider: false,
                          onTap: () => _openAccountSheet(context),
                        ),
                      ],
                    ),
                  ),

                  // --- 概览 ---------------------------------------------
                  SizedBox(height: compact ? AppSpace.sm : AppSpace.md),
                  AppCard(
                    key: const Key('profile.overviewCard'),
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

                  // --- 学习偏好（页内高价值设置：拼音 / 语速 / 阿游提醒 / 字号字体）
                  SizedBox(height: density.blockGap),
                  SectionHeader(title: context.t('profile.learningPrefs')),
                  AppCard(
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? AppSpace.sm : AppSpace.lg,
                    ),
                    child: Column(
                      children: <Widget>[
                        AppListTile(
                          key: const Key('profile.pinyinTile'),
                          leading: AppTileGlyph(
                            icon: Icons.translate_rounded,
                            size: 36,
                          ),
                          title: context.t('profile.showPinyin'),
                          trailing: Switch(
                            key: const Key('profile.pinyinSwitch'),
                            value: settings.showPinyin,
                            onChanged: settings.setShowPinyin,
                          ),
                          showDivider: true,
                          onTap: () =>
                              settings.setShowPinyin(!settings.showPinyin),
                        ),
                        AppListTile(
                          key: const Key('profile.speechRateTile'),
                          leading: AppTileGlyph(
                            icon: Icons.record_voice_over_outlined,
                            size: 36,
                          ),
                          title: context.t('profile.speechRate'),
                          subtitle:
                              speechRateLabel(context, settings.speechRate),
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                            size: 20,
                          ),
                          showDivider: true,
                          onTap: () => _pickSpeechRate(context),
                        ),
                        AppListTile(
                          key: const Key('profile.ayouReminderTile'),
                          leading: AppTileGlyph(
                            icon: Icons.notifications_active_outlined,
                            size: 36,
                          ),
                          title: context.t('profile.ayouReminder'),
                          subtitle: context.t(
                            ayouMuted
                                ? 'profile.ayouReminderOff'
                                : 'profile.ayouReminderOn',
                          ),
                          trailing: Switch(
                            key: const Key('profile.ayouReminderSwitch'),
                            value: !ayouMuted,
                            onChanged: ayou == null
                                ? null
                                : (bool on) => ayou.setMuted(!on),
                          ),
                          showDivider: true,
                          onTap: ayou == null ? null : ayou.toggleMuted,
                        ),
                        AppListTile(
                          key: const Key('profile.textSizeTile'),
                          leading: const TypographyGlyph(),
                          title: context.t('profile.typography'),
                          subtitle: typographySummary,
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                            size: 20,
                          ),
                          showDivider: false,
                          onTap: () => showTypographySettingsSheet(context),
                        ),
                      ],
                    ),
                  ),

                  // --- 我的生词本（空态压缩为一行入口，不再用大幅插画与说明段）
                  SizedBox(height: density.blockGap),
                  SectionHeader(
                    title: context.t('profile.savedWords'),
                    subtitle: '${saved.length} ${context.t('common.words')}',
                    actionLabel:
                        saved.isEmpty ? null : context.t('common.viewAll'),
                    onAction:
                        saved.isEmpty ? null : () => Routes.openVocab(context),
                  ),
                  if (saved.isEmpty)
                    AppCard(
                      padding: EdgeInsets.symmetric(
                        horizontal: compact ? AppSpace.sm : AppSpace.lg,
                      ),
                      child: AppListTile(
                        key: const Key('profile.emptyVocabTile'),
                        leading: AppTileGlyph(
                          icon: Icons.style_outlined,
                          size: 36,
                        ),
                        title: context.t('profile.emptyTitle'),
                        subtitle: context.t('profile.emptyMessage'),
                        trailing: const Icon(
                          Icons.chevron_right_rounded,
                          size: 20,
                        ),
                        padding: EdgeInsets.symmetric(
                          vertical: compact ? AppSpace.sm : AppSpace.md,
                        ),
                        onTap: () => Routes.openVocab(context),
                      ),
                    )
                  else
                    AppCard(
                      padding: EdgeInsets.symmetric(
                        horizontal: compact ? AppSpace.sm : AppSpace.lg,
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
                              padding: EdgeInsets.symmetric(
                                vertical: compact ? AppSpace.sm : AppSpace.md,
                              ),
                              onTap: () => Routes.openVocab(context),
                            ),
                          const SizedBox(height: AppSpace.sm),
                          Divider(
                            height: 1,
                            thickness: AppStroke.hair,
                            color: p.lineSoft,
                          ),
                          const SizedBox(height: AppSpace.md),
                          AppButton(
                            key: const Key('profile.vocabStudy'),
                            label: vocabT(context, 'vocab.study.start'),
                            icon: Icons.school_rounded,
                            expand: true,
                            onPressed: () => openVocabStudy(context),
                          ),
                        ],
                      ),
                    ),

                  // --- 关于 ---------------------------------------------
                  SizedBox(height: compact ? AppSpace.xs : 0),
                  SectionHeader(title: context.t('profile.about')),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const NyonyaTileBand(height: 6),
                        SizedBox(height: compact ? AppSpace.md : AppSpace.lg),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          child: AspectRatio(
                            aspectRatio: compact ? 720 / 300 : 720 / 420,
                            child: Image.asset(
                              'assets/images/travel/about-cover.png',
                              fit: BoxFit.cover,
                              excludeFromSemantics: true,
                              errorBuilder: (_, __, ___) =>
                                  const SizedBox.shrink(),
                            ),
                          ),
                        ),
                        SizedBox(height: compact ? AppSpace.md : AppSpace.lg),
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
                                    context.t('about.slogan'),
                                    style: context.tt.labelSmall?.copyWith(
                                      color: p.clay,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.3,
                                      fontFamily: 'NotoSerifSC',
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
                          context.t('about.origin'),
                          key: const Key('profile.aboutOrigin'),
                          style: context.tt.bodyMedium?.copyWith(
                            color: p.ink,
                            height: 1.75,
                          ),
                        ),
                        SizedBox(height: compact ? AppSpace.md : AppSpace.lg),
                        tourAnchorIf(
                          embedded,
                          TourTargets.profileAboutNotes,
                          Container(
                            key: const Key('profile.about.whatsNew'),
                            decoration: BoxDecoration(
                              color: p.accentSoft,
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              border: Border.all(
                                color: fade(p.accent, 0.36),
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () => _openWhatsNewDialog(context),
                              child: Padding(
                                padding: const EdgeInsets.all(AppSpace.md),
                                child: Row(
                                  children: <Widget>[
                                    Container(
                                      width: 38,
                                      height: 38,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: fade(p.clay, 0.14),
                                        borderRadius:
                                            BorderRadius.circular(AppRadius.sm),
                                      ),
                                      child: Icon(
                                        Icons.newspaper_rounded,
                                        size: 20,
                                        color: p.clay,
                                      ),
                                    ),
                                    const SizedBox(width: AppSpace.md),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: <Widget>[
                                          Text(
                                            context.t('about.whatsNew.title'),
                                            style:
                                                context.tt.titleSmall?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            context
                                                .t('about.whatsNew.subtitle'),
                                            style:
                                                context.tt.bodySmall?.copyWith(
                                              color: p.inkSecondary,
                                              height: 1.45,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: AppSpace.sm),
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      size: 22,
                                      color: p.primary,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpace.md),
                        const Divider(height: 1),
                        const SizedBox(height: AppSpace.xs),
                        AppListTile(
                          key: const Key('profile.about.reopenGuide'),
                          leading: AppTileGlyph(
                            icon: Icons.explore_outlined,
                            size: 36,
                          ),
                          title: context.t('home.guide.reopen'),
                          subtitle: context.t('home.guide.reopenHint'),
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                            size: 20,
                          ),
                          onTap: () => showHomeGuideTour(context),
                        ),
                        AppListTile(
                          key: const Key('profile.about.reopenSpotlight'),
                          leading: AppTileGlyph(
                            icon: Icons.center_focus_strong_outlined,
                            size: 36,
                          ),
                          title: context.t('guide.tour.reopen'),
                          subtitle: context.t('guide.tour.reopenHint'),
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                            size: 20,
                          ),
                          onTap: () => _replayGuidedTour(context),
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
      ),
    );
  }

  Future<void> _pickAvatar(BuildContext context) async {
    final AppPalette p = context.palette;
    final LocalAccount? account = context.account.account;
    if (account == null) {
      await _openAccountSheet(context);
      return;
    }
    String selected = profileAvatarPresetFor(account.avatarId).id;
    if (account.avatarId == LocalAccount.customAvatarId &&
        account.customAvatarBytes != null) {
      selected = LocalAccount.customAvatarId;
    }
    Uint8List? customBytes = account.customAvatarBytes;
    bool pickingCustom = false;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      builder: (BuildContext sheetContext) {
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setSheetState) {
            Future<void> select(String id) async {
              setSheetState(() => selected = id);
              await ctx.account.updatePersonalization(avatarId: id);
            }

            Future<void> pickCustom() async {
              if (pickingCustom) {
                return;
              }
              setSheetState(() => pickingCustom = true);
              try {
                final Uint8List? raw = await chooseAvatarPhotoBytes();
                if (raw == null || !ctx.mounted) {
                  return;
                }
                final AvatarCropSource source = prepareAvatarCropSource(raw);
                // 选图与解码已完成：在进入裁切对话框前先收起按钮上的转圈，
                // 避免对话框下方无意义地持续动画，也避免加载态遮挡真实状态。
                if (ctx.mounted) {
                  setSheetState(() => pickingCustom = false);
                }
                final Uint8List? bytes =
                    await showAvatarCropDialog(ctx, source: source);
                if (bytes == null || !ctx.mounted) {
                  // 取消裁切：不生成、不写入头像字节，保留原有头像。
                  return;
                }
                final String encoded = base64Encode(bytes);
                setSheetState(() {
                  customBytes = bytes;
                  selected = LocalAccount.customAvatarId;
                });
                await ctx.account.updatePersonalization(
                  avatarId: LocalAccount.customAvatarId,
                  customAvatar: encoded,
                );
              } on Object catch (e) {
                if (ctx.mounted) {
                  messenger.showSnackBar(
                    SnackBar(content: Text(ctx.t(avatarImageErrorKey(e)))),
                  );
                }
              } finally {
                if (ctx.mounted) {
                  setSheetState(() => pickingCustom = false);
                }
              }
            }

            Future<void> removeCustom() async {
              setSheetState(() {
                customBytes = null;
                if (selected == LocalAccount.customAvatarId) {
                  selected = LocalAccount.defaultAvatarId;
                }
              });
              await ctx.account.updatePersonalization(
                avatarId: selected,
                customAvatar: '',
              );
            }

            return SafeArea(
              top: false,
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
                    Row(
                      children: <Widget>[
                        ProfileAvatar(
                          presetId: selected,
                          imageBytes: selected == LocalAccount.customAvatarId
                              ? customBytes
                              : null,
                          size: 52,
                          selected: true,
                        ),
                        const SizedBox(width: AppSpace.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                context.t('profile.changeAvatar'),
                                style: context.tt.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                context.t('profile.avatarHint'),
                                style: context.tt.bodySmall?.copyWith(
                                  color: p.inkSecondary,
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpace.md),
                    ProfileAvatarPicker(
                      selectedId: selected,
                      customImageBytes: customBytes,
                      pickingCustom: pickingCustom,
                      onSelected: (String id) async {
                        await select(id);
                      },
                      onPickCustom: () => pickCustom(),
                      onRemoveCustom:
                          customBytes == null ? null : () => removeCustom(),
                    ),
                    const SizedBox(height: AppSpace.md),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        key: const Key('profile.avatarDone'),
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: Text(context.t('common.done')),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    if (!context.mounted) {
      return;
    }
    messenger.showSnackBar(
      SnackBar(content: Text(context.t('profile.avatarSaved'))),
    );
  }

  Future<void> _replayGuidedTour(BuildContext context) async {
    if (!embedded) {
      await showHomeGuideTour(context);
      return;
    }
    final ShellNavigationController? navigation =
        ShellNavigationScope.maybeOf(context);
    final int originalTab = navigation?.index ?? 4;
    await showGuidedTour(
      context,
      onSelectTab: navigation == null ? null : navigation.select,
      markSeen: false,
    );
    if (context.mounted && navigation != null) {
      navigation.select(originalTab);
    }
  }

  Future<void> _pickDailyGoal(BuildContext context) async {
    final AppPalette p = context.palette;
    final SettingsController settings = context.settings;
    final int current = settings.dailyGoalMinutes;
    final int? picked = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      builder: (BuildContext ctx) {
        return SafeArea(
          top: false,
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
                  context.t('profile.dailyGoal'),
                  style: context.tt.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: AppSpace.md),
                DailyGoalSelect(
                  value: current,
                  onChanged: (int minutes) => Navigator.of(ctx).pop(minutes),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (picked == null || !context.mounted) {
      return;
    }
    settings.setDailyGoalMinutes(picked);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.tn(
          'profile.dailyGoalSaved',
          <String, String>{'n': '$picked'},
        )),
      ),
    );
  }

  Future<void> _pickSpeechRate(BuildContext context) async {
    final AppPalette p = context.palette;
    final SettingsController settings = context.settings;
    final double current = settings.speechRate;
    final double? picked = await showModalBottomSheet<double>(
      context: context,
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      builder: (BuildContext ctx) {
        return SafeArea(
          top: false,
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
                  context.t('profile.speechRate'),
                  style: context.tt.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: AppSpace.md),
                SpeechRateSelect(
                  value: current,
                  onChanged: (double rate) => Navigator.of(ctx).pop(rate),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (picked == null || !context.mounted) {
      return;
    }
    settings.setSpeechRate(picked);
  }

  Future<void> _openAccountSheet(BuildContext context) {
    return showAccountSheet(context, initial: context.account.account);
  }

  Future<void> _openUpdateDialog(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => const UpdateDialog(),
    );
  }

  Future<void> _openWhatsNewDialog(
    BuildContext context, {
    String version = AppMeta.version,
  }) {
    return showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => WhatsNewDialog(displayVersion: version),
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
