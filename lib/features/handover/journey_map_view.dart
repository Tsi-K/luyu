import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../core/app_language.dart';
import '../../core/app_scope.dart';
import '../../design/tokens.dart';
import '../academy/academy_controller.dart';
import '../academy/academy_models.dart';
import 'journey_geo_catalog.dart';

enum JourneyMapPreset { full, west, east, focus }

String _geoText(BuildContext context, String zh, String en, String ms) {
  switch (context.language) {
    case AppLanguage.zh:
      return zh;
    case AppLanguage.en:
      return en;
    case AppLanguage.ms:
      return ms;
  }
}

class JourneyGeoCamera {
  const JourneyGeoCamera({required this.center, required this.scale});
  final Offset center;
  final double scale;
  JourneyGeoCamera copyWith({Offset? center, double? scale}) =>
      JourneyGeoCamera(center: center ?? this.center, scale: scale ?? this.scale);
}

class _MapColors {
  const _MapColors({
    required this.sea,
    required this.land,
    required this.quiet,
    required this.focus,
    required this.boundary,
    required this.coast,
    required this.label,
    required this.waterLabel,
    required this.selected,
  });

  factory _MapColors.from(AppPalette p) {
    final Color sea = Color.alphaBlend(
      fade(p.primary, p.isDark ? 0.24 : 0.11),
      p.canvas,
    );
    final Color land = Color.alphaBlend(
      fade(p.surface, p.isDark ? 0.92 : 0.86),
      sea,
    );
    final Color quiet = Color.alphaBlend(
      fade(p.inkMuted, p.isDark ? 0.13 : 0.075),
      sea,
    );
    final Color focus = Color.alphaBlend(
      fade(p.primary, p.isDark ? 0.30 : 0.20),
      p.surface,
    );
    return _MapColors(
      sea: sea,
      land: land,
      quiet: quiet,
      focus: focus,
      boundary: fade(p.inkSecondary, p.isDark ? 0.48 : 0.34),
      coast: fade(p.primary, p.isDark ? 0.68 : 0.55),
      label: p.inkSecondary,
      waterLabel: Color.alphaBlend(
        fade(p.inkSecondary, p.isDark ? 0.88 : 0.70),
        sea,
      ),
      selected: p.ink,
    );
  }

  final Color sea;
  final Color land;
  final Color quiet;
  final Color focus;
  final Color boundary;
  final Color coast;
  final Color label;
  final Color waterLabel;
  final Color selected;
}

const Rect _fullRect = Rect.fromLTWH(0, 0, 1200, 416.3989);
const Rect _westRect = Rect.fromLTRB(15.69, 40.48, 324.23, 378.78);
const Rect _eastRect = Rect.fromLTRB(591.35, 14.46, 1185.58, 413.49);
const List<String> _klangAnchors = <String>['anchor.kl', 'anchor.klia'];

/// 离线、纯 Flutter 的马来西亚地理闯关地图。
///
/// 真实州界与六处锚点负责方位；课程顺序不画成路线。区域视图点按真实
/// 锚点进入同城展开，站徽章围绕锚点按屏幕像素排布并明确只是版式偏移。
class JourneyGeoMap extends StatefulWidget {
  const JourneyGeoMap({
    super.key,
    required this.catalog,
    required this.visibleNodes,
    required this.selectedNode,
    required this.academy,
    required this.onSelectNode,
    this.mapHeightHint = 430,
  });

  final JourneyGeoCatalog catalog;
  final List<JourneyNode> visibleNodes;
  final JourneyNode selectedNode;
  final AcademyController academy;
  final ValueChanged<JourneyNode> onSelectNode;
  final double mapHeightHint;

  @override
  State<JourneyGeoMap> createState() => _JourneyGeoMapState();
}

class _JourneyGeoMapState extends State<JourneyGeoMap> {
  JourneyMapPreset _preset = JourneyMapPreset.west;
  JourneyGeoCamera _camera = const JourneyGeoCamera(
    center: Offset(170, 210),
    scale: 1.0,
  );
  Size? _lastSize;
  String? _focusedAnchorId;
  bool _splitKlang = false;

  bool get _phone => (_lastSize?.width ?? 400) < 600;

  @override
  void didUpdateWidget(covariant JourneyGeoMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 用户换了筛选或从站表选了另一个锚点时，地图只跟随高亮，不自动缩放。
    if (oldWidget.visibleNodes.length != widget.visibleNodes.length ||
        oldWidget.selectedNode.id != widget.selectedNode.id) {
      final JourneyGeoStation? station =
          widget.catalog.stationForNode(widget.selectedNode.id);
      if (station != null &&
          _preset == JourneyMapPreset.focus &&
          _focusedAnchorId != null &&
          !_visibleStationsForAnchor(_focusedAnchorId!)
              .any((JourneyGeoStation s) => s.nodeId == widget.selectedNode.id)) {
        _focusedAnchorId = station.anchorId;
        if (_lastSize != null) {
          _camera = _focusCamera(station.anchorId, _lastSize!);
        }
      }
    }
  }

  List<JourneyGeoStation> _visibleStationsForAnchor(String anchorId) {
    final Set<String> visibleIds = <String>{
      for (final JourneyNode node in widget.visibleNodes) node.id,
    };
    return widget.catalog.stations
        .where((JourneyGeoStation s) =>
            s.anchorId == anchorId && visibleIds.contains(s.nodeId))
        .toList(growable: false);
  }

