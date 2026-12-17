import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/router.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_button.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_chrome.dart';
import '../../design/widgets/app_frame.dart';
import '../../design/widgets/app_tag.dart';
import '../../design/widgets/section_header.dart';
import 'handover_copy.dart';
import 'shift_catalog.dart';
import 'shift_models.dart';

/// 交班台入口：三张双语值班卡。它不是「再加一门课」，而是一种全新的练习：
/// 没有通知、没有倒计时，只有「客人的一句话 → 你的选择 → 下一班看到什么」。
class ShiftDeskPage extends StatelessWidget {
  const ShiftDeskPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            AppTopBar(
              eyebrow: handoverText(context, '交班台 · HANDOVER DESK', 'Handover desk'),
              title: handoverText(context, '交班台', 'Handover desk'),
              subtitle: handoverText(
                context,
                '把话听全，把班交清',
                'Hear what is meant. Hand over what happened.',
              ),
              back: true,
              border: false,
            ),
            Expanded(
              child: AppScrollView(
                maxWidth: 920,
                children: <Widget>[
                  const _DeskIntro(),
                  const SizedBox(height: AppSpace.x2l),
                  SectionHeader(
                    title: handoverText(context, '今晚的值班卡', 'Tonight’s shift cards'),
                    kicker: handoverText(context, '值班台', 'THE DESK'),
                    subtitle: handoverText(
                      context,
                      '同一间店、同一场雨、同一位客人——只是今晚你站在哪里。',
                      'One guest, three shifts. Choose where you stand tonight.',
                    ),
                  ),
                  const SizedBox(height: AppSpace.lg),
                  ListenableBuilder(
                    listenable: context.shifts,
                    builder: (BuildContext context, Widget? child) {
                      final int total = context.shifts.totalCompleted;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          if (total > 0) ...<Widget>[
                            _ArchiveLine(total: total),
                            const SizedBox(height: AppSpace.md),
                          ],
                          for (int i = 0; i < kShiftTasks.length; i++)
                            Padding(
                              padding: const EdgeInsets.only(bottom: AppSpace.lg),
                              child: _ShiftTaskCard(
                                task: kShiftTasks[i],
                                index: i,
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: AppSpace.sm),
                  const _DeskNote(),
                  const SizedBox(height: AppSpace.lg),
                  Center(
                    child: AppButton(
                      label: handoverText(context, '回到首页', 'Back to home'),
                      variant: AppButtonVariant.ghost,
                      icon: Icons.arrow_back_rounded,
                      onPressed: () => Navigator.of(context).maybePop(),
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

class _DeskIntro extends StatelessWidget {
  const _DeskIntro();

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color base = p.isDark ? p.surfaceRaised : p.ink;
    final Color fg = p.isDark ? p.ink : p.inkInverse;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            base,
            Color.lerp(base, p.primary, p.isDark ? 0.22 : 0.32)!,
          ],
        ),
      ),
      child: Stack(
        children: <Widget>[
          Positioned(
            right: -30,
            top: -30,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: fade(fg, 0.12), width: 26),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpace.x2l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: fade(p.accent, 0.22),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        border: Border.all(color: fade(p.accent, 0.5)),
                      ),
                      child: Text(
                        handoverText(context, '交班台 · 新练法', 'NEW PRACTICE'),
                        style: context.tt.labelSmall?.copyWith(
                          color: p.accent,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.lg),
                Text(
                  handoverText(
                    context,
                    '客人不会照着课本说话。\n但你说的每一句，都会改变下一班看到的事。',
                    'Guests don’t speak like textbooks.\nBut what you say changes what the next shift sees.',
                  ),
                  style: context.tt.headlineMedium?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w600,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: AppSpace.lg),
                Wrap(
                  spacing: AppSpace.lg,
                  runSpacing: AppSpace.sm,
                  children: <Widget>[
                    _IntroStep(
                      num: '01',
                      label: handoverText(context, '听懂话里话', 'Hear the subtext'),
                      fg: fg,
                    ),
                    _IntroStep(
                      num: '02',
                      label: handoverText(context, '拼出一句回应', 'Build a reply'),
                      fg: fg,
                    ),
                    _IntroStep(
                      num: '03',
                      label: handoverText(context, '把班交清楚', 'Hand over clearly'),
                      fg: fg,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.lg),
                Text(
                  handoverText(
                    context,
                    '不用录音，不靠背模板：选错会听见客人的失落，选对了会看见便笺多出一条真实记录。',
                    'No recording, no scripts to memorise: bad calls change how the guest responds; good calls leave a real trace on the shift note.',
                  ),
                  style: context.tt.bodySmall?.copyWith(
                    color: fade(fg, 0.74),
                    height: 1.65,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _IntroStep extends StatelessWidget {
  const _IntroStep({required this.num, required this.label, required this.fg});

  final String num;
  final String label;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          num,
          style: context.tt.labelMedium?.copyWith(
            color: context.palette.accent,
            fontWeight: FontWeight.w700,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(width: AppSpace.sm),
        Text(
          label,
          style: context.tt.labelLarge?.copyWith(
            color: fg,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _ArchiveLine extends StatelessWidget {
  const _ArchiveLine({required this.total});

  final int total;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Row(
      children: <Widget>[
        Icon(Icons.confirmation_number_outlined, size: 16, color: p.success),
        const SizedBox(width: AppSpace.sm),
        Expanded(
          child: Text(
            handoverText(
              context,
              '已交出去 $total 张交班条 · 只保存在这台设备里',
              '$total handover slips logged · stored on this device only',
            ),
            style: context.tt.labelMedium?.copyWith(color: p.inkSecondary),
          ),
        ),
      ],
    );
  }
}

class _ShiftTaskCard extends StatelessWidget {
  const _ShiftTaskCard({required this.task, required this.index});

  final ShiftTask task;
  final int index;

  IconData _roleIcon() {
    switch (task.roleId) {
      case 'guide':
      case 'interpreter':
        return Icons.tour_outlined;
      case 'fnb':
        return Icons.ramen_dining_outlined;
      case 'frontdesk':
      case 'housekeeping':
      case 'homestay':
        return Icons.hotel_outlined;
      default:
        return Icons.badge_outlined;
    }
  }

  Color _accent(AppPalette p) {
    switch (task.roleId) {
      case 'guide':
      case 'interpreter':
        return p.success;
      case 'fnb':
        return p.clay;
      default:
        return p.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color accent = _accent(p);
    final bool doneA1 = context.shifts.isCompleted(task.id, 'A1');
    final bool doneA0 = context.shifts.isCompleted(task.id, 'A0');
    final bool doneA2 = context.shifts.isCompleted(task.id, 'A2');
    return AppCard(
      key: ValueKey<String>('shift.task.${task.id}'),
      padding: EdgeInsets.zero,
      clip: true,
      onTap: () => Routes.openShiftTask(context, task),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Container(width: 5, color: accent),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.lg,
                  AppSpace.lg,
                  AppSpace.lg,
                  AppSpace.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: fade(accent, 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(_roleIcon(), size: 20, color: accent),
                        ),
                        const SizedBox(width: AppSpace.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                task.roleName,
                                style: context.tt.labelMedium?.copyWith(
                                  color: accent,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.6,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${task.place} · ${handoverText(context, '当班', 'On shift')}：${task.guestName}',
                                style: context.tt.bodySmall?.copyWith(
                                  color: p.inkSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _DoneDots(
                          done: <String>[
                            if (doneA0) 'A0',
                            if (doneA1) 'A1',
                            if (doneA2) 'A2',
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpace.lg),
                    Text(
                      task.title,
                      style: context.tt.headlineSmall?.copyWith(
                        color: p.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      task.hook,
                      style: context.tt.bodySmall?.copyWith(
                        color: p.inkSecondary,
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: AppSpace.lg),
                    Row(
                      children: <Widget>[
                        AppTag(
                          label: handoverText(context, '约 3 分钟', 'About 3 min'),
                          tone: AppTagTone.neutral,
                          dense: true,
                          icon: Icons.schedule_rounded,
                        ),
                        const SizedBox(width: AppSpace.sm),
                        AppTag(
                          label: handoverText(context, 'A0–A2', 'A0–A2'),
                          tone: AppTagTone.neutral,
                          dense: true,
                        ),
                        const Spacer(),
                        Text(
                          doneA0 || doneA1 || doneA2
                              ? handoverText(context, '再走一遍', 'Run again')
                              : handoverText(context, '接这一班', 'Take this shift'),
                          style: context.tt.labelLarge?.copyWith(
                            color: accent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(Icons.arrow_forward_rounded, size: 18, color: accent),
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

class _DoneDots extends StatelessWidget {
  const _DoneDots({required this.done});

  final List<String> done;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (final String code in <String>['A0', 'A1', 'A2'])
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done.contains(code) ? p.primary : Colors.transparent,
                border: Border.all(
                  color: done.contains(code) ? p.primary : p.line,
                  width: 1,
                ),
              ),
              child: Text(
                code,
                style: context.tt.labelSmall?.copyWith(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: done.contains(code) ? p.onPrimary : p.inkMuted,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _DeskNote extends StatelessWidget {
  const _DeskNote();

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return AppCard(
      tone: AppCardTone.muted,
      padding: const EdgeInsets.all(AppSpace.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(Icons.lock_outline_rounded, size: 18, color: p.inkMuted),
          const SizedBox(width: AppSpace.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  handoverText(context, '关于这张值班台', 'About this desk'),
                  style: context.tt.labelMedium?.copyWith(
                    color: p.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  handoverText(
                    context,
                    '这是原型第一版：判断逻辑、三张值班卡和交班条都在本机运行，记录不会上传。它不是录音评分，也不考发音；它考的是你有没有听全、说清楚、把事交给下一班。',
                    'Prototype v1: the rules, three shift cards and handover slips all run on-device and never upload. This is not pronunciation scoring — it checks whether you heard it all, said it clearly, and handed over what happened.',
                  ),
                  style: context.tt.bodySmall?.copyWith(
                    color: p.inkSecondary,
                    height: 1.65,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 首页的值班卡用来判断推荐哪张卡：优先相同岗位，否则用第一张。
ShiftTask recommendedShiftTask(String roleId) {
  for (final ShiftTask task in kShiftTasks) {
    if (task.roleId == roleId) return task;
  }
  return kShiftTasks.first;
}
