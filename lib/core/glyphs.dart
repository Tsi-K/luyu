import 'package:flutter/material.dart';

/// 语义化图标键 → Material 图标。
///
/// 数据层（MockData）只存字符串，不引用 Flutter，方便以后从 JSON 直接读取；
/// 映射集中在此，替换视觉方案时只改这一处。
IconData glyphFor(String key) {
  switch (key) {
    case 'explore':
      return Icons.explore_outlined;
    case 'concierge':
      return Icons.support_agent_rounded;
    case 'cleaning':
      return Icons.cleaning_services_outlined;
    case 'cottage':
      return Icons.cottage_outlined;
    case 'museum':
      return Icons.museum_outlined;
    case 'dining':
      return Icons.restaurant_outlined;
    case 'store':
      return Icons.storefront_outlined;
    case 'cards':
      return Icons.style_outlined;
    case 'chat':
      return Icons.forum_outlined;
    case 'quiz':
      return Icons.checklist_rtl_rounded;
    case 'headphones':
      return Icons.headphones_outlined;
    case 'mic':
      return Icons.mic_none_rounded;
    case 'book':
      return Icons.menu_book_outlined;
    case 'edit':
      return Icons.edit_outlined;
    case 'route':
      return Icons.alt_route_rounded;
    case 'temple':
      return Icons.account_balance_outlined;
    case 'food':
      return Icons.ramen_dining_outlined;
    case 'service':
      return Icons.notifications_outlined;
    case 'clock':
      return Icons.schedule_rounded;
    default:
      return Icons.circle_outlined;
  }
}

/// 学习主题 → 图标（课程列表、首页推荐用）。
IconData themeGlyph(String themeName) {
  switch (themeName) {
    case 'siteStory':
      return Icons.account_balance_outlined;
    case 'food':
      return Icons.ramen_dining_outlined;
    case 'itinerary':
      return Icons.alt_route_rounded;
    case 'etiquette':
      return Icons.volunteer_activism_outlined;
    case 'service':
      return Icons.notifications_outlined;
    default:
      return Icons.menu_book_outlined;
  }
}
