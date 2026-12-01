import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/glyphs.dart';
import '../../core/router.dart';
import '../../data/mock_data.dart';
import '../../data/models.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_chrome.dart';
import '../../design/widgets/app_empty_state.dart';
import '../../design/widgets/app_frame.dart';
import '../../design/widgets/app_tag.dart';
import '../../design/widgets/placeholders.dart';

/// 场景课程列表：搜索 + 主题/难度筛选 + 卡片列表。
class CoursesPage extends StatefulWidget {
  const CoursesPage({super.key, this.embedded = false});

  /// 作为底部导航的一级页时为 true（不显示返回键）。
  final bool embedded;

  @override
  State<CoursesPage> createState() => _CoursesPageState();
}

class _CoursesPageState extends State<CoursesPage> {
  final TextEditingController _search = TextEditingController();
  String? _theme;
  Level? _level;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool get _hasFilter =>
      _search.text.trim().isNotEmpty || _theme != null || _level != null;

  List<Scene> _filter() {
    final String q = _search.text.trim().toLowerCase();
    return MockData.scenes.where((Scene s) {
      final bool byQuery = q.isEmpty ||
          s.title.zh.toLowerCase().contains(q) ||
          s.title.en.toLowerCase().contains(q) ||
          s.subtitle.zh.toLowerCase().contains(q) ||
          s.roleId.contains(q);
      final bool byTheme = _theme == null || s.theme.name == _theme;
      final bool byLevel = _level == null || s.level == _level;
      return byQuery && byTheme && byLevel;
    }).toList(growable: false);
  }

  void _clear() {
    setState(() {
      _search.clear();
      _theme = null;
      _level = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final List<Scene> scenes = _filter();

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            AppTopBar(
              title: context.t('course.title'),
              subtitle: context.t('course.subtitle'),
              back: !widget.embedded,
              border: false,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.page),
              child: _SearchField(
                controller: _search,
                hint: context.t('course.searchHint'),
                onChanged: (_) => setState(() {}),
                onClear: () {
                  _search.clear();
                  setState(() {});
                },
              ),
            ),
            const SizedBox(height: AppSpace.md),
            SizedBox(
              height: 38,
              // 主题多于一屏时右缘渐隐，读起来是「可横向滑动」而不是被切掉。
              child: _EdgeFade(
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.page,
                  ),
                  children: <Widget>[
                    AppChoiceChip(
                      label: context.t('common.all'),
                      selected: _theme == null,
                      onTap: () => setState(() => _theme = null),
                    ),
                    for (final LessonTheme theme in LessonTheme.values)
                      Padding(
                        padding: const EdgeInsets.only(left: AppSpace.sm),
                        child: AppChoiceChip(
                          label: theme.label,
                          selected: _theme == theme.name,
                          onTap: () => setState(
                            () => _theme =
                                _theme == theme.name ? null : theme.name,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpace.sm + 2),
            SizedBox(
              height: 38,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.page,
                ),
                children: <Widget>[
                  for (final Level level in Level.values)
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpace.sm),
                      child: AppChoiceChip(
                        label: '${level.code} · ${level.label}',
                        selected: _level == level,
                        onTap: () => setState(
                          () => _level = _level == level ? null : level,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.md),
            Expanded(
              child: scenes.isEmpty
                  ? AppEmptyState(
                      title: context.t('course.empty'),
                      message: context.t('course.emptyHint'),
                      actionLabel: _hasFilter ? '清空筛选' : null,
                      onAction: _hasFilter ? _clear : null,
                    )
                  : ContentFrame(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpace.page,
                        AppSpace.xs,
                        AppSpace.page,
                        AppSpace.x2l,
                      ),
                      child: ListView.separated(
                        padding: EdgeInsets.zero,
                        itemCount: scenes.length,
                        separatorBuilder: (BuildContext context, int index) =>
                            const SizedBox(height: AppSpace.md),
                        itemBuilder: (BuildContext context, int index) =>
                            _SceneRow(scene: scenes[index]),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.hint,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: p.line, width: AppStroke.hair),
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.search_rounded, size: 20, color: p.inkMuted),
          const SizedBox(width: AppSpace.sm),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              style: context.tt.bodyMedium,
              cursorColor: p.primary,
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: hint,
                hintStyle: context.tt.bodyMedium?.copyWith(
                  color: p.inkMuted,
                ),
              ),
            ),
          ),
          if (controller.text.isNotEmpty)
            GestureDetector(
              onTap: onClear,
              child: Icon(
                Icons.close_rounded,
                size: 18,
                color: p.inkMuted,
              ),
            ),
        ],
      ),
    );
  }
}

class _SceneRow extends StatelessWidget {
  const _SceneRow({required this.scene});

  final Scene scene;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool done = context.learning.isSceneDone(scene.id);
    final QuizResult? result = context.learning.resultFor(scene.id);

    return AppCard(
      padding: EdgeInsets.zero,
      clip: true,
      onTap: () => Routes.openLesson(context, scene.id),
      child: SizedBox(
        height: 136,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SceneCover(
              tone: CoverPalette.byIndex(scene.toneIndex),
              variant: scene.artVariant,
              height: 136,
              width: 104,
              radius: 0,
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.md + 2,
                  AppSpace.md,
                  AppSpace.md,
                  AppSpace.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        AppTag(
                          label: scene.theme.label,
                          dense: true,
                          icon: themeGlyph(scene.theme.name),
                        ),
                        const Spacer(),
                        if (done)
                          const AppTag(
                            label: '已完成',
                            tone: AppTagTone.success,
                            dense: true,
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      scene.title.of(context.language),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.tt.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      scene.subtitle.of(context.language),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.tt.bodySmall?.copyWith(
                        color: p.inkMuted,
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: <Widget>[
                        Icon(Icons.schedule_rounded,
                            size: 13, color: p.inkMuted),
                        const SizedBox(width: 3),
                        Text(
                          '${scene.minutes}${context.t('common.minutes')}',
                          style: context.tt.labelSmall?.copyWith(
                            color: p.inkMuted,
                          ),
                        ),
                        const SizedBox(width: AppSpace.sm),
                        Text(
                          '${scene.level.code} · ${scene.vocabIds.length}'
                          '${context.t('common.words')}',
                          style: context.tt.labelSmall?.copyWith(
                            color: p.inkMuted,
                          ),
                        ),
                        const Spacer(),
                        if (result != null)
                          Text(
                            '${(result.ratio * 100).round()}%',
                            style: context.tt.labelSmall?.copyWith(
                              color: p.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          )
                        else
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: p.inkMuted,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 横向列表的右缘渐隐遮罩：内容超出一屏时给出「还能滑」的提示。
class _EdgeFade extends StatelessWidget {
  const _EdgeFade({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (Rect bounds) => const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: <Color>[
          Color(0xFFFFFFFF),
          Color(0xFFFFFFFF),
          Color(0x00FFFFFF)
        ],
        stops: <double>[0, 0.9, 1],
      ).createShader(bounds),
      child: child,
    );
  }
}
