import 'package:flutter/material.dart';

import '../../content/content_models.dart';
import '../../content/content_purpose.dart';
import '../../content/content_schema.dart';
import '../../content/content_scope.dart';
import '../../content/content_taxonomy.dart';
import '../../content/scene_photo.dart';
import '../../core/app_language.dart';
import '../../core/app_scope.dart';
import '../../core/level_guide.dart';
import '../../core/proficiency.dart';
import '../../core/router.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_chrome.dart';
import '../../design/widgets/app_empty_state.dart';
import '../../design/widgets/app_frame.dart';
import '../../design/widgets/app_tag.dart';
import '../../design/widgets/content_audience_tag.dart';
import '../../design/widgets/purpose_note.dart';
import '../board/course_module_chrome.dart';
import 'scenario_groups.dart';

enum ScenarioBrowseMode { list, byRole }

/// 情景对话的唯一独立模块页（四个课程板块之一）。
///
/// 与常用表达、导览讲解、口语训练同级：从课程总览第三步 push 进来，
/// 有返回顶栏、统一封面、用途说明、搜索筛选与「接下来」卡片。同一批
/// 24 个情景只在内容包里存一份，这里提供「全部情景 / 按岗位」两种视图，
/// 两者共享同一组搜索与筛选条件及同一条真实对话详情入口。
class ScenarioBrowserPage extends StatefulWidget {
  const ScenarioBrowserPage({
    super.key,
    this.initialMode = ScenarioBrowseMode.list,
  });

  /// 旧岗位场景深链可指定直接进入按岗位视图；仍是同一个浏览器。
  final ScenarioBrowseMode initialMode;

  @override
  State<ScenarioBrowserPage> createState() => _ScenarioBrowserPageState();
}

class _ScenarioBrowserPageState extends State<ScenarioBrowserPage> {
  final TextEditingController _search = TextEditingController();
  String? _group;
  String? _level;
  String? _audience;
  late ScenarioBrowseMode _mode = widget.initialMode;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool get _hasFilter =>
      _search.text.trim().isNotEmpty ||
      _group != null ||
      _level != null ||
      _audience != null;

  void _clear() {
    setState(() {
      _search.clear();
      _group = null;
      _level = null;
      _audience = null;
    });
  }

  static const List<String> _groupOrder = <String>[
    'travel',
    'stay',
    'dining',
    'money',
    'other',
  ];

  String _groupOf(String topic) {
    switch (topic) {
      case 'directions':
      case 'ticket':
      case 'tour':
      case 'weather':
      case 'taxi':
      case 'pickup':
        return 'travel';
      case 'checkin':
      case 'room':
      case 'luggage':
      case 'facilities':
      case 'laundry':
      case 'maintenance':
      case 'lost':
        return 'stay';
      case 'food':
      case 'dining':
      case 'recommend':
      case 'allergy':
        return 'dining';
      case 'shopping':
      case 'bargain':
      case 'refund':
      case 'payment':
      case 'bank':
        return 'money';
      default:
        return 'other';
    }
  }

