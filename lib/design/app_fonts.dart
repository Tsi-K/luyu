import '../core/app_language.dart';

/// 一个可选的界面字体。
///
/// [family] 为 null 表示跟随系统；其余值对应 `pubspec.yaml` 的 `fonts:` 中
/// 随安装包离线分发的 OFL 字体族。每个语言都有独立选项，互不影响。
class AppFontOption {
  const AppFontOption({
    required this.id,
    required this.family,
    required this.labelKey,
    required this.sampleKey,
  });

  /// 持久化到设置里的稳定标识。
  final String id;

  /// Flutter 字体族名；null = 系统默认字体。
  final String? family;

  /// 设置页选项名称的文案 key。
  final String labelKey;

  /// 预览短句的文案 key。
  final String sampleKey;
}

/// 三语字体目录（0.8.1）：
///   - 中文：系统默认 / 思源黑体 / 思源宋体
///   - 英文：System / Inter / Merriweather
///   - 马来文：Sistem / Noto Sans / Andika
///
/// 所有内置字体均为 SIL OFL 1.1，文件在 `assets/fonts/`，授权文本随包附带。
class AppFonts {
  AppFonts._();

  static const String systemId = 'system';

  static const List<AppFontOption> chinese = <AppFontOption>[
    AppFontOption(
      id: systemId,
      family: null,
      labelKey: 'font.system',
      sampleKey: 'font.sample.zh',
    ),
    AppFontOption(
      id: 'noto-sans-sc',
      family: 'NotoSansSC',
      labelKey: 'font.zh.sans',
      sampleKey: 'font.sample.zh',
    ),
    AppFontOption(
      id: 'noto-serif-sc',
      family: 'NotoSerifSC',
      labelKey: 'font.zh.serif',
      sampleKey: 'font.sample.zh',
    ),
  ];

  static const List<AppFontOption> english = <AppFontOption>[
    AppFontOption(
      id: systemId,
      family: null,
      labelKey: 'font.system',
      sampleKey: 'font.sample.en',
    ),
    AppFontOption(
      id: 'inter',
      family: 'Inter',
      labelKey: 'font.en.inter',
      sampleKey: 'font.sample.en',
    ),
    AppFontOption(
      id: 'merriweather',
      family: 'Merriweather',
      labelKey: 'font.en.merriweather',
      sampleKey: 'font.sample.en',
    ),
  ];

  static const List<AppFontOption> malay = <AppFontOption>[
    AppFontOption(
      id: systemId,
      family: null,
      labelKey: 'font.system',
      sampleKey: 'font.sample.ms',
    ),
    AppFontOption(
      id: 'noto-sans',
      family: 'NotoSans',
      labelKey: 'font.ms.notoSans',
      sampleKey: 'font.sample.ms',
    ),
    AppFontOption(
      id: 'andika',
      family: 'Andika',
      labelKey: 'font.ms.andika',
      sampleKey: 'font.sample.ms',
    ),
  ];

  /// 某语言的全部可选字体（固定 3 项，首项为系统默认）。
  static List<AppFontOption> forLanguage(AppLanguage language) {
    switch (language) {
      case AppLanguage.zh:
        return chinese;
      case AppLanguage.en:
        return english;
      case AppLanguage.ms:
        return malay;
    }
  }

  /// 未知或损坏的存档值回退到系统默认，避免旧版本升级后空白。
  static String normalize(AppLanguage language, String? id) {
    final String candidate = id ?? systemId;
    for (final AppFontOption option in forLanguage(language)) {
      if (option.id == candidate) {
        return candidate;
      }
    }
    return systemId;
  }

  /// 按语言与选项 id 解析字体族；系统默认或未知值返回 null。
  static String? familyFor(AppLanguage language, String? id) {
    final String normalized = normalize(language, id);
    for (final AppFontOption option in forLanguage(language)) {
      if (option.id == normalized) {
        return option.family;
      }
    }
    return null;
  }
}
