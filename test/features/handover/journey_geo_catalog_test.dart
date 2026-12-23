import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/core/app_language.dart';
import 'package:lvyu/features/academy/academy_catalog.dart';
import 'package:lvyu/features/academy/academy_models.dart';
import 'package:lvyu/features/handover/journey_geo_catalog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('离线地图资产与设计参考原字节一致，六锚点十三站可解析', () async {
    for (final String name in <String>[
      'lvyu-journey-map.geo.json',
      'malaysia-adm1-basemap.json',
    ]) {
      final List<int> design =
          File('design/maps/$name').readAsBytesSync();
      final List<int> bundled =
          File('assets/maps/$name').readAsBytesSync();
      expect(bundled, design, reason: '$name 应随包携带同一份离线参考');
    }
    final JourneyGeoCatalog catalog = await JourneyGeoCatalog.load();
    expect(catalog.width, closeTo(1200, 0.001));
    expect(catalog.height, closeTo(416.3989, 0.001));
    expect(catalog.anchors, hasLength(6));
    expect(catalog.stations, hasLength(13));
    expect(catalog.regions, hasLength(16));
    expect(catalog.polygons, hasLength(16));
    final int vertices = catalog.polygons.fold<int>(
      0,
      (int sum, JourneyGeoPolygon polygon) =>
          sum +
          polygon.rings.fold<int>(
            0,
            (int ringSum, List<Offset> ring) => ringSum + ring.length,
          ),
    );
    expect(vertices, greaterThan(900));
    for (final JourneyGeoPolygon polygon in catalog.polygons) {
      expect(polygon.rings, isNotEmpty, reason: polygon.code);
      expect(polygon.code, startsWith('MY-'));
    }
  });

  test('站点目录与地理参考一一对应，锚点落在真实行政区', () async {
    final JourneyGeoCatalog catalog = await JourneyGeoCatalog.load();
    expect(
      catalog.stations.map((JourneyGeoStation s) => s.nodeId).toSet(),
      kJourneyNodes.map((JourneyNode n) => n.id).toSet(),
    );
    for (final JourneyGeoStation station in catalog.stations) {
      final JourneyGeoAnchor? anchor = catalog.anchorById(station.anchorId);
      expect(anchor, isNotNull, reason: station.nodeId);
      expect(catalog.regionByCode(anchor!.regionCode), isNotNull);
      final JourneyNode? node = nodeById(station.nodeId);
      expect(node, isNotNull, reason: station.nodeId);
      expect(station.track, node!.track == JourneyTrack.job ? 'job' : 'place');
      expect(station.placeZh, isNotEmpty);
      expect(station.placeEn, isNotEmpty);
      expect(station.placeMs, isNotEmpty);
      // 经纬度投影到参考世界坐标后，必须仍在真实底图范围内。
      expect(anchor.world.dx, inInclusiveRange(0, catalog.width));
      expect(anchor.world.dy, inInclusiveRange(0, catalog.height));
    }
    expect(catalog.anchors.where((JourneyGeoAnchor a) => a.isAirport),
        hasLength(1));
    expect(catalog.anchorsInGroup('west'), hasLength(4));
    expect(catalog.anchorsInGroup('east'), hasLength(2));
    // 北向上：KLIA 的投影点位于吉隆坡以南；东马锚点在画布右半部。
    final JourneyGeoAnchor kl = catalog.anchorById('anchor.kl')!;
    final JourneyGeoAnchor klia = catalog.anchorById('anchor.klia')!;
    expect(klia.world.dy, greaterThan(kl.world.dy));
    expect(klia.world.dy - kl.world.dy, greaterThan(15));
    for (final JourneyGeoAnchor anchor in catalog.anchorsInGroup('east')) {
      expect(anchor.world.dx, greaterThan(catalog.width * 0.5));
    }
    expect(catalog.anchorById('anchor.klia')!.regionCode, 'MY-10');
    expect(catalog.regionByCode('MY-10')!.nameZh, '雪兰莪');
    expect(catalog.anchorById('anchor.kl')!.regionCode, 'MY-14');
    expect(catalog.regionByCode('MY-14')!.nameZh, '吉隆坡');
  });

  test('地理标签校正：吉隆坡是联邦直辖区，机场位于雪兰莪州雪邦', () async {
    final JourneyGeoCatalog catalog = await JourneyGeoCatalog.load();
    final JourneyNode kl =
        kPlaceNodes.firstWhere((JourneyNode n) => n.id == 'place.kl');
    expect(kl.place, '吉隆坡联邦直辖区');
    expect(kl.place, isNot(contains('雪兰莪')));
    expect(catalog.stationPlace(catalog.stationForNode('place.kl')!, AppLanguage.zh),
        '吉隆坡联邦直辖区');
    final JourneyNode pickup =
        kJobNodes.firstWhere((JourneyNode n) => n.id == 'job.pickup');
    // 课程地点的故事名保持原值；地图与站卡另用行政核对后的地理标签。
    expect(pickup.place, '吉隆坡国际机场');
    final JourneyGeoStation pickupStation =
        catalog.stationForNode('job.pickup')!;
    expect(catalog.stationPlace(pickupStation, AppLanguage.zh),
        '吉隆坡国际机场（雪兰莪州雪邦）');
    expect(catalog.stationPlace(pickupStation, AppLanguage.en),
        contains('Sepang, Selangor'));
    expect(catalog.stationPlace(pickupStation, AppLanguage.ms),
        contains('Sepang, Selangor'));
    expect(catalog.anchorById(pickupStation.anchorId)!.kind, 'airport');
    expect(catalog.stationForNode('place.penang')!.anchorId, 'anchor.penang');
    expect(catalog.stationForNode('job.checkin')!.anchorId, 'anchor.penang');
    expect(catalog.stationForNode('place.sarawak')!.anchorId, 'anchor.kuching');
  });
}
