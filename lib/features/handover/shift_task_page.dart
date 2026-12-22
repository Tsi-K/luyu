import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/answer_shuffle.dart';
import '../../core/app_scope.dart';
import '../../core/router.dart';
import '../../core/shift_controller.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_button.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_chrome.dart';
import '../../design/widgets/app_frame.dart';
import '../../design/widgets/app_tag.dart';
import 'handover_copy.dart';
import 'shift_engine.dart';
import 'shift_models.dart';
import 'shift_widgets.dart';

/// 一张值班卡的全部流程：对话、回看便笺、交班条、交班完成。
class ShiftTaskPage extends StatefulWidget {
  const ShiftTaskPage({
    super.key,
    required this.task,
    this.initialLevel,
  });

  final ShiftTask task;
  final ShiftLevel? initialLevel;

  @override
  State<ShiftTaskPage> createState() => _ShiftTaskPageState();
}

class _ShiftTaskPageState extends State<ShiftTaskPage> {
  final GlobalKey _focusKey = GlobalKey();
  late ShiftLevel _level;
  late ShiftSession _session;
  bool _seeded = false;
  bool _justRestarted = false;
  String? _pickerTip;
  ShiftRecord? _savedRecord;
  List<List<int>> _roundChunkOrders = const <List<int>>[];
  List<List<int>> _handoverOptionOrders = const <List<int>>[];

