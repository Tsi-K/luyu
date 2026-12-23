import 'package:flutter/material.dart';

import '../../content/content_models.dart';
import '../../content/place_names.dart';
import '../../content/content_scope.dart';
import '../../content/guide_photo.dart';
import '../../core/app_language.dart';
import '../../core/app_scope.dart';
import '../../core/account.dart';
import '../../core/router.dart';
import '../../design/app_density.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_frame.dart';
import '../../design/widgets/placeholders.dart';
import '../../design/widgets/purpose_note.dart';
import '../../design/widgets/section_header.dart';
import '../../design/travel_motifs.dart';
import '../profile/profile_avatar.dart';
import '../academy/academy_controller.dart';
import '../guide/tour_targets.dart';
import '../shell/app_shell_navigation.dart';
import '../vocab/vocab_study_entry.dart';

/// 首页 = 每日起点：只保留「今天说一句」「继续上次」和三条学习主线的入口，
/// 不再把课程目录、口语训练、推荐列表、统计和岗位短句重复堆在一页里。
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  String _greeting(BuildContext context) {
    final String? name = context.account.account?.name.trim();
    return name == null || name.isEmpty ? '你好' : '你好，$name';
  }

  static String _weekdayZh(int weekday) {
    const List<String> names = <String>[
      '周一',
      '周二',
      '周三',
      '周四',
      '周五',
      '周六',
      '周日',
    ];
    return names[(weekday - 1).clamp(0, 6)];
  }

  _TodayLine? _pickTodayLine(
    ContentBundle content,
    LearningController learning,
    String roleId,
  ) {
    final List<ExpressionGroup> groups = content.expressions.groups
        .toList(growable: false)
      ..sort((ExpressionGroup a, ExpressionGroup b) => a.order - b.order);
    final List<ExpressionGroup> ordered = <ExpressionGroup>[
      ...groups.where((ExpressionGroup g) => g.roleId == roleId),
      ...groups.where((ExpressionGroup g) =>
          g.roleId == null &&
          _preferredGroupsForRole(roleId).contains(_groupKey(g.id))),
      ...groups.where((ExpressionGroup g) =>
          g.roleId != null && g.roleId != roleId ||
          g.roleId == null &&
              !_preferredGroupsForRole(roleId).contains(_groupKey(g.id))),
    ];
    _TodayLine? first;
    for (final ExpressionGroup group in ordered) {
      final List<ContentItem> items = group.items.toList(growable: false)
        ..sort((ContentItem a, ContentItem b) => a.order - b.order);
      for (final ContentItem item in items) {
        first ??= _TodayLine(item: item, groupTitle: group.title.zh);
        if (!learning.isItemDone(item.id)) {
          return _TodayLine(item: item, groupTitle: group.title.zh);
        }
      }
    }
    return first;
  }

  /// 内容里的组 id 带 `exp.` 前缀，偏好表里只写语义名。
  String _groupKey(String id) => id.startsWith('exp.') ? id.substring(4) : id;

  /// 岗位相关的表达组排在前面，但不是只给这几组——其余照常往后排。
  List<String> _preferredGroupsForRole(String roleId) {
    switch (roleId) {
      case 'guide':
      case 'interpreter':
        return <String>['tour', 'dining', 'shopping'];
      case 'frontdesk':
      case 'housekeeping':
      case 'homestay':
        return <String>['checkin', 'room', 'emergency'];
      case 'fnb':
        return <String>['dining', 'service'];
      case 'retail':
        return <String>['shopping', 'service'];
      default:
        return const <String>[];
    }
  }

  void _openModule(BuildContext context, int tab) {
    final ShellNavigationController? navigation =
        ShellNavigationScope.maybeOf(context);
    if (navigation != null) {
      navigation.select(tab);
      return;
    }
    // 脱离主框架的独立预览兜底：仍直达对应页面。
    switch (tab) {
      case 1:
        Routes.openCourses(context);
        break;
      case 2:
        Routes.openAcademy(context);
        break;
      case 3:
        Routes.openProgressTab(context);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AppDensity density = AppDensity.of(context);
    final LearningController learning = context.learning;
    final ContentBundle content = ContentScope.of(context).bundle;
    final AcademyController academy = context.academy;

    final GuideScript resumeScript = content.guide.scripts.first;
    final String roleId =
        context.account.account?.roleId.trim().isNotEmpty == true
            ? context.account.account!.roleId.trim()
            : context.settings.onboardingRoleId;
    final _TodayLine? todayLine = _pickTodayLine(content, learning, roleId);
    final DateTime now = DateTime.now();
    // 日期与问候保持中文；只把课程元信息（句数、城市）按界面语言显示。
    final String dateLine =
        '${_weekdayZh(now.weekday)} · ${now.month} 月 ${now.day} 日';
    final int contentCount = content.expressions.itemCount +
        content.guide.scripts.length +
        content.dialogue.scenes.length +
        content.oral.tasks.length;

    final Widget header = Row(
      children: <Widget>[
        const BrandMark(size: 34),
        const SizedBox(width: AppSpace.sm + 2),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                context.t('app.name'),
                style: context.tt.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.4,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                context.t('app.subtitle'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpace.md),
        Tooltip(
          message: context.t('nav.profile'),
          child: _TapPulse(
            child: Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                key: const ValueKey<String>('home.avatar'),
                customBorder: const CircleBorder(),
                focusColor: Colors.transparent,
                hoverColor: fade(p.primary, 0.12),
                splashColor: fade(p.primary, 0.18),
                highlightColor: fade(p.primary, 0.10),
                onTap: () => _openModule(context, 4),
                child: ProfileAvatar(
                  presetId: context.account.account?.avatarId,
                  imageBytes: context.account.account?.avatarId ==
                          LocalAccount.customAvatarId
                      ? context.account.account?.customAvatarBytes
                      : null,
                  size: 44,
                ),
              ),
            ),
          ),
        ),
      ],
    );

    final Widget greetingBlock = _GreetingBlock(
      dateLine: dateLine,
      greeting: _greeting(context),
      streakDays: learning.streakDays,
    );
    final Widget? todayBlock = todayLine == null
        ? null
        : TourAnchor(
            target: TourTargets.homeToday,
            child: _TodayHeroCard(
              item: todayLine.item,
              groupTitle: todayLine.groupTitle,
            ),
          );
    final Widget resume = _ResumeCard(script: resumeScript);

    final List<Widget> modules = <Widget>[
      TourAnchor(
        target: TourTargets.homeCourses,
        child: _HomeModuleCard(
          key: const ValueKey<String>('home.module.courses'),
          icon: Icons.menu_book_rounded,
          color: p.primary,
          toneIndex: 0,
          title: context.t('home.module.courses.title'),
          subtitle: context.t('home.module.courses.subtitle'),
          meta: context.tn(
            'home.module.courses.meta',
            <String, String>{'n': '$contentCount'},
          ),
          onTap: () => _openModule(context, 1),
        ),
      ),
      const SizedBox(height: AppSpace.sm),
      _HomeModuleCard(
        key: const ValueKey<String>('home.module.academy'),
        icon: Icons.explore_rounded,
        color: p.accent,
        toneIndex: 1,
        title: context.t('home.module.academy.title'),
        subtitle: context.t('home.module.academy.subtitle'),
        meta: context.tn(
          'home.module.academy.meta',
          <String, String>{
            'done': '${academy.dailyDoneCount}',
            'due': '${academy.dueReviewCount()}',
          },
        ),
        onTap: () => _openModule(context, 2),
      ),
      const SizedBox(height: AppSpace.sm),
      _HomeModuleCard(
        key: const ValueKey<String>('home.module.progress'),
        icon: Icons.insights_rounded,
        color: p.success,
        toneIndex: 2,
        title: context.t('home.module.progress.title'),
        subtitle: context.t('home.module.progress.subtitle'),
        meta: context.tn(
          'home.module.progress.meta',
          <String, String>{
            'minutes': '${learning.totalMinutes}',
            'days': '${learning.streakDays}',
          },
        ),
        onTap: () => _openModule(context, 3),
      ),
    ];
    final Widget modulesSection = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SectionHeader(
          kicker: context.t('home.modules.kicker'),
          title: context.t('home.modules.title'),
          subtitle: context.t('home.modules.lead'),
        ),
        const SizedBox(height: AppSpace.xs),
        PurposeNote(_homeText(
          context,
          '三条主线各管一件事：课程用来学新内容，闯关带着目标练，进度只看成长记录。',
          'Each track has one job: Courses to learn, Challenges to practise with a goal, Progress to see how far you have come.',
          'Setiap laluan ada peranan: Kursus untuk belajar, Cabaran untuk berlatih dengan sasaran, Kemajuan untuk melihat perkembangan.',
        )),
        const SizedBox(height: AppSpace.sm),
        ...modules,
      ],
    );

    final double sectionGap = density.sectionGap;
    return AppCompactScope(
      child: Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        bottom: false,
        child: AppScrollView(
          maxWidth: AppLayout.homeMaxWidth,
          tourTab: 0,
          children: <Widget>[
            header,
            SizedBox(height: density.compact ? AppSpace.md : AppSpace.xl),
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                if (constraints.maxWidth < 900) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      greetingBlock,
                      const SizedBox(height: AppSpace.xs),
                      PurposeNote(_homeText(
                        context,
                        '这里是你每天的第一步：先练今日一句，再继续上次的讲解；想自己找内容，就从下面的三条主线进入。',
                        'Start here each day: say today’s line, continue your last guide, or choose a track below to explore.',
                        'Mulakan di sini setiap hari: sebut ayat hari ini, teruskan panduan terakhir, atau pilih laluan di bawah.',
                      )),
                      SizedBox(
                        height: density.compact ? AppSpace.md : AppSpace.lg,
                      ),
                      if (todayBlock != null) ...<Widget>[
                        todayBlock,
                        SizedBox(height: sectionGap),
                      ],
                      modulesSection,
                      SizedBox(
                        height: density.compact ? AppSpace.sm : AppSpace.md,
                      ),
                      const VocabStudyEntryCard(
                        key: ValueKey<String>('home.vocabStudy'),
                      ),
                      SizedBox(height: sectionGap),
                      resume,
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      flex: 56,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          greetingBlock,
                          const SizedBox(height: AppSpace.sm),
                          PurposeNote(_homeText(
                            context,
                            '这里是你每天的第一步：先练今日一句，再继续上次的讲解；想自己找内容，就从右侧三条主线进入。',
                            'Start here each day: say today’s line, continue your last guide, or choose a track on the right to explore.',
                            'Mulakan di sini setiap hari: sebut ayat hari ini, teruskan panduan terakhir, atau pilih laluan di kanan.',
                          )),
                          const SizedBox(height: AppSpace.lg),
                          if (todayBlock != null) ...<Widget>[
                            todayBlock,
                            const SizedBox(height: AppSpace.section),
                          ],
                          resume,
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpace.x3l),
                    Expanded(
                      flex: 44,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          modulesSection,
                          const SizedBox(height: AppSpace.md),
                          const VocabStudyEntryCard(
                            key: ValueKey<String>('home.vocabStudy'),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
            SizedBox(height: density.compact ? AppSpace.lg : AppSpace.x2l),
            const _HomeFooter(),
          ],
        ),
      ),
      ),
    );
  }
}

