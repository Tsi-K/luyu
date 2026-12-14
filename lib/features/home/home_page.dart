import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/glyphs.dart';
import '../../core/router.dart';
import '../../content/content_models.dart';
import '../../content/content_scope.dart';
import '../../data/mock_data.dart';
import '../../data/models.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_frame.dart';
import '../../design/widgets/app_list_tile.dart';
import '../../design/widgets/app_progress.dart';
import '../../design/widgets/placeholders.dart';
import '../../design/widgets/section_header.dart';
import 'board_grid.dart';

/// 首页：今日任务 + 继续学习 + 场景推荐。
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  static const List<String> _weekdays = <String>[
    '周一',
    '周二',
    '周三',
    '周四',
    '周五',
    '周六',
    '周日',
  ];

  String _greeting(BuildContext context) {
    final String? name = context.account.account?.name.trim();
    return name == null || name.isEmpty ? '你好' : '你好，$name';
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final LearningController learning = context.learning;
    final ContentBundle content = ContentScope.of(context).bundle;

    final Scene resumeScene = _resumeScene(learning);
    final List<Scene> recommended = MockData.scenes
        .where(
            (Scene s) => !learning.isSceneDone(s.id) && s.id != resumeScene.id)
        .take(6)
        .toList(growable: false);

    final DateTime now = DateTime.now();
    final String dateLine =
        '${_weekdays[now.weekday - 1]} · ${now.month} 月 ${now.day} 日';

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        bottom: false,
        child: AppScrollView(
          children: <Widget>[
            // --- 顶部问候 -------------------------------------------------
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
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
                        _greeting(context),
                        style: context.tt.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${context.t('home.streak')} '
                        '${learning.streakDays} ${context.t('home.days')}',
                        style: context.tt.bodySmall?.copyWith(
                          color: p.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.md),
                GestureDetector(
                  onTap: () => Routes.openProfile(context),
                  child: AvatarMark(
                    initials: context.account.account?.name.characters
                            .take(2)
                            .toString() ??
                        '旅',
                    size: 48,
                    toneIndex: 1,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.xl),

            // --- 继续上次的课 ---------------------------------------------
            _ResumeCard(scene: resumeScene),
            const SizedBox(height: AppSpace.section),

            // --- 四板块 ---------------------------------------------------
            SectionHeader(
              title: context.t('board.section'),
              subtitle: '${content.itemCount} 条内容',
            ),
            BoardGrid(bundle: content),
            const SizedBox(height: AppSpace.section),

            // --- 口语训练台 -----------------------------------------------
            SectionHeader(
              title: context.t('practice.section'),
              subtitle: '${learning.practisedCount} 条练过',
            ),
            AppCard(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.lg,
                AppSpace.xs,
                AppSpace.lg,
                AppSpace.xs,
              ),
              child: Column(
                children: <Widget>[
                  AppListTile(
                    title: context.t('practice.randomQa'),
                    subtitle: context.t('practice.randomQaHint'),
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpace.md,
                    ),
                    showDivider: true,
                    leading: AppTileGlyph(
                      icon: Icons.forum_outlined,
                      color: p.primary,
                      size: 38,
                    ),
                    trailing: Text(
                      '${content.oral.byType('randomQa').length} 题',
                      style: context.tt.labelSmall?.copyWith(
                        color: p.inkMuted,
                      ),
                    ),
                    onTap: () => Routes.openRandomQa(context),
                  ),
                  AppListTile(
                    title: context.t('practice.guide'),
                    subtitle: context.t('practice.guideHint'),
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpace.md,
                    ),
                    showDivider: true,
                    leading: AppTileGlyph(
                      icon: Icons.campaign_outlined,
                      color: p.clay,
                      size: 38,
                    ),
                    trailing: Text(
                      '${content.oral.byType('guidePractice').length} 篇',
                      style: context.tt.labelSmall?.copyWith(
                        color: p.inkMuted,
                      ),
                    ),
                    onTap: () => Routes.openGuidePractice(context),
                  ),
                  AppListTile(
                    title: context.t('practice.itinerary'),
                    subtitle: context.t('practice.itineraryHint'),
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpace.md,
                    ),
                    leading: AppTileGlyph(
                      icon: Icons.map_outlined,
                      color: p.success,
                      size: 38,
                    ),
                    trailing: Text(
                      '${content.oral.byType('itinerary').length} 份',
                      style: context.tt.labelSmall?.copyWith(
                        color: p.inkMuted,
                      ),
                    ),
                    onTap: () => Routes.openItinerary(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.section),

            // --- 今日任务 -------------------------------------------------
            SectionHeader(
              title: context.t('home.todayTask'),
              kicker: context.t('common.today'),
              subtitle: learning.todayProgress >= 1
                  ? context.t('home.allDone')
                  : '${context.t('home.todayProgress')} '
                      '${(learning.todayProgress * 100).round()}%',
            ),
            AppCard(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.lg,
                AppSpace.lg,
                AppSpace.lg,
                AppSpace.xs,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  AppProgressBar(
                    value: learning.todayProgress,
                    height: 6,
                    label: context.t('home.todayProgress'),
                    trailing:
                        '${learning.todayDoneMinutes} / ${_totalTaskMinutes()} '
                        '${context.t('common.minutes')}',
                  ),
                  const SizedBox(height: AppSpace.md),
                  for (int i = 0; i < MockData.todayTasks.length; i++)
                    AppListTile(
                      title: MockData.todayTasks[i].title,
                      subtitle: MockData.todayTasks[i].meta,
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpace.md,
                      ),
                      showDivider: i < MockData.todayTasks.length - 1,
                      leading: AppTileGlyph(
                        icon: glyphFor(MockData.todayTasks[i].iconKey),
                        color: learning.isTaskDone(MockData.todayTasks[i].id)
                            ? p.success
                            : p.primary,
                        size: 38,
                      ),
                      trailing: _TaskCheck(
                        done: learning.isTaskDone(MockData.todayTasks[i].id),
                        onTap: () =>
                            learning.toggleTask(MockData.todayTasks[i].id),
                      ),
                      onTap: () => _openTask(context, MockData.todayTasks[i]),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.section),

            // --- 场景推荐 -------------------------------------------------
            SectionHeader(
              title: context.t('home.recommend'),
              actionLabel: context.t('common.viewAll'),
              onAction: () => Routes.openCourses(context),
            ),
            SizedBox(
              height: 214,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                itemCount: recommended.length,
                separatorBuilder: (BuildContext context, int index) =>
                    const SizedBox(width: AppSpace.md),
                itemBuilder: (BuildContext context, int index) =>
                    _SceneMiniCard(scene: recommended[index]),
              ),
            ),
            const SizedBox(height: AppSpace.section),

            // --- 本周目标 -------------------------------------------------
            Row(
              children: <Widget>[
                Expanded(
                  child: AppCard(
                    tone: AppCardTone.muted,
                    padding: const EdgeInsets.all(AppSpace.lg),
                    child: MetricBlock(
                      value: '${learning.weeklyMinutes}',
                      unit: context.t('common.minutes'),
                      label: context.t('home.weekGoal'),
                      color: p.primary,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: AppCard(
                    tone: AppCardTone.muted,
                    padding: const EdgeInsets.all(AppSpace.lg),
                    child: MetricBlock(
                      value: '${learning.completedSceneCount}',
                      unit: '/ ${MockData.scenes.length}',
                      label: context.t('progress.scenesDone'),
                      color: p.clay,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.x2l),
            Center(
              child: Text(
                context.t('app.tagline'),
                style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static int _totalTaskMinutes() {
    int sum = 0;
    for (final TaskItem t in MockData.todayTasks) {
      sum += t.minutes;
    }
    return sum;
  }

  static Scene _resumeScene(LearningController learning) {
    for (final Scene s in MockData.scenes) {
      if (!learning.isSceneDone(s.id)) {
        return s;
      }
    }
    return MockData.scenes.first;
  }

  static void _openTask(BuildContext context, TaskItem task) {
    switch (task.id) {
      case 't_vocab':
        Routes.openVocab(context);
        break;
      case 't_dialogue':
        Routes.openLesson(context, 'nasi');
        break;
      case 't_quiz':
        Routes.openQuiz(context, 'nasi');
        break;
      default:
        Routes.openCourses(context);
        break;
    }
  }
}

/// 继续学习卡片：封面 + 最新一课。
class _ResumeCard extends StatelessWidget {
  const _ResumeCard({required this.scene});

  final Scene scene;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      clip: true,
      onTap: () => Routes.openLesson(context, scene.id),
      child: SizedBox(
        height: 196,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            SceneCover(
              tone: CoverPalette.byIndex(scene.toneIndex),
              variant: scene.artVariant,
              height: 196,
              radius: 0,
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpace.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpace.sm + 2,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: fade(Colors.white, 0.22),
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          border: Border.all(color: fade(Colors.white, 0.3)),
                        ),
                        child: Text(
                          context.t('home.resume'),
                          style: context.tt.labelSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    scene.title.of(context.language),
                    style: context.tt.headlineSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    scene.subtitle.of(context.language),
                    style: context.tt.bodySmall?.copyWith(
                      color: fade(Colors.white, 0.82),
                    ),
                  ),
                  const SizedBox(height: AppSpace.md),
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.play_circle_fill_rounded,
                        size: 20,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${scene.level.label} · ${scene.minutes} '
                        '${context.t('common.minutes')}',
                        style: context.tt.labelMedium?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        scene.theme.label,
                        style: context.tt.labelSmall?.copyWith(
                          color: fade(Colors.white, 0.7),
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
    );
  }
}

/// 横向推荐卡。
class _SceneMiniCard extends StatelessWidget {
  const _SceneMiniCard({required this.scene});

  final Scene scene;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return SizedBox(
      width: 224,
      child: AppCard(
        padding: EdgeInsets.zero,
        clip: true,
        onTap: () => Routes.openLesson(context, scene.id),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            SceneCover(
              tone: CoverPalette.byIndex(scene.toneIndex),
              variant: scene.artVariant,
              height: 104,
              width: double.infinity,
              radius: 0,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.md + 2,
                AppSpace.md,
                AppSpace.md + 2,
                AppSpace.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    scene.title.of(context.language),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.tt.titleSmall?.copyWith(height: 1.4),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: <Widget>[
                      Icon(
                        themeGlyph(scene.theme.name),
                        size: 14,
                        color: p.inkMuted,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          scene.theme.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.tt.labelSmall?.copyWith(
                            color: p.inkMuted,
                          ),
                        ),
                      ),
                      Text(
                        '${scene.minutes}′',
                        style: context.tt.labelSmall?.copyWith(
                          color: p.inkMuted,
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
    );
  }
}

/// 任务勾选按钮。
class _TaskCheck extends StatelessWidget {
  const _TaskCheck({required this.done, required this.onTap});

  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: AppMotion.fast,
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: done ? p.success : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: done ? p.success : p.line,
            width: AppStroke.thick,
          ),
        ),
        child: done
            ? Icon(Icons.check_rounded, size: 18, color: p.inkInverse)
            : const SizedBox.shrink(),
      ),
    );
  }
}
