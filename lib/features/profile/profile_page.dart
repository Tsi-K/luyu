import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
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
import '../../design/tokens.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_chrome.dart';
import '../../design/widgets/app_empty_state.dart';
import '../../design/widgets/app_frame.dart';
import '../../design/widgets/app_list_tile.dart';
import '../../design/widgets/app_tag.dart';
import '../../design/widgets/fizz_decor.dart';
import '../../design/widgets/purpose_note.dart';
import '../../design/widgets/placeholders.dart';
import '../../design/widgets/section_header.dart';
import '../../design/widgets/font_picker.dart';
import '../../design/widgets/text_scale_picker.dart';
import '../../design/widgets/typography_settings_panel.dart';
import '../../design/travel_motifs.dart';
import '../assistant/ayou_assistant_scope.dart';
import '../assistant/ayou_assistant_controller.dart';
import '../home/home_guide_card.dart';
import '../guide/guided_tour.dart';
import '../guide/tour_targets.dart';
import '../shell/app_shell_navigation.dart';
import 'avatar_media.dart';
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
  final GlobalKey _learningPrefsCardKey =
      GlobalKey(debugLabel: 'profile.learningPreferences.card');
  Timer? _goalHighlightTimer;
  bool _goalHighlighted = false;
  bool _goalNavigationInFlight = false;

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
    _goalHighlightTimer?.cancel();
    if (embedded) {
      TabScrollRegistry.unregister(4, _scrollController);
    }
    _scrollController.dispose();
    super.dispose();
  }

  /// 工具条「学习目标」：滚到页内学习偏好卡并短暂高亮，不另造设置面板。
  Future<void> _revealLearningGoal() async {
    if (_goalNavigationInFlight) {
      return;
    }
    _goalNavigationInFlight = true;
    try {
      if (!_scrollController.hasClients) {
        return;
      }
      // 学习偏好卡在长列表里可能尚未构建：先回到顶部，再逐屏向下找到它。
      if (_learningPrefsCardKey.currentContext == null) {
        final ScrollPosition position = _scrollController.position;
        position.jumpTo(position.minScrollExtent);
        WidgetsBinding.instance.scheduleFrame();
        await WidgetsBinding.instance.endOfFrame;
      }
      int guard = 0;
      while (mounted &&
          _learningPrefsCardKey.currentContext == null &&
          guard++ < 24) {
        if (!_scrollController.hasClients) {
          return;
        }
        final ScrollPosition position = _scrollController.position;
        if (!position.hasContentDimensions ||
            position.pixels >= position.maxScrollExtent - 0.5) {
          break;
        }
        final double delta = math.max(150.0, position.viewportDimension * 0.58);
        position.jumpTo(
          math.min(position.maxScrollExtent, position.pixels + delta),
        );
        WidgetsBinding.instance.scheduleFrame();
        await WidgetsBinding.instance.endOfFrame;
      }
      if (!mounted) {
        return;
      }
      final BuildContext? targetContext = _learningPrefsCardKey.currentContext;
      if (targetContext == null) {
        return;
      }
      final Duration motion =
          AppMotion.resolve(context, const Duration(milliseconds: 280));
      await Scrollable.ensureVisible(
        targetContext,
        alignment: 0.06,
        duration: motion,
        curve: Curves.easeOutCubic,
      );
      if (!mounted) {
        return;
      }
      _goalHighlightTimer?.cancel();
      setState(() => _goalHighlighted = true);
      _goalHighlightTimer = Timer(const Duration(milliseconds: 1800), () {
        if (mounted) {
          setState(() => _goalHighlighted = false);
        }
      });
    } finally {
      _goalNavigationInFlight = false;
    }
  }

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
                tourAnchorIf(
                  embedded,
                  TourTargets.profileSettings,
                  ProfileQuickBar(
                    onSettings: () => Routes.openSettings(context),
                    onStudyGoal: () {
                      unawaited(_revealLearningGoal());
                    },
                    onCheckUpdate: () {
                      unawaited(_openUpdateDialog(context));
                    },
                  ),
                ),
              ],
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
                      padding: const EdgeInsets.all(AppSpace.lg),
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
                                size: 64,
                                showEditBadge: account != null,
                                tooltip: context.t('profile.changeAvatar'),
                                onTap: () => _pickAvatar(context),
                              ),
                              const SizedBox(width: AppSpace.lg),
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
                                          constraints: const BoxConstraints(
                                            minWidth: 40,
                                            minHeight: 40,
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
                          const SizedBox(height: AppSpace.sm),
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

                  // --- 学习偏好（直接生效，无需进设置页）----------------
                  const SizedBox(height: AppSpace.xl),
                  SectionHeader(title: context.t('profile.learningPrefs')),
                  KeyedSubtree(
                    key: _learningPrefsCardKey,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: <Widget>[
                        AppCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpace.lg,
                          ),
                          child: Column(
                            children: <Widget>[
                              AppListTile(
                                key: const Key('profile.dailyGoalTile'),
                                leading: AppTileGlyph(
                                  icon: Icons.track_changes_rounded,
                                  size: 36,
                                ),
                                title: context.t('profile.dailyGoal'),
                                subtitle: context.tn(
                                  'profile.dailyGoalValue',
                                  <String, String>{
                                    'n': '${settings.dailyGoalMinutes}',
                                  },
                                ),
                                trailing: const Icon(
                                  Icons.chevron_right_rounded,
                                  size: 20,
                                ),
                                showDivider: true,
                                onTap: () => _pickDailyGoal(context),
                              ),
                              AppListTile(
                                key: const Key('profile.pinyinTile'),
                                leading: AppTileGlyph(
                                  icon: Icons.translate_rounded,
                                  size: 36,
                                ),
                                title: context.t('profile.showPinyin'),
                                subtitle: context.t('profile.showPinyinHint'),
                                trailing: Switch(
                                  key: const Key('profile.pinyinSwitch'),
                                  value: settings.showPinyin,
                                  onChanged: settings.setShowPinyin,
                                ),
                                showDivider: true,
                                onTap: () => settings
                                    .setShowPinyin(!settings.showPinyin),
                              ),
                              AppListTile(
                                key: const Key('profile.speechRateTile'),
                                leading: AppTileGlyph(
                                  icon: Icons.record_voice_over_outlined,
                                  size: 36,
                                ),
                                title: context.t('profile.speechRate'),
                                subtitle: _speechRateLabel(
                                    context, settings.speechRate),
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
                                showDivider: false,
                                onTap: ayou == null ? null : ayou.toggleMuted,
                              ),
                            ],
                          ),
                        ),
                        // 短高亮描边叠在卡片上方：不影响布局，也不拦截点击。
                        Positioned.fill(
                          child: IgnorePointer(
                            child: AnimatedOpacity(
                              key: const ValueKey<String>(
                                'profile.learningPrefs.highlight',
                              ),
                              opacity: _goalHighlighted ? 1 : 0,
                              duration: AppMotion.resolve(
                                context,
                                AppMotion.base,
                              ),
                              curve: Curves.easeOut,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.lg),
                                  border: Border.all(
                                    color: p.primary,
                                    width: 2.5,
                                  ),
                                  boxShadow: <BoxShadow>[
                                    BoxShadow(
                                      color: fade(
                                        p.primary,
                                        p.isDark ? 0.45 : 0.30,
                                      ),
                                      blurRadius: 18,
                                      spreadRadius: 1,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // --- 收藏的生词 ----------------------------------------
                  PurposeNote(_profileText(
                    context,
                    '「我的」用来管理你的学习身份与偏好：换头像、写签名、核对岗位和等级，设定每日目标、拼音、示范音语速与阿游提醒，收藏生词，调整字号、语言和主题；更新、账号与识别模型仍可从条目或右上角齿轮进入。',
                    'Me manages your learner identity and preferences: avatar, personal note, role and level, daily goal, pinyin, demo audio speed and Ayou reminders, saved words, text size, language and theme. Updates, account and speech models remain available from the list or the top-right gear.',
                    'Saya mengurus identiti dan pilihan pembelajaran anda: avatar, nota peribadi, peranan dan tahap, sasaran harian, pinyin, kelajuan audio demo dan peringatan Ayou, perkataan disimpan, saiz teks, bahasa dan tema. Kemas kini, akaun dan model pertuturan kekal tersedia daripada senarai atau ikon gear di kanan atas.',
                  )),
                  const SizedBox(height: AppSpace.md),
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
                          leading: const TypographyGlyph(),
                          title: context.t('profile.typography'),
                          subtitle: typographySummary,
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                            size: 20,
                          ),
                          showDivider: true,
                          onTap: () => showTypographySettingsSheet(context),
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
                          onTap: () => showLanguageSheet(context),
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
                          onTap: () => showAppearanceSheet(context),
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
                        const NyonyaTileBand(height: 6),
                        const SizedBox(height: AppSpace.lg),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          child: AspectRatio(
                            aspectRatio: 720 / 420,
                            child: Image.asset(
                              'assets/images/travel/about-cover.png',
                              fit: BoxFit.cover,
                              excludeFromSemantics: true,
                              errorBuilder: (_, __, ___) =>
                                  const SizedBox.shrink(),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpace.lg),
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
                        const SizedBox(height: AppSpace.sm),
                        Text(
                          context.t('profile.aboutBody'),
                          style: context.tt.bodySmall?.copyWith(
                            color: p.inkSecondary,
                            height: 1.7,
                          ),
                        ),
                        const SizedBox(height: AppSpace.lg),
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
                final Uint8List? bytes = await pickAndPrepareCustomAvatar();
                if (bytes == null || !ctx.mounted) {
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
    final List<int> options = <int>{
      5,
      10,
      15,
      20,
      30,
      45,
      current,
    }.toList()
      ..sort();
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
                  style: context.tt.titleSmall,
                ),
                const SizedBox(height: AppSpace.sm),
                Wrap(
                  spacing: AppSpace.sm,
                  runSpacing: AppSpace.sm,
                  children: <Widget>[
                    for (final int minutes in options)
                      ChoiceChip(
                        key: ValueKey<String>('profile.goalOption.$minutes'),
                        label: Text(context.tn(
                          'profile.goalMinutes',
                          <String, String>{'n': '$minutes'},
                        )),
                        selected: minutes == current,
                        onSelected: (_) => Navigator.of(ctx).pop(minutes),
                      ),
                  ],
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
    final List<double> options = <double>{0.8, 0.9, 1.0, current}.toList()
      ..sort();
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
                  style: context.tt.titleSmall,
                ),
                const SizedBox(height: AppSpace.sm),
                for (final double rate in options)
                  AppListTile(
                    key: ValueKey<String>(
                      'profile.speechRateOption.${rate.toStringAsFixed(1)}',
                    ),
                    title: _speechRateLabel(context, rate),
                    trailing: (rate - current).abs() < 0.001
                        ? Icon(
                            Icons.check_circle_rounded,
                            size: 20,
                            color: p.primary,
                          )
                        : null,
                    showDivider: rate != options.last,
                    onTap: () => Navigator.of(ctx).pop(rate),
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

String _profileText(BuildContext context, String zh, String en, String ms) {
  switch (context.language) {
    case AppLanguage.zh:
      return zh;
    case AppLanguage.en:
      return en;
    case AppLanguage.ms:
      return ms;
  }
}

String _speechRateLabel(BuildContext context, double rate) {
  if ((rate - 0.8).abs() < 0.01) {
    return context.t('profile.speechSlow');
  }
  if ((rate - 0.9).abs() < 0.01) {
    return context.t('profile.speechStandard');
  }
  if ((rate - 1.0).abs() < 0.01) {
    return context.t('profile.speechNatural');
  }
  return '${rate.toStringAsFixed(1)}×';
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
