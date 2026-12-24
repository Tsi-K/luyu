import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/core/strings.dart';
import 'package:lvyu/design/theme_presets.dart';
import 'package:lvyu/design/tokens.dart';
import 'package:lvyu/design/travel_palette.dart';

double _channel(int c) {
  final double v = c / 255.0;
  return v <= 0.03928
      ? v / 12.92
      : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
}

double _luminance(Color c) =>
    0.2126 * _channel((c.r * 255).round()) +
    0.7152 * _channel((c.g * 255).round()) +
    0.0722 * _channel((c.b * 255).round());

double _contrast(Color a, Color b) {
  final double l1 = _luminance(a);
  final double l2 = _luminance(b);
  final double hi = math.max(l1, l2);
  final double lo = math.min(l1, l2);
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  test('南洋手帖默认明暗色板达到 WCAG AA，保留 santai 预设 id 兼容旧设置', () {
    expect(AppThemePresets.defaultId, 'santai');
    final AppPalette light = AppThemePresets.byId('santai').light;
    final AppPalette dark = AppThemePresets.byId('santai').dark;
    expect(light.canvas, const Color(0xFFF7F1E6));
    expect(light.primary, const Color(0xFF0C6B64));
    expect(dark.canvas, const Color(0xFF0C1514));
    expect(dark.primary, const Color(0xFF5AC9B9));

    for (final AppPalette p in <AppPalette>[light, dark]) {
      final String mode = p.isDark ? 'dark' : 'light';
      expect(_contrast(p.ink, p.canvas), greaterThanOrEqualTo(4.5),
          reason: '$mode ink/canvas');
      expect(_contrast(p.inkSecondary, p.canvas), greaterThanOrEqualTo(4.5),
          reason: '$mode inkSecondary/canvas');
      expect(_contrast(p.inkMuted, p.canvas), greaterThanOrEqualTo(4.5),
          reason: '$mode inkMuted/canvas');
      expect(_contrast(p.primary, p.canvas), greaterThanOrEqualTo(4.5),
          reason: '$mode primary/canvas');
      expect(_contrast(p.onPrimary, p.primary), greaterThanOrEqualTo(4.5),
          reason: '$mode onPrimary/primary');
      expect(_contrast(p.onAccent, p.accent), greaterThanOrEqualTo(4.5),
          reason: '$mode onAccent/accent');
      expect(_contrast(p.ink, p.accentSoft), greaterThanOrEqualTo(4.5),
          reason: '$mode ink/accentSoft');
      expect(_contrast(p.ink, p.surface), greaterThanOrEqualTo(4.5),
          reason: '$mode ink/surface');
    }
    // 关键对比的量化证据（与创意设计规范一致）。
    expect(_contrast(light.ink, light.canvas), greaterThan(12));
    expect(_contrast(light.inkMuted, light.canvas), greaterThan(4.5));
    expect(_contrast(dark.inkMuted, dark.canvas), greaterThan(7));
  });

  test('娘惹装饰色与文旅素材随包提供，所有引用资源存在', () {
    expect(TravelPalette.rose, const Color(0xFFC1494B));
    expect(TravelPalette.turmeric, const Color(0xFFD99A2B));
    expect(TravelPalette.kopi, const Color(0xFF6F4A32));
    for (final String path in <String>[
      'assets/images/travel/guide-01-speak.png',
      'assets/images/travel/guide-02-route.png',
      'assets/images/travel/guide-03-stamps.png',
      'assets/images/travel/guide-04-ayou.png',
      'assets/images/travel/about-cover.png',
      'assets/images/travel/whats-new-hero.png',
      'assets/images/guide/petronas.jpg',
    ]) {
      expect(File(path).existsSync(), isTrue, reason: path);
      expect(File(path).lengthSync(), greaterThan(5000), reason: path);
    }
    final String pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('- assets/images/travel/'));
    expect(pubspec, contains('version: 0.10.1+55'));
    expect(pubspec, contains('- assets/maps/'));
  });

  test('v0.10.1 主题、导览、我的页、地理地图、紧凑对话、关于更新说明与首开公告文案三语齐全', () {
    final List<MapEntry<String, List<String>>> added = kStrings.entries
        .where((MapEntry<String, List<String>> entry) =>
            entry.key.startsWith('home.guide.') ||
            entry.key.startsWith('guide.tour.') ||
            entry.key.startsWith('profile.avatar') ||
            entry.key.startsWith('theme.') ||
            entry.key.startsWith('about.whatsNew.') ||
            entry.key.startsWith('upgrade.') ||
            entry.key.startsWith('update.bg.'))
        .toList(growable: false);
    expect(added.length, greaterThan(45));
    for (final MapEntry<String, List<String>> entry in added) {
      expect(entry.value.length, 3, reason: '${entry.key} 应为中 / 英 / 马三语');
      for (final String value in entry.value) {
        expect(value.trim(), isNotEmpty, reason: entry.key);
      }
    }
    // 所有文案键都不允许缺少任一语言，新版本改键时不会悄悄让界面只回退中文。
    for (final MapEntry<String, List<String>> entry in kStrings.entries) {
      expect(entry.value.length, 3, reason: entry.key);
      for (final String value in entry.value) {
        expect(value.trim(), isNotEmpty, reason: entry.key);
      }
    }
    expect(kStrings.containsKey('about.whatsNew.title'), isTrue);
    expect(kStrings.containsKey('about.whatsNew096.title'), isFalse);
    for (final String key in <String>[
      'upgrade.card.geo.title',
      'upgrade.card.anchor.title',
      'upgrade.card.panel.title',
      'upgrade.card.status.title',
    ]) {
      expect(kStrings.containsKey(key), isTrue, reason: key);
    }
    for (final String oldKey in <String>[
      'upgrade.card.scale.title',
      'upgrade.card.controls.title',
      'upgrade.card.density.title',
      'upgrade.card.settings.title',
    ]) {
      expect(kStrings.containsKey(oldKey), isFalse, reason: oldKey);
    }
    expect(kStrings['about.whatsNew.subtitle']!.first, contains('v0.10.1'));
    expect(kStrings['upgrade.title']!.first, contains('v0.10.1'));
    expect(kStrings['academy.map']!.first, '地理闯关地图');
    expect(kStrings['upgrade.card.geo.title']!.first, contains('文旅图鉴'));
    expect(kStrings['upgrade.card.panel.body']!.first, contains('从卡片拖回地图'));
    expect(kStrings['upgrade.viewNotes']!.first, contains('v0.10.1'));
  });
}
