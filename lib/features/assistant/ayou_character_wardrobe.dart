import 'package:flutter/material.dart';

import '../../core/app_language.dart';
import '../../core/app_scope.dart';
import '../../design/app_density.dart';
import '../../design/tokens.dart';
import 'ayou_assistant_controller.dart';
import 'ayou_assistant_scope.dart';
import 'ayou_character.dart';
import 'ayou_character_models.dart';

String _wardrobeText(
  AppLanguage language,
  String zh,
  String en,
  String ms,
) {
  switch (language) {
    case AppLanguage.zh:
      return zh;
    case AppLanguage.en:
      return en;
    case AppLanguage.ms:
      return ms;
  }
}

/// 阿游的衣橱：四套常驻造型的实时换装面板。
///
/// 宿主只需把它放进设置页（包在现有 [AyouAssistantScope] 内）即可：
/// 点选卡片会调用 [AyouAssistantController.setFloatLook]，写入
/// `lvyu.assistant.v1` 的 `floatLook` 字段，并立即更新全局浮窗、对话面板
/// 与设置预览。面板自带 zh / en / ms 回退文案，不依赖外部字符串表。
class AyouWardrobePanel extends StatelessWidget {
  const AyouWardrobePanel({
    super.key,
    this.showHeader = true,
  });

  /// 嵌入已有标题的设置卡片时设为 false，只显示换装网格。
  final bool showHeader;

  @override
  Widget build(BuildContext context) {
    final AyouAssistantController? controller =
        AyouAssistantScope.maybeOf(context);
    final AppLanguage language = context.language;
    final AppPalette p = context.palette;
    if (controller == null) {
      return Text(
        _wardrobeText(
          language,
          '当前未接入阿游浮层，暂时不能换装。',
          'The Ayou overlay is not connected, so outfits are unavailable.',
          'Tindanan Ayou tidak disambungkan, jadi pakaian tidak tersedia.',
        ),
        style: context.tt.bodySmall?.copyWith(
          color: p.inkSecondary,
          height: 1.6,
        ),
      );
    }
    final AyouCharacterState baseState = controller.characterState(language);
    final AyouCharacterLookInfo selected = controller.floatLook;
    return Column(
      key: const ValueKey<String>('ayou.wardrobe.panel'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (showHeader) ...<Widget>[
          Text(
            _wardrobeText(
              language,
              '阿游的衣橱',
              'Ayou’s wardrobe',
              'Almari Ayou',
            ),
            style: context.tt.titleMedium?.copyWith(
              color: p.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpace.xs),
          Text(
            _wardrobeText(
              language,
              '挑一套今天的造型，阿游会记住你的选择，并把新造型带到浮窗、气泡和对话里。',
              'Pick today’s look. Ayou remembers your choice and wears it in the floating badge, bubble and chat.',
              'Pilih gaya hari ini. Ayou akan mengingati pilihan anda dan memakainya pada lencana terapung, gelembung dan sembang.',
            ),
            style: context.tt.bodySmall?.copyWith(
              color: p.inkSecondary,
              height: 1.6,
            ),
          ),
          const SizedBox(height: AppSpace.md),
        ],
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double width = constraints.maxWidth;
            // 手机紧凑密度：常见 360 / 390 宽的两列即可放下四套造型；
            // 320 宽或更窄仍回退单列，避免角色与说明被挤扁。桌面不变。
            final int columns = width >= 620
                ? 4
                : AppDensity.isCompact(context)
                    ? (width >= 296 ? 2 : 1)
                    : (width >= 340 ? 2 : 1);
            final double gap = AppSpace.sm + 2;
            final double cardWidth = (width - gap * (columns - 1)) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: <Widget>[
                for (final AyouCharacterLookInfo info in ayouCharacterLooks)
                  SizedBox(
                    width: cardWidth,
                    child: _AyouLookCard(
                      info: info,
                      selected: info.id == selected.id,
                      preview: baseState.copyWith(
                        look: info.look,
                        pose: AyouCharacterPose.idle,
                      ),
                      onTap: () => controller.setFloatLook(info.id),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: AppSpace.sm),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(
                Icons.check_circle_outline_rounded,
                size: 16,
                color: p.primary,
              ),
            ),
            const SizedBox(width: AppSpace.xs),
            Expanded(
              child: Text(
                _wardrobeText(
                  language,
                  '当前造型：${selected.name(language)}。选择会保存在本机，并立即生效。',
                  'Current look: ${selected.name(language)}. Your choice is saved on this device and applies immediately.',
                  'Gaya semasa: ${selected.name(language)}. Pilihan disimpan pada peranti ini dan berkuat kuasa serta-merta.',
                ),
                style: context.tt.labelSmall?.copyWith(
                  color: p.inkSecondary,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _AyouLookCard extends StatelessWidget {
  const _AyouLookCard({
    required this.info,
    required this.selected,
    required this.preview,
    required this.onTap,
  });

  final AyouCharacterLookInfo info;
  final bool selected;
  final AyouCharacterState preview;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AppDensity density = AppDensity.of(context);
    final AppLanguage language = context.language;
    final BorderRadius radius = BorderRadius.circular(AppRadius.md);
    return Semantics(
      button: true,
      selected: selected,
      excludeSemantics: true,
      label: '${info.name(language)}. ${info.tagline(language)}',
      child: Material(
        color: selected
            ? Color.lerp(p.surfaceMuted, p.primarySoft, p.isDark ? 0.52 : 0.72)!
            : p.surfaceMuted,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? p.primary : p.lineSoft,
            width: selected ? 1.8 : AppStroke.hair,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey<String>('ayou.wardrobe.look.${info.id}'),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: density.compact ? 204 : 228,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.sm,
                AppSpace.sm,
                AppSpace.sm,
                AppSpace.md,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.topRight,
                    children: <Widget>[
                      AyouCharacter(
                        key: ValueKey<String>(
                          'ayou.wardrobe.preview.${info.id}',
                        ),
                        state: preview,
                        size: 112,
                      ),
                      if (selected)
                        Container(
                          key: ValueKey<String>(
                            'ayou.wardrobe.selected.${info.id}',
                          ),
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: p.primary,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: p.surfaceRaised,
                              width: 2,
                            ),
                          ),
                          child: Icon(
                            Icons.check_rounded,
                            size: 15,
                            color: p.onPrimary,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.xs),
                  Text(
                    info.name(language),
                    textAlign: TextAlign.center,
                    style: context.tt.titleSmall?.copyWith(
                      color: p.ink,
                      fontWeight: FontWeight.w700,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    info.tagline(language),
                    textAlign: TextAlign.center,
                    style: context.tt.labelSmall?.copyWith(
                      color: p.inkSecondary,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
