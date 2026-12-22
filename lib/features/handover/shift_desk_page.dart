import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/app_language.dart';
import '../../core/app_scope.dart';
import '../../core/router.dart';
import '../../core/strings.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_button.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_chrome.dart';
import '../../design/widgets/app_frame.dart';
import '../../design/widgets/app_tag.dart';
import '../academy/academy_catalog.dart';
import '../academy/academy_controller.dart';
import '../academy/academy_models.dart';
import '../academy/ayou_companion.dart' as academy_ayou;
import '../assistant/ayou_assistant_scope.dart';
import 'ayou_companion.dart';
import 'culture_bridge_catalog.dart';
import 'shift_catalog.dart';
import 'shift_models.dart';

String _text(BuildContext context, String zh, String en, String ms) {
  switch (context.language) {
    case AppLanguage.zh:
      return zh;
    case AppLanguage.en:
      return en;
    case AppLanguage.ms:
      return ms;
  }
}

/// 双线通关图（路由仍沿用 desk 名称）：八岗一条线，五城一条线，每次只接一站。
///
/// 本页只负责「选站 → 看当前站 → 进入闯关」和随行的阿游／文化桥／回炉入口。
/// 十三站的真实目录、六阶段（地点线五阶段）内容、星级、解锁、错题排期都在
/// `lib/features/academy/`，由 [AcademyController]（`context.academy`）持有；
/// 旧交班台的三轮对话与交班条仍保留在各自入口和 `lvyu.shifts.v1`。
class ShiftDeskPage extends StatefulWidget {
  const ShiftDeskPage({
    super.key,
    this.dueReviewCount,
    this.onOpenReview,
  });

  /// 可注入的到期题数覆盖（用于预览／测试）。为空时读取 `AcademyController`。
  final int? dueReviewCount;
  final VoidCallback? onOpenReview;

  @override
  State<ShiftDeskPage> createState() => _ShiftDeskPageState();
}