  @override
  void initState() {
    super.initState();
    _level = widget.initialLevel ?? ShiftLevel.a1;
    _session = ShiftSession(task: widget.task, level: _level);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_seeded) return;
    _seeded = true;
    if (widget.initialLevel == null) {
      final String code =
          context.account.account?.level ?? context.settings.onboardingLevel;
      _level = ShiftLevel.fromCode(code);
      _session = ShiftSession(task: widget.task, level: _level);
    }
    _shuffleOrders();
  }

  /// 只随机展示顺序；选中项仍按 id 传给 ShiftSession，判定与交班记录不变。
  void _shuffleOrders() {
    final AnswerShuffler shuffler = context.answerShuffler;
    _roundChunkOrders = <List<int>>[
      for (final ShiftRound round in widget.task.rounds)
        shuffler.permutation(
          round.chunks
              .where((ShiftChunk chunk) => _level.allowsTier(chunk.tier))
              .length,
        ),
    ];
    _handoverOptionOrders = <List<int>>[
      for (final ShiftHandoverField field in _session.handoverFields)
        shuffler.permutation(field.options.length),
    ];
  }

  bool get _hasProgress => _session.messages.length > 1 || _session.completed;

  void _pickLevel(ShiftLevel next) {
    if (next == _level) return;
    final bool restarted = _hasProgress;
    setState(() {
      _level = next;
      _session = ShiftSession(task: widget.task, level: next);
      _shuffleOrders();
      _justRestarted = restarted;
      _pickerTip = null;
      _savedRecord = null;
    });
  }

  void _resetSession() {
    setState(() {
      _session = ShiftSession(task: widget.task, level: _level);
      _shuffleOrders();
      _justRestarted = false;
      _pickerTip = null;
      _savedRecord = null;
    });
  }

  void _toggleChunk(String id) {
    final bool selected = _session.selectedIds.contains(id);
    if (!selected && _session.selectedIds.length >= _level.maxPicks) {
      setState(() {
        _pickerTip = handoverText(
          context,
          '这一档一轮最多选 ${_level.maxPicks} 块。先点掉一块，再换你想说的。',
          'Up to ${_level.maxPicks} blocks per round. Tap one off to swap it.',
        );
      });
      return;
    }
    setState(() {
      _pickerTip = null;
      _session.toggleChunk(id);
    });
  }

  void _scrollToFocus() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final BuildContext? target = _focusKey.currentContext;
      if (target == null || !mounted) return;
      Scrollable.ensureVisible(
        target,
        duration: AppMotion.base,
        curve: Curves.easeOutCubic,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
    });
  }

  void _submitRound() {
    final ShiftSubmitResult result = _session.submitRound();
    setState(() {
      _pickerTip = null;
      if (!result.accepted) {
        // 引擎已经写好 lastCoachMessage；座位留在当前轮，让学习者改选。
      }
    });
    if (result.accepted) _scrollToFocus();
  }

  void _submitHandover() {
    final ShiftSubmitResult result = _session.submitHandover();
    if (result.accepted) {
      final ShiftRecord record = _session.buildRecord();
      _savedRecord = record;
      unawaited(context.shifts.addRecord(record));
      setState(() {});
      return;
    }
    setState(() {});
    _scrollToFocus();
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool done = _session.completed;
    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            AppTopBar(
              eyebrow:
                  handoverText(context, '交班台 · HANDOVER DESK', 'HANDOVER DESK'),
              title: done
                  ? handoverText(context, '交班完成', 'Handover logged')
                  : widget.task.title,
              subtitle: done
                  ? '${widget.task.roleName} · ${widget.task.place}'
                  : '${widget.task.roleName} · ${widget.task.place}',
              back: true,
              border: false,
              actions: <Widget>[
                if (!done && _hasProgress)
                  AppIconButton(
                    icon: Icons.restart_alt_rounded,
                    tooltip:
                        handoverText(context, '重新开始这一班', 'Restart this shift'),
                    onPressed: _resetSession,
                  ),
              ],
            ),
            Expanded(
              child: AppScrollView(
                key: ValueKey<String>(
                    'shift.scroll.${done ? 'done' : _session.roundIndex}'),
                maxWidth: 1000,
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.page,
                  AppSpace.sm,
                  AppSpace.page,
                  56,
                ),
                children: done ? _buildDone(context) : _buildFlow(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildFlow(BuildContext context) {
    final List<Widget> conversation = <Widget>[
      _ShiftProgress(session: _session),
      const SizedBox(height: AppSpace.xl),
      for (int i = 0; i < _session.messages.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpace.lg),
          child: ShiftBubble(
            key: ValueKey<String>('shift.bubble.$i'),
            fromGuest: _session.messages[i].fromGuest,
            text: _session.messages[i].text,
            guestName: widget.task.guestName,
          ),
        ),
      const SizedBox(height: AppSpace.xs),
      if (_session.inConversation) _buildComposer(context),
      if (_session.awaitingHandover) _buildHandover(context),
    ];

    final Widget notes = _NotesPanel(session: _session);

    return <Widget>[
      _BriefCard(
        task: widget.task,
        level: _level,
        onLevel: _pickLevel,
        justRestarted: _justRestarted,
      ),
      const SizedBox(height: AppSpace.x2l),
      LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          if (constraints.maxWidth >= 860) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: conversation,
                  ),
                ),
                const SizedBox(width: AppSpace.x2l),
                SizedBox(width: 264, child: notes),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              ...conversation,
              const SizedBox(height: AppSpace.lg),
              notes,
            ],
          );
        },
      ),
    ];
  }

  Widget _buildComposer(BuildContext context) {
    final AppPalette p = context.palette;
    final List<ShiftChunk> chosen = _session.selectedChunks;
    final int count = chosen.length;
    final int max = _level.maxPicks;
    return Container(
      key: _focusKey,
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: p.line, width: AppStroke.hair),
        boxShadow: AppShadow.of(context, level: 1),
      ),
      padding: const EdgeInsets.all(AppSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: p.primarySoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.edit_note_rounded,
                  size: 22,
                  color: p.isDark ? p.primary : p.primaryPressed,
                ),
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      handoverText(context, '轮到你回应', 'Your reply'),
                      style: context.tt.titleLarge?.copyWith(
                        color: p.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      handoverText(
                        context,
                        '从下面挑最多 $max 块，拼成你要对${widget.task.guestName}说的话。',
                        'Pick up to $max blocks and say them to ${widget.task.guestName}.',
                      ),
                      style: context.tt.bodySmall?.copyWith(
                        color: p.inkSecondary,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.sm),
              AppTag(
                label: '$count / $max',
                tone: count >= max ? AppTagTone.primary : AppTagTone.neutral,
                dense: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpace.lg),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.lg,
              vertical: AppSpace.md,
            ),
            decoration: BoxDecoration(
              color: count == 0 ? p.surfaceMuted : p.primarySoft,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: count == 0 ? Colors.transparent : fade(p.primary, 0.28),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  handoverText(context, '你现在要说的话', 'What you are about to say'),
                  style: context.tt.labelSmall?.copyWith(
                    color: p.inkMuted,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  count == 0
                      ? handoverText(
                          context,
                          '还空着——先选一块，再慢慢把它说顺。',
                          'Empty — pick a block, then shape it into a reply.',
                        )
                      : chosen.map((ShiftChunk c) => c.text).join(),
                  key: const ValueKey<String>('shift.draft'),
                  style: context.tt.bodyLarge?.copyWith(
                    color: count == 0 ? p.inkMuted : p.ink,
                    height: 1.6,
                    fontWeight: count == 0 ? FontWeight.w400 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          for (final int originalIndex
              in _roundChunkOrders[_session.roundIndex])
            _buildChunkCard(_session.availableChunks[originalIndex]),
          if (_pickerTip != null) ...<Widget>[
            Padding(
              padding: const EdgeInsets.only(top: 2, bottom: AppSpace.sm),
              child: Text(
                _pickerTip!,
                key: const ValueKey<String>('shift.pickerTip'),
                style: context.tt.bodySmall?.copyWith(
                  color: p.clay,
                  height: 1.5,
                ),
              ),
            ),
          ],
          if (_session.lastCoachMessage != null) ...<Widget>[
            const SizedBox(height: AppSpace.sm),
            ShiftCoachNote(message: _session.lastCoachMessage!),
          ],
          const SizedBox(height: AppSpace.md),
          Row(
            children: <Widget>[
              if (count > 0) ...<Widget>[
                AppButton(
                  label: handoverText(context, '重选', 'Clear'),
                  variant: AppButtonVariant.ghost,
                  size: AppButtonSize.sm,
                  onPressed: () => setState(() {
                    _session.clearSelection();
                    _pickerTip = null;
                  }),
                ),
                const SizedBox(width: AppSpace.sm),
              ],
              Expanded(
                child: AppButton(
                  key: const ValueKey<String>('shift.submitRound'),
                  label: handoverText(
                    context,
                    '对${widget.task.guestName}说这句话',
                    'Say it to ${widget.task.guestName}',
                  ),
                  icon: Icons.send_rounded,
                  expand: true,
                  onPressed: count == 0 ? null : _submitRound,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChunkCard(ShiftChunk chunk) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.sm),
      child: _ChunkCard(
        chunk: chunk,
        selected: _session.selectedIds.contains(chunk.id),
        showFunction: _level.showsTags,
        onTap: () => _toggleChunk(chunk.id),
      ),
    );
  }

  Widget _buildHandover(BuildContext context) {
    final AppPalette p = context.palette;
    return Container(
      key: _focusKey,
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: p.line, width: AppStroke.hair),
        boxShadow: AppShadow.of(context, level: 1),
      ),
      padding: const EdgeInsets.all(AppSpace.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: p.accentSoft,
                  shape: BoxShape.circle,
                ),
                // accentSoft 是浅底语义：图标与正文一样走 ink，保证暗色主题可读。
                child: Icon(Icons.forward_to_inbox_rounded,
                    size: 21, color: p.ink),
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      handoverText(context, '把这一班交出去', 'Hand this shift over'),
                      style: context.tt.titleLarge?.copyWith(
                        color: p.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      handoverText(
                        context,
                        '按今晚真正发生过的事填交班条。你刚才多做的、没做的，都会改变正确答案。',
                        'Write what actually happened tonight. The extra steps you took — or skipped — change the right answers.',
                      ),
                      style: context.tt.bodySmall?.copyWith(
                        color: p.inkSecondary,
                        height: 1.55,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.lg),
          Container(
            padding: const EdgeInsets.all(AppSpace.md),
            decoration: BoxDecoration(
              color: p.surfaceMuted,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(Icons.sticky_note_2_outlined,
                        size: 16, color: p.inkSecondary),
                    const SizedBox(width: 6),
                    Text(
                      handoverText(context, '交班前，回看你的便笺',
                          'Before you hand over, reread your notes'),
                      style: context.tt.labelMedium?.copyWith(
                        color: p.inkSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.sm),
                for (final String note in _session.notes)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      '· $note',
                      style: context.tt.bodySmall?.copyWith(
                        color: p.ink,
                        height: 1.5,
                      ),
                    ),
                  ),
                if (_session.notes.isEmpty)
                  Text(
                    handoverText(
                        context, '便笺还是空的。', 'Your note is still empty.'),
                    style: context.tt.bodySmall?.copyWith(color: p.inkMuted),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          for (int i = 0; i < _session.handoverFields.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.lg),
              child: _HandoverFieldBlock(
                field: _session.handoverFields[i],
                index: i,
                selectedId: _session.handover[_session.handoverFields[i].id],
                wrong: _session.wrongFields
                    .contains(_session.handoverFields[i].id),
                order: _handoverOptionOrders[i],
                onSelect: (String optionId) => setState(() {
                  _session.selectHandover(
                      _session.handoverFields[i].id, optionId);
                }),
              ),
            ),
          if (_session.lastCoachMessage != null) ...<Widget>[
            ShiftCoachNote(message: _session.lastCoachMessage!),
            const SizedBox(height: AppSpace.md),
          ],
          AppButton(
            key: const ValueKey<String>('shift.submitHandover'),
            label: handoverText(
                context, '把交班条交给下一班', 'Pass the slip to the next shift'),
            icon: Icons.receipt_long_rounded,
            expand: true,
            onPressed: _submitHandover,
          ),
        ],
      ),
    );
  }

  List<Widget> _buildDone(BuildContext context) {
    final AppPalette p = context.palette;
    final ShiftRecord? record = _savedRecord;
    return <Widget>[
      _DoneHero(task: widget.task, level: _level, record: record),
      const SizedBox(height: AppSpace.xl),
      if (record != null)
        _HandoverSlip(
          task: widget.task,
          record: record,
          notes: _session.notes,
        ),
      const SizedBox(height: AppSpace.xl),
      Row(
        children: <Widget>[
          Expanded(
            child: AppButton(
              label: handoverText(context, '再走一遍', 'Run it again'),
              variant: AppButtonVariant.outline,
              icon: Icons.replay_rounded,
              expand: true,
              onPressed: _resetSession,
            ),
          ),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: AppButton(
              key: const ValueKey<String>('shift.backToDesk'),
              label: handoverText(context, '回到交班台', 'Back to the desk'),
              icon: Icons.badge_outlined,
              expand: true,
              onPressed: () {
                Navigator.of(context).pushReplacement(Routes.shiftDeskRoute());
              },
            ),
          ),
        ],
      ),
      const SizedBox(height: AppSpace.lg),
      Text(
        handoverText(
          context,
          '这一张已经记进你的交班档案；换一张值班卡，或换一档再试。',
          'This slip is saved to your handover archive. Try another card or level next.',
        ),
        textAlign: TextAlign.center,
        style: context.tt.bodySmall?.copyWith(color: p.inkMuted, height: 1.5),
      ),
    ];
  }
}

