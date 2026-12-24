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
import '../../design/widgets/app_tag.dart';
import '../academy/academy_catalog.dart';
import '../academy/academy_controller.dart';
import '../academy/academy_models.dart';
import '../academy/ayou_companion.dart' as academy_ayou;
import '../assistant/ayou_assistant_scope.dart';
import 'ayou_companion.dart';
import 'culture_atlas.dart';
import 'culture_atlas_widgets.dart';
import 'culture_bridge_catalog.dart';
import 'journey_geo_catalog.dart';
import 'journey_map_view.dart';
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

/// v0.10.1 地理闯关地图与文旅图鉴（路由仍沿用 desk 名称）。
///
/// 以真实马来西亚州界与六处地理锚点作为底图，十三站仍来自现有 academy
/// 目录和 AcademyController。地图只把「站点在哪里、属哪条线」画出来：
/// 课程顺序不画成路线，解锁、星级、到期复习和旧存档全部保持原规则。
/// 手机竖屏为地图 + 底部站卡，横屏/桌面为地图 + 右侧站卡，并提供等价站表。
class ShiftDeskPage extends StatefulWidget {
  const ShiftDeskPage({super.key, this.dueReviewCount, this.onOpenReview});

  final int? dueReviewCount;
  final VoidCallback? onOpenReview;

  @override
  State<ShiftDeskPage> createState() => _ShiftDeskPageState();
}

class _ShiftDeskPageState extends State<ShiftDeskPage> {
  String? _selectedNodeId;
  JourneyGeoCatalog? _catalog;
  bool _loadFailed = false;
  int _filter = 0; // 0 全部，1 岗位线，2 地点线
  bool _showTable = false;
  bool _inspectorExpanded = false;
  MalaysiaCultureAtlas? _atlas;
  bool _showAtlas = true;

  @override
  void initState() {
    super.initState();
    _loadCatalog();
  }

