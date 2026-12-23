import 'package:flutter/material.dart' show Color;

import '../../core/app_language.dart';
import '../../core/strings.dart';
import 'ayou_character_models.dart';

/// 阿游助手在全局浮层里用到的纯数据模型。
///
/// 这层不依赖任何业务状态或持久化，方便视图组件单独复用与测试：
///   - [AyouBubbleData]：气泡当前要显示的内容（已按界面语言本地化）；
///   - [AyouChatMessage]：聊天面板里的一条消息；
///   - [AyouAssistantUiState]：聊天面板渲染所需的全部状态。
/// 状态由 `AyouAssistantController` 产出，视图只负责展示与回调。

/// 气泡主按钮触发的动作。
///
/// `none` 表示只展示文字；其余动作由全局 Host 解析成导航或界面操作。
enum AyouAssistantBubbleAction { none, nextStage, review, academy, chat }

/// 本机 AI 模型的当前状态。
///
/// 没有模型时界面必须诚实显示「规则提示」，不能把规则回复伪装成模型回复。
enum AyouAiModelState { ready, notDownloaded, loading, error }

enum AyouChatRole { user, assistant }

/// 气泡视图数据。
class AyouBubbleData {
  const AyouBubbleData({
    required this.title,
    required this.message,
    this.actionLabel,
    this.action = AyouAssistantBubbleAction.none,
    this.showMute = true,
    this.muted = false,
  });

  final String title;
  final String message;
  final String? actionLabel;
  final AyouAssistantBubbleAction action;

  /// 是否在气泡上提供「静默」入口（用户主动点开的问候气泡也允许静默）。
  final bool showMute;

  /// 主动提醒当前是否已静音；静音时气泡仍可手动展开，入口变为「恢复提醒」。
  final bool muted;

  bool get hasAction =>
      action != AyouAssistantBubbleAction.none &&
      actionLabel != null &&
      actionLabel!.isNotEmpty;

  AyouBubbleData copyWith({
    String? title,
    String? message,
    String? actionLabel,
    AyouAssistantBubbleAction? action,
    bool? showMute,
    bool? muted,
  }) {
    return AyouBubbleData(
      title: title ?? this.title,
      message: message ?? this.message,
      actionLabel: actionLabel ?? this.actionLabel,
      action: action ?? this.action,
      showMute: showMute ?? this.showMute,
      muted: muted ?? this.muted,
    );
  }
}

/// 一条聊天消息（已经按展示需要定稿，不再改动）。
class AyouChatMessage {
  const AyouChatMessage({
    required this.id,
    required this.role,
    required this.text,
    this.fromModel = false,
    this.isError = false,
    this.isPractice = false,
  });

  final String id;
  final AyouChatRole role;
  final String text;

  /// true 表示这句话来自本机模型；false 表示规则提示（或用户消息）。
  final bool fromModel;
  final bool isError;

  /// 来自内置互动练习（本地题库 / 角色脚本），不是模型生成，也不同于普通规则提示。
  final bool isPractice;

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'role': role.name,
        'text': text,
        'fromModel': fromModel,
        'isPractice': isPractice,
      };
}

/// 聊天面板的完整渲染状态。
class AyouAssistantUiState {
  const AyouAssistantUiState({
    required this.modelState,
    required this.modelStatusText,
    this.modelDetail,
    this.modelProgress,
    this.showDownloadEntry = false,
    this.modelDownloading = false,
    this.messages = const <AyouChatMessage>[],
    this.suggestions = const <String>[],
    this.isSending = false,
    this.errorText,
    this.muted = false,
    this.character,
  });

  final AyouAiModelState modelState;

  /// 已本地化的模型状态说明，例如「本机 AI 模型未下载 · 当前用规则提示」。
  final String modelStatusText;

  /// 服务提供的补充说明（错误原因、模型名等），可能为空。
  final String? modelDetail;

  /// 0–1 的加载/下载进度，未知时为 null。
  final double? modelProgress;

  /// 是否展示「去下载模型」入口（非 ready 状态）。
  final bool showDownloadEntry;

  /// 模型正在加载/下载中：入口仍展示但禁用。
  final bool modelDownloading;

  final List<AyouChatMessage> messages;

  /// 建议问题（已本地化）。
  final List<String> suggestions;
  final bool isSending;
  final String? errorText;
  final bool muted;

  /// v0.9.14 人形阿游的当前造型、动作与时间提醒。旧调用方不传时保持
  /// null，面板会退回旧的 [AyouMascot] 绘制以兼容历史测试与独立嵌入；
  /// 真实控制器始终填充该字段。
  final AyouCharacterState? character;
}

/// 气泡/提示的内部三语草稿：触发时确定内容，展示时按当前界面语言取用。
class AyouBubbleDraft {
  const AyouBubbleDraft({
    required this.kind,
    required this.key,
    required this.title,
    required this.message,
    this.actionLabel,
    this.action = AyouAssistantBubbleAction.none,
  });

  final AyouBubbleKind kind;
  final String key;
  final L10nText title;
  final L10nText message;
  final L10nText? actionLabel;
  final AyouAssistantBubbleAction action;

