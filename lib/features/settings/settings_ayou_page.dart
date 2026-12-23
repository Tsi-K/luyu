import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../design/app_density.dart';
import '../../design/widgets/app_card.dart';
import '../assistant/ayou_character_wardrobe.dart';
import 'ayou_appearance_panel.dart';
import 'settings_blocks.dart';

/// 设置 → 阿游：浮窗外观（大小、透明度、强调色、高亮、主动提醒）与衣橱造型。
///
/// v0.9.15 起从设置首页移到专属子页：重型面板不再与语音、模型、关于堆在
/// 同一长页里；顶栏「外观与主题」快捷仍只负责明暗 / 配色与字体，两者分工
/// 清晰（见设置首页说明）。
class SettingsAyouPage extends StatelessWidget {
  const SettingsAyouPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppDensity density = AppDensity.of(context);
    final EdgeInsets cardPadding = EdgeInsets.all(density.cardPaddingTight);
    return SettingsSubpageScaffold(
      pageKey: const ValueKey<String>('settings.page.ayou'),
      title: context.localized('阿游', 'Ayou', 'Ayou'),
      subtitle: context.localized(
        '浮窗外观、主动提醒与衣橱造型',
        'Floating appearance, proactive tips and wardrobe',
        'Rupa terapung, peringatan aktif dan almari pakaian',
      ),
      children: <Widget>[
        SettingsGroupLabel(
          context.localized('浮窗外观', 'Floating appearance', 'Rupa terapung'),
        ),
        AppCard(
          padding: cardPadding,
          child: const AyouAppearanceSettingsPanel(),
        ),
        SizedBox(height: density.blockGap),
        SettingsGroupLabel(
          context.localized('阿游的衣橱', "Ayou's wardrobe", 'Almari Ayou'),
        ),
        AppCard(
          padding: cardPadding,
          child: const AyouWardrobePanel(showHeader: false),
        ),
      ],
    );
  }
}