class _ShiftDeskPageState extends State<ShiftDeskPage> {
  String? _selectedNodeId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_selectedNodeId != null) return;
    final JourneyNode? recommended = context.academy.recommendedNode;
    _selectedNodeId =
        recommended?.id ?? (kJobNodes.isEmpty ? null : kJobNodes.first.id);
  }

  JourneyNode get _currentNode {
    final String? id = _selectedNodeId;
    final JourneyNode? chosen = id == null ? null : nodeById(id);
    return chosen ?? kJobNodes.first;
  }

  void _selectNode(JourneyNode node) {
    if (node.id == _selectedNodeId) return;
    setState(() => _selectedNodeId = node.id);
  }

  L10nText _ayouHint(JourneyNode node, AcademyController academy) {
    final List<JourneyNode> line = academy.nodesInTrack(node.track);
    final int index = line.indexWhere((JourneyNode n) => n.id == node.id);
    final JourneyNode? previous = index > 0 ? line[index - 1] : null;
    if (!academy.isNodeUnlocked(node)) {
      return L10nText(
        zh: '这一站还要先通过「${previous?.title ?? '上一关'}」。先从已经点亮的站点开始，卡住就回来找我。',
        en: 'This stop opens after “${previous?.title ?? 'the previous stop'}”. Start with a stop that is already lit, and come back for a hint when you get stuck.',
        ms: 'Perhentian ini dibuka selepas “${previous?.title ?? 'perhentian sebelumnya'}”. Mulakan dengan perhentian yang sudah menyala, dan kembali bila memerlukan petunjuk.',
      );
    }
    if (academy.isNodeCleared(node)) {
      final bool full =
          academy.starsInNode(node) >= academy.maxStarsInNode(node);
      return L10nText(
        zh: full
            ? '这一站你已经拿满星通关。可以换一条线，或者去回炉站把错过的题再稳稳接住。'
            : '这一站你已经通关。想刷新星级，就留意上次丢星的那一步；只和上一次的自己比。',
        en: full
            ? 'You have cleared this stop with full stars. Try the other line, or visit the Warm-up Station to make your missed questions stick.'
            : 'You have cleared this stop. To earn more stars, notice the step where you lost one last time — compare only with your earlier self.',
        ms: full
            ? 'Anda sudah menamatkan perhentian ini dengan bintang penuh. Cuba laluan satu lagi atau kukuhkan soalan yang tersilap di Stesen Ulangkaji.'
            : 'Anda sudah menamatkan perhentian ini. Untuk menambah bintang, perhatikan langkah yang menggugurkan bintang sebelum ini — bandingkan dengan diri anda yang dahulu sahaja.',
      );
    }
    JourneyStage? next;
    for (final JourneyStage stage in node.stages) {
      if (academy.starsFor(stage.id) == 0) {
        next = stage;
        break;
      }
    }
    final String stageName = next?.title ?? node.stages.first.title;
    return L10nText(
      zh: '这一站下一关是「$stageName」。先看清它问什么，再动手；拿不准时，回到题目里的关键词。',
      en: 'Your next stage here is “$stageName”. Read what it is asking before choosing; when unsure, return to the key words in the prompt.',
      ms: 'Peringkat seterusnya di sini ialah “$stageName”. Baca soalan dengan teliti sebelum memilih; jika ragu, kembali kepada kata kunci dalam soalan.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AppLanguage lang = context.language;
    final AcademyController academy = context.academy;
    final Listenable updates =
        Listenable.merge(<Listenable>[academy, context.shifts]);

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: updates,
          builder: (BuildContext context, Widget? child) {
            final JourneyNode node = _currentNode;
            final String placeId = bridgePlaceForNode(node);
            final JourneyNode placeNode = bridgePlaceNode(placeId);
            final List<CultureBridgeCard> bridges =
                cultureBridgesForPlace(placeId);
            final CultureBridgeCard bridge = bridges.first;
            final int due = widget.dueReviewCount ?? academy.dueReviewCount();
            final academy_ayou.AyouAdvice advice =
                academy_ayou.ayouAdvice(academy);
            final L10nText nodeHint = _ayouHint(node, academy);
            final L10nText hint = L10nText(
              zh: '${advice.zh}\n\n${nodeHint.zh}',
              en: '${advice.en}\n\n${nodeHint.en}',
              ms: '${advice.ms}\n\n${nodeHint.ms}',
            );
            // 全局阿游在时，把现场提示交给它（点开浮标即可看到同一段话）；
            // 没有全局浮层的独立页面仍保留旧的页面内阿游，避免功能回退。
            final assistant = AyouAssistantScope.read(context);
            assistant?.reportPageHint(pageId: 'desk:${node.id}', hint: hint);

            return Stack(
              children: <Widget>[
                Column(
                  children: <Widget>[
                    AppTopBar(
                      eyebrow: _text(context, '南洋通关 · ROUTE MAP',
                          'NANYANG PASS · ROUTE MAP', 'LALUAN NANYANG · PETA'),
                      title: _text(context, '双线通关图', 'Dual-track map',
                          'Peta dua laluan'),
                      subtitle: _text(
                        context,
                        '岗位线八站 × 地点线五城，选一站再逐关练',
                        '8 job stops × 5 city stops — pick one, then clear its stages',
                        '8 perhentian kerja × 5 bandar — pilih satu, kemudian selesaikan peringkatnya',
                      ),
                      back: true,
                      border: false,
                    ),
                    Expanded(
                      child: AppScrollView(
                        maxWidth: 820,
                        padding: const EdgeInsets.fromLTRB(
                          AppSpace.page,
                          AppSpace.sm,
                          AppSpace.page,
                          108,
                        ),
                        children: <Widget>[
                          _DeskHeading(
                            onCulture: () =>
                                _openCultureSheet(context, placeId),
                          ),
                          const SizedBox(height: AppSpace.lg),
                          AppCard(
                            padding: const EdgeInsets.all(AppSpace.lg),
                            radius: AppRadius.xl,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                _LineLabel(
                                  index: '01',
                                  title: _text(context, '岗位线', 'Role line',
                                      'Laluan peranan'),
                                  hint: _text(
                                    context,
                                    '先选一岗，逐关前进',
                                    'Pick a role and move stop by stop',
                                    'Pilih peranan, maju stesen demi stesen',
                                  ),
                                ),
                                const SizedBox(height: AppSpace.md),
                                Wrap(
                                  spacing: AppSpace.sm,
                                  runSpacing: AppSpace.sm,
                                  children: <Widget>[
                                    for (final JourneyNode item in kJobNodes)
                                      _JobNodeChip(
                                        key: ValueKey<String>(
                                          'desk.job.${item.id.split('.').last}',
                                        ),
                                        node: item,
                                        selected: item.id == node.id,
                                        unlocked: academy.isNodeUnlocked(item),
                                        cleared: academy.isNodeCleared(item),
                                        language: lang,
                                        onTap: () => _selectNode(item),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: AppSpace.x2l),
                                _LineLabel(
                                  index: '02',
                                  title: _text(context, '地点线', 'Route line',
                                      'Laluan lokasi'),
                                  hint: _text(
                                    context,
                                    '也可以从一座城开始',
                                    'Or start from a city',
                                    'Atau mula dari sebuah bandar',
                                  ),
                                ),
                                const SizedBox(height: AppSpace.md),
                                _PlaceRouteRail(
                                  academy: academy,
                                  selectedPlaceId:
                                      node.track == JourneyTrack.place
                                          ? node.id
                                          : null,
                                  language: lang,
                                  onPick: _selectNode,
                                ),
                                const SizedBox(height: AppSpace.lg),
                                AnimatedSwitcher(
                                  duration:
                                      MediaQuery.disableAnimationsOf(context)
                                          ? Duration.zero
                                          : AppMotion.base,
                                  switchInCurve: AppMotion.enter,
                                  switchOutCurve: AppMotion.exit,
                                  child: _JourneyNodeCard(
                                    key: ValueKey<String>(
                                        'desk.station.${node.id}'),
                                    node: node,
                                    academy: academy,
                                    language: lang,
                                    onStart: () =>
                                        Routes.openJourneyNode(context, node),
                                  ),
                                ),
                                const SizedBox(height: AppSpace.md),
                                _BridgeHintBar(
                                  bridge: bridge,
                                  place: placeNode,
                                  language: lang,
                                  onTap: () =>
                                      _openCultureSheet(context, placeId),
                                ),
                              ],
                            ),
                          ),
                          if (due > 0) ...<Widget>[
                            const SizedBox(height: AppSpace.lg),
                            _ReviewGateCard(
                              count: due,
                              onTap: widget.onOpenReview ??
                                  () => Routes.openReview(context),
                            ),
                          ],
                          const SizedBox(height: AppSpace.lg),
                          _AcademyProgressLine(academy: academy),
                          if (context.shifts.totalCompleted > 0) ...<Widget>[
                            const SizedBox(height: AppSpace.sm),
                            _ArchiveLine(total: context.shifts.totalCompleted),
                          ],
                          const SizedBox(height: AppSpace.xl),
                          const _HowToLine(),
                        ],
                      ),
                    ),
                  ],
                ),
                if (assistant == null)
                  Positioned.fill(child: AyouDockLayer(hint: hint)),
              ],
            );
          },
        ),
      ),
    );
  }
}

