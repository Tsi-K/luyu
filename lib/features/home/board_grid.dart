import 'package:flutter/material.dart';

import '../../core/app_scope.dart';

import '../../content/content_models.dart';
import '../../content/content_schema.dart';
import '../../core/router.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_card.dart';

/// 首页四板块入口：2×2，每格只回答三个问题 —— 叫什么、有多少、点进去看什么。
class BoardGrid extends StatelessWidget {
  const BoardGrid({super.key, required this.bundle});

  final ContentBundle bundle;

  @override
  Widget build(BuildContext context) {
    final List<_BoardSpec> specs = <_BoardSpec>[
      _BoardSpec(
        board: BoardId.expressions,
        count: bundle.expressions.itemCount,
        unitKey: 'board.unit.items',
        index: 1,
      ),
      _BoardSpec(
        board: BoardId.guide,
        count: bundle.guide.scripts.length,
        unitKey: 'board.unit.scripts',
        index: 2,
      ),
      _BoardSpec(
        board: BoardId.dialogue,
        count: bundle.dialogue.exchangeCount,
        unitKey: 'board.unit.exchanges',
        index: 3,
      ),
      _BoardSpec(
        board: BoardId.oral,
        count: bundle.oral.tasks.length,
        unitKey: 'board.unit.tasks',
        index: 4,
      ),
    ];

    return Column(
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(child: _BoardCard(spec: specs[0])),
            const SizedBox(width: AppSpace.md),
            Expanded(child: _BoardCard(spec: specs[1])),
          ],
        ),
        const SizedBox(height: AppSpace.md),
        Row(
          children: <Widget>[
            Expanded(child: _BoardCard(spec: specs[2])),
            const SizedBox(width: AppSpace.md),
            Expanded(child: _BoardCard(spec: specs[3])),
          ],
        ),
      ],
    );
  }
}

class _BoardSpec {
  const _BoardSpec({
    required this.board,
    required this.count,
    required this.unitKey,
    required this.index,
  });

  final BoardId board;
  final int count;
  final String unitKey;
  final int index;
}

class _BoardCard extends StatelessWidget {
  const _BoardCard({required this.spec});

  final _BoardSpec spec;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return AppCard(
      padding: const EdgeInsets.all(AppSpace.lg),
      onTap: () => Routes.openBoard(context, spec.board),
      child: SizedBox(
        height: 128,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Text(
                  '${spec.index}'.padLeft(2, '0'),
                  style: context.tt.labelSmall?.copyWith(
                    color: p.inkMuted,
                    letterSpacing: 2,
                  ),
                ),
                const Spacer(),
                Icon(
                  Icons.arrow_outward_rounded,
                  size: 15,
                  color: p.inkMuted,
                ),
              ],
            ),
            const Spacer(),
            Text(
              context.t('${spec.board.l10nKey}.kicker'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.tt.labelSmall?.copyWith(
                color: p.inkMuted,
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: AppSpace.xxs),
            Text(
              context.t('${spec.board.l10nKey}.title'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.tt.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpace.sm),
            Text(
              '${spec.count} ${context.t(spec.unitKey)}',
              style: context.tt.labelSmall?.copyWith(
                color: p.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
