import 'package:flutter/material.dart';

import '../../core/app_language.dart';
import '../../core/app_scope.dart';
import '../../design/tokens.dart';
import 'culture_atlas.dart';

String _atlasText(BuildContext context, String zh, String en, String ms) {
  return switch (context.language) {
    AppLanguage.zh => zh,
    AppLanguage.en => en,
    AppLanguage.ms => ms,
  };
}

String _regionLabel(String code, AppLanguage language) {
  const Map<String, List<String>> names = <String, List<String>>{
    'MY-01': <String>['柔佛', 'Johor', 'Johor'],
    'MY-02': <String>['吉打', 'Kedah', 'Kedah'],
    'MY-03': <String>['吉兰丹', 'Kelantan', 'Kelantan'],
    'MY-04': <String>['马六甲', 'Melaka', 'Melaka'],
    'MY-05': <String>['森美兰', 'Negeri Sembilan', 'Negeri Sembilan'],
    'MY-06': <String>['彭亨', 'Pahang', 'Pahang'],
    'MY-07': <String>['槟城', 'Penang', 'Pulau Pinang'],
    'MY-08': <String>['霹雳', 'Perak', 'Perak'],
    'MY-09': <String>['玻璃市', 'Perlis', 'Perlis'],
    'MY-10': <String>['雪兰莪', 'Selangor', 'Selangor'],
    'MY-11': <String>['登嘉楼', 'Terengganu', 'Terengganu'],
    'MY-12': <String>['沙巴', 'Sabah', 'Sabah'],
    'MY-13': <String>['砂拉越', 'Sarawak', 'Sarawak'],
    'MY-14': <String>['吉隆坡', 'Kuala Lumpur', 'Kuala Lumpur'],
    'MY-15': <String>['纳闽', 'Labuan', 'Labuan'],
    'MY-16': <String>['布城', 'Putrajaya', 'Putrajaya'],
  };
  final List<String>? row = names[code];
  if (row == null) return code;
  return row[language.index.clamp(0, 2)];
}

IconData _categoryIcon(String category) {
  return switch (category) {
    'island' || 'beach' => Icons.beach_access_outlined,
    'heritage' => Icons.account_balance_outlined,
    'nature' => Icons.landscape_outlined,
    _ => Icons.location_city_outlined,
  };
}

Color _categoryColor(AppPalette p, String category) {
  return switch (category) {
    'island' || 'beach' => p.primary,
    'heritage' => p.clay,
    'nature' => p.success,
    _ => p.accent,
  };
}

Future<void> openCultureAtlasDirectory(
  BuildContext context, {
  required MalaysiaCultureAtlas? atlas,
}) {
  if (atlas == null) return Future<void>.value();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.palette.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (BuildContext ctx) => _AtlasDirectorySheet(atlas: atlas),
  );
}

Future<void> openCultureAtlasItem(
  BuildContext context, {
  required MalaysiaCultureAtlas atlas,
  required CultureAtlasItem item,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.palette.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (BuildContext ctx) => _AtlasItemSheet(atlas: atlas, item: item),
  );
}