Future<void> _openCultureSheet(BuildContext context, String placeId) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.palette.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (BuildContext ctx) => _CultureBridgeSheet(placeId: placeId),
  );
}

class _DeskHeading extends StatelessWidget {
  const _DeskHeading({required this.onCulture});

  final VoidCallback onCulture;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                _text(
                  context,
                  '南洋中文通关图',
                  'Nanyang Chinese Pass Map',
                  'Peta Laluan Bahasa Cina Nanyang',
                ),
                style: context.tt.headlineSmall?.copyWith(
                  color: p.ink,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                _text(
                  context,
                  '八岗 · 五城 · 每次专注一站',
                  '8 roles · 5 cities · one stop at a time',
                  '8 peranan · 5 bandar · satu perhentian setiap kali',
                ),
                style: context.tt.bodySmall?.copyWith(color: p.inkSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpace.sm),
        Semantics(
          button: true,
          label: _text(
              context, '打开文化桥', 'Open Culture Bridge', 'Buka Jambatan Budaya'),
          child: Material(
            color: p.accentSoft,
            shape: const StadiumBorder(),
            child: InkWell(
              key: const ValueKey<String>('desk.cultureButton'),
              customBorder: const StadiumBorder(),
              onTap: onCulture,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      // accentSoft 是浅底语义：前景走 ink，暗色主题下
                      // onAccent（深色字）会与深色 accentSoft 糊在一起。
                      Icon(Icons.handshake_outlined, size: 17, color: p.ink),
                      const SizedBox(width: 6),
                      Text(
                        _text(context, '文化桥', 'Culture', 'Budaya'),
                        style: context.tt.labelLarge?.copyWith(
                          color: p.ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _LineLabel extends StatelessWidget {
  const _LineLabel(
      {required this.index, required this.title, required this.hint});

  final String index;
  final String title;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Row(
      children: <Widget>[
        Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration:
              BoxDecoration(color: p.primarySoft, shape: BoxShape.circle),
          child: Text(
            index,
            style: context.tt.labelSmall?.copyWith(
              color: p.primary,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
        ),
        const SizedBox(width: AppSpace.sm),
        Text(
          title,
          style: context.tt.titleSmall?.copyWith(
            color: p.ink,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(width: AppSpace.sm),
        Expanded(
          child: Text(
            hint,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.tt.bodySmall?.copyWith(color: p.inkMuted),
          ),
        ),
      ],
    );
  }
}

class _JobNodeChip extends StatelessWidget {
  const _JobNodeChip({
    super.key,
    required this.node,
    required this.selected,
    required this.unlocked,
    required this.cleared,
    required this.language,
    required this.onTap,
  });

  final JourneyNode node;
  final bool selected;
  final bool unlocked;
  final bool cleared;
  final AppLanguage language;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color fg =
        selected ? p.onPrimary : (unlocked ? p.inkSecondary : p.inkMuted);
    Widget? marker;
    if (cleared) {
      marker = Icon(
        Icons.check_circle_rounded,
        size: 14,
        color: selected ? p.onPrimary : p.success,
      );
    } else if (!unlocked) {
      marker = Icon(
        Icons.lock_outline_rounded,
        size: 13,
        color: selected ? p.onPrimary : p.inkMuted,
      );
    } else {
      marker = Container(
        width: 6,
        height: 6,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected ? p.onPrimary : p.success,
        ),
      );
    }
    return Semantics(
      button: true,
      selected: selected,
      label: node.title,
      child: Material(
        color: selected ? p.primary : p.surface,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? p.primary : p.line,
            width: AppStroke.hair,
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.md, vertical: AppSpace.sm),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    _roleIcon(node.iconKey),
                    size: 17,
                    color: selected
                        ? p.onPrimary
                        : (unlocked ? p.inkSecondary : p.inkMuted),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      node.title,
                      style: context.tt.labelLarge?.copyWith(
                        color: fg,
                        fontWeight:
                            selected ? FontWeight.w600 : FontWeight.w500,
                        height: 1.25,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  marker,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PlaceRouteRail extends StatelessWidget {
  const _PlaceRouteRail({
    required this.academy,
    required this.selectedPlaceId,
    required this.language,
    required this.onPick,
  });

  final AcademyController academy;
  final String? selectedPlaceId;
  final AppLanguage language;
  final ValueChanged<JourneyNode> onPick;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final int selectedIndex = kPlaceNodes
        .indexWhere((JourneyNode place) => place.id == selectedPlaceId);
    return SizedBox(
      height: 88,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          const double nodeSize = 36;
          final double step = constraints.maxWidth / kPlaceNodes.length;
          final List<Offset> points = <Offset>[
            for (int i = 0; i < kPlaceNodes.length; i++)
              Offset(step * (i + 0.5), nodeSize / 2),
          ];
          return Stack(
            children: <Widget>[
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: nodeSize,
                child: CustomPaint(
                  painter: _RouteLinePainter(
                    points: points,
                    selectedIndex: selectedIndex,
                    base: p.line,
                    active: p.primary,
                  ),
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  for (int i = 0; i < kPlaceNodes.length; i++)
                    Expanded(
                      child: _PlaceStop(
                        place: kPlaceNodes[i],
                        index: i,
                        selected: i == selectedIndex,
                        unlocked: academy.isNodeUnlocked(kPlaceNodes[i]),
                        cleared: academy.isNodeCleared(kPlaceNodes[i]),
                        onTap: () => onPick(kPlaceNodes[i]),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PlaceStop extends StatelessWidget {
  const _PlaceStop({
    required this.place,
    required this.index,
    required this.selected,
    required this.unlocked,
    required this.cleared,
    required this.onTap,
  });

  final JourneyNode place;
  final int index;
  final bool selected;
  final bool unlocked;
  final bool cleared;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    Color fill;
    Color border;
    Color foreground;
    if (selected) {
      fill = p.primary;
      border = p.primary;
      foreground = p.onPrimary;
    } else if (cleared) {
      fill = p.surface;
      border = p.success;
      foreground = p.success;
    } else if (unlocked) {
      fill = p.surface;
      border = p.primary;
      foreground = p.primary;
    } else {
      fill = p.surfaceMuted;
      border = p.line;
      foreground = p.inkMuted;
    }
    final Widget glyph;
    if (!unlocked && !selected) {
      glyph = Icon(Icons.lock_outline_rounded, size: 14, color: foreground);
    } else if (cleared && !selected) {
      glyph = Icon(Icons.check_rounded, size: 19, color: foreground);
    } else {
      glyph = Text(
        '${index + 1}',
        style: context.tt.labelLarge?.copyWith(
          color: foreground,
          fontWeight: FontWeight.w700,
          height: 1.0,
        ),
      );
    }
    final Color labelColor = selected
        ? p.primary
        : cleared
            ? p.ink
            : unlocked
                ? p.inkSecondary
                : p.inkMuted;
    return Semantics(
      button: true,
      selected: selected,
      label: place.title,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: ValueKey<String>('desk.place.${place.id.split('.').last}'),
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.only(top: 0, bottom: AppSpace.sm),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                AnimatedContainer(
                  duration: AppMotion.fast,
                  curve: AppMotion.enter,
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: fill,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: border,
                      width: selected || (unlocked && !cleared)
                          ? AppStroke.thick
                          : AppStroke.hair,
                    ),
                    boxShadow:
                        selected ? AppShadow.of(context, level: 1) : null,
                  ),
                  child: glyph,
                ),
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Text(
                    place.title,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.tt.labelMedium?.copyWith(
                      color: labelColor,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RouteLinePainter extends CustomPainter {
  const _RouteLinePainter({
    required this.points,
    required this.selectedIndex,
    required this.base,
    required this.active,
  });

  final List<Offset> points;
  final int selectedIndex;
  final Color base;
  final Color active;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final double y = points.first.dy;
    final Paint basePaint = Paint()
      ..color = base
      ..strokeWidth = AppStroke.thick
      ..strokeCap = StrokeCap.round;
    const double dash = 4;
    const double gap = 6;
    double x = points.first.dx;
    final double end = points.last.dx;
    while (x < end) {
      canvas.drawLine(
          Offset(x, y), Offset(math.min(x + dash, end), y), basePaint);
      x += dash + gap;
    }
    if (selectedIndex > 0) {
      final double activeEnd = points[selectedIndex].dx;
      canvas.drawLine(
        Offset(points.first.dx, y),
        Offset(activeEnd, y),
        Paint()
          ..color = active
          ..strokeWidth = AppStroke.thick
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RouteLinePainter old) =>
      old.selectedIndex != selectedIndex ||
      old.base != base ||
      old.active != active ||
      old.points != points;
}

class _JourneyNodeCard extends StatelessWidget {
  const _JourneyNodeCard({
    super.key,
    required this.node,
    required this.academy,
    required this.language,
    required this.onStart,
  });

  final JourneyNode node;
  final AcademyController academy;
  final AppLanguage language;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool unlocked = academy.isNodeUnlocked(node);
    final bool cleared = academy.isNodeCleared(node);
    final int stars = academy.starsInNode(node);
    final int maxStars = academy.maxStarsInNode(node);
    final bool started = stars > 0;
    final bool fullStars = stars >= maxStars && maxStars > 0;
    final List<JourneyNode> line = academy.nodesInTrack(node.track);
    final int index = line.indexWhere((JourneyNode n) => n.id == node.id);
    final JourneyNode? previous = index > 0 ? line[index - 1] : null;

    final String statusLabel;
    final AppTagTone statusTone;
    final IconData statusIcon;
    if (!unlocked) {
      statusLabel = _text(context, '待解锁', 'Locked for now', 'Belum dibuka');
      statusTone = AppTagTone.neutral;
      statusIcon = Icons.lock_outline_rounded;
    } else if (cleared) {
      statusLabel = _text(
        context,
        '已通关 · $stars/$maxStars 星',
        'Cleared · $stars/$maxStars stars',
        'Selesai · $stars/$maxStars bintang',
      );
      statusTone = AppTagTone.success;
      statusIcon = Icons.check_circle_outline_rounded;
    } else if (started) {
      statusLabel = _text(
        context,
        '进行中 · $stars/$maxStars 星',
        'In progress · $stars/$maxStars stars',
        'Sedang berjalan · $stars/$maxStars bintang',
      );
      statusTone = AppTagTone.primary;
      statusIcon = Icons.trending_up_rounded;
    } else {
      statusLabel = _text(context, '可开始', 'Ready to start', 'Sedia dimulakan');
      statusTone = AppTagTone.primary;
      statusIcon = Icons.play_arrow_rounded;
    }

    String actionLabel;
    IconData actionIcon;
    if (cleared) {
      if (fullStars) {
        actionLabel =
            _text(context, '再走一遍', 'Run it again', 'Ulangi laluan ini');
        actionIcon = Icons.replay_rounded;
      } else {
        actionLabel = _text(
            context,
            '再练一次，刷新星级',
            'Practise again for more stars',
            'Latih semula untuk lebih bintang');
        actionIcon = Icons.replay_rounded;
      }
    } else if (started) {
      actionLabel =
          _text(context, '继续闯关', 'Continue the route', 'Teruskan cabaran');
      actionIcon = Icons.edit_note_rounded;
    } else {
      actionLabel =
          _text(context, '开始闯关', 'Start this route', 'Mulakan cabaran ini');
      actionIcon = Icons.edit_note_rounded;
    }

    return Container(
      padding: const EdgeInsets.all(AppSpace.lg),
      decoration: BoxDecoration(
        color: p.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              AppTag(
                  label: statusLabel,
                  tone: statusTone,
                  icon: statusIcon,
                  dense: true),
              AppTag(
                label: node.track == JourneyTrack.job
                    ? _text(context, '岗位线', 'Role route', 'Laluan peranan')
                    : _text(context, '地点线', 'City route', 'Laluan bandar'),
                tone: AppTagTone.neutral,
                dense: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          Text(
            node.title,
            style: context.tt.headlineSmall?.copyWith(
              color: p.ink,
              fontWeight: FontWeight.w600,
              height: 1.35,
            ),
          ),
          const SizedBox(height: AppSpace.xs),
          Text(
            node.subtitle,
            style: context.tt.labelMedium?.copyWith(
              color: unlocked ? p.primary : p.inkSecondary,
              fontWeight: FontWeight.w600,
              height: 1.5,
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(Icons.place_outlined, size: 15, color: p.inkMuted),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  '${node.place} · ${node.role}',
                  style: context.tt.bodySmall
                      ?.copyWith(color: p.inkSecondary, height: 1.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          Text(
            node.hook,
            style: context.tt.bodyMedium?.copyWith(
              color: p.inkSecondary,
              height: 1.65,
            ),
          ),
          const SizedBox(height: AppSpace.md),
          _StageTrail(node: node, academy: academy),
          const SizedBox(height: AppSpace.lg),
          if (!unlocked)
            Container(
              padding: const EdgeInsets.all(AppSpace.md),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(AppRadius.sm),
                border: Border.all(color: p.lineSoft, width: AppStroke.hair),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(Icons.lock_outline_rounded, size: 18, color: p.inkMuted),
                  const SizedBox(width: AppSpace.sm),
                  Expanded(
                    child: Text(
                      _text(
                        context,
                        '先通过「${previous?.title ?? '上一关'}」，这一站就会亮起来。',
                        'Clear “${previous?.title ?? 'the previous stop'}” first, and this stop will light up.',
                        'Selesaikan “${previous?.title ?? 'perhentian sebelumnya'}” dahulu, kemudian perhentian ini akan menyala.',
                      ),
                      style: context.tt.bodySmall?.copyWith(
                        color: p.inkSecondary,
                        height: 1.6,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            AppButton(
              key: const ValueKey<String>('shift.deskStart'),
              label: actionLabel,
              icon: actionIcon,
              trailingIcon: Icons.arrow_forward_rounded,
              expand: true,
              onPressed: onStart,
            ),
        ],
      ),
    );
  }
}

class _StageTrail extends StatelessWidget {
  const _StageTrail({required this.node, required this.academy});

  final JourneyNode node;
  final AcademyController academy;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: <Widget>[
          for (int i = 0; i < node.stages.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(width: 6),
            Builder(
              builder: (BuildContext context) {
                final JourneyStage stage = node.stages[i];
                final int stars = academy.starsFor(stage.id);
                final bool cleared = stars > 0;
                final Color fg = cleared ? p.primary : p.inkSecondary;
                return Semantics(
                  label: '${stage.title}, $stars/3',
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                    decoration: BoxDecoration(
                      color: cleared ? p.primarySoft : p.surface,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: Border.all(
                        color: cleared ? fade(p.primary, 0.26) : p.line,
                        width: AppStroke.hair,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          cleared
                              ? Icons.check_circle_rounded
                              : Icons.circle_outlined,
                          size: 13,
                          color: cleared ? p.primary : p.inkMuted,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          stage.title,
                          style: context.tt.labelSmall?.copyWith(
                            color: fg,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.2,
                            height: 1.2,
                          ),
                        ),
                        if (cleared) ...<Widget>[
                          const SizedBox(width: 4),
                          Icon(Icons.star_rounded, size: 12, color: p.warning),
                          const SizedBox(width: 1),
                          Text(
                            '$stars',
                            style: context.tt.labelSmall?.copyWith(
                              color: fg,
                              fontWeight: FontWeight.w600,
                              height: 1.2,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _BridgeHintBar extends StatelessWidget {
  const _BridgeHintBar({
    required this.bridge,
    required this.place,
    required this.language,
    required this.onTap,
  });

  final CultureBridgeCard bridge;
  final JourneyNode place;
  final AppLanguage language;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Material(
      color: p.accentSoft,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        key: const ValueKey<String>('desk.bridgeHint'),
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: p.surface,
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: fade(p.accent, 0.4), width: AppStroke.hair),
                ),
                child: Icon(
                  _cultureIcon(bridge.iconKey),
                  size: 18,
                  color: p.isDark ? p.accent : p.clay,
                ),
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      _text(
                        context,
                        '过桥一句 · ${bridge.title.of(language)}',
                        'Culture Bridge · ${bridge.title.of(language)}',
                        'Jambatan Budaya · ${bridge.title.of(language)}',
                      ),
                      style: context.tt.labelMedium?.copyWith(
                        color: p.isDark ? p.accent : p.clay,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      bridge.body.of(language),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.tt.bodySmall?.copyWith(
                        color: p.inkSecondary,
                        height: 1.55,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.xs),
              Padding(
                padding: const EdgeInsets.only(top: AppSpace.sm),
                child: Icon(Icons.chevron_right_rounded,
                    size: 20, color: p.inkMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReviewGateCard extends StatelessWidget {
  const _ReviewGateCard({required this.count, required this.onTap});

  final int count;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return AppCard(
      key: const ValueKey<String>('desk.reviewCard'),
      tone: AppCardTone.surface,
      padding: const EdgeInsets.all(AppSpace.lg),
      onTap: onTap,
      child: Row(
        children: <Widget>[
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: fade(p.warning, 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.local_fire_department_outlined,
                size: 22, color: p.warning),
          ),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  _text(
                    context,
                    '回炉站 · 今天有 $count 题',
                    'Warm-up Station · $count for today',
                    'Stesen Ulangkaji · $count soalan hari ini',
                  ),
                  style: context.tt.titleSmall?.copyWith(
                    color: p.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _text(
                    context,
                    '按 1 / 3 / 7 天的节奏回来，把错过的接住。',
                    'Come back after 1, 3 and 7 days to make it stick.',
                    'Kembali selepas 1, 3 dan 7 hari untuk mengukuhkannya.',
                  ),
                  style: context.tt.bodySmall?.copyWith(color: p.inkSecondary),
                ),
              ],
            ),
          ),
          if (onTap != null) ...<Widget>[
            const SizedBox(width: AppSpace.sm),
            Icon(Icons.arrow_forward_rounded, size: 20, color: p.primary),
          ],
        ],
      ),
    );
  }
}

class _AcademyProgressLine extends StatelessWidget {
  const _AcademyProgressLine({required this.academy});

  final AcademyController academy;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final int jobs = academy.clearedCountInTrack(JourneyTrack.job);
    final int places = academy.clearedCountInTrack(JourneyTrack.place);
    final int stars = academy.totalStars;
    final int streak = academy.streakDays;
    final String text;
    if (streak > 0) {
      text = _text(
        context,
        '岗位线 $jobs/8 · 地点线 $places/5 · 累计 $stars 星 · 连续学习 $streak 天',
        'Roles $jobs/8 · Cities $places/5 · $stars stars · $streak-day learning streak',
        'Peranan $jobs/8 · Bandar $places/5 · $stars bintang · Rentetan belajar $streak hari',
      );
    } else {
      text = _text(
        context,
        '岗位线 $jobs/8 · 地点线 $places/5 · 累计 $stars 星',
        'Roles $jobs/8 · Cities $places/5 · $stars stars',
        'Peranan $jobs/8 · Bandar $places/5 · $stars bintang',
      );
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(Icons.explore_outlined, size: 16, color: p.primary),
        ),
        const SizedBox(width: AppSpace.sm),
        Flexible(
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: context.tt.labelMedium?.copyWith(
              color: p.inkSecondary,
              height: 1.5,
            ),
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
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Icon(Icons.confirmation_number_outlined, size: 15, color: p.inkMuted),
        const SizedBox(width: AppSpace.sm),
        Flexible(
          child: Text(
            _text(
              context,
              '已交出去 $total 张交班条',
              '$total handover slips passed on',
              '$total slip serahan telah diserahkan',
            ),
            style: context.tt.labelMedium?.copyWith(color: p.inkMuted),
          ),
        ),
      ],
    );
  }
}

class _HowToLine extends StatelessWidget {
  const _HowToLine();

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(Icons.touch_app_outlined, size: 16, color: p.inkMuted),
        ),
        const SizedBox(width: AppSpace.sm),
        Flexible(
          child: Text(
            _text(
              context,
              '卡住了？点开阿游，随时问一句。',
              'Stuck? Tap Ayou for a hint.',
              'Terhenti? Ketik Ayou untuk petunjuk.',
            ),
            textAlign: TextAlign.center,
            style: context.tt.bodySmall
                ?.copyWith(color: p.inkSecondary, height: 1.5),
          ),
        ),
      ],
    );
  }
}

class _CultureBridgeSheet extends StatelessWidget {
  const _CultureBridgeSheet({required this.placeId});

  final String placeId;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AppLanguage lang = context.language;
    final JourneyNode place = bridgePlaceNode(placeId);
    final List<CultureBridgeCard> cards = cultureBridgesForPlace(placeId);
    final double maxHeight = MediaQuery.sizeOf(context).height * 0.88;
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: SingleChildScrollView(
          key: const ValueKey<String>('culture.sheet'),
          padding: const EdgeInsets.fromLTRB(
            AppSpace.page,
            AppSpace.md,
            AppSpace.page,
            AppSpace.x2l,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: p.line,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
              ),
              const SizedBox(height: AppSpace.xl),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                        color: p.accentSoft, shape: BoxShape.circle),
                    child: Icon(
                      Icons.handshake_outlined,
                      size: 23,
                      color: p.isDark ? p.accent : p.clay,
                    ),
                  ),
                  const SizedBox(width: AppSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          _text(context, '文化桥', 'Culture Bridge',
                              'Jambatan Budaya'),
                          style: context.tt.headlineSmall?.copyWith(
                            color: p.ink,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _text(
                            context,
                            '先问一句，再给建议。把话说到客人心里，也把分寸留住。',
                            'Ask one more question before giving advice. Speak with warmth — and keep everyone’s comfort in mind.',
                            'Tanya satu soalan lagi sebelum memberi nasihat. Bercakap dengan mesra dan jaga keselesaan semua orang.',
                          ),
                          style: context.tt.bodySmall?.copyWith(
                            color: p.inkSecondary,
                            height: 1.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.lg),
              AppTag(
                label: _text(
                  context,
                  '这一站先带走 · ${place.title}',
                  'Take these from ${place.title}',
                  'Bawa panduan ini dari ${place.title}',
                ),
                tone: AppTagTone.primary,
                dense: true,
                icon: Icons.place_outlined,
              ),
              const SizedBox(height: AppSpace.md),
              for (int i = 0; i < cards.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpace.md),
                  child: AppCard(
                    key: ValueKey<String>('culture.card.${cards[i].id}'),
                    tone: i == 0 ? AppCardTone.primary : AppCardTone.muted,
                    padding: const EdgeInsets.all(AppSpace.lg),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: i == 0 ? p.surface : p.surfaceRaised,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _cultureIcon(cards[i].iconKey),
                            size: 19,
                            color: i == 0 ? p.primary : p.inkSecondary,
                          ),
                        ),
                        const SizedBox(width: AppSpace.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                cards[i].title.of(lang),
                                style: context.tt.titleSmall?.copyWith(
                                  color: p.ink,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                cards[i].body.of(lang),
                                style: context.tt.bodySmall?.copyWith(
                                  color: p.inkSecondary,
                                  height: 1.7,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: AppSpace.xs),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(Icons.spa_outlined, size: 17, color: p.success),
                  const SizedBox(width: AppSpace.sm),
                  Expanded(
                    child: Text(
                      _text(
                        context,
                        '文化不是替客人下结论，而是多问一句、多给一个选择。',
                        'Culture is not deciding for the guest. It is asking one more question and offering one more choice.',
                        'Budaya bukan membuat keputusan bagi pihak tetamu. Ia bertanya satu soalan lagi dan memberi satu pilihan tambahan.',
                      ),
                      style: context.tt.bodySmall?.copyWith(
                        color: p.inkSecondary,
                        height: 1.6,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.lg),
              SizedBox(
                width: double.infinity,
                child: AppButton(
                  key: const ValueKey<String>('culture.practice'),
                  label: _text(
                    context,
                    '去文化桥做一题',
                    'Try a Culture Bridge case',
                    'Cuba satu kes Jambatan Budaya',
                  ),
                  icon: Icons.quiz_outlined,
                  onPressed: () {
                    Navigator.of(context).pop();
                    Routes.openCultureBridge(context);
                  },
                ),
              ),
              const SizedBox(height: AppSpace.sm),
              SizedBox(
                width: double.infinity,
                child: AppButton(
                  key: const ValueKey<String>('culture.close'),
                  label: _text(
                      context, '收好，回通关图', 'Back to the map', 'Kembali ke peta'),
                  variant: AppButtonVariant.ghost,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

IconData _roleIcon(String key) {
  switch (key) {
    case 'flight':
      return Icons.flight_land_rounded;
    case 'hotel':
      return Icons.hotel_outlined;
    case 'dining':
      return Icons.ramen_dining_outlined;
    case 'guide':
      return Icons.tour_outlined;
    case 'shopping':
      return Icons.shopping_bag_outlined;
    case 'transport':
      return Icons.directions_transit_outlined;
    case 'complaint':
      return Icons.support_agent_outlined;
    case 'emergency':
      return Icons.health_and_safety_outlined;
    default:
      return Icons.badge_outlined;
  }
}

IconData _cultureIcon(String key) {
  switch (key) {
    case 'record_voice_over':
      return Icons.record_voice_over_outlined;
    case 'dining':
      return Icons.restaurant_outlined;
    case 'payments':
      return Icons.payments_outlined;
    case 'photo_camera':
      return Icons.photo_camera_outlined;
    case 'swap':
      return Icons.swap_horiz_rounded;
    default:
      return Icons.handshake_outlined;
  }
}

/// 首页的值班卡用来判断推荐哪张卡：优先相同岗位，否则用第一张。
ShiftTask recommendedShiftTask(String roleId) {
  for (final ShiftTask task in kShiftTasks) {
    if (task.roleId == roleId) return task;
  }
  return kShiftTasks.first;
}
