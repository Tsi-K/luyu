import 'package:flutter/material.dart';

import '../design/tokens.dart';

/// 情景对话配图：按话题（topic）取图，素材在 `docs/IMAGE_CREDITS.md` 有逐张出处与许可。
const Map<String, String> kSceneImageSlugs = <String, String>{
  'directions': 'directions',
  'payment': 'payment',
  'time': 'time',
  'food': 'food',
  'checkin': 'checkin',
  'room': 'room',
  'dining': 'dining',
  'shopping': 'shopping',
  'pickup': 'pickup',
  'taxi': 'taxi',
  'clinic': 'clinic',
  'bank': 'bank',
  'luggage': 'luggage',
  'ticket': 'ticket',
  'tour': 'tour',
  'facilities': 'facilities',
  'laundry': 'laundry',
  'maintenance': 'maintenance',
  'recommend': 'recommend',
  'allergy': 'allergy',
  'bargain': 'bargain',
  'refund': 'refund',
  'lost': 'lost',
  'weather': 'weather',
};

String? sceneImagePath(String topic) {
  final String? slug = kSceneImageSlugs[topic];
  return slug == null ? null : 'assets/images/scene/$slug.jpg';
}

/// 按话题显示的方形配图；未知话题或加载失败时退回主题色底图标。
class SceneThumb extends StatelessWidget {
  const SceneThumb({
    super.key,
    required this.topic,
    this.size = 48,
    this.radius = 12,
  });

  final String topic;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return ScenePhoto(
      topic: topic,
      width: size,
      height: size,
      borderRadius: radius,
    );
  }
}

/// 场景照片：填充给定区域，可叠加底部渐变以便压白字；加载失败时提供柔和底色。
class ScenePhoto extends StatelessWidget {
  const ScenePhoto({
    super.key,
    required this.topic,
    required this.width,
    required this.height,
    this.borderRadius = 0,
    this.gradient = false,
  });

  final String topic;
  final double width;
  final double height;
  final double borderRadius;
  final bool gradient;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final String? path = sceneImagePath(topic);
    final Widget fallback = ColoredBox(
      color: p.primary.withValues(alpha: 0.12),
      child: Center(
        child: Icon(
          Icons.map_outlined,
          size: height * 0.38,
          color: p.primary,
        ),
      ),
    );
    Widget content = ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: path == null
          ? fallback
          : Image.asset(
              path,
              width: width,
              height: height,
              fit: BoxFit.cover,
              errorBuilder: (
                BuildContext context,
                Object error,
                StackTrace? stack,
              ) =>
                  fallback,
            ),
    );
    if (gradient) {
      content = Stack(
        fit: StackFit.expand,
        children: <Widget>[
          content,
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[Color(0x14000000), Color(0xA6000000)],
                stops: <double>[0.2, 1],
              ),
            ),
          ),
        ],
      );
    }
    return SizedBox(width: width, height: height, child: content);
  }
}

/// 话题的中文标签：列表与卡片上做小标签用。
String sceneTopicLabel(String topic) {
  switch (topic) {
    case 'payment':
      return '付款';
    case 'time':
      return '时间';
    case 'food':
      return '点餐';
    case 'checkin':
      return '前台入住';
    case 'room':
      return '客房服务';
    case 'dining':
      return '餐厅点单';
    case 'shopping':
      return '免税购物';
    case 'pickup':
      return '导游接机';
    case 'taxi':
      return '打车';
    case 'clinic':
      return '就医买药';
    case 'bank':
      return '银行换汇';
    case 'luggage':
      return '行李寄存';
    case 'ticket':
      return '门票票务';
    case 'tour':
      return '行程调整';
    case 'facilities':
      return '设施介绍';
    case 'laundry':
      return '洗衣服务';
    case 'maintenance':
      return '维修报修';
    case 'recommend':
      return '菜品推荐';
    case 'allergy':
      return '过敏忌口';
    case 'bargain':
      return '议价折扣';
    case 'refund':
      return '退换退款';
    case 'lost':
      return '失物招领';
    case 'weather':
      return '天气出行';
    default:
      return '问路';
  }
}