class _AtlasDirectorySheet extends StatelessWidget {
  const _AtlasDirectorySheet({required this.atlas});
  final MalaysiaCultureAtlas atlas;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final double maxHeight = MediaQuery.sizeOf(context).height * 0.9;
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: SingleChildScrollView(
          key: const ValueKey<String>('culture.atlas.directory'),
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
              const SizedBox(height: AppSpace.lg),
              Row(
                children: <Widget>[
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Color.alphaBlend(
                        fade(p.primary, 0.18),
                        p.surfaceRaised,
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.menu_book_outlined,
                      size: 22,
                      color: p.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          _atlasText(
                            context,
                            '马来西亚文旅图鉴',
                            'Malaysia culture & travel atlas',
                            'Atlas budaya & pelancongan Malaysia',
                          ),
                          style: context.tt.titleLarge?.copyWith(
                            color: p.ink,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _atlasText(
                            context,
                            '${atlas.items.length} 处背景知识 · 13 州与 3 联邦直辖区 · 离线可读',
                            '${atlas.items.length} cultural places · 13 states and 3 Federal Territories · offline',
                            '${atlas.items.length} tempat budaya · 13 negeri dan 3 Wilayah Persekutuan · luar talian',
                          ),
                          style: context.tt.labelSmall?.copyWith(
                            color: p.inkSecondary,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.sm),
              Text(
                _atlasText(
                  context,
                  '按海岛、海岸、世界遗产、山林与人文城镇整理，帮助读地图时认识更多地方。它不是闯关路线，不改变站点解锁、星级或复习；点位只是资料参考，不是导航门牌。',
                  'Grouped into islands, coasts, World Heritage, highlands and cultural towns, this atlas adds background to the map. It is not a course route and never changes stop unlocking, stars or reviews. Points are reference locations, not navigation addresses.',
                  'Dikelompokkan kepada pulau, pantai, Warisan Dunia, tanah tinggi dan bandar budaya untuk menambah latar pada peta. Ia bukan laluan kursus dan tidak mengubah pembukaan perhentian, bintang atau ulang kaji. Titik ialah rujukan, bukan alamat navigasi.',
                ),
                style: context.tt.bodySmall?.copyWith(
                  color: p.inkSecondary,
                  height: 1.5,
                  fontSize: 12.2,
                ),
              ),
              const SizedBox(height: AppSpace.md),
              for (final CultureAtlasItem item in atlas.items) ...<Widget>[
                _AtlasDirectoryRow(atlas: atlas, item: item),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 4),
              Text(
                _atlasText(
                  context,
                  '资料来源：Tourism Malaysia（马来西亚旅游局）、Tourism Perak、Naturally Langkawi、联合国教科文组织世界遗产资料及公开地理数据；详见各条目出处。数据核对日：${atlas.checkedAt}。门票、营业时间、交通与船班请以当地官方最新公布为准。',
                  'Sources: Tourism Malaysia, Tourism Perak, Naturally Langkawi, UNESCO World Heritage references and public geodata; each entry lists its own sources. Dataset checked ${atlas.checkedAt}. Check current official notices for tickets, opening hours, transport and boat schedules.',
                  'Sumber: Tourism Malaysia, Tourism Perak, Naturally Langkawi, rujukan Warisan Dunia UNESCO dan data geografi awam; setiap entri menyenaraikan sumbernya. Set data disemak ${atlas.checkedAt}. Semak notis rasmi semasa bagi tiket, waktu operasi, pengangkutan dan jadual bot.',
                ),
                style: context.tt.labelSmall?.copyWith(
                  color: p.inkMuted,
                  height: 1.55,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AtlasDirectoryRow extends StatelessWidget {
  const _AtlasDirectoryRow({required this.atlas, required this.item});
  final MalaysiaCultureAtlas atlas;
  final CultureAtlasItem item;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color color = _categoryColor(p, item.category);
    return Material(
      color: Color.alphaBlend(fade(p.surfaceRaised, 0.92), p.surface),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: ValueKey<String>(
          'culture.atlas.item.${item.id.replaceFirst('atlas.', '')}',
        ),
        borderRadius: BorderRadius.circular(16),
        onTap: () => openCultureAtlasItem(context, atlas: atlas, item: item),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(11, 10, 8, 11),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 34,
                height: 34,
                margin: const EdgeInsets.only(top: 1),
                decoration: BoxDecoration(
                  color: Color.alphaBlend(
                    fade(color, p.isDark ? 0.22 : 0.14),
                    p.surfaceRaised,
                  ),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _categoryIcon(item.category),
                  size: 17,
                  color: color,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '${atlas.categoryLabel(item.category, context.language)} · ${_regionLabel(item.regionCode, context.language)}',
                      style: context.tt.labelSmall?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w700,
                        fontSize: 10.8,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      atlas.name(item, context.language),
                      style: context.tt.titleSmall?.copyWith(
                        color: p.ink,
                        fontWeight: FontWeight.w700,
                        fontSize: 14.8,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      atlas.summary(item, context.language),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.tt.bodySmall?.copyWith(
                        color: p.inkSecondary,
                        height: 1.42,
                        fontSize: 12.2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Icon(
                  Icons.chevron_right_rounded,
                  size: 19,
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

class _AtlasItemSheet extends StatelessWidget {
  const _AtlasItemSheet({required this.atlas, required this.item});
  final MalaysiaCultureAtlas atlas;
  final CultureAtlasItem item;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color color = _categoryColor(p, item.category);
    final AppLanguage lang = context.language;
    final List<CultureAtlasSource> sources = atlas.sourcesFor(item);
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        key: const ValueKey<String>('culture.atlas.item.sheet'),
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
            const SizedBox(height: AppSpace.lg),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: Color.alphaBlend(
                      fade(color, p.isDark ? 0.24 : 0.15),
                      p.surfaceRaised,
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _categoryIcon(item.category),
                    size: 23,
                    color: color,
                  ),
                ),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '${atlas.categoryLabel(item.category, lang)} · ${_regionLabel(item.regionCode, lang)}',
                        style: context.tt.labelSmall?.copyWith(
                          color: color,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        atlas.name(item, lang),
                        style: context.tt.titleLarge?.copyWith(
                          color: p.ink,
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  key: const ValueKey<String>('culture.atlas.item.close'),
                  tooltip: _atlasText(context, '收起', 'Close', 'Tutup'),
                  icon: Icon(Icons.close_rounded, color: p.inkSecondary),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.md),
            Text(
              atlas.summary(item, lang),
              style: context.tt.bodyMedium?.copyWith(
                color: p.ink,
                height: 1.62,
              ),
            ),
            const SizedBox(height: AppSpace.md),
            Container(
              padding: const EdgeInsets.fromLTRB(11, 9, 11, 9),
              decoration: BoxDecoration(
                color: Color.alphaBlend(
                  fade(p.primary, p.isDark ? 0.12 : 0.08),
                  p.surfaceRaised,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(Icons.pin_drop_outlined, size: 17, color: p.primary),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      _atlasText(
                        context,
                        '参考点 ${item.lat.toStringAsFixed(3)}°N, ${item.lon.toStringAsFixed(3)}°E。${atlas.coordinateUsage}',
                        'Reference point ${item.lat.toStringAsFixed(3)}°N, ${item.lon.toStringAsFixed(3)}°E. This is background geography, not a venue entrance or navigable destination.',
                        'Titik rujukan ${item.lat.toStringAsFixed(3)}°N, ${item.lon.toStringAsFixed(3)}°E. Ini latar geografi, bukan pintu masuk tempat atau destinasi navigasi.',
                      ),
                      style: context.tt.labelSmall?.copyWith(
                        color: p.inkSecondary,
                        height: 1.5,
                        fontSize: 11.2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.md),
            Text(
              _atlasText(context, '资料出处', 'Sources', 'Sumber'),
              style: context.tt.labelMedium?.copyWith(
                color: p.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            for (final CultureAtlasSource source in sources) ...<Widget>[
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      source.title,
                      style: context.tt.bodySmall?.copyWith(
                        color: p.ink,
                        fontWeight: FontWeight.w600,
                        height: 1.4,
                        fontSize: 12.2,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      source.url,
                      style: context.tt.labelSmall?.copyWith(
                        color: p.primary,
                        height: 1.4,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 4),
            Text(
              _atlasText(
                context,
                '文旅图鉴只是读地图的文化背景，不列入闯关站、不改变解锁、星级与复习。资料核对日：${atlas.checkedAt}；动态票务、开放时间、交通与船班请以官方最新公布为准。',
                'The culture atlas is map-reading context only. It is not a journey stop and never changes unlocking, stars or reviews. Dataset checked ${atlas.checkedAt}; check current official notices for tickets, hours, transport and boats.',
                'Atlas budaya hanya latar bacaan peta. Ia bukan perhentian cabaran dan tidak mengubah pembukaan, bintang atau ulang kaji. Set data disemak ${atlas.checkedAt}; semak notis rasmi semasa bagi tiket, waktu, pengangkutan dan bot.',
              ),
              style: context.tt.labelSmall?.copyWith(
                color: p.inkMuted,
                height: 1.5,
                fontSize: 11.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
