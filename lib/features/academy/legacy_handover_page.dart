import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/proficiency.dart';
import '../../core/router.dart';
import '../../core/shift_controller.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_tag.dart';
import '../handover/shift_catalog.dart';
import '../handover/shift_models.dart';
import 'academy_widgets.dart';

/// 经典交班台：0.7.0 的三张值班卡保留为「综合实战」。
/// 不再是首页主入口，也不再占一页学习体系；从学习总览底部可按需回访。
class LegacyHandoverPage extends StatelessWidget {
  const LegacyHandoverPage({super.key});

  ShiftLevel _levelFor(BuildContext context) {
    final String raw = CefrLevel.migrateStoredCode(
      context.account.account?.level ?? context.settings.onboardingLevel,
    );
    switch (raw) {
      case 'B1':
        return ShiftLevel.a2;
      case 'A2':
        return ShiftLevel.a1;
      case 'A1':
      default:
        return ShiftLevel.a0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final ShiftLevel preferred = _levelFor(context);
    return AcademyPageScaffold(
      title: '经典交班台',
      eyebrow: '综合实战 · 3 张值班卡',
      subtitle: '三轮对话 + 四栏交接单，把学过的表达放进一次完整交班',
      children: <Widget>[
        const InfoNote(
          text: '经典交班台是一次综合实战：你的回应会改变客人下一句，也会改变最后交接单的正确答案。'
              '它不考发音，只考有没有听全、说清、交接清楚；可与「南洋通关」的闯关、角色扮演交叉练习。',
          icon: Icons.swap_horiz_rounded,
        ),
        const SizedBox(height: AppSpace.lg),
        ListenableBuilder(
          listenable: context.shifts,
          builder: (BuildContext context, Widget? child) {
            final List<ShiftRecord> records = context.shifts.records;
            return Column(
              children: <Widget>[
                for (final ShiftTask task in kShiftTasks) ...<Widget>[
                  _LegacyTaskCard(
                    task: task,
                    preferred: preferred,
                    completed: ShiftLevel.values
                        .where((ShiftLevel l) => records.any((ShiftRecord r) =>
                            r.taskId == task.id && r.levelCode == l.code))
                        .map((ShiftLevel l) => l.cefrCode)
                        .toList(growable: false),
                    recordCount: records.where((ShiftRecord r) => r.taskId == task.id).length,
                  ),
                  const SizedBox(height: AppSpace.md),
                ],
                if (records.isNotEmpty)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '已有 ${records.length} 张交班条留在档案里；最近一次：${records.last.taskTitle}。',
                      style: context.tt.labelSmall?.copyWith(color: p.inkMuted, height: 1.5),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: AppSpace.lg),
        Text(
          '等级说明：每张值班卡有 A1 起步（完整句，选 2 块）、A2 标准（半句与承接，选 3 块）、B1 挑战（压缩句，不显示提示标签）三种难度；进入后可在顶部切换。',
          style: context.tt.bodySmall?.copyWith(color: p.inkSecondary, height: 1.65),
        ),
      ],
    );
  }
}

class _LegacyTaskCard extends StatelessWidget {
  const _LegacyTaskCard({
    required this.task,
    required this.preferred,
    required this.completed,
    required this.recordCount,
  });

  final ShiftTask task;
  final ShiftLevel preferred;
  final List<String> completed;
  final int recordCount;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return AppCard(
      key: ValueKey<String>('legacy.task.${task.id}'),
      tone: AppCardTone.surface,
      onTap: () => Routes.openShiftTask(context, task, level: preferred),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.xs,
            children: <Widget>[
              AppTag(label: task.roleName, tone: AppTagTone.primary, dense: true),
              AppTag(label: task.place, tone: AppTagTone.neutral, dense: true),
              AppTag(label: '推荐 ${preferred.cefrCode}', tone: AppTagTone.sand, dense: true),
              if (completed.isNotEmpty)
                AppTag(label: '已交过 ${completed.join(' / ')}', tone: AppTagTone.success, dense: true, icon: Icons.verified_rounded),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          Text(task.title, style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: AppSpace.xs),
          Text(task.hook, style: context.tt.bodySmall?.copyWith(color: p.inkSecondary, height: 1.6)),
          const SizedBox(height: AppSpace.sm),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '${task.rounds.length} 轮对话 · ${task.handoverFields.length} 栏交接单${recordCount > 0 ? ' · 留痕 $recordCount 次' : ''}',
                  style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
                ),
              ),
              Icon(Icons.arrow_forward_rounded, size: 18, color: p.inkMuted),
            ],
          ),
        ],
      ),
    );
  }
}