/// 记住「为什么这张值班卡在这里」：客人和场景事实先摆出来，再进对话。
class _BriefCard extends StatelessWidget {
  const _BriefCard({
    required this.task,
    required this.level,
    required this.onLevel,
    required this.justRestarted,
  });

  final ShiftTask task;
  final ShiftLevel level;
  final ValueChanged<ShiftLevel> onLevel;
  final bool justRestarted;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return AppCard(
      padding: const EdgeInsets.all(AppSpace.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            children: <Widget>[
              AppTag(
                  label: task.roleName, tone: AppTagTone.primary, dense: true),
              AppTag(label: task.place, tone: AppTagTone.neutral, dense: true),
              AppTag(label: task.shiftLine, tone: AppTagTone.sand, dense: true),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          Text(
            task.hook,
            style: context.tt.titleLarge?.copyWith(
              color: p.ink,
              fontWeight: FontWeight.w600,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            task.teaser,
            style: context.tt.bodySmall?.copyWith(
              color: p.inkSecondary,
              height: 1.6,
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            children: <Widget>[
              for (final ShiftMaterial material in task.materials)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: p.surfaceMuted,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        material.title,
                        style: context.tt.labelSmall?.copyWith(
                          color: p.inkMuted,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        material.lines.join('\n'),
                        style: context.tt.bodySmall?.copyWith(
                          color: p.ink,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.lg),
          Divider(height: 1, color: p.lineSoft),
          const SizedBox(height: AppSpace.lg),
          Text(
            handoverText(context, '选择你的档位', 'Choose your level'),
            style: context.tt.labelMedium?.copyWith(
              color: p.inkSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          ShiftLevelPicker(level: level, onChanged: onLevel),
          if (justRestarted) ...<Widget>[
            const SizedBox(height: AppSpace.sm),
            Text(
              handoverText(
                context,
                '已按 ${level.cefrCode} 重新开始这一班；之前的对话和交班条不会记入档案。',
                'Restarted this shift at ${level.cefrCode}; the earlier run was not logged.',
              ),
              key: const ValueKey<String>('shift.levelResetHint'),
              style: context.tt.bodySmall?.copyWith(color: p.clay),
            ),
          ],
        ],
      ),
    );
  }
}

String _tierName(BuildContext context, int tier) {
  switch (tier) {
    case 0:
      return handoverText(context, '起步句', 'Starter');
    case 1:
      return handoverText(context, '承接句', 'Bridge');
    default:
      return handoverText(context, '周全句', 'Full');
  }
}

class _ChunkCard extends StatelessWidget {
  const _ChunkCard({
    required this.chunk,
    required this.selected,
    required this.showFunction,
    required this.onTap,
  });

  final ShiftChunk chunk;
  final bool selected;
  final bool showFunction;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color border = selected ? p.primary : p.line;
    return Material(
      color: selected ? p.primarySoft : p.surface,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        key: ValueKey<String>('shift.chunk.${chunk.id}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: border,
              width: selected ? AppStroke.thick : AppStroke.hair,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: AnimatedContainer(
                  duration: AppMotion.fast,
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? p.primary : Colors.transparent,
                    border: Border.all(
                      color: selected ? p.primary : p.inkMuted,
                      width: 1.3,
                    ),
                  ),
                  child: selected
                      ? Icon(Icons.check_rounded, size: 15, color: p.onPrimary)
                      : null,
                ),
              ),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    if (showFunction)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(
                          '${chunk.label} · ${_tierName(context, chunk.tier)}',
                          style: context.tt.labelSmall?.copyWith(
                            color: selected ? p.primary : p.inkMuted,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    Text(
                      chunk.text,
                      style: context.tt.bodyLarge?.copyWith(
                        color: p.ink,
                        height: 1.55,
                        fontWeight:
                            selected ? FontWeight.w600 : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HandoverFieldBlock extends StatelessWidget {
  const _HandoverFieldBlock({
    required this.field,
    required this.index,
    required this.selectedId,
    required this.wrong,
    required this.order,
    required this.onSelect,
  });

  final ShiftHandoverField field;
  final int index;
  final String? selectedId;
  final bool wrong;
  final List<int> order;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Container(
      padding: const EdgeInsets.all(AppSpace.md),
      decoration: BoxDecoration(
        color:
            wrong ? fade(p.clay, p.isDark ? 0.14 : 0.06) : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: wrong ? fade(p.clay, 0.5) : p.lineSoft,
          width: AppStroke.hair,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                '0${index + 1}',
                style: context.tt.labelMedium?.copyWith(
                  color: p.clay,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: Text(
                  field.label,
                  style: context.tt.titleMedium?.copyWith(
                    color: p.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (wrong)
                AppTag(
                  label: handoverText(context, '对不上', 'Mismatch'),
                  tone: AppTagTone.clay,
                  dense: true,
                ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            field.hint,
            style: context.tt.bodySmall?.copyWith(
              color: p.inkSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          for (final int originalIndex in order)
            _optionTile(field.options[originalIndex]),
        ],
      ),
    );
  }

  Widget _optionTile(ShiftHandoverOption option) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: _OptionTile(
        key: ValueKey<String>('shift.option.${field.id}.${option.id}'),
        label: option.text,
        selected: selectedId == option.id,
        onTap: () => onSelect(option.id),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Material(
      color: selected ? p.primarySoft : p.surface,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: selected ? p.primary : p.line,
              width: selected ? AppStroke.thick : AppStroke.hair,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 18,
                  color: selected ? p.primary : p.inkMuted,
                ),
              ),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: Text(
                  label,
                  style: context.tt.bodySmall?.copyWith(
                    color: p.ink,
                    height: 1.55,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 值班进度：三轮对话 + 交班条。到哪一步一眼看见，不用读小字。
class _ShiftProgress extends StatelessWidget {
  const _ShiftProgress({required this.session});

  final ShiftSession session;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final int activeIndex = session.awaitingHandover ? 3 : session.roundIndex;
    final int totalSteps = 4;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Text(
              handoverText(context, '对话现场', 'ON THE FLOOR'),
              style: context.tt.labelSmall?.copyWith(
                color: p.inkMuted,
                letterSpacing: 1.1,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            Text(
              session.awaitingHandover
                  ? handoverText(
                      context, '最后一步 · 交班条', 'Last step · Handover slip')
                  : handoverText(
                      context,
                      '第 ${session.roundNumber} / ${session.totalRounds} 轮',
                      'Round ${session.roundNumber} / ${session.totalRounds}'),
              style: context.tt.labelSmall?.copyWith(
                color: p.inkSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            for (int i = 0; i < totalSteps; i++) ...<Widget>[
              Expanded(
                child: AnimatedContainer(
                  duration: AppMotion.base,
                  height: 5,
                  decoration: BoxDecoration(
                    color: i < activeIndex
                        ? p.primary
                        : i == activeIndex
                            ? p.accent
                            : p.line,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
              ),
              if (i < totalSteps - 1) const SizedBox(width: 6),
            ],
          ],
        ),
      ],
    );
  }
}

/// 右侧/底部持续生长的「值班便笺」——交班台的核心反馈面。
class _NotesPanel extends StatelessWidget {
  const _NotesPanel({required this.session});

  final ShiftSession session;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final List<String> notes = session.notes;
    final List<String> tags = session.pathTags.toList(growable: false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Icon(Icons.sticky_note_2_outlined, size: 18, color: p.inkSecondary),
            const SizedBox(width: 7),
            Text(
              handoverText(context, '值班便笺', 'Shift notes'),
              style: context.tt.titleMedium?.copyWith(
                color: p.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            if (notes.isNotEmpty)
              AppTag(
                label: '${notes.length}',
                tone: AppTagTone.primary,
                dense: true,
              ),
          ],
        ),
        const SizedBox(height: AppSpace.sm),
        if (notes.isEmpty)
          const ShiftBlankNote()
        else
          AppCard(
            tone: AppCardTone.muted,
            padding: const EdgeInsets.all(AppSpace.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                for (int i = 0; i < notes.length; i++) ...<Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsets.only(top: 7),
                        child: Container(
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            color: p.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpace.sm),
                      Expanded(
                        child: Text(
                          notes[i],
                          key: ValueKey<String>('shift.note.$i'),
                          style: context.tt.bodySmall?.copyWith(
                            color: p.ink,
                            height: 1.55,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (i < notes.length - 1) const SizedBox(height: AppSpace.sm),
                ],
              ],
            ),
          ),
        if (tags.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpace.md),
          Text(
            handoverText(context, '今晚走过的路径', 'What your night contained'),
            style: context.tt.labelSmall?.copyWith(
              color: p.inkMuted,
              letterSpacing: 0.7,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          ShiftTagWrap(tags: tags),
        ] else ...<Widget>[
          const SizedBox(height: AppSpace.sm),
          Text(
            handoverText(
              context,
              '做完的选择会自动记成标签；交班时会用到。',
              'Each action you take becomes a tag — you will need it for the handover.',
            ),
            style: context.tt.bodySmall?.copyWith(
              color: p.inkMuted,
              height: 1.55,
            ),
          ),
        ],
      ],
    );
  }
}

class _DoneHero extends StatelessWidget {
  const _DoneHero({
    required this.task,
    required this.level,
    required this.record,
  });

  final ShiftTask task;
  final ShiftLevel level;
  final ShiftRecord? record;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool light = !p.isDark;
    final Color bg1 = light ? p.primaryPressed : p.surfaceRaised;
    final Color bg2 =
        light ? p.primary : Color.lerp(p.surfaceRaised, p.primary, 0.2)!;
    final Color fg = light ? p.onPrimary : p.ink;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[bg1, bg2],
        ),
        boxShadow: AppShadow.of(context, level: 2),
      ),
      padding: const EdgeInsets.all(AppSpace.x2l),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  handoverText(
                      context, '交班完成 · HANDOVER LOGGED', 'HANDOVER LOGGED'),
                  style: context.tt.labelSmall?.copyWith(
                    color: fade(fg, 0.72),
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: AppSpace.md),
                Text(
                  task.completionLine,
                  style: context.tt.headlineMedium?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w600,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: AppSpace.md),
                Wrap(
                  spacing: AppSpace.sm,
                  runSpacing: AppSpace.sm,
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: fade(fg, 0.14),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        border: Border.all(color: fade(fg, 0.22)),
                      ),
                      child: Text(
                        '${task.roleName} · ${task.guestName}',
                        style: context.tt.labelSmall?.copyWith(
                          color: fg,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: fade(fg, 0.14),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        border: Border.all(color: fade(fg, 0.22)),
                      ),
                      child: Text(
                        '${level.cefrCode} · ${shiftLevelMood(context, level)}',
                        style: context.tt.labelSmall?.copyWith(
                          color: fg,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.md),
          ShiftSeal(size: 86),
        ],
      ),
    );
  }
}

class _HandoverSlip extends StatelessWidget {
  const _HandoverSlip({
    required this.task,
    required this.record,
    required this.notes,
  });

  final ShiftTask task;
  final ShiftRecord record;
  final List<String> notes;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return AppCard(
      padding: EdgeInsets.zero,
      elevated: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.xl,
              AppSpace.xl,
              AppSpace.xl,
              AppSpace.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        handoverText(
                            context, '交班条 · HANDOVER SLIP', 'HANDOVER SLIP'),
                        style: context.tt.labelSmall?.copyWith(
                          color: p.inkMuted,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ),
                    AppTag(
                      label: handoverText(context, '已交到下一班', 'Passed on'),
                      tone: AppTagTone.success,
                      dense: true,
                      icon: Icons.check_circle_outline_rounded,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.md),
                Text(
                  '${record.roleName} · ${task.place}',
                  style: context.tt.titleLarge?.copyWith(
                    color: p.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  handoverText(
                    context,
                    '客人：${task.guestName}　·　当班记录：${record.levelCode}',
                    'Guest: ${task.guestName}　·　Logged at ${record.levelCode}',
                  ),
                  style: context.tt.bodySmall?.copyWith(color: p.inkSecondary),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: HandoverPerforation(),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.xl,
              AppSpace.sm,
              AppSpace.xl,
              AppSpace.xl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                for (int i = 0; i < record.fields.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpace.md),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        SizedBox(
                          width: 108,
                          child: Text(
                            record.fields[i].label,
                            style: context.tt.bodySmall?.copyWith(
                              color: p.inkMuted,
                              fontWeight: FontWeight.w600,
                              height: 1.55,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpace.sm),
                        Expanded(
                          child: Text(
                            record.fields[i].text,
                            key: ValueKey<String>('shift.record.field.$i'),
                            style: context.tt.bodyMedium?.copyWith(
                              color: p.ink,
                              height: 1.55,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (notes.isNotEmpty) ...<Widget>[
                  Divider(height: AppSpace.lg, color: p.lineSoft),
                  Text(
                    handoverText(context, '留在班上的便笺', 'Left for the next shift'),
                    style: context.tt.labelSmall?.copyWith(
                      color: p.inkMuted,
                      letterSpacing: 0.8,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpace.sm),
                  for (final String note in notes)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '· $note',
                        style: context.tt.bodySmall?.copyWith(
                          color: p.inkSecondary,
                          height: 1.55,
                        ),
                      ),
                    ),
                ],
                const SizedBox(height: AppSpace.md),
                Text(
                  handoverText(context, '今晚多走的那一步', 'What you went beyond for'),
                  style: context.tt.labelSmall?.copyWith(
                    color: p.inkMuted,
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpace.sm),
                ShiftTagWrap(tags: record.pathTags),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
