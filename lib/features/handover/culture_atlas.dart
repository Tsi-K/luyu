import 'dart:convert';

import 'package:flutter/services.dart';

import '../../core/app_language.dart';

/// 马来西亚文旅图鉴的离线背景层。
///
/// 与闯关站点不同，这些条目只作地图上的文化导览：点位大多是城镇、海岛或
/// 保护区代表点，不能当成入口门牌或导航终点；不包含实时票价、开放时间
/// 或班次。经纬度与资料出处写在随包的 `malaysia-culture-atlas.json` 中。
class MalaysiaCultureAtlas {
  const MalaysiaCultureAtlas({
    required this.checkedAt,
    required this.items,
    required this.sources,
    required this.coordinateUsage,
  });

  final String checkedAt;
  final List<CultureAtlasItem> items;
  final List<CultureAtlasSource> sources;
  final String coordinateUsage;

  static MalaysiaCultureAtlas? _cached;

  static Future<MalaysiaCultureAtlas> load() async {
    final MalaysiaCultureAtlas? cached = _cached;
    if (cached != null) return cached;
    final String raw = await rootBundle.loadString(
      'assets/maps/malaysia-culture-atlas.json',
    );
    return _cached = parse(raw);
  }

  static MalaysiaCultureAtlas parse(String raw) {
    final Map<String, Object?> data = jsonDecode(raw) as Map<String, Object?>;
    final List<CultureAtlasSource> sources = <CultureAtlasSource>[
      for (final Object? entry
          in data['sources'] as List<Object?>? ?? const <Object?>[])
        if (entry is Map<String, Object?>)
          CultureAtlasSource(
            id: entry['id'] as String? ?? '',
            title: entry['title'] as String? ?? '',
            url: entry['url'] as String? ?? '',
            kind: entry['kind'] as String? ?? '',
          ),
    ];
    final List<CultureAtlasItem> items = <CultureAtlasItem>[
      for (final Object? entry
          in data['items'] as List<Object?>? ?? const <Object?>[])
        if (entry is Map<String, Object?>)
          CultureAtlasItem(
            id: entry['id'] as String? ?? '',
            nameZh: entry['nameZh'] as String? ?? '',
            nameEn: entry['nameEn'] as String? ?? '',
            nameMs: entry['nameMs'] as String? ?? '',
            shortZh: entry['shortZh'] as String? ?? '',
            shortEn: entry['shortEn'] as String? ?? '',
            shortMs: entry['shortMs'] as String? ?? '',
            category: entry['category'] as String? ?? 'town',
            tier: (entry['tier'] as num?)?.toInt() ?? 3,
            regionCode: entry['regionCode'] as String? ?? '',
            lat: (entry['lat'] as num?)?.toDouble() ?? 0,
            lon: (entry['lon'] as num?)?.toDouble() ?? 0,
            world: _offset(entry['world']),
            summaryZh: entry['summaryZh'] as String? ?? '',
            summaryEn: entry['summaryEn'] as String? ?? '',
            summaryMs: entry['summaryMs'] as String? ?? '',
            sourceIds: <String>[
              for (final Object? id
                  in entry['sourceIds'] as List<Object?>? ?? const <Object?>[])
                if (id is String) id,
            ],
          ),
    ];
    return MalaysiaCultureAtlas(
      checkedAt: data['checkedAt'] as String? ?? '',
      items: items,
      sources: sources,
      coordinateUsage: data['coordinateUsage'] as String? ?? '',
    );
  }

  static Offset _offset(Object? raw) {
    if (raw is List<Object?> && raw.length >= 2) {
      return Offset((raw[0] as num).toDouble(), (raw[1] as num).toDouble());
    }
    return Offset.zero;
  }

  String name(CultureAtlasItem item, AppLanguage language) {
    return switch (language) {
      AppLanguage.zh => item.nameZh,
      AppLanguage.en => item.nameEn,
      AppLanguage.ms => item.nameMs,
    };
  }

  String shortName(CultureAtlasItem item, AppLanguage language) {
    return switch (language) {
      AppLanguage.zh => item.shortZh.isEmpty ? item.nameZh : item.shortZh,
      AppLanguage.en => item.shortEn.isEmpty ? item.nameEn : item.shortEn,
      AppLanguage.ms => item.shortMs.isEmpty ? item.nameMs : item.shortMs,
    };
  }

  String summary(CultureAtlasItem item, AppLanguage language) {
    return switch (language) {
      AppLanguage.zh => item.summaryZh,
      AppLanguage.en => item.summaryEn,
      AppLanguage.ms => item.summaryMs,
    };
  }

  String categoryLabel(String category, AppLanguage language) {
    return switch (category) {
      'island' => switch (language) {
        AppLanguage.zh => '海岛',
        AppLanguage.en => 'Island',
        AppLanguage.ms => 'Pulau',
      },
      'heritage' => switch (language) {
        AppLanguage.zh => '遗产与人文',
        AppLanguage.en => 'Heritage & culture',
        AppLanguage.ms => 'Warisan & budaya',
      },
      'nature' => switch (language) {
        AppLanguage.zh => '山林与自然',
        AppLanguage.en => 'Nature & highlands',
        AppLanguage.ms => 'Alam & tanah tinggi',
      },
      'beach' => switch (language) {
        AppLanguage.zh => '海岸',
        AppLanguage.en => 'Coast',
        AppLanguage.ms => 'Pantai',
      },
      _ => switch (language) {
        AppLanguage.zh => '人文城镇',
        AppLanguage.en => 'Town & people',
        AppLanguage.ms => 'Bandar & budaya',
      },
    };
  }

  List<CultureAtlasSource> sourcesFor(CultureAtlasItem item) {
    return <CultureAtlasSource>[
      for (final String id in item.sourceIds)
        if (sources.any((CultureAtlasSource s) => s.id == id))
          sources.firstWhere((CultureAtlasSource s) => s.id == id),
    ];
  }

  CultureAtlasItem? byId(String? id) {
    if (id == null) return null;
    for (final CultureAtlasItem item in items) {
      if (item.id == id) return item;
    }
    return null;
  }
}

class CultureAtlasItem {
  const CultureAtlasItem({
    required this.id,
    required this.nameZh,
    required this.nameEn,
    required this.nameMs,
    required this.shortZh,
    required this.shortEn,
    required this.shortMs,
    required this.category,
    required this.tier,
    required this.regionCode,
    required this.lat,
    required this.lon,
    required this.world,
    required this.summaryZh,
    required this.summaryEn,
    required this.summaryMs,
    required this.sourceIds,
  });

  final String id;
  final String nameZh;
  final String nameEn;
  final String nameMs;
  final String shortZh;
  final String shortEn;
  final String shortMs;
  final String category;
  final int tier;
  final String regionCode;
  final double lat;
  final double lon;
  final Offset world;
  final String summaryZh;
  final String summaryEn;
  final String summaryMs;
  final List<String> sourceIds;
}

class CultureAtlasSource {
  const CultureAtlasSource({
    required this.id,
    required this.title,
    required this.url,
    required this.kind,
  });

  final String id;
  final String title;
  final String url;
  final String kind;
}