/// 三条学习主线入口卡：每张都说明「这里能做什么」，点击切换对应一级标签。
class _HomeModuleCard extends StatelessWidget {
  const _HomeModuleCard({
    super.key,
    required this.icon,
    required this.color,
    this.toneIndex,
    required this.title,
    required this.subtitle,
    required this.meta,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final int? toneIndex;
  final String title;
  final String subtitle;
  final String meta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AppDensity density = AppDensity.of(context);
    final EdgeInsets cardPadding = EdgeInsets.all(density.cardPaddingTight);
    final double iconBox = density.compact ? 38 : 44;
    final double iconSize = density.compact ? 20 : 22;
    final double iconGap = density.compact ? AppSpace.sm : AppSpace.md;
    final AppFizzTheme? fizz = p.fizz;
    final int? tone = toneIndex;
    if (fizz != null && tone != null) {
      final Color wash = fizz.wash(tone);
      final Color onWash = fizz.onWash(tone);
      final Color pop = fizz.pop(tone);
      final Color onPop = fizz.onPop(tone);
      return AppCard(
        padding: cardPadding,
        onTap: onTap,
        backgroundColor: wash,
        borderColor: fade(onWash, 0.12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: iconBox,
              height: iconBox,
              decoration: BoxDecoration(
                color: pop,
                borderRadius: BorderRadius.circular(AppRadius.md),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: fade(pop, 0.28),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(icon, size: iconSize, color: onPop),
            ),
            SizedBox(width: iconGap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: context.tt.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      height: 1.4,
                      color: onWash,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: context.tt.bodySmall?.copyWith(
                      color: onWash,
                      height: 1.55,
                    ),
                  ),
                  const SizedBox(height: AppSpace.sm),
                  Text(
                    meta,
                    style: context.tt.labelSmall?.copyWith(
                      color: onWash,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.sm),
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: fade(onWash, 0.14),
                ),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  size: 16,
                  color: onWash,
                ),
              ),
            ),
          ],
        ),
      );
    }
    return AppCard(
      padding: cardPadding,
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: iconBox,
            height: iconBox,
            decoration: BoxDecoration(
              color: fade(color, p.isDark ? 0.22 : 0.12),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(icon, size: iconSize, color: color),
          ),
          SizedBox(width: iconGap),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: context.tt.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: context.tt.bodySmall?.copyWith(
                    color: p.inkSecondary,
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: AppSpace.sm),
                Text(
                  meta,
                  style: context.tt.labelSmall?.copyWith(
                    color: p.inkMuted,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.sm),
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(
              Icons.arrow_forward_rounded,
              size: 18,
              color: p.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _TodayLine {
  const _TodayLine({required this.item, required this.groupTitle});

  final ContentItem item;
  final String groupTitle;
}

/// 岗位短句卡：只露出当前岗位最靠前的两句，点标题或句子分别进入列表/详情。
class _GreetingBlock extends StatelessWidget {
  const _GreetingBlock({
    required this.dateLine,
    required this.greeting,
    required this.streakDays,
  });

  final String dateLine;
  final String greeting;
  final int streakDays;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AppFizzTheme? fizz = p.fizz;
    final String streakText =
        '${context.t('home.streak')} $streakDays ${context.t('home.days')}';
    final TextStyle? pillStyle = context.tt.labelSmall?.copyWith(
      color: fizz?.onPop(3) ?? p.inkSecondary,
      fontWeight: fizz == null ? null : FontWeight.w700,
      letterSpacing: 0.2,
    );
    final Widget greetingColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          dateLine,
          style: context.tt.labelSmall?.copyWith(
            color: p.inkMuted,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: AppSpace.xs),
        Text(
          greeting,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: context.tt.displayMedium?.copyWith(
            fontWeight: FontWeight.w600,
            height: 1.2,
            letterSpacing: 0.4,
          ),
        ),
      ],
    );
    final Widget streakPill = Container(
          padding:
              const EdgeInsets.symmetric(horizontal: AppSpace.md, vertical: 7),
          decoration: BoxDecoration(
            color: fizz?.pop(3) ?? p.surface,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(
              color: fizz == null ? p.lineSoft : Colors.transparent,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.local_fire_department_outlined,
                size: 15,
                color: fizz?.onPop(3) ?? p.clay,
              ),
              const SizedBox(width: AppSpace.xs),
              Flexible(
                child: Text(
                  streakText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: pillStyle,
                ),
              ),
            ],
          ),
        );
    // 手机端 / 长英文、马来文 + 特大字号：连续学习胶囊可能比剩余宽度更宽，
    // 用 TextPainter 实测；放不下时让胶囊换到问候语下方，而不是挤出屏幕。
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final TextPainter painter = TextPainter(
          text: TextSpan(text: streakText, style: pillStyle),
          maxLines: 1,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout();
        // 图标 15 + 间距 4 + 内边距 24 + 描边 2。
        final double pillWidth = painter.width.ceilToDouble() + 45;
        painter.dispose();
        final bool stackVertically =
            constraints.maxWidth - pillWidth - AppSpace.md < 120;
        if (stackVertically) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              greetingColumn,
              const SizedBox(height: AppSpace.sm),
              streakPill,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            Expanded(child: greetingColumn),
            const SizedBox(width: AppSpace.md),
            streakPill,
          ],
        );
      },
    );
  }
}

