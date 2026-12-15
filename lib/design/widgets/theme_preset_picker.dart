import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../theme_presets.dart';
import '../tokens.dart';

/// 配色预设选择器：一排四张卡，每张卡展示三颗色点 + 名称。
class ThemePresetPicker extends StatelessWidget {
  const ThemePresetPicker({super.key, this.onSelected});

  final ValueChanged<String>? onSelected;

  @override
  Widget build(BuildContext context) {
    final String selected = context.settings.themePreset;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (int i = 0; i < AppThemePresets.all.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(width: AppSpace.sm),
          Expanded(
            child: _PresetTile(
              preset: AppThemePresets.all[i],
              label: context.t('theme.preset.${AppThemePresets.all[i].id}'),
              selected: AppThemePresets.all[i].id == selected,
              onTap: () {
                context.settings.setThemePreset(AppThemePresets.all[i].id);
                onSelected?.call(AppThemePresets.all[i].id);
              },
            ),
          ),
        ],
      ],
    );
  }
}

class _PresetTile extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(
            horizontal: 4,
            vertical: AppSpace.sm,
          ),
          decoration: BoxDecoration(
            color: selected ? p.primarySoft : p.surface,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: selected ? p.primary : p.lineSoft,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              SizedBox(
                width: 44,
                height: 22,
                child: Stack(
                  children: <Widget>[
                    for (int i = 2; i >= 0; i--)
                      Positioned(
                        left: i * 11,
                        child: _Dot(color: preset.swatches[i], ring: p.surface),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.xs),
              Text(
                label,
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
