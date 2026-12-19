import 'package:flutter/material.dart';

import '../design/tokens.dart';

/// 讲解专题配图。素材在 [docs/IMAGE_CREDITS.md] 里有逐张出处与许可。
const Map<String, String> kGuideImageSlugs = <String, String>{
  'gd.klcc': 'klcc',
  'gd.merdeka': 'merdeka',
  'gd.tanjungaru': 'tanjungaru',
  'gd.tunkuabdulrahman': 'tunkuabdulrahman',
  'gd.peranakan': 'peranakan',
  'gd.bakkutteh': 'bakkutteh',
  'gd.satay': 'satay',
  'gd.nyonya': 'nyonya',
  'gd.musangking': 'musangking',
  'gd.pewter': 'pewter',
  'gd.georgetown': 'georgetown',
  'gd.kekloksi': 'kekloksi',
  'gd.batuferringhi': 'batuferringhi',
  'gd.stadthuys': 'stadthuys',
  'gd.afamosa': 'afamosa',
  'gd.jonker': 'jonker',
  'gd.nasilemak': 'nasilemak',
  'gd.laksa': 'laksa',
  'gd.tehtarik': 'tehtarik',
  'gd.roticanai': 'roticanai',
  'gd.batik': 'batik',
  'gd.songket': 'songket',
  'gd.clinic': 'clinic',
  'gd.bank': 'bank',
  'gd.petronas': 'petronas',
  'gd.batucaves': 'batucaves',
  'gd.putrajaya': 'putrajaya',
  'gd.penanghill': 'penanghill',
  'gd.langkawi': 'langkawi',
  'gd.cameron': 'cameron',
  'gd.tioman': 'tioman',
  'gd.perhentian': 'perhentian',
  'gd.mulu': 'mulu',
  'gd.kinabalu': 'kinabalu',
  'gd.sepilok': 'sepilok',
  'gd.bako': 'bako',
  'gd.charkwayteow': 'charkwayteow',
  'gd.nasikerabu': 'nasikerabu',
  'gd.rendang': 'rendang',
  'gd.rojak': 'rojak',
  'gd.cendol': 'cendol',
  'gd.dimsum': 'dimsum',
  'gd.wayang': 'wayang',
  'gd.wau': 'wau',
  'gd.gasing': 'gasing',
  'gd.kris': 'kris',
  'gd.klsentral': 'klsentral',
  'gd.klia': 'klia',
};

String? guideImagePath(String id) {
  final String? slug = kGuideImageSlugs[id];
  return slug == null ? null : 'assets/images/guide/$slug.jpg';
}

/// 列表里的小方图。
class GuideThumb extends StatelessWidget {
  const GuideThumb({
    super.key,
    required this.id,
    this.size = 48,
    this.radius = 10,
  });

  final String id;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final String? path = guideImagePath(id);
    if (path == null) {
      return SizedBox(width: size, height: size);
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.asset(
        path,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (BuildContext context, Object error, StackTrace? stack) =>
            SizedBox(width: size, height: size),
      ),
    );
  }
}

/// 专题配图：加载失败时静默退回，不打断阅读。
class GuidePhoto extends StatelessWidget {
  const GuidePhoto({
    super.key,
    required this.id,
    this.height = 168,
    this.borderRadius = AppRadius.md,
  });

  final String id;
  final double height;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final String? path = guideImagePath(id);
    if (path == null) {
      return const SizedBox.shrink();
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Image.asset(
        path,
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (BuildContext context, Object error, StackTrace? stack) =>
            const SizedBox.shrink(),
      ),
    );
  }
}