  AyouBubbleData localize(AppLanguage language) {
    return AyouBubbleData(
      title: title.of(language),
      message: message.of(language),
      actionLabel: actionLabel?.of(language),
      action: action,
    );
  }
}

enum AyouBubbleKind { home, stay, wrong, pageHint, greeting, model }

/// 便捷构造三语气泡文案。
L10nText ayouL10n(String zh, String en, String ms) =>
    L10nText(zh: zh, en: en, ms: ms);

/// 阿游浮窗可选的高对比强调色。默认「暖阳金」在明暗主题都与常见页面
/// 背景拉开；每个配色都带适合作为徽标底色的深色文字色。
class AyouFloatPalette {
  const AyouFloatPalette({
    required this.id,
    required this.colorValue,
    required this.onColorValue,
    required this.nameZh,
    required this.nameEn,
    required this.nameMs,
  });

  final String id;
  final int colorValue;
  final int onColorValue;
  final String nameZh;
  final String nameEn;
  final String nameMs;

  Color get color => Color(colorValue);
  Color get onColor => Color(onColorValue);

  String label(AppLanguage language) {
    switch (language) {
      case AppLanguage.zh:
        return nameZh;
      case AppLanguage.en:
        return nameEn;
      case AppLanguage.ms:
        return nameMs;
    }
  }
}

const String defaultAyouFloatPaletteId = 'sun';

const List<AyouFloatPalette> ayouFloatPalettes = <AyouFloatPalette>[
  AyouFloatPalette(
    id: 'sun',
    colorValue: 0xFFF2B441,
    onColorValue: 0xFF3A2500,
    nameZh: '暖阳金',
    nameEn: 'Sun gold',
    nameMs: 'Emas suria',
  ),
  AyouFloatPalette(
    id: 'teal',
    colorValue: 0xFF35C2B0,
    onColorValue: 0xFF052F2A,
    nameZh: '松石绿',
    nameEn: 'Turquoise',
    nameMs: 'Firus',
  ),
  AyouFloatPalette(
    id: 'coral',
    colorValue: 0xFFFF7A66,
    onColorValue: 0xFF3D100B,
    nameZh: '珊瑚橙',
    nameEn: 'Coral',
    nameMs: 'Karang',
  ),
  AyouFloatPalette(
    id: 'violet',
    colorValue: 0xFFB79CFF,
    onColorValue: 0xFF211340,
    nameZh: '紫藤',
    nameEn: 'Violet',
    nameMs: 'Ungu',
  ),
  AyouFloatPalette(
    id: 'sky',
    colorValue: 0xFF63BDFF,
    onColorValue: 0xFF062744,
    nameZh: '天空蓝',
    nameEn: 'Sky blue',
    nameMs: 'Biru langit',
  ),
];

AyouFloatPalette ayouFloatPaletteById(String? id) {
  for (final AyouFloatPalette palette in ayouFloatPalettes) {
    if (palette.id == id) {
      return palette;
    }
  }
  return ayouFloatPalettes.first;
}

/// 浮窗外观的默认值与有效范围。
class AyouFloatStyleLimits {
  const AyouFloatStyleLimits._();

  /// v0.9.16 起把「100% 标准体量」本身整体放大 20%：
  /// 滑杆语义仍是 85%–125%、默认 100%，但每个档位的实际视觉尺寸
  /// 等于旧版对应档位的 1.2 倍（100% 的视觉 = v0.9.15 的 120%）。
  static const double standardVisualScale = 1.2;
  static const double minScale = 0.85;
  static const double maxScale = 1.25;
  static const double minOpacity = 0.55;
  static const double maxOpacity = 1.0;
  static const double defaultScale = 1.0;
  static const double defaultOpacity = 1.0;

  /// 旧版（v0.9.14 及更早）的默认大小；v3 曾是错误解读下放大的刻度。
  static const double legacyDefaultScale = 1.0;
  static const double legacyScaleFactor = 1.2;

  /// 100% 标准档的真实浮标尺寸（v0.9.16 基准体量）。
  static const double baseWidth = 64 * standardVisualScale;
  static const double baseHeight = 74 * standardVisualScale;

  /// 默认保持安静清晰：保留强调色描边、中性外轮廓与名称牌，不画光环/光晕；
  /// 想要更醒目时由用户在设置里主动开启。
  static const bool defaultHighlight = false;

  /// 助手存档当前版本。
  ///
  /// - v2：默认高亮关闭；旧版自动写入的 true 在升级时一次性迁移为
  ///   false，此后用户的显式开启仍会保存为 true（与当前版本号解耦）。
  /// - v3：v0.9.15 曾把滑杆默认值改成 1.2、范围改成 1.02–1.50。
  /// - v4：v0.9.16 把 100% 的基准体量整体放大 20%，滑杆恢复 0.85–1.25、
  ///   默认 1.0；v3 保存的刻度先除以 1.2 迁回 100% 标准档，v1/v2 原值
  ///   已是相对档位无需换算，v4 直接读取。
  static const int currentStoreVersion = 4;
  static const int highlightStoreVersion = 2;
  static const int scaleStoreVersion = 4;
  static const int scaledSliderStoreVersion = 3;
}
