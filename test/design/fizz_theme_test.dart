import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/design/theme_presets.dart';
import 'package:lvyu/design/tokens.dart';

/// 「南洋汽水 / Nanyang Fizz」四套主题的亮暗可读性契约。
///
/// 判定口径与 docs/DESIGN.md、travel_theme_test.dart 一致：WCAG 2.1 AA，
/// 普通文本 4.5:1。亮暗两套色板各自独立实测，不假设浅色结论能继承到深色。

double _contrast(Color a, Color b) {
  final double l1 = a.computeLuminance();
  final double l2 = b.computeLuminance();
  final double hi = math.max(l1, l2);
  final double lo = math.min(l1, l2);
  return (hi + 0.05) / (lo + 0.05);
}

List<AppThemePreset> get _fizz =>
    AppThemePresets.inCollection(AppThemeCollection.fizz);

String _mode(AppPalette p) => p.isDark ? 'dark' : 'light';

/// 对每套汽水主题的亮 / 暗色板跑同一组断言。
void _forEachPalette(void Function(AppThemePreset preset, AppPalette p) run) {
  for (final AppThemePreset preset in _fizz) {
    run(preset, preset.light);
    run(preset, preset.dark);
  }
}

void main() {
  test('南洋汽水四套主题的 id 与明暗色板齐全', () {
    expect(
      _fizz.map((AppThemePreset p) => p.id).toList(),
      <String>['mango', 'telang', 'pandan', 'naga'],
    );
    _forEachPalette((AppThemePreset preset, AppPalette p) {
      expect(p.brightness, p.isDark ? Brightness.dark : Brightness.light);
      expect(p.name, '${preset.id}-fizz-${_mode(p)}');
    });
  });

  test('正文、次级、弱文本与彩色文本在四种表面上都达到 WCAG AA（4.5:1）', () {
    _forEachPalette((AppThemePreset preset, AppPalette p) {
      final String id = preset.id;
      final String mode = _mode(p);
      final Map<String, Color> surfaces = <String, Color>{
        'canvas': p.canvas,
        'surface': p.surface,
        'surfaceRaised': p.surfaceRaised,
        'surfaceMuted': p.surfaceMuted,
      };
      final Map<String, Color> foregrounds = <String, Color>{
        'ink': p.ink,
        'inkSecondary': p.inkSecondary,
        'inkMuted': p.inkMuted,
        'primary': p.primary,
        'clay': p.clay,
        'success': p.success,
        'warning': p.warning,
        'danger': p.danger,
      };
      for (final MapEntry<String, Color> bg in surfaces.entries) {
        for (final MapEntry<String, Color> fg in foregrounds.entries) {
          final double ratio = _contrast(fg.value, bg.value);
          expect(
            ratio,
            greaterThanOrEqualTo(4.5),
            reason: '$id/$mode ${fg.key}/${bg.key} = '
                '${ratio.toStringAsFixed(2)}:1',
          );
        }
      }
    });
  });

  test('主色按钮、按压态、浅底主色标签与辅助色标签均保持 AA', () {
    _forEachPalette((AppThemePreset preset, AppPalette p) {
      final String id = preset.id;
      final String mode = _mode(p);
      final List<(String, Color, Color)> pairs = <(String, Color, Color)>[
        ('onPrimary/primary', p.onPrimary, p.primary),
        ('onPrimary/primaryPressed', p.onPrimary, p.primaryPressed),
        ('primary/primarySoft', p.primary, p.primarySoft),
        ('ink/primarySoft', p.ink, p.primarySoft),
        ('onAccent/accent', p.onAccent, p.accent),
        ('ink/accentSoft', p.ink, p.accentSoft),
      ];
      for (final (String label, Color fg, Color bg) in pairs) {
        final double ratio = _contrast(fg, bg);
        expect(
          ratio,
          greaterThanOrEqualTo(4.5),
          reason: '$id/$mode $label = ${ratio.toStringAsFixed(2)}:1',
        );
      }
      // AppTag 的 sand 色调：亮色模式固定深棕字，暗色模式用 accent 本身。
      final Color tagFg = p.isDark ? p.accent : const Color(0xFF7A5720);
      final double tagRatio = _contrast(tagFg, p.accentSoft);
      expect(
        tagRatio,
        greaterThanOrEqualTo(4.5),
        reason: '$id/$mode sand tag on accentSoft = '
            '${tagRatio.toStringAsFixed(2)}:1',
      );
    });
  });

  test('AppTag 的 clay / success / danger 不透明薄底在任何父底上对比都 ≥ 4.5', () {
    // AppTag 先 Color.alphaBlend(fade(color, α), p.surface) 再绘制，所以实际
    // 底色只取决于 p.surface 与 α，与标签所在父容器无关。这里按组件的三档 α
    // 逐一复算，防止以后有人改回半透明叠底或换色后跌破 AA。
    _forEachPalette((AppThemePreset preset, AppPalette p) {
      final String id = preset.id;
      final String mode = _mode(p);
      final List<(String, Color, double)> tones = <(String, Color, double)>[
        ('clay', p.clay, 0.12),
        ('success', p.success, 0.12),
        ('danger', p.danger, 0.10),
      ];
      for (final (String tone, Color fg, double alpha) in tones) {
        final Color bg = Color.alphaBlend(fade(fg, alpha), p.surface);
        expect(bg.a, 1.0, reason: '$id/$mode $tone 薄底应为不透明');
        final double ratio = _contrast(fg, bg);
        expect(
          ratio,
          greaterThanOrEqualTo(4.5),
          reason: '$id/$mode $tone tag = ${ratio.toStringAsFixed(2)}:1',
        );
      }
    });
  });

  test('关键阅读组合留有余量：正文 > 12:1，弱文本与主色文字 ≥ 5:1', () {
    _forEachPalette((AppThemePreset preset, AppPalette p) {
      final String id = preset.id;
      final String mode = _mode(p);
      expect(
        _contrast(p.ink, p.canvas),
        greaterThan(12),
        reason: '$id/$mode ink/canvas',
      );
      expect(
        _contrast(p.inkMuted, p.canvas),
        greaterThanOrEqualTo(5),
        reason: '$id/$mode inkMuted/canvas',
      );
      expect(
        _contrast(p.primary, p.canvas),
        greaterThanOrEqualTo(5),
        reason: '$id/$mode primary/canvas',
      );
      expect(
        _contrast(p.onPrimary, p.primary),
        greaterThanOrEqualTo(5),
        reason: '$id/$mode onPrimary/primary',
      );
    });
  });
}
