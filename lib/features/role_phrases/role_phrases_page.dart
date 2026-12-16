import 'package:flutter/material.dart';

import '../../content/content_models.dart';
import '../../content/content_scope.dart';
import '../../core/app_scope.dart';
import '../../core/level_guide.dart';
import '../../core/router.dart';
import '../../data/mock_data.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_chrome.dart';
import '../../design/widgets/app_frame.dart';
import '../../design/widgets/app_list_tile.dart';
import '../../design/widgets/app_tag.dart';
import '../../design/widgets/section_header.dart';

/// 岗位短句：只列当前岗位的表达，按 Pre-A1 / A1 / A2 分组。
///
/// 句子本身还是普通表达条目，点开进入同一个详情页，因此示范音、
/// 跟读与自评录音全部复用，不会出现两套学习记录。
class RolePhrasesPage extends StatelessWidget {
  const RolePhrasesPage({super.key, this.roleId});

  final String? roleId;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final String current = context.account.account?.roleId.trim().isNotEmpty == true
        ? context.account.account!.roleId.trim()
        : context.settings.onboardingRoleId;
    final String id = roleId ?? current;
    final String roleName =
        MockData.roleById(id)?.name.of(context.language) ?? id;
    final List<ExpressionGroup> groups = ContentScope.of(context)
        .bundle
        .expressions
        .groups
        .where((ExpressionGroup g) => g.roleId == id)
        .toList(growable: false)
      ..sort((ExpressionGroup a, ExpressionGroup b) => a.order.compareTo(b.order));
    final List<ContentItem> items = <ContentItem>[
      for (final ExpressionGroup g in groups)
        ...g.items.toList(growable: false)
          ..sort((ContentItem a, ContentItem b) => a.order.compareTo(b.order)),
    ];
    final List<String> levels = items
        .map((ContentItem it) => it.level)
        .toSet()
        .toList()
      ..sort();
    final int done = items
        .where((ContentItem it) => context.learning.isItemDone(it.id))
        .length;

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            AppTopBar(
              eyebrow: context.t('rolePhrases.title'),
              title: roleName,
              back: true,
            ),
            Expanded(
              child: AppScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.page,
                  AppSpace.sm,
                  AppSpace.page,
                  AppSpace.x3l + 48,
                ),
                children: <Widget>[
                  AppCard(
                    tone: AppCardTone.primary,
                    padding: const EdgeInsets.all(AppSpace.lg),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        AppTileGlyph(
                          icon: Icons.record_voice_over_outlined,
                          size: 44,
                        ),
                        const SizedBox(width: AppSpace.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                context.t('rolePhrases.lead'),
                                style: context.tt.bodyMedium?.copyWith(
                                  height: 1.6,
                                ),
                              ),
                              const SizedBox(height: AppSpace.sm),
                              Wrap(
                                spacing: AppSpace.xs,
                                runSpacing: AppSpace.xs,
                                children: <Widget>[
                                  AppTag(
                                    label: context.tn(
                                      'rolePhrases.count',
                                      <String, String>{'n': '${items.length}'},
                                    ),
                                    dense: true,
                                  ),
                                  AppTag(
                                    label: levelRangeLabel(
                                      context,
                                      items.map((ContentItem it) => it.level),
                                    ),
                                    tone: AppTagTone.primary,
                                    dense: true,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpace.md),
                  if (items.isEmpty)
                    AppCard(
                      tone: AppCardTone.muted,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            context.t('rolePhrases.empty'),
                            style: context.tt.titleSmall,
                          ),
                          const SizedBox(height: AppSpace.xs),
                          Text(
                            context.t('rolePhrases.emptyHint'),
                            style: context.tt.bodySmall?.copyWith(
                              color: p.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    for (final String code in levels) ...<Widget>[
                      SectionHeader(
                        title: levelLabel(context, code),
                        subtitle: context.tn(
                          'rolePhrases.levelDone',
                          <String, String>{
                            'done':
                                '${items.where((ContentItem it) => it.level == code && context.learning.isItemDone(it.id)).length}',
                            'total':
                                '${items.where((ContentItem it) => it.level == code).length}',
                          },
                        ),
                      ),
                      const SizedBox(height: AppSpace.sm),
                      AppCard(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpace.sm,
                        ),
                        child: Column(
                          children: <Widget>[
                            for (final (int i, ContentItem item) in items
                                .where((ContentItem it) => it.level == code)
                                .indexed)
                              AppListTile(
                                leading: Icon(
                                  context.learning.isItemDone(item.id)
                                      ? Icons.check_circle_rounded
                                      : Icons.circle_outlined,
                                  size: 20,
                                  color: context.learning.isItemDone(item.id)
                                      ? p.primary
                                      : p.inkMuted,
                                ),
                                title: item.text.zh,
                                subtitle: item.text.pinyin.isEmpty
                                    ? null
                                    : item.text.pinyin,
                                trailing: AppTag(
                                  label: levelShort(context, item.level),
                                  dense: true,
                                ),
                                showDivider: i <
                                    items
                                            .where(
                                              (ContentItem it) =>
                                                  it.level == code,
                                            )
                                            .length -
                                        1,
                                onTap: () => Routes.openExpression(context, item),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpace.lg),
                    ],
                  if (items.isNotEmpty)
                    Text(
                      context.tn(
                        'rolePhrases.levelDone',
                        <String, String>{
                          'done': '$done',
                          'total': '${items.length}',
                        },
                      ),
                      style: context.tt.labelSmall?.copyWith(
                        color: p.inkMuted,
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