  List<DialogueScene> _filter(
    List<DialogueScene> all,
    String currentRole,
  ) {
    final String q = _search.text.trim().toLowerCase();
    final List<DialogueScene> matched = all.where((DialogueScene s) {
      final bool byQuery = q.isEmpty ||
          s.title.zh.toLowerCase().contains(q) ||
          s.title.en.toLowerCase().contains(q) ||
          s.title.ms.toLowerCase().contains(q) ||
          sceneTopicName(s.topic, AppLanguage.zh).toLowerCase().contains(q) ||
          sceneTopicName(s.topic, AppLanguage.en).toLowerCase().contains(q) ||
          sceneTopicName(s.topic, AppLanguage.ms).toLowerCase().contains(q);
      final bool byGroup = _group == null || _groupOf(s.topic) == _group;
      final bool byLevel = _level == null || s.level == _level;
      final bool mine = s.audience == ContentAudience.role &&
          currentRole.isNotEmpty &&
          s.roleId == currentRole;
      final bool byAudience = switch (_audience) {
        'general' => s.audience == ContentAudience.general,
        'myRole' => mine,
        'other' => !mine && s.audience != ContentAudience.general,
        _ => true,
      };
      return byQuery && byGroup && byLevel && byAudience;
    }).toList(growable: false);
    return matched.toList(growable: false)
      ..sort((DialogueScene a, DialogueScene b) {
        final int ra = contentAudienceRank(a.audience, a.roleId, currentRole);
        final int rb = contentAudienceRank(b.audience, b.roleId, currentRole);
        return ra != rb ? ra - rb : a.order - b.order;
      });
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final ContentBundle bundle = ContentScope.of(context).bundle;
    final List<DialogueScene> all = bundle.dialogue.scenes;
    final Set<String> present = <String>{
      for (final DialogueScene s in all) _groupOf(s.topic),
    };
    final List<String> groups = <String>[
      for (final String g in _groupOrder)
        if (present.contains(g)) g,
    ];
    final String currentRole = currentContentRole(context);
    final List<DialogueScene> scenes = _filter(all, currentRole);
    final CourseModuleProgress progress =
        courseModuleProgress(context, BoardId.dialogue);
    final bool byRole = _mode == ScenarioBrowseMode.byRole;

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            const AppTopBar(back: true, border: false),
            Expanded(
              child: AppScrollView(
                children: <Widget>[
                  CourseModuleHero(
                    board: BoardId.dialogue,
                    countLine: courseModuleCountLine(
                        context, bundle, BoardId.dialogue),
                    done: progress.done,
                    total: progress.total,
                  ),
                  const SizedBox(height: AppSpace.md),
                  PurposeNote(courseModulePurpose(context, BoardId.dialogue)),
                  const SizedBox(height: AppSpace.xl),
                  _FilterPanel(
                    search: _search,
                    searchHint: context.t('course.searchHint'),
                    clearSearchLabel: context.t('scenario.browser.clearSearch'),
                    onSearchChanged: (_) => setState(() {}),
                    onClearSearch: () {
                      _search.clear();
                      setState(() {});
                    },
                    byRole: byRole,
                    onModeChanged: (ScenarioBrowseMode mode) =>
                        setState(() => _mode = mode),
                    groups: groups,
                    group: _group,
                    onGroupChanged: (String? value) =>
                        setState(() => _group = value),
                    audience: _audience,
                    onAudienceChanged: (String? value) =>
                        setState(() => _audience = value),
                    level: _level,
                    onLevelChanged: (String? value) =>
                        setState(() => _level = value),
                    levelGuideLabel: context.t('courses.levelGuide'),
                    onLevelGuide: () => showLevelGuideSheet(context),
                  ),
                  const SizedBox(height: AppSpace.md),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            context.tn(
                              'scenario.browser.results',
                              <String, String>{'n': '${scenes.length}'},
                            ),
                            key: const ValueKey<String>(
                              'scenario.resultCount',
                            ),
                            style: context.tt.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      if (_hasFilter)
                        TextButton(
                          key: const ValueKey<String>('scenario.clearFilters'),
                          onPressed: _clear,
                          style: TextButton.styleFrom(
                            minimumSize: const Size(44, 44),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpace.sm,
                            ),
                          ),
                          child: Text(context.t('course.clearFilter')),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.xs),
                  if (scenes.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpace.xl,
                      ),
                      child: AppEmptyState(
                        title: context.t('course.empty'),
                        message: context.t('course.emptyHint'),
                        actionLabel:
                            _hasFilter ? context.t('course.clearFilter') : null,
                        onAction: _hasFilter ? _clear : null,
                      ),
                    )
                  else if (byRole)
                    ScenarioGroupedList(scenes: scenes)
                  else
                    for (final DialogueScene scene in scenes)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpace.md),
                        child: _ScenarioCard(scene: scene),
                      ),
                  const SizedBox(height: AppSpace.xl),
                  const CourseNextStepCard(board: BoardId.dialogue),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterPanel extends StatelessWidget {
  const _FilterPanel({
    required this.search,
    required this.searchHint,
    required this.clearSearchLabel,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.byRole,
    required this.onModeChanged,
    required this.groups,
    required this.group,
    required this.onGroupChanged,
    required this.audience,
    required this.onAudienceChanged,
    required this.level,
    required this.onLevelChanged,
    required this.levelGuideLabel,
    required this.onLevelGuide,
  });

  final TextEditingController search;
  final String searchHint;
  final String clearSearchLabel;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final bool byRole;
  final ValueChanged<ScenarioBrowseMode> onModeChanged;
  final List<String> groups;
  final String? group;
  final ValueChanged<String?> onGroupChanged;
  final String? audience;
  final ValueChanged<String?> onAudienceChanged;
  final String? level;
  final ValueChanged<String?> onLevelChanged;
  final String levelGuideLabel;
  final VoidCallback onLevelGuide;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Widget searchField = _SearchField(
      controller: search,
      hint: searchHint,
      clearLabel: clearSearchLabel,
      onChanged: onSearchChanged,
      onClear: onClearSearch,
    );
    final Widget modeToggle = _ModeToggle(
      byRole: byRole,
      onChanged: onModeChanged,
    );
    return Container(
      padding: const EdgeInsets.all(AppSpace.lg),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: p.lineSoft, width: AppStroke.hair),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Semantics(
            header: true,
            child: Row(
              children: <Widget>[
                Icon(Icons.tune_rounded, size: 19, color: p.primary),
                const SizedBox(width: AppSpace.sm),
                Expanded(
                  child: Text(
                    context.t('scenario.browser.filtersLabel'),
                    style: context.tt.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.md),
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              if (constraints.maxWidth >= 720) {
                return Row(
                  children: <Widget>[
                    Expanded(child: searchField),
                    const SizedBox(width: AppSpace.md),
                    SizedBox(width: 236, child: modeToggle),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  searchField,
                  const SizedBox(height: AppSpace.sm),
                  modeToggle,
                ],
              );
            },
          ),
          const SizedBox(height: AppSpace.md),
          _FilterRow(
            label: context.t('scenario.browser.topic'),
            children: <Widget>[
              AppChoiceChip(
                key: const ValueKey<String>('scenario.topic.all'),
                label: context.t('scenario.browser.allTopics'),
                selected: group == null,
                onTap: () => onGroupChanged(null),
              ),
              for (final String value in groups)
                Padding(
                  padding: const EdgeInsets.only(left: AppSpace.sm),
                  child: AppChoiceChip(
                    key: ValueKey<String>('scenario.topic.$value'),
                    label: context.t('course.group.$value'),
                    selected: group == value,
                    onTap: () => onGroupChanged(group == value ? null : value),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          _FilterRow(
            label: context.t('scenario.browser.audience'),
            children: <Widget>[
              for (final (String? value, String key) in <(String?, String)>[
                (null, 'taxonomy.filterAll'),
                ('general', 'taxonomy.filterGeneral'),
                ('myRole', 'taxonomy.filterMyRole'),
                ('other', 'taxonomy.filterOther'),
              ])
                Padding(
                  padding: EdgeInsets.only(
                    left: value == null ? 0 : AppSpace.sm,
                  ),
                  child: AppChoiceChip(
                    key: ValueKey<String>(
                      'scenario.audience.${value ?? 'all'}',
                    ),
                    label: context.t(key),
                    selected: audience == value,
                    onTap: () => onAudienceChanged(
                      audience == value ? null : value,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          _FilterRow(
            label: context.t('scenario.browser.level'),
            children: <Widget>[
              AppChoiceChip(
                key: const ValueKey<String>('scenario.level.all'),
                label: context.t('scenario.browser.allLevels'),
                selected: level == null,
                onTap: () => onLevelChanged(null),
              ),
              for (final String code
                  in CefrLevel.ordered.map((CefrLevel l) => l.code))
                Padding(
                  padding: const EdgeInsets.only(left: AppSpace.sm),
                  child: AppChoiceChip(
                    key: ValueKey<String>('scenario.level.$code'),
                    label: levelLabel(context, code),
                    selected: level == code,
                    onTap: () => onLevelChanged(level == code ? null : code),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.xs),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              key: const ValueKey<String>('scenario.levelGuide'),
              onPressed: onLevelGuide,
              style: TextButton.styleFrom(
                minimumSize: const Size(44, 44),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.sm,
                ),
              ),
              icon: const Icon(Icons.info_outline_rounded, size: 16),
              label: Text(levelGuideLabel),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterRow extends StatelessWidget {
  const _FilterRow({required this.label, required this.children});

  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        SizedBox(
          width: 72,
          child: Text(
            label,
            style: context.tt.labelSmall?.copyWith(
              color: p.inkSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.hardEdge,
            child: Row(children: children),
          ),
        ),
      ],
    );
  }
}

class _ModeToggle extends StatelessWidget {
  const _ModeToggle({required this.byRole, required this.onChanged});

  final bool byRole;
  final ValueChanged<ScenarioBrowseMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          context.t('scenario.browser.modeLabel'),
          style: context.tt.labelSmall?.copyWith(
            color: p.inkSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpace.xs),
        Row(
          children: <Widget>[
            Expanded(
              child: AppChoiceChip(
                key: const ValueKey<String>('courses.sceneMode.list'),
                label: context.t('scenario.browser.modeAll'),
                selected: !byRole,
                onTap: () => onChanged(ScenarioBrowseMode.list),
              ),
            ),
            const SizedBox(width: AppSpace.sm),
            Expanded(
              child: AppChoiceChip(
                key: const ValueKey<String>('courses.sceneMode.role'),
                label: context.t('scenario.browser.modeRole'),
                selected: byRole,
                onTap: () => onChanged(ScenarioBrowseMode.byRole),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.hint,
    required this.clearLabel,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final String hint;
  final String clearLabel;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Container(
      height: 48,
      padding: const EdgeInsets.only(left: AppSpace.md, right: 2),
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
              key: const ValueKey<String>('scenario.searchField'),
              controller: controller,
              onChanged: onChanged,
              textInputAction: TextInputAction.search,
              style: context.tt.bodyMedium,
              cursorColor: p.primary,
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: hint,
                hintStyle: context.tt.bodyMedium?.copyWith(color: p.inkMuted),
              ),
            ),
          ),
          if (controller.text.isNotEmpty)
            IconButton(
              key: const ValueKey<String>('scenario.searchClear'),
              onPressed: onClear,
              tooltip: clearLabel,
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              icon: Icon(Icons.close_rounded, size: 19, color: p.inkMuted),
            ),
        ],
      ),
    );
  }
}

class _ScenarioCard extends StatelessWidget {
  const _ScenarioCard({required this.scene});

  final DialogueScene scene;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool done = context.learning.isItemDone(scene.id);
    return AppCard(
      key: ValueKey<String>('scenario.scene.${scene.id}'),
      padding: EdgeInsets.zero,
      clip: true,
      onTap: () => Routes.openDialogue(context, scene),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 104,
            height: 124,
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                ScenePhoto(
                  topic: scene.topic,
                  width: 104,
                  height: 124,
                  gradient: true,
                ),
                Positioned(
                  left: AppSpace.sm,
                  right: AppSpace.sm,
                  bottom: AppSpace.sm,
                  child: Text(
                    sceneTopicName(scene.topic, context.language),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.tt.labelSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.md,
                AppSpace.md,
                AppSpace.md,
                AppSpace.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Wrap(
                    spacing: AppSpace.sm,
                    runSpacing: AppSpace.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      AppTag(label: scene.level, dense: true),
                      if (done)
                        AppTag(
                          label: context.t('course.learned'),
                          tone: AppTagTone.success,
                          dense: true,
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.xs),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          localizedSceneTitle(scene, context.language),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: context.tt.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(width: AppSpace.xs),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: p.inkMuted,
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: <Widget>[
                      ContentAudienceTag(
                        audience: scene.audience,
                        roleId: scene.roleId,
                      ),
                      const SizedBox(width: AppSpace.sm),
                      Expanded(
                        child: Text(
                          '${scene.exchanges.length} ${context.t('common.rounds')} · ${scene.level}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.tt.bodySmall
                              ?.copyWith(color: p.inkSecondary),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.xs),
                  Wrap(
                    spacing: AppSpace.md,
                    runSpacing: 2,
                    children: <Widget>[
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(Icons.volume_up_rounded,
                              size: 14, color: p.primary),
                          const SizedBox(width: 4),
                          Text(
                            context.t('course.audioReady'),
                            style: context.tt.labelSmall
                                ?.copyWith(color: p.primary),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(Icons.chat_bubble_outline_rounded,
                              size: 13, color: p.inkMuted),
                          const SizedBox(width: 3),
                          Text(
                            '${scene.exchanges.length} ${context.t('board.unit.exchanges')}',
                            style: context.tt.labelSmall
                                ?.copyWith(color: p.inkMuted),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