/// 今日开口一句：深色焦点卡，挑一句还没学过的表达，直接从「听」进入跟读。
class _TodayHeroCard extends StatefulWidget {
  const _TodayHeroCard({required this.item, required this.groupTitle});

  final ContentItem item;
  final String groupTitle;

  @override
  State<_TodayHeroCard> createState() => _TodayHeroCardState();
}

class _TodayHeroCardState extends State<_TodayHeroCard> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final ContentItem item = widget.item;
    final String groupTitle = widget.groupTitle;
    final AppPalette p = context.palette;
    final AppDensity density = AppDensity.of(context);
    final AppFizzTheme? fizz = p.fizz;
    final Color fg = fizz?.onGradient ?? (p.isDark ? p.ink : p.onPrimary);
    final Color gold = fizz?.onGradient ?? const Color(0xFFF6D58C);
    final Color top =
        fizz?.gradient.first ?? (p.isDark ? p.primarySoft : p.primary);
    final Color bottom =
        fizz?.gradient.last ?? (p.isDark ? p.surfaceMuted : p.primaryPressed);
    // 宽屏时把授权实拍裁成一张双子塔小照片，放到今日一句卡右上角：
    // 复制大楼与连接桥在这个竖裁里都完整可见，用户一眼就能认出马来西亚地标。
    // 窄屏/大字号下不占用正文宽度，只保留暗纹与地点行。
    final bool showPostcard = MediaQuery.sizeOf(context).width >= 700;
    final String aux = switch (context.language) {
      AppLanguage.zh => item.text.en.isNotEmpty ? item.text.en : item.text.ms,
      AppLanguage.en => item.text.en.isNotEmpty ? item.text.en : item.text.ms,
      AppLanguage.ms => item.text.ms.isNotEmpty ? item.text.ms : item.text.en,
    };
    return Listener(
      onPointerDown: (_) {
        if (!_pressed) {
          setState(() => _pressed = true);
        }
      },
      onPointerUp: (_) {
        if (_pressed) {
          setState(() => _pressed = false);
        }
      },
      onPointerCancel: (_) {
        if (_pressed) {
          setState(() => _pressed = false);
        }
      },
      child: AnimatedScale(
        key: const ValueKey<String>('home.todayCard'),
        scale: _pressed ? 0.992 : (_hovered ? 1.012 : 1.0),
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: fizz?.gradient ?? <Color>[top, bottom],
              ),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => Routes.openExpression(context, item),
                onHover: (bool value) {
                  if (_hovered != value) {
                    setState(() => _hovered = value);
                  }
                },
                onHighlightChanged: (bool value) {
                  if (_pressed != value) {
                    setState(() => _pressed = value);
                  }
                },
                focusColor: Colors.transparent,
                hoverColor: fade(fg, 0.07),
                splashColor: fade(fg, 0.20),
                highlightColor: fade(fg, 0.10),
                child: Stack(
                  children: <Widget>[
                    Positioned.fill(
                      child: IgnorePointer(
                        child: Opacity(
                          // 让右侧双子塔实拍更清楚；左侧仍由深玉渐层压住以保证正文对比度。
                          opacity: p.isDark ? 0.34 : 0.42,
                          child: Image.asset(
                            'assets/images/guide/petronas.jpg',
                            fit: BoxFit.cover,
                            alignment: Alignment.centerRight,
                            excludeFromSemantics: true,
                            errorBuilder: (_, __, ___) =>
                                const SizedBox.shrink(),
                          ),
                        ),
                      ),
                    ),
                    if (fizz != null) ...<Widget>[
                      // 汽水主题的多色气泡：放在右侧、压在渐变遮罩下方，
                      // 既让同一张焦点卡出现紫 / 珊瑚 / 薄荷等颜色，也不抢正文。
                      Positioned(
                        right: -34,
                        top: 10,
                        child: IgnorePointer(
                          child: Container(
                            width: 168,
                            height: 168,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: fade(fizz.pop(0), 0.62),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        right: showPostcard ? 118 : -22,
                        bottom: -42,
                        child: IgnorePointer(
                          child: Container(
                            width: 138,
                            height: 138,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: fade(fizz.pop(1), 0.58),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        right: showPostcard ? 34 : 30,
                        top: 146,
                        child: IgnorePointer(
                          child: Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: fade(fizz.pop(2), 0.52),
                            ),
                          ),
                        ),
                      ),
                    ],
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            stops: fizz == null
                                ? const <double>[0, 0.52, 1]
                                : const <double>[0, 0.60, 1],
                            colors: <Color>[
                              top,
                              fade(top, fizz == null ? 0.88 : 0.94),
                              fade(bottom, fizz == null ? 0.48 : 0.76),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: SongketMotif(
                        color: gold,
                        opacity: fizz == null ? 0.16 : 0.12,
                        cell: 30,
                      ),
                    ),
                    Positioned(
                      right: -54,
                      top: -70,
                      child: IgnorePointer(
                        child: Container(
                          width: 200,
                          height: 200,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: fade(fg, 0.06),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: -36,
                      bottom: -78,
                      child: IgnorePointer(
                        child: Container(
                          width: 160,
                          height: 160,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border:
                                Border.all(color: fade(fg, 0.08), width: 1.2),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 12,
                      top: -30,
                      child: IgnorePointer(
                        child: Text(
                          '“',
                          style: TextStyle(
                            fontSize: 132,
                            height: 1,
                            fontWeight: FontWeight.w700,
                            color: fade(fg, 0.10),
                          ),
                        ),
                      ),
                    ),
                    if (showPostcard)
                      Positioned(
                        right: 20,
                        top: 56,
                        child: IgnorePointer(
                          child: Transform.rotate(
                            angle: 0.028,
                            child: Container(
                              width: 104,
                              height: 132,
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF8EC),
                                borderRadius: BorderRadius.circular(11),
                                border: Border.all(
                                  color: fade(
                                    const Color(0xFFF6D58C),
                                    p.isDark ? 0.72 : 0.90,
                                  ),
                                ),
                                boxShadow: <BoxShadow>[
                                  BoxShadow(
                                    color: fade(
                                      const Color(0xFF000000),
                                      p.isDark ? 0.34 : 0.20,
                                    ),
                                    blurRadius: 16,
                                    offset: const Offset(0, 7),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(7),
                                child: Image.asset(
                                  'assets/images/guide/petronas.jpg',
                                  fit: BoxFit.cover,
                                  alignment: Alignment.center,
                                  excludeFromSemantics: true,
                                  errorBuilder: (_, __, ___) =>
                                      const SizedBox.shrink(),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        density.compact ? AppSpace.lg : AppSpace.xl,
                        density.compact ? AppSpace.lg : AppSpace.xl,
                        showPostcard
                            ? 138
                            : (density.compact ? AppSpace.lg : AppSpace.xl),
                        density.compact ? AppSpace.md : AppSpace.lg,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: <Widget>[
                              Flexible(
                                child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: fade(fg, 0.14),
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.pill),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    Icon(
                                      Icons.place_rounded,
                                      size: 14,
                                      color: gold,
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        context.t('home.todayLine'),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: context.tt.labelSmall?.copyWith(
                                          color: fg,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: 0.4,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              ),
                              const SizedBox(width: AppSpace.sm),
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: fade(fg, 0.12),
                                ),
                                child: Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 17,
                                  color: fg,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(
                            height: density.compact ? AppSpace.md : AppSpace.xl,
                          ),
                          Text(
                            item.text.zh,
                            style: context.tt.displaySmall?.copyWith(
                              color: fg,
                              fontWeight: FontWeight.w600,
                              height: 1.4,
                              letterSpacing: 0.4,
                              fontFamily: 'NotoSerifSC',
                            ),
                          ),
                          if (item.text.pinyin.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 6),
                            Text(
                              item.text.pinyin,
                              style: context.tt.bodyMedium?.copyWith(
                                color: fade(fg, 0.72),
                                letterSpacing: 0.2,
                              ),
                            ),
                          ],
                          if (aux.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 4),
                            Text(
                              aux,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: context.tt.bodySmall?.copyWith(
                                color: fade(fg, 0.80),
                                height: 1.55,
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSpace.sm),
                          Row(
                            children: <Widget>[
                              Icon(
                                Icons.travel_explore_rounded,
                                size: 14,
                                color: gold,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  context.t('home.hero.place'),
                                  key:
                                      const ValueKey<String>('home.hero.place'),
                                  style: context.tt.labelSmall?.copyWith(
                                    color: gold,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(
                            height: density.compact ? AppSpace.md : AppSpace.xl,
                          ),
                          Row(
                            children: <Widget>[
                              Icon(
                                Icons.graphic_eq_rounded,
                                size: 16,
                                color: fade(fg, 0.72),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  context.t('home.todayLineHint'),
                                  style: context.tt.labelSmall?.copyWith(
                                    color: fade(fg, 0.68),
                                    height: 1.45,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpace.sm),
                              // 窄屏 + 大字号时分组胶囊可能比剩余空间更宽：
                              // 限制最大宽度并单行省略，避免整行右侧溢出。
                              ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 140),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: fade(fg, 0.12),
                                    borderRadius:
                                        BorderRadius.circular(AppRadius.pill),
                                    border: Border.all(color: fade(fg, 0.16)),
                                  ),
                                  child: Text(
                                    groupTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: context.tt.labelSmall?.copyWith(
                                      color: fg,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.2,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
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

class _HomeFooter extends StatelessWidget {
  const _HomeFooter();

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(height: AppStroke.hair, color: p.lineSoft),
        const SizedBox(height: AppSpace.lg),
        Row(
          children: <Widget>[
            const BrandMark(size: 30),
            const SizedBox(width: AppSpace.sm + 2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    context.t('app.name'),
                    style: context.tt.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    context.t('app.tagline'),
                    style: context.tt.labelSmall?.copyWith(
                      color: p.inkMuted,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// 继续学习卡片：真实讲解稿封面 + 标题。
class _ResumeCard extends StatelessWidget {
  const _ResumeCard({required this.script});

  final GuideScript script;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AppDensity density = AppDensity.of(context);
    final double cardHeight = density.compact ? 176 : 216;
    final bool hasImage = guideImagePath(script.id) != null;
    return AppCard(
      padding: EdgeInsets.zero,
      clip: true,
      elevated: true,
      onTap: () => Routes.openGuide(context, script),
      child: SizedBox(
        height: cardHeight,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            if (hasImage)
              GuidePhoto(id: script.id, height: cardHeight, borderRadius: 0)
            else
              ColoredBox(color: p.primary),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: <double>[0, 0.45, 1],
                  colors: <Color>[
                    Color(0x66000000),
                    Color(0x1A000000),
                    Color(0xCC000000),
                  ],
                ),
              ),
            ),
            Positioned(
              left: AppSpace.md,
              top: AppSpace.md,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.sm + 2,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.42),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  context.t('board.guide.kicker'),
                  style: context.tt.labelSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(
                density.compact ? AppSpace.md : AppSpace.xl,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: <Widget>[
                        Text(
                          context.t('home.resume'),
                          style: context.tt.labelSmall?.copyWith(
                            color: Colors.white70,
                            letterSpacing: 1.4,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          script.title.zh,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: context.tt.headlineSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          context.localized(
                            '${script.sentences.length} 句 · '
                                '${localizedPlaceName(script.city, context.language)}',
                            '${script.sentences.length} sentences · '
                                '${localizedPlaceName(script.city, context.language)}',
                            '${script.sentences.length} ayat · '
                                '${localizedPlaceName(script.city, context.language)}',
                          ),
                          style: context.tt.bodySmall?.copyWith(
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpace.md),
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.16),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.24),
                      ),
                    ),
                    child: const Icon(
                      Icons.arrow_forward_rounded,
                      size: 18,
                      color: Colors.white,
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
}

class _TapPulse extends StatefulWidget {
  const _TapPulse({required this.child});

  final Widget child;

  @override
  State<_TapPulse> createState() => _TapPulseState();
}

String _homeText(BuildContext context, String zh, String en, String ms) {
  switch (context.language) {
    case AppLanguage.zh:
      return zh;
    case AppLanguage.en:
      return en;
    case AppLanguage.ms:
      return ms;
  }
}

class _TapPulseState extends State<_TapPulse> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) {
      setState(() => _pressed = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
