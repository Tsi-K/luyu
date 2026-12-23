import 'package:flutter/material.dart';

import '../../core/app_language.dart';
import '../../core/app_scope.dart';
import '../../design/app_density.dart';
import '../../design/tokens.dart';
import '../assistant/ayou_assistant_controller.dart';
import '../assistant/ayou_assistant_models.dart';
import '../assistant/ayou_assistant_scope.dart';
import '../assistant/ayou_float_badge.dart';

String _appearanceText(
  BuildContext context,
  String zh,
  String en,
  String ms,
) {
  switch (context.language) {
    case AppLanguage.zh:
      return zh;
    case AppLanguage.en:
      return en;
    case AppLanguage.ms:
      return ms;
  }
}

/// 设置页的「阿游浮窗外观」：大小、不透明度、强调色与高亮光环。
///
/// 直接读写 [AyouAssistantController] 的持久化外观字段，并复用浮层正在
/// 使用的 [AyouFloatBadge] 做实时预览；滑动/点选后全局悬浮头像与提示气泡
/// 立即更新，对话面板保持正常大小与不透明以保证可读性。
class AyouAppearanceSettingsPanel extends StatelessWidget {
  const AyouAppearanceSettingsPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final AyouAssistantController? controller =
        AyouAssistantScope.maybeOf(context);
    if (controller == null) {
      return Text(
        _appearanceText(
          context,
          '当前未接入阿游浮层，外观设置暂不可用。',
          'The Ayou overlay is not connected, so appearance settings are unavailable.',
          'Tindanan Ayou tidak disambungkan, jadi tetapan rupa tidak tersedia.',
        ),
        style: context.tt.bodySmall?.copyWith(
          color: context.palette.inkSecondary,
          height: 1.6,
        ),
      );
    }
    final AppPalette p = context.palette;
    final AppLanguage language = context.language;
    final int scalePercent = (controller.floatScale * 100).round();
    final int opacityPercent = (controller.floatOpacity * 100).round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          _appearanceText(
            context,
            '外观只影响悬浮的人形阿游和提示气泡，设置保存在本机并立即生效。默认是 100% 的透明底全身角色与脚边名称牌，不画圆形头像框，也不发光；100% 的标准体量已整体比旧版放大 20%，大小仍可在 85%–125% 之间调节，打开高亮柔光后，人物身后与气泡才会增加柔光。',
            'These settings affect the floating human Ayou and tip bubble only, are saved locally and apply immediately. The default is a 100% full-body figure on a transparent background with a name tag at the feet — no circular avatar frame and no glow. The 100% standard figure is 20% larger overall than in the previous version; size still ranges from 85% to 125%. Turn on Highlight glow to add a soft glow behind the character and the bubble.',
            'Tetapan ini hanya menjejaskan watak manusia Ayou yang terapung dan gelembung petua, disimpan secara setempat dan terpakai serta-merta. Lalai ialah watak badan penuh 100% atas latar lutsinar dengan papan nama di kaki — tiada bingkai avatar bulat dan tiada cahaya. Watak standard 100% ini 20% lebih besar keseluruhannya berbanding versi terdahulu; saiz masih boleh dilaras antara 85%–125%. Hidupkan Cahaya sorotan untuk menambah cahaya lembut di belakang watak dan gelembung.',
          ),
          style: context.tt.bodySmall?.copyWith(
            color: p.inkSecondary,
            height: 1.65,
          ),
        ),
        const SizedBox(height: AppSpace.md),
        Container(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.md,
            AppSpace.xs,
            AppSpace.xs,
            AppSpace.xs,
          ),
          decoration: BoxDecoration(
            color: p.surfaceMuted,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      _appearanceText(
                        context,
                        '主动气泡提醒',
                        'Proactive bubble reminders',
                        'Peringatan gelembung aktif',
                      ),
                      style: context.tt.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _appearanceText(
                        context,
                        controller.muted
                            ? '已关闭主动提醒。打开后，阿游会在首页、答错或进入关卡时重新出现；手动点开对话不受影响。'
                            : '开启时，阿游会在首页、答错或进入关卡时用气泡提醒。关闭只静音气泡，不关闭对话。',
                        controller.muted
                            ? 'Proactive tips are off. Turn on to let Ayou pop up on Home, after a miss or on entering a stage; manual chat still works.'
                            : 'When on, Ayou pops up on Home, after a miss or on entering a stage. Turning it off mutes bubbles only, never chat.',
                        controller.muted
                            ? 'Petua aktif dimatikan. Hidupkan semula supaya Ayou muncul di Utama, selepas salah atau semasa memasuki peringkat; sembang manual tetap berfungsi.'
                            : 'Apabila dihidupkan, Ayou muncul di Utama, selepas tersilap atau semasa memasuki peringkat. Mematikannya hanya menyenyapkan gelembung, bukan sembang.',
                      ),
                      style: context.tt.labelSmall?.copyWith(
                        color: p.inkSecondary,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                key: const ValueKey<String>('settings.ayou.bubbleReminders'),
                value: !controller.muted,
                onChanged: (bool value) => controller.setMuted(!value),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.sm),
        Container(
          padding: const EdgeInsets.all(AppSpace.md),
          decoration: BoxDecoration(
            color: p.surfaceMuted,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Row(
            children: <Widget>[
              SizedBox(
                width: 104,
                // 最大 125% 时人形预览为 96×111，预览盒需完整容纳。
                height: 116,
                child: Center(
                  child: AyouFloatBadge(
                    key: const ValueKey<String>('settings.ayou.preview'),
                    palette: controller.floatPalette,
                    scale: controller.floatScale,
                    highlight: controller.floatHighlight,
                    opacity: controller.floatOpacity,
                    labelLanguage: language,
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      _appearanceText(
                        context,
                        '当前效果',
                        'Live preview',
                        'Pratonton langsung',
                      ),
                      style: context.tt.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpace.xs),
                    Text(
                      '${controller.floatPalette.label(language)} · $scalePercent% · '
                      '$opacityPercent% · ${_appearanceText(
                        context,
                        controller.floatHighlight ? '高亮开' : '高亮关',
                        controller.floatHighlight
                            ? 'Highlight on'
                            : 'Highlight off',
                        controller.floatHighlight
                            ? 'Sorotan buka'
                            : 'Sorotan tutup',
                      )}',
                      style: context.tt.labelSmall?.copyWith(
                        color: p.inkSecondary,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: AppSpace.xs),
                    Text(
                      _appearanceText(
                        context,
                        '对话面板保持清晰，不随浮窗变淡。',
                        'The chat panel stays clear even when the floating icon is faded.',
                        'Panel sembang kekal jelas walaupun ikon terapung dilunturkan.',
                      ),
                      style: context.tt.labelSmall?.copyWith(
                        color: p.inkMuted,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.lg),
        _AppearanceSlider(
          sliderKey: const ValueKey<String>('settings.ayou.floatScale'),
          label: _appearanceText(
            context,
            '浮窗大小',
            'Floating icon size',
            'Saiz ikon terapung',
          ),
          valueLabel: '$scalePercent%',
          value: controller.floatScale,
          min: AyouFloatStyleLimits.minScale,
          max: AyouFloatStyleLimits.maxScale,
          divisions: 8,
          onChanged: controller.setFloatScale,
        ),
        const SizedBox(height: AppSpace.sm),
        _AppearanceSlider(
          sliderKey: const ValueKey<String>('settings.ayou.floatOpacity'),
          label: _appearanceText(
            context,
            '不透明度',
            'Opacity',
            'Kelegapan',
          ),
          valueLabel: '$opacityPercent%',
          value: controller.floatOpacity,
          min: AyouFloatStyleLimits.minOpacity,
          max: AyouFloatStyleLimits.maxOpacity,
          divisions: 9,
          onChanged: controller.setFloatOpacity,
        ),
        const SizedBox(height: AppSpace.md),
        Text(
          _appearanceText(
            context,
            '强调色',
            'Accent colour',
            'Warna aksen',
          ),
          style: context.tt.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpace.sm),
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.sm,
          children: <Widget>[
            for (final AyouFloatPalette palette in ayouFloatPalettes)
              _PaletteSwatch(
                palette: palette,
                language: language,
                selected: controller.floatPalette.id == palette.id,
                onTap: () => controller.setFloatPalette(palette.id),
              ),
          ],
        ),
        const SizedBox(height: AppSpace.md),
        Container(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.md,
            AppSpace.xs,
            AppSpace.xs,
            AppSpace.xs,
          ),
          decoration: BoxDecoration(
            color: p.surfaceMuted,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      _appearanceText(
                        context,
                        '高亮光环',
                        'Highlight halo',
                        'Halo sorotan',
                      ),
                      style: context.tt.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _appearanceText(
                        context,
                        '默认关闭。关闭时保留透明底的人形阿游与脚边名称牌，没有圆形外框；开启后在人物身后与气泡增加柔光。',
                        'Off by default. When off, the transparent full-body Ayou and name tag at the feet remain, with no circular frame; turning it on adds a soft glow behind the character and bubble.',
                        'Dimatikan secara lalai. Apabila dimatikan, Ayou badan penuh lutsinar dan papan nama di kaki kekal, tanpa bingkai bulat; menghidupkannya menambah cahaya lembut di belakang watak dan gelembung.',
                      ),
                      style: context.tt.labelSmall?.copyWith(
                        color: p.inkSecondary,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                key: const ValueKey<String>('settings.ayou.highlight'),
                value: controller.floatHighlight,
                onChanged: controller.setFloatHighlight,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.sm),
        Builder(
          builder: (BuildContext context) {
            final bool compact = AppDensity.isCompact(context);
            final Widget note = Text(
              _appearanceText(
                context,
                '深色 / 浅色主题共用所选强调色；默认以描边与中性外轮廓辨认阿游。恢复默认不会移动浮标位置。',
                'The accent works in dark and light themes; by default the outline and neutral contour keep Ayou recognisable. Resetting appearance never moves the dock.',
                'Aksen berfungsi dalam tema gelap dan cerah; secara lalai garis luar dan kontur neutral membezakan Ayou. Menetapkan semula rupa tidak menggerakkan dok.',
              ),
              style: context.tt.labelSmall?.copyWith(
                color: p.inkMuted,
                height: 1.5,
              ),
            );
            final Widget button = TextButton(
              key: const ValueKey<String>('settings.ayou.reset'),
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 44),
                tapTargetSize: MaterialTapTargetSize.padded,
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 10 : AppSpace.md,
                  vertical: compact ? AppSpace.xs : 8,
                ),
              ),
              onPressed: controller.resetFloatAppearance,
              child: Text(
                _appearanceText(
                  context,
                  '恢复默认',
                  'Reset',
                  'Tetapkan semula',
                ),
                textAlign: TextAlign.center,
              ),
            );
            // 手机端 / 长译文：恢复按钮换到说明下方并限制在可用宽度内，
            // 不再与左侧说明硬挤在同一行。
            if (compact) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  note,
                  const SizedBox(height: AppSpace.xs),
                  button,
                ],
              );
            }
            return Row(
              children: <Widget>[
                Expanded(child: note),
                const SizedBox(width: AppSpace.sm),
                button,
              ],
            );
          },
        ),
      ],
    );
  }
}

