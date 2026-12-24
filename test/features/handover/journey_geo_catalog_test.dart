import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/core/app_language.dart';
import 'package:lvyu/features/academy/academy_catalog.dart';
import 'package:lvyu/features/academy/academy_models.dart';
import 'package:lvyu/features/handover/culture_atlas.dart';
import 'package:lvyu/features/handover/journey_geo_catalog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('离线地图资产与设计参考原字节一致，六锚点十三站可解析', () async {
    for (final String name in <String>[
      'lvyu-journey-map.geo.json',
      'malaysia-adm1-basemap.json',
      'malaysia-culture-atlas.json',
    ]) {
      final List<int> design = File('design/maps/$name').readAsBytesSync();
      final List<int> bundled = File('assets/maps/$name').readAsBytesSync();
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
    expect(
        catalog.stationPlace(
            catalog.stationForNode('place.kl')!, AppLanguage.zh),
        '吉隆坡联邦直辖区');
    final JourneyNode pickup =
        kJobNodes.firstWhere((JourneyNode n) => n.id == 'job.pickup');
    // 课程地点的故事名保持原值；地图与站卡另用行政核对后的地理标签。
    expect(pickup.place, '吉隆坡国际机场');
    final JourneyGeoStation pickupStation =
        catalog.stationForNode('job.pickup')!;
    expect(
        catalog.stationPlace(pickupStation, AppLanguage.zh), '吉隆坡国际机场（雪兰莪州雪邦）');
    expect(catalog.stationPlace(pickupStation, AppLanguage.en),
        contains('Sepang, Selangor'));
    expect(catalog.stationPlace(pickupStation, AppLanguage.ms),
        contains('Sepang, Selangor'));
    expect(catalog.anchorById(pickupStation.anchorId)!.kind, 'airport');
    expect(catalog.stationForNode('place.penang')!.anchorId, 'anchor.penang');
    expect(catalog.stationForNode('job.checkin')!.anchorId, 'anchor.penang');
    expect(catalog.stationForNode('place.sarawak')!.anchorId, 'anchor.kuching');
  });
  test('v0.10.1 文旅图鉴：31处真实参考覆盖16州区，坐标与出处可核', () async {
    for (final String name in <String>['malaysia-culture-atlas.json']) {
      expect(File('assets/maps/$name').readAsBytesSync(),
          File('design/maps/$name').readAsBytesSync(),
          reason: '$name 应随包携带同一份离线资料');
    }
    final JourneyGeoCatalog geo = await JourneyGeoCatalog.load();
    final MalaysiaCultureAtlas atlas = await MalaysiaCultureAtlas.load();
    expect(atlas.checkedAt, '2026-12-24');
    expect(atlas.items, hasLength(31));
    expect(atlas.sources.length, greaterThanOrEqualTo(10));
    expect(
        atlas.items.map((CultureAtlasItem i) => i.id).toSet(), hasLength(31));
    expect(
      atlas.items
          .map((CultureAtlasItem i) => i.id)
          .every((String id) => id.startsWith('atlas.')),
      isTrue,
    );
    expect(atlas.items.map((CultureAtlasItem i) => i.regionCode).toSet(),
        hasLength(16));
    for (final CultureAtlasItem item in atlas.items) {
      // 每项均为三语名称、短名与摘要；不把英文或马来文留空当占位。
      for (final String value in <String>[
        item.nameZh,
        item.nameEn,
        item.nameMs,
        item.shortZh,
        item.shortEn,
        item.shortMs,
        item.summaryZh,
        item.summaryEn,
        item.summaryMs,
      ]) {
        expect(value.trim(), isNotEmpty, reason: item.id);
      }
      expect(item.lat, inInclusiveRange(0.5, 7.7), reason: item.id);
      expect(item.lon, inInclusiveRange(99.0, 119.8), reason: item.id);
      expect(item.world.dx, closeTo((item.lon - 99.0) / 20.8 * geo.width, 0.02),
          reason: '${item.id} 经度投影');
      expect(item.world.dy, closeTo((7.7 - item.lat) / 7.2 * geo.height, 0.02),
          reason: '${item.id} 纬度投影');
      expect(item.world.dx, inInclusiveRange(0, geo.width));
      expect(item.world.dy, inInclusiveRange(0, geo.height));
      expect(geo.regionByCode(item.regionCode), isNotNull, reason: item.id);
      expect(<String>[
        'island',
        'heritage',
        'nature',
        'town',
        'beach'
      ], contains(item.category), reason: item.id);
      expect(<int>[1, 2, 3], contains(item.tier), reason: item.id);
      final List<CultureAtlasSource> sources = atlas.sourcesFor(item);
      expect(sources, isNotEmpty, reason: item.id);
      for (final CultureAtlasSource source in sources) {
        expect(source.title.trim(), isNotEmpty);
        expect(source.url, startsWith('https://'));
      }
    }
    expect(atlas.items.where((CultureAtlasItem i) => i.tier == 1).length, 11);
    expect(atlas.items.where((CultureAtlasItem i) => i.tier == 2).length, 8);
    expect(atlas.items.where((CultureAtlasItem i) => i.tier == 3).length, 12);
    // 六个世界遗产项目对应七个资料条目：乔治市、马六甲古城、玲珑谷、
    // 姆鲁、尼亚、神山、FRIM；这些是背景知识，位置仍是区域参考而非入口。
    final Set<String> worldHeritageEntries = <String>{
      'atlas.lenggong',
      'atlas.jonker_walk',
      'atlas.george_town',
      'atlas.frim',
      'atlas.gunung_mulu',
      'atlas.niah',
      'atlas.kinabalu_park',
    };
    for (final String id in worldHeritageEntries) {
      final CultureAtlasItem item = atlas.byId(id)!;
      expect(item.category, 'heritage', reason: id);
      expect(
          atlas.sourcesFor(item).any((CultureAtlasSource s) =>
              s.id == 'tourism_my_unesco' || s.id == 'wiki_my_unesco'),
          isTrue,
          reason: id);
    }
    expect(
        atlas.items
            .where((CultureAtlasItem i) => i.tier == 3)
            .map((CultureAtlasItem i) => i.id),
        contains('atlas.george_town'));
    expect(atlas.categoryLabel('island', AppLanguage.zh), '海岛');
    expect(atlas.byId('atlas.langkawi')!.nameEn, 'Langkawi');
    expect(atlas.byId('atlas.langkawi')!.shortMs, 'Langkawi');
    expect(
        atlas.sources.any((CultureAtlasSource s) =>
            s.id == 'tourism_my_unesco' && s.url.contains('malaysia.travel')),
        isTrue);
    expect(atlas.coordinateUsage, contains('禁止'));
  });
}