  Future<void> _loadCatalog() async {
    try {
      final JourneyGeoCatalog catalog = await JourneyGeoCatalog.load();
      final MalaysiaCultureAtlas atlas = await MalaysiaCultureAtlas.load();
      if (!mounted) return;
      setState(() {
        _catalog = catalog;
        _atlas = atlas;
        _loadFailed = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadFailed = true);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_selectedNodeId == null) {
      final JourneyNode? recommended = context.academy.recommendedNode;
      _selectedNodeId =
          recommended?.id ?? (kJobNodes.isEmpty ? null : kJobNodes.first.id);
    }
  }

  List<JourneyNode> get _allNodes => <JourneyNode>[
    ...kJobNodes,
    ...kPlaceNodes,
  ];

  List<JourneyNode> _visibleFor(int filter) {
    if (filter == 1) return kJobNodes;
    if (filter == 2) return kPlaceNodes;
    return _allNodes;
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

  void _setFilter(int filter) {
    if (_filter == filter) return;
    final List<JourneyNode> visible = _visibleFor(filter);
    setState(() {
      _filter = filter;
      if (!visible.any((JourneyNode n) => n.id == _selectedNodeId)) {
        final JourneyNode? rec = context.academy.recommendedNode;
        JourneyNode pick = visible.first;
        if (rec != null && visible.any((JourneyNode n) => n.id == rec.id)) {
          pick = rec;
        } else {
          for (final JourneyNode n in visible) {
            if (context.academy.isNodeUnlocked(n)) {
              pick = n;
              break;
            }
          }
        }
        _selectedNodeId = pick.id;
      }
    });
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
            : 'Anda sudah menamatkan perhentian ini. Untuk menambah bintang, perhatikan langkah yang menggugurkan bintang sebelum ini — bandingkan dengan diri anda dahulu sahaja.',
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
      ms: 'Peringkat seterusnya di sini ialah “$stageName”. Baca apa yang ditanya dahulu, kemudian pilih; jika ragu, kembali kepada kata kunci.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AppLanguage lang = context.language;
    final AcademyController academy = context.academy;
    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: Listenable.merge(<Listenable>[academy, context.shifts]),
          builder: (BuildContext context, Widget? child) {
            final JourneyGeoCatalog? catalog = _catalog;
            final JourneyNode node = _currentNode;
            final String placeId = bridgePlaceForNode(node);
            final JourneyNode placeNode = bridgePlaceNode(placeId);
            final CultureBridgeCard bridge = cultureBridgesForPlace(placeId)
                .first;
            final int due = widget.dueReviewCount ?? academy.dueReviewCount();
            final academy_ayou.AyouAdvice advice = academy_ayou.ayouAdvice(
              academy,
            );
            final L10nText nodeHint = _ayouHint(node, academy);
            final L10nText hint = L10nText(
              zh: '${advice.zh}\n\n${nodeHint.zh}',
              en: '${advice.en}\n\n${nodeHint.en}',
              ms: '${advice.ms}\n\n${nodeHint.ms}',
            );
            final assistant = AyouAssistantScope.read(context);
            assistant?.reportPageHint(pageId: 'desk:${node.id}', hint: hint);

            final List<JourneyNode> visibleNodes = _visibleFor(_filter);
            final JourneyGeoStation? nodeStation = _catalog?.stationForNode(
              node.id,
            );
            final String? geoPlace = _catalog != null && nodeStation != null
                ? _catalog!.stationPlace(nodeStation, lang)
                : null;
            Widget mapPanel() => Padding(
              padding: const EdgeInsets.fromLTRB(12, 2, 12, 8),
              child: catalog == null
                  ? Center(
                      child: Text(
                        _loadFailed
                            ? _text(
                                context,
                                '地图资料读取失败',
                                'Map data could not be loaded',
                                'Data peta tidak dapat dimuatkan',
                              )
                            : _text(
                                context,
                                '正在展开地图…',
                                'Unfolding the map…',
                                'Membuka peta…',
                              ),
                        style: context.tt.bodyMedium?.copyWith(
                          color: p.inkSecondary,
                        ),
                      ),
                    )
                  : JourneyGeoMap(
                      key: const ValueKey<String>('desk.geo.map'),
                      catalog: catalog,
                      visibleNodes: visibleNodes,
                      selectedNode: node,
                      academy: academy,
                      onSelectNode: _selectNode,
                      atlas: _atlas,
                      showAtlas: _showAtlas,
                      onAtlasTap: (CultureAtlasItem item) =>
                          openCultureAtlasItem(
                            context,
                            atlas: _atlas!,
                            item: item,
                          ),
                    ),
            );
            Widget inspector() => _JourneyInspector(
              node: node,
              academy: academy,
              language: lang,
              bridge: bridge,
              placeNode: placeNode,
              due: due,
              onCulture: () => _openCultureSheet(context, placeId),
              onStart: () => Routes.openJourneyNode(context, node),
              onReview: widget.onOpenReview ?? () => Routes.openReview(context),
              archiveTotal: context.shifts.totalCompleted,
              geoPlace: geoPlace,
            );
            Widget tablePanel() => _StationTable(
              nodes: visibleNodes,
              selectedNode: node,
              academy: academy,
              dueByNode: _dueByNode(academy),
              onSelect: _selectNode,
              catalog: catalog,
              language: lang,
            );

            final Widget body = LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final double wp = constraints.maxWidth;
                final double hp = constraints.maxHeight;
                final bool sideBySide = wp >= 600;
                final bool wide = wp >= 860;
                final bool landscape = wp >= 600 && hp < 560;
                final double inspectorWidth = wide
                    ? 328
                    : (landscape ? 306 : 300);
                final double peek = math.min(238.0, hp * 0.32);
                final double expandedHeight = math.min(hp * 0.52, 470.0);
                return Column(
                  children: <Widget>[
                    AppTopBar(
                      eyebrow: _text(
                        context,
                        '南洋通关 · 地理地图',
                        'NANYANG PASS · GEOGRAPHIC MAP',
                        'PETA GEOGRAFI LALUAN',
                      ),
                      title: _text(
                        context,
                        '闯关地图',
                        'Journey map',
                        'Peta cabaran',
                      ),
                      subtitle: _text(
                        context,
                        '真实州界与六处锚点 · 十三站各有其地',
                        'Real state borders and six anchors · thirteen stops in their actual places',
                        'Sempadan negeri sebenar dan enam sauh · tiga belas perhentian di tempatnya',
                      ),
                      back: true,
                      border: false,
                    ),
                    _MapToolbar(
                      filter: _filter,
                      showTable: _showTable,
                      onFilter: _setFilter,
                      atlasOn: _showAtlas,
                      onAtlasToggle: () =>
                          setState(() => _showAtlas = !_showAtlas),
                      onAtlasDirectory: () =>
                          openCultureAtlasDirectory(context, atlas: _atlas),
                      onToggleView: () =>
                          setState(() => _showTable = !_showTable),
                      onLegend: () => _showGeoLegend(context),
                    ),
                    Expanded(
                      child: _showTable
                          ? Padding(
                              padding: const EdgeInsets.fromLTRB(12, 2, 12, 8),
                              child: tablePanel(),
                            )
                          : sideBySide
                          ? Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                Expanded(child: mapPanel()),
                                SizedBox(
                                  width: inspectorWidth,
                                  child: _SideInspector(
                                    key: const ValueKey<String>(
                                      'desk.inspector.side',
                                    ),
                                    child: inspector(),
                                  ),
                                ),
                                const SizedBox(width: 4),
                              ],
                            )
                          : Column(
                              children: <Widget>[
                                Expanded(child: mapPanel()),
                                AnimatedContainer(
                                  key: const ValueKey<String>(
                                    'desk.inspector.phone',
                                  ),
                                  duration:
                                      MediaQuery.disableAnimationsOf(context)
                                      ? Duration.zero
                                      : AppMotion.base,
                                  curve: AppMotion.enter,
                                  height: _inspectorExpanded
                                      ? expandedHeight
                                      : peek,
                                  decoration: BoxDecoration(
                                    color: p.surface,
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(AppRadius.xl),
                                    ),
                                    border: Border(
                                      top: BorderSide(
                                        color: p.line,
                                        width: AppStroke.hair,
                                      ),
                                    ),
                                    boxShadow: AppShadow.of(context, level: 1),
                                  ),
                                  child: Column(
                                    children: <Widget>[
                                      GestureDetector(
                                        onVerticalDragEnd: (DragEndDetails d) {
                                          final double velocity =
                                              d.primaryVelocity ?? 0;
                                          if (velocity < -80) {
                                            setState(
                                              () => _inspectorExpanded = true,
                                            );
                                          } else if (velocity > 80) {
                                            setState(
                                              () => _inspectorExpanded = false,
                                            );
                                          }
                                        },
                                        child: InkWell(
                                          key: const ValueKey<String>(
                                            'desk.inspector.toggle',
                                          ),
                                          onTap: () {
                                            setState(
                                              () => _inspectorExpanded =
                                                  !_inspectorExpanded,
                                            );
                                          },
                                          child: SizedBox(
                                            height: 36,
                                            child: Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: <Widget>[
                                                Container(
                                                  width: 34,
                                                  height: 4,
                                                  decoration: BoxDecoration(
                                                    color: p.line,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          4,
                                                        ),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Text(
                                                  _inspectorExpanded
                                                      ? _text(
                                                          context,
                                                          '收起站点详情',
                                                          'Collapse stop details',
                                                          'Tutup butiran perhentian',
                                                        )
                                                      : _text(
                                                          context,
                                                          '展开站点详情',
                                                          'Expand stop details',
                                                          'Kembangkan butiran perhentian',
                                                        ),
                                                  style: context.tt.labelSmall
                                                      ?.copyWith(
                                                        color: p.inkSecondary,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      Expanded(child: inspector()),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ],
                );
              },
            );
            return Stack(
              children: <Widget>[
                body,
                if (assistant == null)
                  Positioned.fill(child: AyouDockLayer(hint: hint)),
              ],
            );
          },
        ),
      ),
    );
  }

  Map<String, int> _dueByNode(AcademyController academy) {
    final Map<String, int> result = <String, int>{};
    for (final ReviewItem item in academy.dueReviews()) {
      final String? id = item.sourceNodeId;
      if (id != null) result[id] = (result[id] ?? 0) + 1;
    }
    return result;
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

Future<void> _showGeoLegend(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.palette.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (BuildContext ctx) => const _GeoLegendSheet(),
  );
}

class _MapToolbar extends StatelessWidget {
  const _MapToolbar({
    required this.filter,
    required this.showTable,
    required this.onFilter,
    required this.atlasOn,
    required this.onAtlasToggle,
    required this.onAtlasDirectory,
    required this.onToggleView,
    required this.onLegend,
  });

  final int filter;
  final bool showTable;
  final void Function(int) onFilter;
  final bool atlasOn;
  final VoidCallback onAtlasToggle;
  final VoidCallback onAtlasDirectory;
  final VoidCallback onToggleView;
  final VoidCallback onLegend;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(8, 3, 8, 5),
        children: <Widget>[
          _ToolPill(
            key: const ValueKey<String>('desk.filter.all'),
            label: _text(context, '全部', 'All', 'Semua'),
            icon: Icons.layers_outlined,
            selected: filter == 0,
            onTap: () => onFilter(0),
          ),
          const SizedBox(width: 4),
          _ToolPill(
            key: const ValueKey<String>('desk.filter.job'),
            label: _text(context, '岗位线', 'Role line', 'Laluan peranan'),
            icon: Icons.badge_outlined,
            selected: filter == 1,
            onTap: () => onFilter(1),
          ),
          const SizedBox(width: 4),
          _ToolPill(
            key: const ValueKey<String>('desk.filter.place'),
            label: _text(context, '地点线', 'Place line', 'Laluan lokasi'),
            icon: Icons.place_outlined,
            selected: filter == 2,
            onTap: () => onFilter(2),
          ),
          const SizedBox(width: 6),
          _ToolPill(
            key: const ValueKey<String>('desk.atlas.toggle'),
            label: _text(context, '文旅', 'Culture', 'Budaya'),
            icon: Icons.account_balance_outlined,
            selected: atlasOn,
            onTap: onAtlasToggle,
          ),
          const SizedBox(width: 4),
          _ToolPill(
            key: const ValueKey<String>('desk.atlas.directory'),
            label: _text(context, '图鉴', 'Atlas', 'Atlas'),
            icon: Icons.menu_book_outlined,
            selected: false,
            onTap: onAtlasDirectory,
          ),
          const SizedBox(width: 6),
          _ToolPill(
            key: const ValueKey<String>('desk.view.toggle'),
            label: showTable
                ? _text(context, '地图', 'Map', 'Peta')
                : _text(context, '站表', 'Stop list', 'Senarai perhentian'),
            icon: showTable
                ? Icons.map_outlined
                : Icons.format_list_bulleted_rounded,
            selected: false,
            onTap: onToggleView,
          ),
          const SizedBox(width: 4),
          _ToolPill(
            key: const ValueKey<String>('desk.legend.open'),
            label: _text(context, '图例', 'Legend', 'Petunjuk'),
            icon: Icons.info_outline_rounded,
            selected: false,
            onTap: onLegend,
          ),
        ],
      ),
    );
  }
}

class _ToolPill extends StatelessWidget {
  const _ToolPill({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: selected ? p.primarySoft : p.surface,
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
            constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    icon,
                    size: 15,
                    color: selected ? p.primary : p.inkSecondary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    label,
                    style: context.tt.labelMedium?.copyWith(
                      color: p.ink,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SideInspector extends StatelessWidget {
  const _SideInspector({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Container(
      margin: const EdgeInsets.only(right: 8, bottom: 8, top: 2),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: p.lineSoft, width: AppStroke.hair),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

class _JourneyInspector extends StatelessWidget {
  const _JourneyInspector({
    required this.node,
    required this.academy,
    required this.language,
    required this.bridge,
    required this.placeNode,
    required this.due,
    required this.onCulture,
    required this.onStart,
    required this.onReview,
    required this.archiveTotal,
    this.geoPlace,
  });

  final JourneyNode node;
  final AcademyController academy;
  final AppLanguage language;
  final CultureBridgeCard bridge;
  final JourneyNode placeNode;
  final int due;
  final VoidCallback onCulture;
  final VoidCallback onStart;
  final VoidCallback onReview;
  final int archiveTotal;
  final String? geoPlace;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return SingleChildScrollView(
      key: const ValueKey<String>('desk.inspector.scroll'),
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  _text(context, '站点详情', 'Stop details', 'Butiran perhentian'),
                  style: context.tt.titleMedium?.copyWith(
                    color: p.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Semantics(
                button: true,
                label: _text(
                  context,
                  '打开文化桥',
                  'Open Culture Bridge',
                  'Buka Jambatan Budaya',
                ),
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
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              Icons.handshake_outlined,
                              size: 17,
                              color: p.ink,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              _text(context, '文化桥', 'Culture', 'Budaya'),
                              style: context.tt.labelMedium?.copyWith(
                                color: p.ink,
                                fontWeight: FontWeight.w700,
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
          ),
          const SizedBox(height: 8),
          _JourneyNodeCard(
            key: ValueKey<String>('desk.station.${node.id}'),
            node: node,
            academy: academy,
            language: language,
            onStart: onStart,
            geoPlace: geoPlace,
          ),
          const SizedBox(height: 10),
          _AcademyProgressLine(academy: academy),
          const SizedBox(height: 6),
          _ArchiveLine(total: archiveTotal),
          if (due > 0) ...<Widget>[
            const SizedBox(height: AppSpace.md),
            _ReviewGateCard(count: due, onTap: onReview),
          ],
          const SizedBox(height: AppSpace.md),
          _BridgeHintBar(
            bridge: bridge,
            place: placeNode,
            language: language,
            onTap: onCulture,
          ),
          const SizedBox(height: AppSpace.sm),
          Text(
            _text(
              context,
              '地图只展示真实方位与学习站归属；课程顺序不是行程，不提供里程或车程。重排地图不清空关卡进度，记录只保存在本机。',
              'The map shows real bearings and where each learning stop belongs; course order is not a route, and no distance or travel time is implied. Progress stays on this device.',
              'Peta menunjukkan arah sebenar dan tempat setiap perhentian; urutan kursus bukan laluan dan tiada jarak atau masa perjalanan. Kemajuan kekal pada peranti ini.',
            ),
            style: context.tt.bodySmall?.copyWith(
              color: p.inkSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _StationTable extends StatelessWidget {
  const _StationTable({
    required this.nodes,
    required this.selectedNode,
    required this.academy,
    required this.dueByNode,
    required this.onSelect,
    required this.catalog,
    required this.language,
  });
  final List<JourneyNode> nodes;
  final JourneyNode selectedNode;
  final AcademyController academy;
  final Map<String, int> dueByNode;
  final void Function(JourneyNode) onSelect;
  final JourneyGeoCatalog? catalog;
  final AppLanguage language;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return SingleChildScrollView(
      key: const ValueKey<String>('desk.stationTable'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (final JourneyTrack track in JourneyTrack.values) ...<Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 10, 4, 5),
              child: Text(
                track == JourneyTrack.job
                    ? _text(
                        context,
                        '岗位线 · 八站',
                        'Role line · 8 stops',
                        'Laluan peranan · 8 perhentian',
                      )
                    : _text(
                        context,
                        '地点线 · 五站',
                        'Place line · 5 stops',
                        'Laluan lokasi · 5 perhentian',
                      ),
                style: context.tt.titleSmall?.copyWith(
                  color: p.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            for (final JourneyNode node in nodes.where(
              (JourneyNode n) => n.track == track,
            ))
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Material(
                  color: node.id == selectedNode.id ? p.primarySoft : p.surface,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: InkWell(
                    key: ValueKey<String>('desk.table.${node.id}'),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    onTap: () => onSelect(node),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child: Row(
                          children: <Widget>[
                            Icon(
                              track == JourneyTrack.job
                                  ? Icons.style_outlined
                                  : Icons.place_outlined,
                              size: 19,
                              color: track == JourneyTrack.job
                                  ? p.primary
                                  : p.clay,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    node.title,
                                    style: context.tt.titleSmall?.copyWith(
                                      color: p.ink,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    '${(catalog != null && catalog!.stationForNode(node.id) != null ? catalog!.stationPlace(catalog!.stationForNode(node.id)!, language) : node.place)} · ${node.role}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: context.tt.bodySmall?.copyWith(
                                      color: p.inkSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if ((dueByNode[node.id] ?? 0) > 0)
                              AppTag(
                                label:
                                    '${dueByNode[node.id]} ${_text(context, '题到期', 'due', 'tertunggak')}',
                                tone: AppTagTone.clay,
                                icon: Icons.schedule_rounded,
                                dense: true,
                              ),
                            const SizedBox(width: 6),
                            Icon(
                              academy.isNodeCleared(node)
                                  ? Icons.check_circle_outline_rounded
                                  : !academy.isNodeUnlocked(node)
                                  ? Icons.lock_outline_rounded
                                  : Icons.play_circle_outline_rounded,
                              size: 21,
                              color: academy.isNodeCleared(node)
                                  ? p.success
                                  : academy.isNodeUnlocked(node)
                                  ? p.primary
                                  : p.inkMuted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _GeoLegendSheet extends StatelessWidget {
  const _GeoLegendSheet();

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    Widget row(IconData icon, String text) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 18, color: p.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: context.tt.bodySmall?.copyWith(color: p.ink, height: 1.5),
            ),
          ),
        ],
      ),
    );
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              _text(
                context,
                '地图图例与数据说明',
                'Map legend and data notes',
                'Petunjuk peta dan nota data',
              ),
              style: context.tt.titleMedium?.copyWith(
                color: p.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            row(
              Icons.lock_outline_rounded,
              _text(
                context,
                '待解锁：可点看要求与先修站；不会锁住预览',
                'Locked: tap to preview goals and prerequisites',
                'Belum dibuka: ketik untuk pratonton syarat',
              ),
            ),
            row(
              Icons.play_arrow_rounded,
              _text(
                context,
                '可开始：已解锁、尚未获得星；方票券为岗位线、圆章为地点线',
                'Ready: unlocked with no stars yet; rounded tickets are role stops, circles are place stops',
                'Sedia dimulakan: sudah dibuka, belum ada bintang',
              ),
            ),
            row(
              Icons.hourglass_bottom_rounded,
              _text(
                context,
                '进行中：已获得部分阶段星，仍未清完核心阶段',
                'In progress: some stage stars earned, core stages not all cleared yet',
                'Sedang berjalan: sebahagian bintang sudah diperoleh',
              ),
            ),
            row(
              Icons.check_rounded,
              _text(
                context,
                '已通关：所有核心阶段至少一星；加练不挡解锁',
                'Cleared: every core stage has at least one star; extras never gate unlocking',
                'Selesai: setiap peringkat teras mendapat sekurang-kurangnya satu bintang',
              ),
            ),
            row(
              Icons.schedule_rounded,
              _text(
                context,
                '到期复习：独立叠加徽标，不替换基础状态',
                'Due reviews: an overlay badge that never replaces the base status',
                'Ulang kaji tertunggak: lencana tambahan berasingan',
              ),
            ),
            const Divider(height: 22),
            Text(
              _text(
                context,
                '位置来自离线地理参考：Natural Earth 1:10m（公有领域）的马来西亚一级行政边界、城市点与 KLIA 机场点。底图北向上，同城多站围绕真实锚点展开只表示归属，不是具体地址。课程顺序不是路线，不提供里程、车程或航班时间。已校正：吉隆坡联邦直辖区不属雪兰莪；KLIA 位于雪兰莪州雪邦。',
                'Positions use an offline geographic reference derived from Natural Earth 1:10m public-domain data: Malaysia admin-1 boundaries, populated places and the KLIA airport point. North is up. Same-city stops fan out around the true anchor to show membership only, not exact addresses. Course order is not a travel route; no distance, driving time or flight duration is implied. Corrections: Kuala Lumpur is its own Federal Territory, not part of Selangor; KLIA sits in Sepang, Selangor.',
                'Kedudukan menggunakan rujukan geografi luar talian daripada data domain awam Natural Earth 1:10m: sempadan pentadbiran Malaysia, tempat berpenduduk dan titik lapangan terbang KLIA. Utara di atas. Perhentian sebawang dipaparkan keliling sauh sebenar untuk menunjukkan keahlian sahaja, bukan alamat tepat. Urutan kursus bukan laluan perjalanan; tiada jarak, masa memandu atau penerbangan dimaksudkan. Pembetulan: Kuala Lumpur ialah Wilayah Persekutuan tersendiri; KLIA di Sepang, Selangor.',
              ),
              style: context.tt.bodySmall?.copyWith(
                color: p.inkSecondary,
                height: 1.55,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _JourneyNodeCard extends StatelessWidget {
  const _JourneyNodeCard({
    super.key,
    required this.node,
    required this.academy,
    required this.language,
    required this.onStart,
    this.geoPlace,
  });

  final JourneyNode node;
  final AcademyController academy;
  final AppLanguage language;
  final VoidCallback onStart;
  final String? geoPlace;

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
        actionLabel = _text(
          context,
          '再走一遍',
          'Run it again',
          'Ulangi laluan ini',
        );
        actionIcon = Icons.replay_rounded;
      } else {
        actionLabel = _text(
          context,
          '再练一次，刷新星级',
          'Practise again for more stars',
          'Latih semula untuk lebih bintang',
        );
        actionIcon = Icons.replay_rounded;
      }
    } else if (started) {
      actionLabel = _text(
        context,
        '继续闯关',
        'Continue the route',
        'Teruskan cabaran',
      );
      actionIcon = Icons.edit_note_rounded;
    } else {
      actionLabel = _text(
        context,
        '开始闯关',
        'Start this route',
        'Mulakan cabaran ini',
      );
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
                dense: true,
              ),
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
                  '${geoPlace ?? node.place} · ${node.role}',
                  style: context.tt.bodySmall?.copyWith(
                    color: p.inkSecondary,
                    height: 1.5,
                  ),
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
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 6,
                    ),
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
                    color: fade(p.accent, 0.4),
                    width: AppStroke.hair,
                  ),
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
                child: Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: p.inkMuted,
                ),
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
            child: Icon(
              Icons.local_fire_department_outlined,
              size: 22,
              color: p.warning,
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
                      color: p.accentSoft,
                      shape: BoxShape.circle,
                    ),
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
                          _text(
                            context,
                            '文化桥',
                            'Culture Bridge',
                            'Jambatan Budaya',
                          ),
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
                    context,
                    '收好，回通关图',
                    'Back to the map',
                    'Kembali ke peta',
                  ),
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
