import '../../core/strings.dart';
import '../academy/academy_catalog.dart';
import '../academy/academy_models.dart';

/// 值班图上随地点出现的一张「过桥一句」。
///
/// 这里只放可立即用在一个服务动作里的轻量提醒；成体系的 15 道文化桥题、
/// 判分与错题入队由 `lib/features/academy/culture_catalog.dart` 与
/// `AcademyController` 负责，不再另建一套文化题库。
class CultureBridgeCard {
  const CultureBridgeCard({
    required this.id,
    required this.title,
    required this.body,
    required this.placeIds,
    required this.iconKey,
  });

  final String id;
  final L10nText title;
  final L10nText body;

  /// 与哪些地点节点最相关（使用 `JourneyNode.id`，如 `place.penang`）；
  /// 空列表表示全线通用。
  final List<String> placeIds;
  final String iconKey;
}

const List<CultureBridgeCard> kCultureBridges = <CultureBridgeCard>[
  CultureBridgeCard(
    id: 'address',
    title: L10nText(
        zh: '称呼与礼貌', en: 'Names and courtesy', ms: 'Sapaan dan kesopanan'),
    body: L10nText(
      zh: '正式场合先问「怎么称呼您？」；对年长游客可以用叔叔、阿姨拉近距离，但先听对方怎么介绍自己。',
      en: 'In formal settings, ask how the guest prefers to be addressed. Uncle and auntie can sound warm with older guests, but listen first to how they introduce themselves.',
      ms: 'Dalam majlis rasmi, tanya bagaimana tetamu mahu disapa. Panggilan uncle dan auntie boleh terasa mesra bagi warga emas, tetapi dengar dahulu cara mereka memperkenalkan diri.',
    ),
    placeIds: <String>['place.kl', 'place.sarawak'],
    iconKey: 'record_voice_over',
  ),
  CultureBridgeCard(
    id: 'table',
    title: L10nText(
        zh: '清真、素食与忌口',
        en: 'Halal, vegetarian and allergies',
        ms: 'Halal, vegetarian dan alahan'),
    body: L10nText(
      zh: '推荐前先问清真、素食、猪肉或酒精禁忌，也要问过敏。别替客人猜「这个应该可以吃」。',
      en: 'Ask about halal, vegetarian, pork or alcohol restrictions before recommending, and ask about allergies too. Never decide for the guest that a dish “should be fine”.',
      ms: 'Tanya tentang halal, vegetarian, pantang babi atau alkohol sebelum mencadang, dan tanya juga tentang alahan. Jangan membuat andaian bagi pihak tetamu.',
    ),
    placeIds: <String>['place.penang', 'place.melaka'],
    iconKey: 'dining',
  ),
  CultureBridgeCard(
    id: 'payment',
    title: L10nText(
        zh: '支付与发票', en: 'Payment and receipts', ms: 'Bayaran dan resit'),
    body: L10nText(
      zh: '中国游客常问微信支付、支付宝或发票。能用就说怎么用；不能用就如实说明，并给出能走通的替代方式。',
      en: 'Guests from China often ask about WeChat Pay, Alipay or a receipt. If you accept them, explain how; if not, say so plainly and offer an alternative that works.',
      ms: 'Tetamu dari China kerap bertanya tentang WeChat Pay, Alipay atau resit. Jika diterima, jelaskan caranya; jika tidak, nyatakan dengan terus terang dan tawarkan pilihan lain.',
    ),
    placeIds: <String>['place.kl', 'place.penang'],
    iconKey: 'payments',
  ),
  CultureBridgeCard(
    id: 'sacred',
    title: L10nText(
        zh: '宗教场所与拍照',
        en: 'Places of worship and photos',
        ms: 'Rumah ibadat dan gambar'),
    body: L10nText(
      zh: '进入宗教场所前先说明衣着、脱鞋与拍摄规则；拍人、拍仪式或拍长屋前先征得同意。',
      en: 'Before entering a place of worship, explain dress, footwear and photo rules. Ask before photographing people, ceremonies or a longhouse interior.',
      ms: 'Sebelum memasuki rumah ibadat, jelaskan pakaian, kasut dan peraturan bergambar. Minta izin sebelum mengambil gambar orang, upacara atau bahagian dalam rumah panjang.',
    ),
    placeIds: <String>['place.melaka', 'place.sabah', 'place.sarawak'],
    iconKey: 'photo_camera',
  ),
  CultureBridgeCard(
    id: 'alternative',
    title: L10nText(
        zh: '把「没有」换成选择',
        en: 'Turn “no” into an option',
        ms: 'Tukar “tiada” menjadi pilihan'),
    body: L10nText(
      zh: '直接说「没有」容易让客人觉得被拒绝。换成「目前没有……不过可以……」，先说明事实，再给下一步。',
      en: 'A bare “no” can feel like a closed door. Try “We don’t have …, but we can …” — state the fact, then offer a next step.',
      ms: 'Jawapan “tiada” secara terus boleh terasa menutup pintu. Cuba “Kami tiada …, tetapi boleh …” — nyatakan fakta, kemudian tawarkan langkah seterusnya.',
    ),
    placeIds: <String>[],
    iconKey: 'swap',
  ),
];

const Map<String, String> _cityAliases = <String, String>{
  '吉隆坡': 'place.kl',
  'Kuala Lumpur': 'place.kl',
  '雪兰莪': 'place.kl',
  '槟城': 'place.penang',
  'Pulau Pinang': 'place.penang',
  '马六甲': 'place.melaka',
  'Melaka': 'place.melaka',
  '沙巴': 'place.sabah',
  'Sabah': 'place.sabah',
  '砂拉越': 'place.sarawak',
  'Sarawak': 'place.sarawak',
};

/// 把岗位节点映射到最近的地点节点，用来选「过桥一句」和弹层里的地方标签。
/// 地点节点自己就是目的地；岗位节点按 `node.place` 中的城市名归属。
String bridgePlaceForNode(JourneyNode? node) {
  if (node == null) return 'place.kl';
  if (node.track == JourneyTrack.place) return node.id;
  for (final MapEntry<String, String> alias in _cityAliases.entries) {
    if (node.place.contains(alias.key)) return alias.value;
  }
  // 兜底取第一个地点节点，绝不返回不存在的键。
  return kPlaceNodes.isEmpty ? 'place.kl' : kPlaceNodes.first.id;
}

JourneyNode _placeNode(String id) =>
    kPlaceNodes.firstWhere((JourneyNode place) => place.id == id,
        orElse: () => kPlaceNodes.first);

List<CultureBridgeCard> cultureBridgesForPlace(String placeId) {
  final List<CultureBridgeCard> local = kCultureBridges
      .where((CultureBridgeCard c) => c.placeIds.contains(placeId))
      .toList(growable: false);
  final List<CultureBridgeCard> general = kCultureBridges
      .where((CultureBridgeCard c) => c.placeIds.isEmpty)
      .toList(growable: false);
  return <CultureBridgeCard>[...local, ...general];
}

JourneyNode bridgePlaceNode(String placeId) => _placeNode(placeId);
