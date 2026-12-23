import 'dart:convert';

import 'package:flutter/services.dart';

import '../../core/app_language.dart';
import '../academy/academy_controller.dart';
import '../academy/academy_models.dart';

/// 闯关地图的离线地理参考。只负责真实经纬度、行政边界和显示标签，
/// 不参与课程解锁、星级或存档。底图来自 Natural Earth 公有领域数据，
/// 经过离线简化与等距圆柱投影；坐标只用于相对方位，不用于距离或导航。
class JourneyGeoCatalog {
  const JourneyGeoCatalog({
    required this.width,
    required this.height,
    required this.regions,
    required this.anchors,
    required this.stations,
    required this.polygons,
  });

  final double width;
  final double height;
  final List<JourneyGeoRegion> regions;
  final List<JourneyGeoAnchor> anchors;
  final List<JourneyGeoStation> stations;
  final List<JourneyGeoPolygon> polygons;

  static JourneyGeoCatalog? _cached;

  static Future<JourneyGeoCatalog> load() async {
    final JourneyGeoCatalog? cached = _cached;
    if (cached != null) {
      return cached;
    }
    final String geoRaw =
        await rootBundle.loadString('assets/maps/lvyu-journey-map.geo.json');
    final String baseRaw = await rootBundle.loadString(
        'assets/maps/malaysia-adm1-basemap.json');
    return _cached = parse(geoRaw, baseRaw);
  }

  static JourneyGeoCatalog parse(String geoRaw, String baseRaw) {
    final Map<String, Object?> geo =
        jsonDecode(geoRaw) as Map<String, Object?>;
    final Map<String, Object?> base =
        jsonDecode(baseRaw) as Map<String, Object?>;
    final Map<String, Object?> world =
        (geo['world'] as Map<String, Object?>?) ?? const <String, Object?>{};
    final double width = (world['width'] as num?)?.toDouble() ?? 1200;
    final double height = (world['height'] as num?)?.toDouble() ?? 416.3989;
    final List<JourneyGeoRegion> regions = <JourneyGeoRegion>[
      for (final Object? raw in geo['regions'] as List<Object?>? ??
          const <Object?>[])
        if (raw is Map<String, Object?>)
          JourneyGeoRegion(
            code: raw['code'] as String? ?? '',
            nameZh: raw['nameZh'] as String? ?? '',
            nameEn: raw['nameEn'] as String? ?? '',
            nameMs: raw['nameMs'] as String? ?? '',
            group: raw['group'] == 'east' ? 'east' : 'west',
            label: _offset(raw['labelWorld']),
          ),
    ];
    final List<JourneyGeoStation> stations = <JourneyGeoStation>[
      for (final Object? raw in geo['stations'] as List<Object?>? ??
          const <Object?>[])
        if (raw is Map<String, Object?>)
          JourneyGeoStation(
            nodeId: raw['nodeId'] as String? ?? '',
            track: raw['track'] as String? ?? 'job',
            anchorId: raw['anchorId'] as String? ?? '',
            placeZh: raw['mapPlaceLabelZh'] as String? ?? '',
            placeEn: raw['mapPlaceLabelEn'] as String? ?? '',
            placeMs: raw['mapPlaceLabelMs'] as String? ?? '',
          ),
    ];
    final List<JourneyGeoAnchor> anchors = <JourneyGeoAnchor>[
      for (final Object? raw in geo['anchors'] as List<Object?>? ??
          const <Object?>[])
        if (raw is Map<String, Object?>)
          JourneyGeoAnchor(
            id: raw['id'] as String? ?? '',
            nameZh: raw['nameZh'] as String? ?? '',
            nameEn: raw['nameEn'] as String? ?? '',
            nameMs: raw['nameMs'] as String? ?? '',
            kind: raw['kind'] as String? ?? '',
            regionCode: raw['regionCode'] as String? ?? '',
            world: _offset(raw['world']),
            precisionZh: raw['precisionZh'] as String? ?? '',
          ),
    ];
    final List<JourneyGeoPolygon> polygons = <JourneyGeoPolygon>[
      for (final Object? raw in base['polygons'] as List<Object?>? ??
          const <Object?>[])
        if (raw is Map<String, Object?>)
          JourneyGeoPolygon(
            code: raw['code'] as String? ?? '',
            rings: _ringsFrom(raw['polygons']),
          ),
    ];
    return JourneyGeoCatalog(
      width: width,
      height: height,
      regions: regions,
      anchors: anchors,
      stations: stations,
      polygons: polygons,
    );
  }

