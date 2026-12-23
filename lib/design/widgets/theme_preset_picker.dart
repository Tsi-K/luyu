import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../theme_presets.dart';
import '../tokens.dart';
import 'fizz_decor.dart';

/// 配色预设选择器：按系列分组展示全部可用主题。
///
/// - 「手帖经典」四套保持原有位置与名称；
/// - 「南洋汽水」四套是 v0.9.10 新增的明黄 / 紫蓝 / 薄荷 / 粉紫主题。
///
/// 卡片宽 ≥ 480 时每行四张，更窄时自动折成每行两张，避免手机窄屏或大字号
/// 把英文 / 马来文名称挤成省略号；每张卡都是可聚焦、可回车触发的按钮。
class ThemePresetPicker extends StatelessWidget {
  const ThemePresetPicker({super.key, this.onSelected});

  final ValueChanged<String>? onSelected;

  @override
  Widget build(BuildContext context) {
    final String selected = context.settings.themePreset;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width =
            constraints.hasBoundedWidth ? constraints.maxWidth : 480;
        // 4 列时每张卡至少约 109px；不够就折成 2 列，保证三语名称可读。
        final int columns = width >= 460 ? 4 : 2;
        final double gap = AppSpace.sm;
        final double tileWidth = (width - gap * (columns - 1)) / columns;

        Widget group(AppThemeCollection collection) {
          final List<AppThemePreset> presets =
              AppThemePresets.inCollection(collection);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _GroupHeader(collection: collection),
              const SizedBox(height: AppSpace.sm),
              Wrap(
                spacing: gap,
                runSpacing: gap,
                children: <Widget>[
                  for (final AppThemePreset preset in presets)
                    SizedBox(
                      width: tileWidth,
                      child: _PresetTile(
                        preset: preset,
                        label: context.t('theme.preset.${preset.id}'),
                        selected: preset.id == selected,
                        onTap: () {
                          context.settings.setThemePreset(preset.id);
                          onSelected?.call(preset.id);
                        },
                      ),
                    ),
                ],
              ),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            group(AppThemeCollection.heritage),
            const SizedBox(height: AppSpace.lg),
            group(AppThemeCollection.fizz),
          ],
        );
      },
    );
  }
}

/// 分组小标题：经典系列低调，汽水系列用当前主题的强调色点亮星光图标。
class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.collection});

  final AppThemeCollection collection;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool fizz = collection == AppThemeCollection.fizz;
    final List<Color> fizzDots = p.fizz?.pops ??
        AppThemePresets.inCollection(AppThemeCollection.fizz)
            .first
            .light
            .fizz
            ?.pops ??
        const <Color>[];
    return Row(
      children: <Widget>[
        if (fizz)
          FizzDotRow(colors: fizzDots, size: 9, overlap: 2)
        else
          Icon(
            Icons.auto_stories_outlined,
            size: 14,
            color: p.inkMuted,
          ),
        const SizedBox(width: AppSpace.xs + 2),
        Expanded(
          child: Text(
            context.t('theme.group.${collection.name}'),
            style: context.tt.labelSmall?.copyWith(
              color: p.inkSecondary,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8,
            ),
          ),
        ),
      ],
    );
  }
}

class _PresetTile extends StatefulWidget {
  const _PresetTile({
    required this.preset,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final AppThemePreset preset;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_PresetTile> createState() => _PresetTileState();
}

class _PresetTileState extends State<_PresetTile> {
  bool _focused = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AppThemePreset preset = widget.preset;
    final bool selected = widget.selected;
    final bool active = selected || _focused;
    final Color background = selected
        ? p.primarySoft
        : _hovered || _focused
            ? Color.alphaBlend(fade(p.primary, 0.06), p.surface)
            : p.surface;

    return Semantics(
      key: ValueKey<String>('theme.preset.${preset.id}'),
      button: true,
      selected: selected,
      label: widget.label,
      onTap: widget.onTap,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          onHover: (bool hovering) {
            if (_hovered != hovering) {
              setState(() => _hovered = hovering);
            }
          },
          onFocusChange: (bool focused) {
            if (_focused != focused) {
              setState(() => _focused = focused);
            }
          },
          excludeFromSemantics: true,
          borderRadius: BorderRadius.circular(AppRadius.md),
          splashFactory: NoSplash.splashFactory,
          hoverColor: Colors.transparent,
          highlightColor: Colors.transparent,
          focusColor: Colors.transparent,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            padding: const EdgeInsets.symmetric(
              horizontal: 4,
              vertical: AppSpace.sm,
            ),
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: active ? p.primary : p.lineSoft,
                width: active ? 1.6 : 1,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (preset.light.fizz case final AppFizzTheme swatch)
                  SizedBox(
                    width: 51,
                    height: 22,
                    child: Stack(
                      children: <Widget>[
                        for (int i = 3; i >= 0; i--)
                          Positioned(
                            left: i * 9.3,
                            child: _Dot(
                              color: swatch.pop(i),
                              ring: p.surface,
                            ),
                          ),
                      ],
                    ),
                  )
                else
                  SizedBox(
                    width: 44,
                    height: 22,
                    child: Stack(
                      children: <Widget>[
                        for (int i = 2; i >= 0; i--)
                          Positioned(
                            left: i * 11,
                            child: _Dot(
                                color: preset.swatches[i], ring: p.surface),
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: AppSpace.xs),
                Text(
                  widget.label,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: context.tt.labelSmall?.copyWith(
                    color: selected ? p.primary : p.inkSecondary,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color, required this.ring});

  final Color color;
  final Color ring;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: ring, width: 2),
      ),
    );
  }
}
