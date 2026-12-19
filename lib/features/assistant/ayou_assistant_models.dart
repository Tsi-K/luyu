import '../../core/app_language.dart';
import '../../core/strings.dart';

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
  });

  final String title;
  final String message;
  final String? actionLabel;
  final AyouAssistantBubbleAction action;

  /// 是否在气泡上提供「静默」入口（用户主动点开的问候气泡也允许静默）。
  final bool showMute;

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
  }) {
    return AyouBubbleData(
      title: title ?? this.title,
      message: message ?? this.message,
      actionLabel: actionLabel ?? this.actionLabel,
      action: action ?? this.action,
      showMute: showMute ?? this.showMute,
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