class _AppearanceSlider extends StatelessWidget {
  const _AppearanceSlider({
    required this.sliderKey,
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
  });

  final Key sliderKey;
  final String label;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                label,
                style: context.tt.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              valueLabel,
              key: ValueKey<String>(
                  '${(sliderKey as ValueKey<String>).value}.value'),
              style: context.tt.labelMedium?.copyWith(
                color: p.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 4,
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
          ),
          child: Slider(
            key: sliderKey,
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            label: valueLabel,
            semanticFormatterCallback: (double v) => '${(v * 100).round()}%',
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

class _PaletteSwatch extends StatelessWidget {
  const _PaletteSwatch({
    required this.palette,
    required this.language,
    required this.selected,
    required this.onTap,
  });

  final AyouFloatPalette palette;
  final AppLanguage language;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final String name = palette.label(language);
    return Semantics(
      button: true,
      selected: selected,
      label: name,
      child: Tooltip(
        message: name,
        excludeFromSemantics: true,
        child: InkWell(
          key: ValueKey<String>('settings.ayou.palette.${palette.id}'),
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Container(
            width: 44,
            height: 44,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? p.ink : Colors.transparent,
                width: 2,
              ),
            ),
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: palette.color,
                border: Border.all(color: p.lineSoft, width: AppStroke.hair),
              ),
              child: selected
                  ? Icon(
                      Icons.check_rounded,
                      size: 20,
                      color: palette.onColor,
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}
