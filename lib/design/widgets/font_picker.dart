import 'package:flutter/material.dart';

import '../../core/app_language.dart';
import '../../core/app_scope.dart';
import '../app_density.dart';
import '../app_fonts.dart';
import '../tokens.dart';
import 'app_segmented_select.dart';

/// 某语言当前所选字体的本地化名称；未知 id 与 [AppFonts.normalize] 一样回退到系统默认。
String fontLabel(BuildContext context, AppLanguage language, String id) {
  final String normalized = AppFonts.normalize(language, id);
  final List<AppFontOption> options = AppFonts.forLanguage(language);
  final AppFontOption option = options.firstWhere(
    (AppFontOption item) => item.id == normalized,
    orElse: () => options.first,
  );
  return context.t(option.labelKey);
}

/// 设置 → 界面字体：中文 / 英文 / 马来文各 3 种可选字体，各用一组紧凑分段。
///
/// 每种语言只有 3 款（系统默认 + 2 款随包字体），全部直接可见、一点即换，
/// 选项本身用各自字体渲染；窄屏、长英文 / 马来文字体名或特大字号下一行放
/// 不下时自动换成可换行的胶囊平铺。选中即写入设置并重建全局主题；下方用
/// 该语言的一句示例即时预览，离线字体随包分发，不联网加载。
class FontPicker extends StatelessWidget {
  const FontPicker({super.key, this.currentLanguageOnly = false});

  /// 只显示当前界面语言的一组字体（「我的 → 字号与字体」合并面板使用）。
  ///
  /// 默认展示三语分组，供设置页同时配置中外文缺字回退。
  final bool currentLanguageOnly;

  @override
  Widget build(BuildContext context) {
    final List<AppLanguage> languages = currentLanguageOnly
        ? <AppLanguage>[context.settings.language]
        : AppLanguage.values;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (int i = 0; i < languages.length; i++) ...<Widget>[
          if (i > 0) ...<Widget>[
            const SizedBox(height: AppSpace.md),
            const _FontDivider(),
            const SizedBox(height: AppSpace.md),
          ],
          _FontGroup(language: languages[i]),
        ],
      ],
    );
  }
}

class _FontDivider extends StatelessWidget {
  const _FontDivider();

  @override
  Widget build(BuildContext context) {
    return Container(height: AppStroke.hair, color: context.palette.line);
  }
}

class _FontGroup extends StatelessWidget {
  const _FontGroup({required this.language});

  final AppLanguage language;

  String _groupKey(AppLanguage lang) {
    switch (lang) {
      case AppLanguage.zh:
        return 'font.group.zh';
      case AppLanguage.en:
        return 'font.group.en';
      case AppLanguage.ms:
        return 'font.group.ms';
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final SettingsController settings = context.settings;
    final List<AppFontOption> options = AppFonts.forLanguage(language);
    final String selectedId = settings.fontIdFor(language);
    final AppFontOption selected = options.firstWhere(
      (AppFontOption option) => option.id == selectedId,
      orElse: () => options.first,
    );
    final TextStyle previewStyle = TextStyle(
      inherit: false,
      fontFamily: selected.family,
      fontFamilyFallback: selected.family == null
          ? const <String>[]
          : settings.activeFontFallbacks,
      fontSize: 16,
      fontWeight: FontWeight.w500,
      height: 1.55,
      letterSpacing: 0.2,
      color: p.ink,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Text(
              context.t(_groupKey(language)),
              style: context.tt.labelSmall?.copyWith(
                color: p.inkMuted,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.0,
              ),
            ),
            if (language == settings.language) ...<Widget>[
              Container(
                key: Key('font.current.${language.code}'),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: p.primarySoft,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  context.t('font.current'),
                  style: context.tt.labelSmall?.copyWith(
                    color: p.primary,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.3,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpace.sm),
        AppSegmentedSelect<String>(
          key: Key('font.select.${language.code}'),
          compact: AppDensity.isCompact(context),
          semanticLabel:
              '${context.t('font.title')} · ${context.t(_groupKey(language))}',
          value: selectedId,
          options: <AppSegmentedOption<String>>[
            for (final AppFontOption option in options)
              AppSegmentedOption<String>(
                value: option.id,
                label: context.t(option.labelKey),
                labelStyle: TextStyle(
                  fontFamily: option.family,
                  fontWeight: option.id == selectedId
                      ? FontWeight.w700
                      : FontWeight.w600,
                ),
                optionKey: Key('font.option.${language.code}.${option.id}'),
              ),
          ],
          onChanged: (String id) => settings.setFont(language, id),
        ),
        const SizedBox(height: AppSpace.sm),
        Container(
          key: Key('font.preview.${language.code}'),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.md,
            vertical: AppSpace.md,
          ),
          decoration: BoxDecoration(
            color: p.surfaceMuted,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            border: Border.all(color: p.lineSoft),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                context.t('font.preview'),
                style: context.tt.labelSmall?.copyWith(
                  color: p.inkMuted,
                  letterSpacing: 0.8,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                context.t(selected.sampleKey),
                key: Key('font.previewText.${language.code}'),
                style: previewStyle,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