  /// 底图把多部件州写成嵌套多边形组；递归收集所有坐标环。
  static List<List<Offset>> _ringsFrom(Object? raw) {
    if (raw is! List<Object?> || raw.isEmpty) return const <List<Offset>>[];
    final Object? first = raw.first;
    if (first is List<Object?> &&
        first.length >= 2 &&
        first[0] is num &&
        first[1] is num) {
      return <List<Offset>>[
        <Offset>[
          for (final Object? point in raw)
            if (point is List<Object?> && point.length >= 2)
              Offset(
                (point[0] as num).toDouble(),
                (point[1] as num).toDouble(),
              ),
        ],
      ];
    }
    return <List<Offset>>[
      for (final Object? child in raw) ..._ringsFrom(child),
    ];
  }

  static Offset _offset(Object? raw) {
    if (raw is List<Object?> && raw.length >= 2) {
      return Offset((raw[0] as num).toDouble(), (raw[1] as num).toDouble());
    }
    return Offset.zero;
  }

  JourneyGeoAnchor? anchorById(String? id) {
    for (final JourneyGeoAnchor anchor in anchors) {
      if (anchor.id == id) return anchor;
    }
    return null;
  }

  JourneyGeoStation? stationForNode(String nodeId) {
    for (final JourneyGeoStation station in stations) {
      if (station.nodeId == nodeId) return station;
    }
    return null;
  }

  List<JourneyGeoAnchor> anchorsInGroup(String group) {
    return anchors
        .where((JourneyGeoAnchor anchor) {
          final JourneyGeoRegion? region = regionByCode(anchor.regionCode);
          return (region?.group ?? 'west') == group;
        })
        .toList(growable: false);
  }

  JourneyGeoRegion? regionByCode(String code) {
    for (final JourneyGeoRegion region in regions) {
      if (region.code == code) return region;
    }
    return null;
  }

  String anchorName(JourneyGeoAnchor anchor, AppLanguage language) {
    switch (language) {
      case AppLanguage.zh:
        return anchor.nameZh;
      case AppLanguage.en:
        return anchor.nameEn;
      case AppLanguage.ms:
        return anchor.nameMs;
    }
  }

  String regionName(JourneyGeoRegion region, AppLanguage language) {
    switch (language) {
      case AppLanguage.zh:
        return region.nameZh;
      case AppLanguage.en:
        return region.nameEn;
      case AppLanguage.ms:
        return region.nameMs;
    }
  }

  String stationPlace(JourneyGeoStation station, AppLanguage language) {
    switch (language) {
      case AppLanguage.zh:
        return station.placeZh;
      case AppLanguage.en:
        return station.placeEn;
      case AppLanguage.ms:
        return station.placeMs;
    }
  }
}

class JourneyGeoRegion {
  const JourneyGeoRegion({
    required this.code,
    required this.nameZh,
    required this.nameEn,
    required this.nameMs,
    required this.group,
    required this.label,
  });
  final String code;
  final String nameZh;
  final String nameEn;
  final String nameMs;
  final String group;
  final Offset label;
}

class JourneyGeoAnchor {
  const JourneyGeoAnchor({
    required this.id,
    required this.nameZh,
    required this.nameEn,
    required this.nameMs,
    required this.kind,
    required this.regionCode,
    required this.world,
    required this.precisionZh,
  });
  final String id;
  final String nameZh;
  final String nameEn;
  final String nameMs;
  final String kind;
  final String regionCode;
  final Offset world;
  final String precisionZh;

  bool get isAirport => kind == 'airport';
}

class JourneyGeoStation {
  const JourneyGeoStation({
    required this.nodeId,
    required this.track,
    required this.anchorId,
    required this.placeZh,
    required this.placeEn,
    required this.placeMs,
  });
  final String nodeId;
  final String track;
  final String anchorId;
  final String placeZh;
  final String placeEn;
  final String placeMs;
}

class JourneyGeoPolygon {
  const JourneyGeoPolygon({required this.code, required this.rings});
  final String code;
  final List<List<Offset>> rings;
}

/// 地图图例的四种基础状态，全部由现有闯关进度实时派生，不写入存档。
enum JourneyNodeGeoStatus { locked, ready, inProgress, cleared }

JourneyNodeGeoStatus journeyNodeGeoStatus(
  JourneyNode node,
  AcademyController academy,
) {
  if (!academy.isNodeUnlocked(node)) return JourneyNodeGeoStatus.locked;
  if (academy.isNodeCleared(node)) return JourneyNodeGeoStatus.cleared;
  if (academy.starsInNode(node) > 0) return JourneyNodeGeoStatus.inProgress;
  return JourneyNodeGeoStatus.ready;
}