  JourneyGeoCamera _fitCamera(JourneyMapPreset preset, Size size) {
    if (preset == JourneyMapPreset.focus) {
      return _focusCamera(_focusedAnchorId ?? 'anchor.kl', size);
    }
    final Rect rect = switch (preset) {
      JourneyMapPreset.full => _fullRect,
      JourneyMapPreset.west => _westRect,
      JourneyMapPreset.east => _eastRect,
      JourneyMapPreset.focus => _westRect,
    };
    final double padX = preset == JourneyMapPreset.full ? 16 : 16;
    final double padY = preset == JourneyMapPreset.full ? 14 : 12;
    final double scale = math.min(
      math.max(0.05, (size.width - padX * 2) / rect.width),
      math.max(0.05, (size.height - padY * 2) / rect.height),
    );
    return _clampCamera(
      JourneyGeoCamera(center: rect.center, scale: scale),
      size,
    );
  }

  JourneyGeoCamera _focusCamera(String anchorId, Size size) {
    final JourneyGeoAnchor? anchor = widget.catalog.anchorById(anchorId);
    if (anchor == null) return _fitCamera(JourneyMapPreset.west, size);
    final double target = size.width < 600 ? 4.0 : 4.3;
    return _clampCamera(
      JourneyGeoCamera(center: anchor.world, scale: target),
      size,
    );
  }

  double _minScale(Size size) {
    return math.min(
      (size.width - 16) / widget.catalog.width,
      (size.height - 16) / widget.catalog.height,
    );
  }

  JourneyGeoCamera _clampCamera(JourneyGeoCamera camera, Size size) {
    final double scale = camera.scale.clamp(_minScale(size), 6.4).toDouble();
    final double halfW = size.width / (2 * scale);
    final double halfH = size.height / (2 * scale);
    double clampCenter(double value, double half, double total) {
      if (half * 2 >= total) return total / 2;
      return value.clamp(half, total - half).toDouble();
    }

    return JourneyGeoCamera(
      scale: scale,
      center: Offset(
        clampCenter(camera.center.dx, halfW, widget.catalog.width),
        clampCenter(camera.center.dy, halfH, widget.catalog.height),
      ),
    );
  }

  Offset _toScreen(Offset world, Size size) {
    return Offset(
      world.dx * _camera.scale +
          (size.width / 2 - _camera.center.dx * _camera.scale),
      world.dy * _camera.scale +
          (size.height / 2 - _camera.center.dy * _camera.scale),
    );
  }

