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
      title: context.localized(
        '经典交班台',
        'Classic handover desk',
        'Meja serah tugas klasik',
      ),
      eyebrow: context.localized(
        '综合实战 · 3 张值班卡',
        'Integrated practice · 3 shift cards',
        'Latihan bersepadu · 3 kad syif',
      ),
      subtitle: context.localized(
        '三轮对话 + 四栏交接单，把学过的表达放进一次完整交班',
        'Three dialogue rounds plus a four-field handover slip: put what you have learned into one complete handover.',
        'Tiga pusingan dialog serta slip serah tugas empat ruang: gunakan apa yang dipelajari dalam satu serah tugas lengkap.',
      ),
      children: <Widget>[
        InfoNote(
          text: context.localized(
            '经典交班台是一次综合实战：你的回应会改变客人下一句，也会改变最后交接单的正确答案。'
                '它不考发音，只考有没有听全、说清、交接清楚；可与「南洋通关」的闯关、角色扮演交叉练习。',
            'The classic handover desk is an integrated practice: your reply changes the guest’s next line and the correct answers on the final handover slip. '
                'It does not grade pronunciation—only whether you heard everything, spoke clearly and handed over accurately. Mix it with Route map challenges and role play.',
            'Meja serah tugas klasik ialah latihan bersepadu: jawapan anda mengubah ayat tetamu seterusnya dan jawapan betul pada slip serah tugas akhir. '
                'Ia tidak menilai sebutan—hanya sama ada anda mendengar semua, bercakap jelas dan menyerah tugas dengan tepat. Gabungkan dengan cabaran Peta laluan dan main peranan.',
          ),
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
                    recordCount: records
                        .where((ShiftRecord r) => r.taskId == task.id)
                        .length,
                  ),
                  const SizedBox(height: AppSpace.md),
                ],
                if (records.isNotEmpty)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      context.localized(
                        '已有 ${records.length} 张交班条留在档案里；最近一次：${records.last.taskTitle}。',
                        '${records.length} handover slip(s) in your archive; latest: ${records.last.taskTitle}.',
                        '${records.length} slip serah tugas dalam arkib anda; terkini: ${records.last.taskTitle}.',
                      ),
                      style: context.tt.labelSmall
                          ?.copyWith(color: p.inkMuted, height: 1.5),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: AppSpace.lg),
        Text(
          context.localized(
            '等级说明：每张值班卡有 A1 起步（完整句，选 2 块）、A2 标准（半句与承接，选 3 块）、B1 挑战（压缩句，不显示提示标签）三种难度；进入后可在顶部切换。',
            'Level guide: each shift card offers A1 Starter (full sentences, pick 2 blocks), A2 Standard (half-sentences and follow-ups, pick 3 blocks) and B1 Challenge (compressed phrasing, no hint labels). Switch levels at the top after opening.',
            'Panduan tahap: setiap kad syif menawarkan A1 Permulaan (ayat lengkap, pilih 2 blok), A2 Standard (separuh ayat dan sambutan, pilih 3 blok) dan B1 Cabaran (frasa padat, tanpa label petunjuk). Tukar tahap di bahagian atas selepas dibuka.',
          ),
          style: context.tt.bodySmall
              ?.copyWith(color: p.inkSecondary, height: 1.65),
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
              AppTag(
                  label: task.roleName, tone: AppTagTone.primary, dense: true),
              AppTag(label: task.place, tone: AppTagTone.neutral, dense: true),
              AppTag(
                label: context.localized(
                  '推荐 ${preferred.cefrCode}',
                  'Suggested ${preferred.cefrCode}',
                  'Disyorkan ${preferred.cefrCode}',
                ),
                tone: AppTagTone.sand,
                dense: true,
              ),
              if (completed.isNotEmpty)
                AppTag(
                  label: context.localized(
                    '已交过 ${completed.join(' / ')}',
                    'Handed over ${completed.join(' / ')}',
                    'Diserahkan ${completed.join(' / ')}',
                  ),
                  tone: AppTagTone.success,
                  dense: true,
                  icon: Icons.verified_rounded,
                ),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          Text(task.title,
              style: context.tt.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: AppSpace.xs),
          Text(task.hook,
              style: context.tt.bodySmall
                  ?.copyWith(color: p.inkSecondary, height: 1.6)),
          const SizedBox(height: AppSpace.sm),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  context.localized(
                    '${task.rounds.length} 轮对话 · ${task.handoverFields.length} 栏交接单'
                        '${recordCount > 0 ? ' · 留痕 $recordCount 次' : ''}',
                    '${task.rounds.length} dialogue rounds · ${task.handoverFields.length}-field handover slip'
                        '${recordCount > 0 ? ' · $recordCount archived attempt(s)' : ''}',
                    '${task.rounds.length} pusingan dialog · slip serah tugas ${task.handoverFields.length} ruang'
                        '${recordCount > 0 ? ' · $recordCount cubaan diarkibkan' : ''}',
                  ),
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