  void _ensureSize(Size size) {
    if (_lastSize == size) return;
    _lastSize = size;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _lastSize != size) return;
      setState(() {
        _camera = _fitCamera(_preset, size);
      });
    });
  }

  void _setPreset(JourneyMapPreset preset) {
    final Size? size = _lastSize;
    if (size == null) return;
    setState(() {
      _preset = preset;
      _splitKlang = false;
      _focusedAnchorId = null;
      _camera = _fitCamera(preset, size);
    });
  }

  void _focusAnchor(String anchorId) {
    final Size? size = _lastSize;
    if (size == null) return;
    setState(() {
      _preset = JourneyMapPreset.focus;
      _focusedAnchorId = anchorId;
      _splitKlang = false;
      _camera = _focusCamera(anchorId, size);
    });
  }

  void _focusKlang() {
    final Size? size = _lastSize;
    if (size == null) return;
    final JourneyGeoAnchor? kl = widget.catalog.anchorById('anchor.kl');
    final JourneyGeoAnchor? klia = widget.catalog.anchorById('anchor.klia');
    if (kl == null || klia == null) return;
    final Offset midpoint = (kl.world + klia.world) / 2;
    setState(() {
      _preset = JourneyMapPreset.west;
      _splitKlang = true;
      _focusedAnchorId = null;
      _camera = _clampCamera(
        JourneyGeoCamera(center: midpoint, scale: _phone ? 3.6 : 4.2),
        size,
      );
    });
  }

  void _locateSelected() {
    final JourneyGeoStation? station =
        widget.catalog.stationForNode(widget.selectedNode.id);
    if (station != null) _focusAnchor(station.anchorId);
  }

  void _zoomBy(double factor) {
    final Size? size = _lastSize;
    if (size == null) return;
    final double nextScale = (_camera.scale * factor).clamp(
      _minScale(size),
      6.4,
    );
    if (_preset == JourneyMapPreset.focus) {
      if (nextScale < 3.05) {
        final String group = _camera.center.dx >= 560 ? 'east' : 'west';
        _setPreset(
            group == 'east' ? JourneyMapPreset.east : JourneyMapPreset.west);
        return;
      }
      setState(() => _camera =
          _clampCamera(_camera.copyWith(scale: nextScale), size));
      return;
    }
    if (nextScale >= 3.2) {
      final JourneyGeoStation? station =
          widget.catalog.stationForNode(widget.selectedNode.id);
      _focusAnchor(station?.anchorId ?? 'anchor.kl');
      return;
    }
    setState(() {
      if (_splitKlang && nextScale < 2.6) _splitKlang = false;
      _camera = _clampCamera(_camera.copyWith(scale: nextScale), size);
    });
  }

  void _onScaleUpdate(ScaleUpdateDetails details, Size size) {
    final double nextScale = (_camera.scale * details.scale).clamp(
      _minScale(size),
      6.4,
    );
    // 拖动跟手平移；双指缩放围绕可见区中心，并同步移动焦点。
    final Offset moved = _camera.center - details.focalPointDelta / nextScale;
    setState(() {
      if (_preset != JourneyMapPreset.focus && nextScale < 2.6) {
        _splitKlang = false;
      }
      _camera = _clampCamera(
        JourneyGeoCamera(center: moved, scale: nextScale),
        size,
      );
    });
  }

  String _statusLabel(BuildContext context, JourneyNodeGeoStatus status) {
    return switch (status) {
      JourneyNodeGeoStatus.locked =>
        _geoText(context, '待解锁', 'Locked for now', 'Belum dibuka'),
      JourneyNodeGeoStatus.ready =>
        _geoText(context, '可开始', 'Ready to start', 'Sedia dimulakan'),
      JourneyNodeGeoStatus.inProgress =>
        _geoText(context, '进行中', 'In progress', 'Sedang berjalan'),
      JourneyNodeGeoStatus.cleared =>
        _geoText(context, '已通关', 'Cleared', 'Selesai'),
    };
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Map<String, int> dueByNode = <String, int>{};
    for (final ReviewItem item in widget.academy.dueReviews()) {
      final String? id = item.sourceNodeId;
      if (id != null) dueByNode[id] = (dueByNode[id] ?? 0) + 1;
    }
    final List<JourneyGeoAnchor> visibleAnchors = widget.catalog.anchors
        .where((JourneyGeoAnchor a) =>
            _visibleStationsForAnchor(a.id).isNotEmpty)
        .toList(growable: false);
    final Set<String> activeRegions = <String>{
      for (final JourneyGeoAnchor a in widget.catalog.anchors)
        if (widget.catalog
            .anchors
            .where((JourneyGeoAnchor x) => x.regionCode == a.regionCode)
            .any((JourneyGeoAnchor x) => visibleAnchors.contains(x)))
          a.regionCode,
    };
    final JourneyGeoAnchor? focused =
        _focusedAnchorId == null ? null : widget.catalog.anchorById(_focusedAnchorId);

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final Size size = Size(constraints.maxWidth, constraints.maxHeight);
        if (size.width <= 8 || size.height <= 8) {
          return const SizedBox.shrink();
        }
        _ensureSize(size);
        final bool split = _splitKlang || _camera.scale >= 2.6;
        final bool inFocus =
            _preset == JourneyMapPreset.focus && focused != null;
        final List<Widget> layers = <Widget>[];

        if (inFocus) {
          final List<JourneyGeoStation> stations =
              _visibleStationsForAnchor(focused.id);
          final Offset hub = _toScreen(focused.world, size);
          final List<Offset> offsets = _sameCityOffsets(stations.length);
          final bool dotsVisible = stations.length > 1;
          if (dotsVisible) {
            layers.add(Positioned.fill(
              child: CustomPaint(
                painter: _SpokePainter(
                  hub: hub,
                  points: <Offset>[
                    for (int i = 0; i < stations.length; i += 1)
                      hub + offsets[i],
                  ],
                  color: p.primary,
                  scale: _camera.scale,
                ),
              ),
            ));
          }
          layers.add(Positioned(
            left: hub.dx - 9,
            top: hub.dy - 9,
            child: IgnorePointer(
              child: Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: p.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: p.primary, width: 2.2),
                ),
                alignment: Alignment.center,
                child: Container(
                  width: 7,
                  height: 7,
                  decoration:
                      BoxDecoration(color: p.primary, shape: BoxShape.circle),
                ),
              ),
            ),
          ));
          for (int i = 0; i < stations.length; i += 1) {
            final JourneyGeoStation station = stations[i];
            final JourneyNode? node = _nodeById(station.nodeId);
            if (node == null) continue;
            final Offset center = hub + offsets[i];
            layers.add(Positioned(
              left: center.dx - 58,
              top: center.dy - 24,
              width: 116,
              child: _StationBadge(
                key: ValueKey<String>('desk.${node.id}'),
                node: node,
                status: journeyNodeGeoStatus(node, widget.academy),
                selected: node.id == widget.selectedNode.id,
                dueCount: dueByNode[node.id] ?? 0,
                statusLabel: _statusLabel(
                  context,
                  journeyNodeGeoStatus(node, widget.academy),
                ),
                trackLabel: node.track == JourneyTrack.job
                    ? _geoText(context, '岗位线', 'Role line', 'Laluan peranan')
                    : _geoText(context, '地点线', 'Place line', 'Laluan lokasi'),
                onTap: () => widget.onSelectNode(node),
              ),
            ));
          }
        } else {
          final String group = _preset == JourneyMapPreset.east
              ? 'east'
              : _preset == JourneyMapPreset.full
                  ? 'all'
                  : 'west';
          final List<JourneyGeoAnchor> anchors = group == 'all'
              ? visibleAnchors
              : visibleAnchors
                  .where((JourneyGeoAnchor a) =>
                      (widget.catalog.regionByCode(a.regionCode)?.group ??
                          'west') ==
                      group)
                  .toList(growable: false);
          final bool hasKl = anchors.any((JourneyGeoAnchor a) => a.id == 'anchor.kl');
          final bool hasKlia =
              anchors.any((JourneyGeoAnchor a) => a.id == 'anchor.klia');
          final bool mergeKlang = hasKl && hasKlia && !split;

          if (mergeKlang) {
            final JourneyGeoAnchor kl =
                widget.catalog.anchorById('anchor.kl')!;
            final JourneyGeoAnchor klia =
                widget.catalog.anchorById('anchor.klia')!;
            final Offset klScreen = _toScreen(kl.world, size);
            final Offset kliaScreen = _toScreen(klia.world, size);
            for (final Offset point in <Offset>[klScreen, kliaScreen]) {
              layers.add(Positioned(
                left: point.dx - 6,
                top: point.dy - 6,
                child: IgnorePointer(
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: p.surface,
                      shape: BoxShape.circle,
                      border: Border.all(color: p.primary, width: 1.8),
                    ),
                  ),
                ),
              ));
            }
            final Offset mid = (klScreen + kliaScreen) / 2;
            final int count = widget.catalog.stations
                .where((JourneyGeoStation s) =>
                    _klangAnchors.contains(s.anchorId) &&
                    widget.visibleNodes.any((JourneyNode n) => n.id == s.nodeId))
                .length;
            layers.add(Positioned(
              left: (mid.dx - 84).clamp(4.0, size.width - 172.0),
              top: (mid.dy - 44).clamp(4.0, size.height - 48.0),
              width: 168,
              child: _AnchorHub(
                key: const ValueKey<String>('desk.anchor.cluster.klang'),
                label: '${_geoText(context, '雪隆一带', 'Klang Valley', 'Lembah Klang')} · ${_stopCount(context, count)}',
                statusColor: p.primary,
                semanticLabel: '${_geoText(context, '雪隆一带', 'Klang Valley', 'Lembah Klang')}，${_stopCount(context, count)}，${_geoText(context, '点按展开雪兰莪与吉隆坡的真实锚点', 'tap to expand the real Selangor and Kuala Lumpur anchors', 'ketik untuk kembangkan sauh sebenar Selangor dan Kuala Lumpur')}',
                onTap: _focusKlang,
                compact: true,
              ),
            ));
          }

          for (final JourneyGeoAnchor anchor in anchors) {
            if (mergeKlang && _klangAnchors.contains(anchor.id)) continue;
            final Offset screen = _toScreen(anchor.world, size);
            if (screen.dx < -60 ||
                screen.dx > size.width + 60 ||
                screen.dy < -40 ||
                screen.dy > size.height + 40) {
              continue;
            }
            final List<JourneyGeoStation> stations =
                _visibleStationsForAnchor(anchor.id);
            final List<JourneyNode> stationNodes = <JourneyNode>[
              for (final JourneyGeoStation s in stations)
                if (_nodeById(s.nodeId) != null) _nodeById(s.nodeId)!,
            ];
            final bool allCleared = stationNodes.isNotEmpty &&
                stationNodes.every((JourneyNode n) =>
                    journeyNodeGeoStatus(n, widget.academy) ==
                    JourneyNodeGeoStatus.cleared);
            final bool anyOpen = stationNodes.any((JourneyNode n) =>
                journeyNodeGeoStatus(n, widget.academy) !=
                JourneyNodeGeoStatus.locked);
            final int due = stationNodes.fold<int>(
              0,
              (int sum, JourneyNode n) => sum + (dueByNode[n.id] ?? 0),
            );
            final Color stateColor =
                allCleared ? p.success : anyOpen ? p.primary : p.inkMuted;
            final String name =
                widget.catalog.anchorName(anchor, context.language);
            final String countLabel = _stopCount(context, stationNodes.length);
            final String dueLabel =
                due > 0 ? ' · $due ${_geoText(context, '待复习', 'due', 'untuk diulang')}' : '';
            layers.add(Positioned(
              left: (screen.dx - 72).clamp(2.0, math.max(2.0, size.width - 146.0)),
              top: (screen.dy - 22).clamp(2.0, math.max(2.0, size.height - 82.0)),
              width: 144,
              child: _AnchorHub(
                key: ValueKey<String>('desk.anchor.${anchor.id}'),
                label: '$name · $countLabel$dueLabel',
                statusColor: stateColor,
                semanticLabel: '$name，$countLabel$dueLabel，${_geoText(context, '点按查看此地的学习站', 'tap to view the stops here', 'ketik untuk lihat perhentian di sini')}',
                onTap: () => _focusAnchor(anchor.id),
                compact: false,
              ),
            ));
          }
        }

        return ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          // 指针信号、平移与缩放手势只挂在底图自身；区域、锚点、站徽章与
          // 控件都是 Stack 上层的独立点击目标，不经过任何外层手势包装。
          child: Stack(
                clipBehavior: Clip.hardEdge,
                children: <Widget>[
                  Positioned.fill(
                    child: Listener(
                      onPointerSignal: (PointerSignalEvent event) {
                        if (event is PointerScrollEvent) {
                          final double delta =
                              event.scrollDelta.dy.clamp(-120.0, 120.0).toDouble();
                          _zoomBy(math.exp(-delta * 0.0022));
                        }
                      },
                      child: GestureDetector(
                        key: const ValueKey<String>('desk.geo.gesture'),
                        behavior: HitTestBehavior.opaque,
                        onScaleUpdate: (ScaleUpdateDetails d) =>
                            _onScaleUpdate(d, size),
                        child: RepaintBoundary(
                          child: CustomPaint(
                            key: const ValueKey<String>('desk.geo.canvas'),
                            painter: _JourneyGeoPainter(
                              catalog: widget.catalog,
                              camera: _camera,
                              colors: _MapColors.from(p),
                              language: context.language,
                              preset: _preset,
                              activeRegions: activeRegions,
                              focusedRegion: focused?.regionCode,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  ...layers,
                  Positioned(
                    right: 10,
                    bottom: 10,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        _MapIconButton(
                          key: const ValueKey<String>('desk.zoom.in'),
                          icon: Icons.add_rounded,
                          tooltip: _geoText(context, '放大地图', 'Zoom in', 'Zum masuk'),
                          onTap: () => _zoomBy(1.42),
                        ),
                        const SizedBox(height: 6),
                        _MapIconButton(
                          key: const ValueKey<String>('desk.zoom.out'),
                          icon: Icons.remove_rounded,
                          tooltip: _geoText(context, '缩小地图', 'Zoom out', 'Zum keluar'),
                          onTap: () => _zoomBy(1 / 1.42),
                        ),
                        const SizedBox(height: 6),
                        _MapIconButton(
                          key: const ValueKey<String>('desk.locate'),
                          icon: Icons.my_location_rounded,
                          tooltip: _geoText(context, '定位当前站', 'Locate selected stop', 'Lokasi perhentian terpilih'),
                          onTap: _locateSelected,
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 10,
                    top: 10,
                    child: IgnorePointer(
                      child: Container(
                        width: 112,
                        height: 48,
                        decoration: BoxDecoration(
                          color: Color.alphaBlend(fade(p.surface, 0.94), p.surface),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: p.line, width: AppStroke.hair),
                        ),
                        child: CustomPaint(painter: _MiniMapPainter(catalog: widget.catalog, camera: _camera, color: p.primary, line: p.inkMuted)),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 10,
                    top: 64,
                    child: _RegionPills(
                      activeGroup: inFocus
                          ? (widget.catalog
                              .regionByCode(focused.regionCode)?.group ?? 'west')
                          : _preset == JourneyMapPreset.full
                              ? 'full'
                              : _preset == JourneyMapPreset.east
                                  ? 'east'
                                  : 'west',
                      showFull: size.width >= 640,
                      onPick: (String value) {
                        if (value == 'full') {
                          _setPreset(JourneyMapPreset.full);
                        } else if (value == 'east') {
                          _setPreset(JourneyMapPreset.east);
                        } else {
                          _setPreset(JourneyMapPreset.west);
                        }
                      },
                    ),
                  ),
                  Positioned(
                    right: 64,
                    bottom: 12,
                    child: IgnorePointer(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(Icons.navigation_rounded, size: 13, color: p.inkSecondary),
                          const SizedBox(width: 3),
                          Text(
                            _geoText(context, '北 · 真实方位', 'North · real bearings', 'Utara · arah benar'),
                            style: context.tt.labelSmall?.copyWith(
                              color: p.inkSecondary,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              shadows: <Shadow>[
                                Shadow(color: p.surface, blurRadius: 4),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
        );
      },
    );
  }

  List<Offset> _sameCityOffsets(int count) {
    switch (count) {
      case 1:
        return const <Offset>[Offset(0, 0)];
      case 2:
        return const <Offset>[Offset(-86, 12), Offset(86, 12)];
      case 3:
        return const <Offset>[Offset(0, -86), Offset(-92, 50), Offset(92, 50)];
      case 4:
        return const <Offset>[
          Offset(-92, -48),
          Offset(92, -48),
          Offset(-92, 58),
          Offset(92, 58),
        ];
      default:
        return <Offset>[
          for (int i = 0; i < count; i += 1)
            Offset.fromDirection(
              -math.pi / 2 + 2 * math.pi * i / count,
              92,
            ),
        ];
    }
  }

  JourneyNode? _nodeById(String id) {
    for (final JourneyNode node in widget.visibleNodes) {
      if (node.id == id) return node;
    }
    return null;
  }
}

String _stopCount(BuildContext context, int count) {
  return switch (context.language) {
    AppLanguage.zh => '$count 站',
    AppLanguage.en => '$count stops',
    AppLanguage.ms => '$count perhentian',
  };
}

class _RegionPills extends StatelessWidget {
  const _RegionPills({
    required this.activeGroup,
    required this.showFull,
    required this.onPick,
  });
  final String activeGroup;
  final bool showFull;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final List<(String, String)> items = <(String, String)>[
      ('west', _geoText(context, '西马', 'West', 'Barat')),
      ('east', _geoText(context, '东马', 'East', 'Timur')),
      if (showFull) ('full', _geoText(context, '全马', 'All Malaysia', 'Semua')),
    ];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (final (String id, String label) in items) ...<Widget>[
          Semantics(
            button: true,
            selected: activeGroup == id,
            label: label,
            child: Material(
              color: activeGroup == id
                  ? p.primary
                  : Color.alphaBlend(fade(p.surface, 0.94), p.surface),
              shape: const StadiumBorder(),
              elevation: activeGroup == id ? 0 : 1,
              child: InkWell(
                key: ValueKey<String>('desk.region.$id'),
                customBorder: const StadiumBorder(),
                onTap: () => onPick(id),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44, minWidth: 54),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Center(
                      widthFactor: 1,
                      child: Text(
                        label,
                        style: context.tt.labelMedium?.copyWith(
                          color: activeGroup == id ? p.onPrimary : p.ink,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
        ],
      ],
    );
  }
}

class _AnchorHub extends StatelessWidget {
  const _AnchorHub({
    super.key,
    required this.label,
    required this.statusColor,
    required this.semanticLabel,
    required this.onTap,
    required this.compact,
  });

  final String label;
  final Color statusColor;
  final String semanticLabel;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Semantics(
      button: true,
      label: semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SizedBox(
              width: 44,
              height: 44,
              child: Center(
                child: Container(
                  width: compact ? 22 : 28,
                  height: compact ? 22 : 28,
                  decoration: BoxDecoration(
                    color: p.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: statusColor, width: 2.2),
                    boxShadow: <BoxShadow>[
                      BoxShadow(color: fade(p.ink, 0.14), blurRadius: 4, offset: const Offset(0, 1)),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Container(
                    width: compact ? 7 : 9,
                    height: compact ? 7 : 9,
                    decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle),
                  ),
                ),
              ),
            ),
            Container(
              constraints: const BoxConstraints(minHeight: 28),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Color.alphaBlend(fade(p.surface, 0.96), p.surface),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: p.lineSoft, width: AppStroke.hair),
              ),
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.tt.labelSmall?.copyWith(
                  color: p.ink,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StationBadge extends StatelessWidget {
  const _StationBadge({
    super.key,
    required this.node,
    required this.status,
    required this.selected,
    required this.dueCount,
    required this.statusLabel,
    required this.trackLabel,
    required this.onTap,
  });

  final JourneyNode node;
  final JourneyNodeGeoStatus status;
  final bool selected;
  final int dueCount;
  final String statusLabel;
  final String trackLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool job = node.track == JourneyTrack.job;
    final Color trackColor = job ? p.primary : p.clay;
    final Color borderColor = switch (status) {
      JourneyNodeGeoStatus.locked => p.inkMuted,
      JourneyNodeGeoStatus.cleared => p.success,
      JourneyNodeGeoStatus.ready || JourneyNodeGeoStatus.inProgress => trackColor,
    };
    final Color background = switch (status) {
      JourneyNodeGeoStatus.locked => p.surfaceMuted,
      JourneyNodeGeoStatus.cleared => Color.alphaBlend(fade(p.success, 0.18), p.surface),
      JourneyNodeGeoStatus.ready => p.surface,
      JourneyNodeGeoStatus.inProgress => Color.alphaBlend(fade(trackColor, 0.16), p.surface),
    };
    final IconData icon = switch (status) {
      JourneyNodeGeoStatus.locked => Icons.lock_outline_rounded,
      JourneyNodeGeoStatus.cleared => Icons.check_rounded,
      JourneyNodeGeoStatus.inProgress => Icons.hourglass_bottom_rounded,
      JourneyNodeGeoStatus.ready => Icons.play_arrow_rounded,
    };
    final String semantic = '${node.title}，$trackLabel，$statusLabel，$dueCount ${_geoText(context, '题到期复习', 'due reviews', 'ulang kaji tertunggak')}${selected ? '，${_geoText(context, '当前选中', 'selected', 'dipilih')}' : ''}';
    return Semantics(
      button: true,
      selected: selected,
      label: semantic,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SizedBox(
              width: 48 + (selected ? 6 : 0),
              height: 48 + (selected ? 6 : 0),
              child: Center(
                child: Container(
                  width: 48 + (selected ? 6 : 0),
                  height: 48 + (selected ? 6 : 0),
                  padding: EdgeInsets.all(selected ? 3 : 0),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: job ? BorderRadius.circular(15) : null,
                    shape: job ? BoxShape.rectangle : BoxShape.circle,
                    border: Border.all(
                      color: selected ? p.ink : p.surface,
                      width: selected ? 2.4 : 0,
                    ),
                  ),
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: background,
                      borderRadius: job ? BorderRadius.circular(11) : null,
                      shape: job ? BoxShape.rectangle : BoxShape.circle,
                      border: Border.all(
                        color: selected ? borderColor : borderColor,
                        width: 2.1,
                      ),
                    ),
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.center,
                      children: <Widget>[
                        Icon(icon, size: 21, color: borderColor),
                        if (dueCount > 0)
                          Positioned(
                            right: -11,
                            top: -11,
                            child: Container(
                              key: ValueKey<String>('desk.due.${node.id}'),
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                              decoration: BoxDecoration(
                                color: p.surface,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: p.warning, width: 1.4),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Icon(Icons.schedule_rounded, size: 10, color: p.warning),
                                  const SizedBox(width: 1),
                                  Text('$dueCount', style: context.tt.labelSmall?.copyWith(fontSize: 9.5, fontWeight: FontWeight.w800, color: p.ink, height: 1.1)),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 3),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Color.alphaBlend(fade(p.surface, selected ? 0.98 : 0.92), p.surface),
                borderRadius: BorderRadius.circular(8),
                border: selected ? Border.all(color: p.ink, width: 1.2) : null,
              ),
              child: Text(
                node.title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.tt.labelSmall?.copyWith(
                  color: status == JourneyNodeGeoStatus.locked ? p.inkSecondary : p.ink,
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  height: 1.25,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MapIconButton extends StatelessWidget {
  const _MapIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: Material(
          color: Color.alphaBlend(fade(p.surface, 0.96), p.surfaceRaised),
          shape: const CircleBorder(),
          elevation: 1,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 44,
              height: 44,
              child: Icon(icon, size: 21, color: p.ink),
            ),
          ),
        ),
      ),
    );
  }
}

class _JourneyGeoPainter extends CustomPainter {
  const _JourneyGeoPainter({
    required this.catalog,
    required this.camera,
    required this.colors,
    required this.language,
    required this.preset,
    required this.activeRegions,
    required this.focusedRegion,
  });

  final JourneyGeoCatalog catalog;
  final JourneyGeoCamera camera;
  final _MapColors colors;
  final AppLanguage language;
  final JourneyMapPreset preset;
  final Set<String> activeRegions;
  final String? focusedRegion;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = colors.sea);
    final double tx = size.width / 2 - camera.center.dx * camera.scale;
    final double ty = size.height / 2 - camera.center.dy * camera.scale;
    canvas.save();
    canvas.translate(tx, ty);
    canvas.scale(camera.scale);

    final Paint boundary = Paint()
      ..style = PaintingStyle.stroke
      ..color = colors.boundary
      ..strokeWidth = 1.05 / camera.scale
      ..strokeJoin = StrokeJoin.round;
    final Paint coast = Paint()
      ..style = PaintingStyle.stroke
      ..color = colors.coast
      ..strokeWidth = 1.25 / camera.scale
      ..strokeJoin = StrokeJoin.round;
    final Paint focusedStroke = Paint()
      ..style = PaintingStyle.stroke
      ..color = colors.selected
      ..strokeWidth = 1.6 / camera.scale
      ..strokeJoin = StrokeJoin.round;

    for (final JourneyGeoPolygon polygon in catalog.polygons) {
      final Path path = Path()..fillType = PathFillType.evenOdd;
      for (final List<Offset> ring in polygon.rings) {
        if (ring.length < 3) continue;
        path.moveTo(ring.first.dx, ring.first.dy);
        for (int i = 1; i < ring.length; i += 1) {
          path.lineTo(ring[i].dx, ring[i].dy);
        }
        path.close();
      }
      final bool isFocus = polygon.code == focusedRegion;
      final bool active = activeRegions.contains(polygon.code);
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.fill
          ..color = isFocus
              ? colors.focus
              : active
                  ? colors.land
                  : colors.quiet,
      );
      canvas.drawPath(path, isFocus ? focusedStroke : boundary);
      if (active || isFocus) canvas.drawPath(path, coast);
    }
    canvas.restore();

    // 地理名称只作方位辅助，不用固定画布字号承载交互信息。
    for (final JourneyGeoRegion region in catalog.regions) {
      final Offset pt = Offset(
        region.label.dx * camera.scale + tx,
        region.label.dy * camera.scale + ty,
      );
      if (pt.dx < -30 ||
          pt.dx > size.width + 30 ||
          pt.dy < -16 ||
          pt.dy > size.height + 16) {
        continue;
      }
      final String name = switch (language) {
        AppLanguage.zh => region.nameZh,
        AppLanguage.en => region.nameEn,
        AppLanguage.ms => region.nameMs,
      };
      final double fontSize =
          (camera.scale >= 2.8 ? 13.0 : camera.scale >= 1.25 ? 11.0 : 9.3).clamp(9.2, 13.0);
      _paintLabel(
        canvas,
        text: name,
        center: pt,
        color: colors.label.withValues(alpha: 0.82),
        fontSize: fontSize,
        maxWidth: camera.scale >= 2.8 ? 86 : 70,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
      );
    }

    if (preset == JourneyMapPreset.full || camera.scale < 1.05) {
      _paintLabel(
        canvas,
        text: _localized(language, '西马 · 马来半岛', 'Peninsular Malaysia', 'Semenanjung Malaysia'),
        center: Offset(115.38 * camera.scale + tx, 18.51 * camera.scale + ty),
        color: colors.waterLabel,
        fontSize: 12.5,
        maxWidth: 190,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.0,
      );
      _paintLabel(
        canvas,
        text: _localized(language, '东马 · 婆罗洲', 'East Malaysia · Borneo', 'Malaysia Timur · Borneo'),
        center: Offset(738.46 * camera.scale + tx, 58.99 * camera.scale + ty),
        color: colors.waterLabel,
        fontSize: 12.5,
        maxWidth: 190,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.0,
      );
    }
    _paintWater(
      canvas,
      text: _localized(language, '马六甲海峡', 'Strait of Malacca', 'Selat Melaka'),
      world: const Offset(40.38, 257.36),
      rotationDeg: 58,
      color: colors.waterLabel,
      size: size,
      tx: tx,
      ty: ty,
      fontSize: 10.5,
    );
    _paintWater(
      canvas,
      text: _localized(language, '南中国海', 'South China Sea', 'Laut China Selatan'),
      world: const Offset(496.15, 182.17),
      rotationDeg: 0,
      color: colors.waterLabel,
      size: size,
      tx: tx,
      ty: ty,
      fontSize: 12.0,
    );
  }

  void _paintWater(
    Canvas canvas, {
    required String text,
    required Offset world,
    required double rotationDeg,
    required Color color,
    required Size size,
    required double tx,
    required double ty,
    required double fontSize,
  }) {
    final Offset center = Offset(
      world.dx * camera.scale + tx,
      world.dy * camera.scale + ty,
    );
    if (center.dx < -100 ||
        center.dx > size.width + 100 ||
        center.dy < -40 ||
        center.dy > size.height + 40) {
      return;
    }
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotationDeg * math.pi / 180);
    _paintLabel(
      canvas,
      text: text,
      center: Offset.zero,
      color: color,
      fontSize: fontSize,
      maxWidth: 150,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.7,
      italic: true,
    );
    canvas.restore();
  }

  void _paintLabel(
    Canvas canvas, {
    required String text,
    required Offset center,
    required Color color,
    required double fontSize,
    required double maxWidth,
    required FontWeight fontWeight,
    double letterSpacing = 0,
    bool italic = false,
  }) {
    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: fontWeight,
          letterSpacing: letterSpacing,
          fontFamily: 'NotoSansSC',
          fontStyle: italic ? FontStyle.italic : FontStyle.normal,
          shadows: <Shadow>[
            Shadow(color: colors.sea.withValues(alpha: 0.85), blurRadius: 3),
          ],
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      maxLines: 2,
    )..layout(maxWidth: maxWidth);
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _JourneyGeoPainter old) {
    return old.camera.center != camera.center ||
        old.camera.scale != camera.scale ||
        old.language != language ||
        old.preset != preset ||
        old.focusedRegion != focusedRegion ||
        old.activeRegions.length != activeRegions.length ||
        old.colors.sea != colors.sea ||
        old.colors.land != colors.land;
  }
}

/// 底图文字按当前界面语言取离线参考中的三语名称；只作地理辅助，
/// 不进入读屏主路径。
String _localized(AppLanguage language, String zh, String en, String ms) {
  return switch (language) {
    AppLanguage.zh => zh,
    AppLanguage.en => en,
    AppLanguage.ms => ms,
  };
}

class _SpokePainter extends CustomPainter {
  const _SpokePainter({
    required this.hub,
    required this.points,
    required this.color,
    required this.scale,
  });
  final Offset hub;
  final List<Offset> points;
  final Color color;
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint line = Paint()
      ..color = fade(color, 0.62)
      ..strokeWidth = 1.45
      ..strokeCap = StrokeCap.round;
    for (final Offset point in points) {
      canvas.drawLine(hub, point, line);
    }
  }

  @override
  bool shouldRepaint(covariant _SpokePainter old) =>
      old.hub != hub || old.points != points || old.color != color;
}

class _MiniMapPainter extends CustomPainter {
  const _MiniMapPainter({required this.catalog, required this.camera, required this.color, required this.line});
  final JourneyGeoCatalog catalog;
  final JourneyGeoCamera camera;
  final Color color;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    const double pad = 5;
    final double scale = math.min(
      (size.width - pad * 2) / catalog.width,
      (size.height - pad * 2) / catalog.height,
    );
    final double ox = (size.width - catalog.width * scale) / 2;
    final double oy = (size.height - catalog.height * scale) / 2;
    final Paint land = Paint()..color = fade(color, 0.26);
    final Paint stroke = Paint()
      ..style = PaintingStyle.stroke
      ..color = fade(line, 0.68)
      ..strokeWidth = 0.6;
    for (final JourneyGeoPolygon polygon in catalog.polygons) {
      final Path path = Path()..fillType = PathFillType.evenOdd;
      for (final List<Offset> ring in polygon.rings) {
        if (ring.length < 3) continue;
        path.moveTo(ox + ring.first.dx * scale, oy + ring.first.dy * scale);
        for (int i = 1; i < ring.length; i += 1) {
          path.lineTo(ox + ring[i].dx * scale, oy + ring[i].dy * scale);
        }
        path.close();
      }
      canvas.drawPath(path, land);
      canvas.drawPath(path, stroke);
    }
    for (final JourneyGeoAnchor anchor in catalog.anchors) {
      canvas.drawCircle(
        Offset(ox + anchor.world.dx * scale, oy + anchor.world.dy * scale),
        1.25,
        Paint()..color = color,
      );
    }
    // 视口范围投影到迷你地图。
    final double halfW = size.width / (2 * camera.scale);
    final double halfH = size.height / (2 * camera.scale);
    final Rect view = Rect.fromCenter(
      center: Offset(ox + camera.center.dx * scale, oy + camera.center.dy * scale),
      width: math.min(catalog.width, halfW * 2) * scale,
      height: math.min(catalog.height, halfH * 2) * scale,
    );
    final Rect cropped = view.intersect(Rect.fromLTWH(ox, oy, catalog.width * scale, catalog.height * scale));
    if (!cropped.isEmpty) {
      canvas.drawRect(cropped, Paint()..color = fade(color, 0.10));
      canvas.drawRect(
        cropped,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MiniMapPainter old) =>
      old.camera.center != camera.center ||
      old.camera.scale != camera.scale ||
      old.color != color;
}
