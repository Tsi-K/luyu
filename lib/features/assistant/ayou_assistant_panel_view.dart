import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/app_language.dart';
import '../../core/app_scope.dart';
import '../../design/tokens.dart';
import '../handover/ayou_companion.dart' show AyouMascot, AyouMood;
import 'ayou_ai_service.dart';
import 'ayou_assistant_models.dart';
import 'ayou_character.dart';
import 'ayou_character_models.dart';

String _panelText(BuildContext context, String zh, String en, String ms) {
  switch (context.language) {
    case AppLanguage.zh:
      return zh;
    case AppLanguage.en:
      return en;
    case AppLanguage.ms:
      return ms;
  }
}

/// 阿游助手聊天面板的纯展示层。
///
/// 不持有模型、不发送请求、不持久化：所有状态来自 [AyouAssistantUiState]，
/// 所有动作只上报回调。面板本身管理输入框、焦点与滚动位置。
///
/// 布局约束：父级需要给出有界的宽高（建议宽度不超过 560，高度不超过屏幕
/// 可用高度减 24）。视觉上是完整的暖纸圆角面板，由全局宿主决定贴底、
/// 居中或悬浮。
///
/// 状态诚实性：本机模型未下载 / 加载中 / 出错时，规则提示仍然可以回答
/// 今日任务、下一步和答题提示，所以输入框保持可用；每条助手消息的气泡
/// 上方明确标出「规则提示」或「本机模型」。
class AyouAssistantPanelView extends StatefulWidget {
  const AyouAssistantPanelView({
    super.key,
    required this.state,
    required this.onSend,
    required this.onSuggestion,
    required this.onClear,
    required this.onClose,
    required this.onToggleMute,
    required this.onModelDownload,
    required this.onRetry,
  });

  final AyouAssistantUiState state;
  final ValueChanged<String> onSend;
  final ValueChanged<String> onSuggestion;
  final VoidCallback onClear;
  final VoidCallback onClose;
  final VoidCallback onToggleMute;
  final VoidCallback onModelDownload;
  final VoidCallback onRetry;

  @override
  State<AyouAssistantPanelView> createState() => _AyouAssistantPanelViewState();
}

class _AyouAssistantPanelViewState extends State<AyouAssistantPanelView> {
  final TextEditingController _input = TextEditingController();
  final FocusNode _focus = FocusNode();
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scheduleScrollToBottom();
  }

  @override
  void didUpdateWidget(covariant AyouAssistantPanelView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final bool grew =
        widget.state.messages.length != oldWidget.state.messages.length ||
            widget.state.isSending != oldWidget.state.isSending ||
            (widget.state.errorText?.trim() ?? '') !=
                (oldWidget.state.errorText?.trim() ?? '');
    if (grew) {
      _scheduleScrollToBottom();
    }
  }

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scheduleScrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) {
        return;
      }
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  void _submit(String raw) {
    final String text = raw.trim();
    if (text.isEmpty || widget.state.isSending) {
      return;
    }
    _input.clear();
    widget.onSend(text);
  }

  void _submitInput() => _submit(_input.text);

  void _pickSuggestion(String suggestion) {
    if (widget.state.isSending) {
      return;
    }
    _input.clear();
    widget.onSuggestion(suggestion);
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AyouAssistantUiState state = widget.state;
    return DecoratedBox(
      key: const ValueKey<String>('ayou.panel'),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        boxShadow: AppShadow.of(context, level: 2),
      ),
      child: Material(
        color: p.surfaceRaised,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          side: BorderSide(color: p.line, width: AppStroke.hair),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: <Widget>[
            _buildHeader(context),
            Expanded(child: _buildBody(context)),
            if (!state.isSending) _buildQuickPlays(context),
            if (state.suggestions.isNotEmpty && !state.isSending)
              _buildSuggestions(context, state.suggestions),
            _buildComposer(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final AppPalette p = context.palette;
    final AyouAssistantUiState state = widget.state;
    final Color tint = Color.lerp(
      p.surfaceRaised,
      p.primarySoft,
      p.isDark ? 0.26 : 0.42,
    )!;
    final Color dotColor;
    switch (state.modelState) {
      case AyouAiModelState.ready:
        dotColor = p.success;
        break;
      case AyouAiModelState.loading:
        dotColor = p.warning;
        break;
      case AyouAiModelState.notDownloaded:
        dotColor = p.warning;
        break;
      case AyouAiModelState.error:
        dotColor = p.danger;
        break;
    }
    final AyouMood mood;
    switch (state.modelState) {
      case AyouAiModelState.ready:
        mood = AyouMood.happy;
        break;
      case AyouAiModelState.loading:
      case AyouAiModelState.error:
        mood = AyouMood.thinking;
        break;
      case AyouAiModelState.notDownloaded:
        mood = AyouMood.idle;
        break;
    }
    final String muteTooltip = state.muted
        ? _panelText(
            context,
            '恢复气泡提醒',
            'Turn bubble reminders back on',
            'Hidupkan semula peringatan gelembung',
          )
        : _panelText(
            context,
            '先静音气泡提醒',
            'Mute bubble reminders',
            'Senyapkan peringatan gelembung',
          );
    final Widget avatar = state.character == null
        ? AyouMascot(size: 46, mood: mood)
        : AyouCharacter(
            key: const ValueKey<String>('ayou.panel.character'),
            state: state.character!,
            size: 56,
          );
    return Container(
      decoration: BoxDecoration(
        color: tint,
        border: Border(
          bottom: BorderSide(color: p.lineSoft, width: AppStroke.hair),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(
        AppSpace.xl,
        AppSpace.md,
        AppSpace.sm,
        AppSpace.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              avatar,
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      _panelText(context, '问阿游', 'Ask Ayou', 'Tanya Ayou'),
                      style: context.tt.titleLarge?.copyWith(
                        color: p.ink,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                  ),
                ),
              ),
              _PanelIconButton(
                key: const ValueKey<String>('ayou.panel.mute'),
                icon: state.muted
                    ? Icons.notifications_off_rounded
                    : Icons.notifications_active_outlined,
                tooltip: muteTooltip,
                selected: state.muted,
                onTap: widget.onToggleMute,
              ),
              _PanelIconButton(
                key: const ValueKey<String>('ayou.panel.clear'),
                icon: Icons.delete_sweep_outlined,
                tooltip: _panelText(
                  context,
                  '清空对话',
                  'Clear conversation',
                  'Kosongkan perbualan',
                ),
                mutedIcon: state.messages.isEmpty,
                onTap: widget.onClear,
              ),
              _PanelIconButton(
                key: const ValueKey<String>('ayou.panel.close'),
                icon: Icons.close_rounded,
                tooltip: _panelText(
                  context,
                  '收起阿游',
                  'Close Ayou',
                  'Tutup Ayou',
                ),
                onTap: widget.onClose,
              ),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          Padding(
            padding: const EdgeInsets.only(right: AppSpace.sm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: dotColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                Expanded(
                  child: Text(
                    state.modelStatusText,
                    key: const ValueKey<String>('ayou.model.status'),
                    style: context.tt.bodySmall?.copyWith(
                      color: p.inkSecondary,
                      height: 1.45,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (state.muted)
            Padding(
              padding: const EdgeInsets.only(
                top: AppSpace.sm,
                right: AppSpace.sm,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.notifications_off_outlined,
                      size: 15,
                      color: p.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpace.sm),
                  Expanded(
                    child: Text(
                      _panelText(
                        context,
                        '气泡提醒已静音，点上面的铃铛可以恢复。',
                        'Bubble reminders are muted. Tap the bell above to turn them back on.',
                        'Peringatan gelembung disenyapkan. Ketik loceng di atas untuk menghidupkannya semula.',
                      ),
                      style: context.tt.bodySmall?.copyWith(
                        color: p.inkSecondary,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final AyouAssistantUiState state = widget.state;
    final bool hasConversation = state.messages.isNotEmpty || state.isSending;
    final bool hasError =
        state.errorText != null && state.errorText!.trim().isNotEmpty;
    if (!hasConversation) {
      return _WelcomeView(
        state: state,
        onModelDownload: widget.onModelDownload,
        onRetry: widget.onRetry,
        errorBanner:
            hasError ? _buildErrorBanner(context, state.errorText!) : null,
      );
    }
    final bool showNotice = state.modelState != AyouAiModelState.ready;
    final int noticeCount = showNotice ? 1 : 0;
    final int typingCount = state.isSending ? 1 : 0;
    final int errorCount = hasError ? 1 : 0;
    final int messageEnd = noticeCount + state.messages.length;
    final int itemCount = messageEnd + errorCount + typingCount;
    return ListView.builder(
      key: const ValueKey<String>('ayou.messages'),
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(
        AppSpace.lg,
        AppSpace.md,
        AppSpace.lg,
        AppSpace.md,
      ),
      itemCount: itemCount,
      itemBuilder: (BuildContext context, int index) {
        if (showNotice && index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.lg),
            child: _ModelNoticeCard(
              state: state,
              onModelDownload: widget.onModelDownload,
              onRetry: widget.onRetry,
            ),
          );
        }
        final int msgIndex = index - noticeCount;
        if (msgIndex < state.messages.length) {
          final AyouChatMessage message = state.messages[msgIndex];
          final AyouChatMessage? previous =
              msgIndex > 0 ? state.messages[msgIndex - 1] : null;
          final bool grouped = previous != null &&
              previous.role == AyouChatRole.assistant &&
              message.role == AyouChatRole.assistant &&
              previous.fromModel == message.fromModel &&
              previous.isPractice == message.isPractice &&
              previous.isError == message.isError;
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.md),
            child: _AyouMessageTile(
              message: message,
              showAvatar: !grouped,
              showMeta: !grouped,
              character: state.character,
            ),
          );
        }
        if (hasError && index == messageEnd) {
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.md),
            child: _buildErrorBanner(context, state.errorText!),
          );
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpace.md),
          child: _AyouTypingTile(
            key: const ValueKey<String>('ayou.sending'),
            character: state.character,
          ),
        );
      },
    );
  }

  Widget _buildErrorBanner(BuildContext context, String text) {
    final AppPalette p = context.palette;
    return Container(
      key: const ValueKey<String>('ayou.error'),
      padding: const EdgeInsets.all(AppSpace.md),
      decoration: BoxDecoration(
        color: fade(p.danger, 0.08),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: fade(p.danger, 0.26),
          width: AppStroke.hair,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Icon(Icons.error_outline_rounded, size: 18, color: p.danger),
          const SizedBox(width: AppSpace.sm),
          Expanded(
            child: Text(
              text,
              style: context.tt.bodySmall?.copyWith(
                color: p.ink,
                height: 1.55,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: AppSpace.sm),
          Flexible(
            child: _PanelActionButton(
              key: const ValueKey<String>('ayou.retry'),
              icon: Icons.refresh_rounded,
              label: _panelText(context, '再试一次', 'Try again', 'Cuba lagi'),
              filled: false,
              dense: true,
              onTap: widget.onRetry,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestions(BuildContext context, List<String> suggestions) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.sm),
      child: SizedBox(
        height: 44,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.xl),
          itemCount: suggestions.length,
          separatorBuilder: (BuildContext context, int index) =>
              const SizedBox(width: AppSpace.sm),
          itemBuilder: (BuildContext context, int index) {
            final String suggestion = suggestions[index];
            return _SuggestionChip(
              key: ValueKey<String>('ayou.suggestion.$index'),
              label: suggestion,
              onTap: () => _pickSuggestion(suggestion),
            );
          },
        ),
      ),
    );
  }

  /// 互动玩法单独成一行，固定在建议问题上方，让「考考我」「情景陪练」
  /// 等入口不用横向滑动也能看见；发送时与建议问题一起收起。
  Widget _buildQuickPlays(BuildContext context) {
    final List<AyouQuickPlay> plays = ayouQuickPlays(context.language);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.xs),
      child: SizedBox(
        height: 44,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.xl),
          itemCount: plays.length,
          separatorBuilder: (BuildContext context, int index) =>
              const SizedBox(width: AppSpace.sm),
          itemBuilder: (BuildContext context, int index) {
            final AyouQuickPlay play = plays[index];
            return _SuggestionChip(
              key: ValueKey<String>('ayou.quick.$index'),
              label: play.label,
              icon: _quickPlayIcon(play.id),
              highlighted: true,
              onTap: () => _pickSuggestion(play.label),
            );
          },
        ),
      ),
    );
  }

  Widget _buildComposer(BuildContext context) {
    final AppPalette p = context.palette;
    final BorderRadius radius = BorderRadius.circular(AppRadius.lg);
    const EdgeInsets contentPadding = EdgeInsets.symmetric(
      horizontal: AppSpace.lg,
      vertical: AppSpace.md,
    );
    OutlineInputBorder outline(Color color, double width) => OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: color, width: width),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.lg,
        0,
        AppSpace.lg,
        AppSpace.lg,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          Expanded(
            child: TextField(
              key: const ValueKey<String>('ayou.input'),
              controller: _input,
              focusNode: _focus,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _submitInput(),
              style: context.tt.bodyMedium?.copyWith(
                color: p.ink,
                height: 1.42,
              ),
              cursorColor: p.primary,
              decoration: InputDecoration(
                hintText: _panelText(
                  context,
                  '问阿游：今天练什么？',
                  'Ask Ayou about today…',
                  'Tanya Ayou tentang hari ini…',
                ),
                hintStyle: context.tt.bodyMedium?.copyWith(
                  color: p.inkMuted,
                  height: 1.42,
                ),
                hintMaxLines: 1,
                filled: true,
                fillColor: p.surfaceMuted,
                isDense: true,
                contentPadding: contentPadding,
                border: outline(p.line, AppStroke.hair),
                enabledBorder: outline(p.line, AppStroke.hair),
                focusedBorder: outline(p.primary, AppStroke.thick),
                disabledBorder: outline(p.lineSoft, AppStroke.hair),
              ),
            ),
          ),
          const SizedBox(width: AppSpace.sm),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _input,
            builder: (
              BuildContext context,
              TextEditingValue value,
              Widget? child,
            ) {
              final bool sending = widget.state.isSending;
              final bool canSend = !sending && value.text.trim().isNotEmpty;
              return _AyouSendButton(
                key: const ValueKey<String>('ayou.send'),
                enabled: canSend,
                sending: sending,
                onTap: canSend ? _submitInput : null,
              );
            },
          ),
        ],
      ),
    );
  }
}

class _PanelIconButton extends StatelessWidget {
  const _PanelIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.selected = false,
    this.mutedIcon = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool selected;
  final bool mutedIcon;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return IconButton(
      onPressed: onTap,
      tooltip: tooltip,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(
        minWidth: 44,
        minHeight: 44,
        maxWidth: 44,
        maxHeight: 44,
      ),
      style: IconButton.styleFrom(
        backgroundColor: selected ? p.primarySoft : Colors.transparent,
        shape: const CircleBorder(),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      icon: Icon(
        icon,
        size: 20,
        color: selected
            ? p.primary
            : mutedIcon
                ? p.inkMuted
                : p.inkSecondary,
      ),
    );
  }
}

class _PanelActionButton extends StatelessWidget {
  const _PanelActionButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.filled = true,
    this.dense = false,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool filled;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool enabled = onTap != null;
    final Color bg = !enabled
        ? fade(p.inkMuted, p.isDark ? 0.22 : 0.16)
        : filled
            ? p.primary
            : p.primarySoft;
    final Color fg = !enabled
        ? p.inkMuted
        : filled
            ? p.onPrimary
            : p.primary;
    final BorderRadius radius = BorderRadius.circular(AppRadius.pill);
    final Widget content = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        if (icon != null) ...<Widget>[
          Icon(icon, size: dense ? 16 : 17, color: fg),
          const SizedBox(width: AppSpace.xs),
        ],
        Flexible(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: context.tt.labelMedium?.copyWith(
              color: fg,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
            ),
          ),
        ),
      ],
    );
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: Material(
        color: bg,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          splashColor: fade(fg, 0.10),
          highlightColor: fade(fg, 0.06),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: dense ? AppSpace.md : AppSpace.lg,
              ),
              child: Center(widthFactor: 1, child: content),
            ),
          ),
        ),
      ),
    );
  }
}

class _AyouSendButton extends StatelessWidget {
  const _AyouSendButton({
    super.key,
    required this.enabled,
    required this.sending,
    required this.onTap,
  });

  final bool enabled;
  final bool sending;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color bg =
        enabled ? p.primary : fade(p.inkMuted, p.isDark ? 0.24 : 0.16);
    final Color fg = enabled ? p.onPrimary : p.inkMuted;
    final BorderRadius radius = BorderRadius.circular(AppRadius.pill);
    final String label = sending
        ? _panelText(
            context,
            '阿游正在回复',
            'Ayou is replying',
            'Ayou sedang membalas',
          )
        : _panelText(context, '发送', 'Send', 'Hantar');
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: Material(
        color: bg,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          splashColor: fade(fg, 0.10),
          highlightColor: fade(fg, 0.06),
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(
              sending ? Icons.more_horiz_rounded : Icons.arrow_upward_rounded,
              size: 21,
              color: fg,
            ),
          ),
        ),
      ),
    );
  }
}

class _WelcomeView extends StatelessWidget {
  const _WelcomeView({
    required this.state,
    required this.onModelDownload,
    required this.onRetry,
    this.errorBanner,
  });

  final AyouAssistantUiState state;
  final VoidCallback onModelDownload;
  final VoidCallback onRetry;
  final Widget? errorBanner;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool ready = state.modelState == AyouAiModelState.ready;
    final AyouMood mood;
    switch (state.modelState) {
      case AyouAiModelState.ready:
        mood = AyouMood.happy;
        break;
      case AyouAiModelState.loading:
      case AyouAiModelState.error:
        mood = AyouMood.thinking;
        break;
      case AyouAiModelState.notDownloaded:
        mood = AyouMood.idle;
        break;
    }
    final String title = _panelText(
      context,
      '今天，想从哪一句开始？',
      'Where shall we start today?',
      'Hari ini, kita mula dari mana?',
    );
    final String body = ready
        ? _panelText(
            context,
            '问我今天练什么、下一步去哪，或者直接输入一个中文问题。',
            'Ask what to practise today, where to go next, or type a question in your own words.',
            'Tanya apa yang perlu dilatih hari ini, ke mana seterusnya, atau taip soalan anda sendiri.',
          )
        : _panelText(
            context,
            '现在先用规则提示陪你：可以问今天还剩什么任务、下一步练什么，或者要一个答题提示。',
            'Ayou is using guided rule hints right now: ask what is left today, what to practise next, or for a hint.',
            'Ayou menggunakan petunjuk berasaskan peraturan buat masa ini: tanya tugasan yang tinggal, latihan seterusnya atau minta petunjuk.',
          );
    final String hint = state.suggestions.isNotEmpty
        ? _panelText(
            context,
            '点下方的建议开始，或直接输入你想问的。',
            'Tap a suggestion below, or type your question.',
            'Pilih cadangan di bawah, atau taip soalan anda.',
          )
        : _panelText(
            context,
            '直接输入你想问的，阿游来帮你。',
            'Type your question and Ayou will help.',
            'Taip soalan anda dan Ayou akan membantu.',
          );
    return SingleChildScrollView(
      key: const ValueKey<String>('ayou.welcome'),
      padding: const EdgeInsets.fromLTRB(
        AppSpace.xl,
        AppSpace.xl,
        AppSpace.xl,
        AppSpace.lg,
      ),
      child: Column(
        children: <Widget>[
          if (errorBanner != null) ...<Widget>[
            errorBanner!,
            const SizedBox(height: AppSpace.xl),
          ],
          if (!ready) ...<Widget>[
            _ModelNoticeCard(
              state: state,
              onModelDownload: onModelDownload,
              onRetry: onRetry,
            ),
            const SizedBox(height: AppSpace.xl),
          ],
          if (state.character != null)
            AyouCharacter(
              key: const ValueKey<String>('ayou.welcome.character'),
              state: state.character!,
              size: 156,
            )
          else
            AyouMascot(size: 108, mood: mood),
          if (state.character != null) ...<Widget>[
            const SizedBox(height: AppSpace.md),
            AyouTimeReminderPill(state: state.character!, maxWidth: 360),
          ],
          const SizedBox(height: AppSpace.lg),
          Text(
            title,
            textAlign: TextAlign.center,
            style: context.tt.headlineSmall?.copyWith(
              color: p.ink,
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Text(
              body,
              textAlign: TextAlign.center,
              style: context.tt.bodyMedium?.copyWith(
                color: p.inkSecondary,
                height: 1.65,
              ),
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          Text(
            hint,
            textAlign: TextAlign.center,
            style: context.tt.bodySmall?.copyWith(
              color: p.inkMuted,
              height: 1.55,
            ),
          ),
        ],
      ),
    );
  }
}

class _ModelNoticeCard extends StatelessWidget {
  const _ModelNoticeCard({
    required this.state,
    required this.onModelDownload,
    required this.onRetry,
  });

  final AyouAssistantUiState state;
  final VoidCallback onModelDownload;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color bg;
    final Color border;
    final Color iconColor;
    final IconData icon;
    final String title;
    final String fallbackDetail;
    bool running = false;
    switch (state.modelState) {
      case AyouAiModelState.notDownloaded:
        bg = p.accentSoft;
        border = fade(p.accent, 0.34);
        iconColor = p.clay;
        icon = Icons.auto_awesome_outlined;
        title = _panelText(
          context,
          '先用规则提示陪你',
          'Guided hints are ready now',
          'Petunjuk berpandu sedia digunakan',
        );
        fallbackDetail = _panelText(
          context,
          '今日任务、下一步和答题提示都能问；下载本机模型后可以探索更多开放式问题。',
          'Ask about today’s tasks, your next step or a hint. Download the on-device model to explore more open questions.',
          'Tanya tentang tugasan hari ini, langkah seterusnya atau petunjuk. Muat turun model setempat untuk soalan yang lebih terbuka.',
        );
        break;
      case AyouAiModelState.loading:
        bg = p.primarySoft;
        border = fade(p.primary, 0.24);
        iconColor = p.primary;
        icon = Icons.hourglass_top_rounded;
        running = true;
        title = _panelText(
          context,
          '阿游正在准备本机模型',
          'Getting the on-device model ready',
          'Menyediakan model setempat',
        );
        fallbackDetail = _panelText(
          context,
          '模型加载时，规则提示仍然可用，你可以先问今日任务或要一个答题提示。',
          'Guided hints still work while the model loads. Ask about today’s tasks or request a hint in the meantime.',
          'Petunjuk berpandu masih berfungsi semasa model dimuatkan. Tanya tugasan hari ini atau minta petunjuk dahulu.',
        );
        break;
      case AyouAiModelState.error:
        bg = fade(p.danger, 0.08);
        border = fade(p.danger, 0.28);
        iconColor = p.danger;
        icon = Icons.error_outline_rounded;
        title = _panelText(
          context,
          '本机模型暂时没接上',
          'The on-device model couldn’t start',
          'Model setempat tidak dapat dimulakan',
        );
        fallbackDetail = _panelText(
          context,
          '规则提示仍然可用。可以重试加载模型，或者先继续问今日任务与答题提示。',
          'Guided hints still work. Retry loading the model, or keep asking about today’s tasks and hints.',
          'Petunjuk berpandu masih berfungsi. Cuba muat semula model, atau terus bertanya tentang tugasan hari ini dan petunjuk.',
        );
        break;
      case AyouAiModelState.ready:
        return const SizedBox.shrink();
    }
    final String? detail = state.modelDetail?.trim();
    final double? progress = state.modelProgress;
    final bool showProgress =
        running || state.modelDownloading || progress != null;
    final bool showDownload = state.showDownloadEntry;
    final bool showRetry = state.modelState == AyouAiModelState.error;
    return Container(
      key: const ValueKey<String>('ayou.model.notice'),
      padding: const EdgeInsets.all(AppSpace.md),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: border, width: AppStroke.hair),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: fade(iconColor, 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 18, color: iconColor),
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: context.tt.titleSmall?.copyWith(
                        color: p.ink,
                        fontWeight: FontWeight.w600,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: AppSpace.xs),
                    Text(
                      detail != null && detail.isNotEmpty
                          ? detail
                          : fallbackDetail,
                      style: context.tt.bodySmall?.copyWith(
                        color: p.inkSecondary,
                        height: 1.58,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (showProgress)
            Padding(
              padding: const EdgeInsets.only(top: AppSpace.md),
              child: progress != null
                  ? Row(
                      children: <Widget>[
                        Expanded(
                          child: _AyouProgressBar(
                            key: const ValueKey<String>('ayou.model.progress'),
                            value: progress,
                            color: iconColor,
                          ),
                        ),
                        const SizedBox(width: AppSpace.sm),
                        Text(
                          '${(progress.clamp(0.0, 1.0) * 100).round()}%',
                          style: context.tt.labelSmall?.copyWith(
                            color: p.inkSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    )
                  : Row(
                      children: <Widget>[
                        _AyouDots(
                          key: const ValueKey<String>('ayou.model.progress'),
                          color: iconColor,
                        ),
                        const SizedBox(width: AppSpace.sm),
                        Expanded(
                          child: Text(
                            _panelText(
                              context,
                              '准备中…',
                              'Getting ready…',
                              'Sedang disediakan…',
                            ),
                            style: context.tt.labelSmall?.copyWith(
                              color: p.inkSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          if (showDownload || showRetry)
            Padding(
              padding: const EdgeInsets.only(top: AppSpace.md),
              child: Wrap(
                spacing: AppSpace.sm,
                runSpacing: AppSpace.sm,
                children: <Widget>[
                  if (showDownload)
                    _PanelActionButton(
                      key: const ValueKey<String>('ayou.model.download'),
                      icon: state.modelDownloading
                          ? Icons.hourglass_top_rounded
                          : Icons.download_rounded,
                      label: state.modelDownloading
                          ? _panelText(
                              context,
                              '下载中…',
                              'Downloading…',
                              'Memuat turun…',
                            )
                          : _panelText(
                              context,
                              '去下载模型',
                              'Download model',
                              'Muat turun model',
                            ),
                      filled: true,
                      onTap: state.modelDownloading ? null : onModelDownload,
                    ),
                  if (showRetry)
                    _PanelActionButton(
                      key: const ValueKey<String>('ayou.model.retry'),
                      icon: Icons.refresh_rounded,
                      label: _panelText(
                        context,
                        '重试加载',
                        'Retry model',
                        'Cuba muat semula',
                      ),
                      filled: !showDownload,
                      onTap: onRetry,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _AyouMessageTile extends StatelessWidget {
  const _AyouMessageTile({
    required this.message,
    required this.showAvatar,
    required this.showMeta,
    this.character,
  });

  final AyouChatMessage message;
  final bool showAvatar;
  final bool showMeta;
  final AyouCharacterState? character;

  static const double _avatarSize = 30;
  static const double _avatarGap = AppSpace.sm;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        if (message.role == AyouChatRole.user) {
          final double maxWidth = math.max(120, constraints.maxWidth * 0.84);
          return Align(
            alignment: Alignment.centerRight,
            child: ConstrainedBox(
              key: ValueKey<String>('ayou.message.${message.id}'),
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.lg,
                  vertical: AppSpace.md,
                ),
                decoration: BoxDecoration(
                  color: p.primary,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(AppRadius.lg),
                    topRight: const Radius.circular(AppRadius.lg),
                    bottomLeft: const Radius.circular(AppRadius.lg),
                    bottomRight: const Radius.circular(AppRadius.xs),
                  ),
                ),
                child: Text(
                  message.text,
                  style: context.tt.bodyMedium?.copyWith(
                    color: p.onPrimary,
                    height: 1.55,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          );
        }
        final bool isError = message.isError;
        final bool showAvatarHere = showAvatar;
        final double avatarHeight = character == null ? _avatarSize : 44;
        final double avatarWidth =
            character == null ? _avatarSize : avatarHeight * 0.8;
        final double indent = avatarWidth + _avatarGap;
        final double maxWidth = math.max(
          120,
          math.min(420, constraints.maxWidth * 0.86 - indent),
        );
        final Color bubbleBg = isError ? fade(p.danger, 0.09) : p.primarySoft;
        final Color bubbleBorder =
            isError ? fade(p.danger, 0.30) : fade(p.primary, 0.16);
        final Widget bubble = ConstrainedBox(
          key: ValueKey<String>('ayou.message.${message.id}'),
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.lg,
              vertical: AppSpace.md,
            ),
            decoration: BoxDecoration(
              color: bubbleBg,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(
                  showMeta ? AppRadius.xs : AppRadius.lg,
                ),
                topRight: const Radius.circular(AppRadius.lg),
                bottomLeft: const Radius.circular(AppRadius.lg),
                bottomRight: const Radius.circular(AppRadius.lg),
              ),
              border: Border.all(
                color: bubbleBorder,
                width: AppStroke.hair,
              ),
            ),
            child: Text(
              message.text,
              style: context.tt.bodyMedium?.copyWith(
                color: p.ink,
                height: 1.65,
              ),
            ),
          ),
        );
        final Widget meta = Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpace.sm,
          runSpacing: AppSpace.xs,
          children: <Widget>[
            Text(
              _panelText(context, '阿游', 'Ayou', 'Ayou'),
              style: context.tt.labelSmall?.copyWith(
                color: p.inkSecondary,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.3,
              ),
            ),
            if (isError)
              _SourceBadge(
                icon: Icons.error_outline_rounded,
                label: _panelText(
                  context,
                  '没答上',
                  'No reply',
                  'Tiada jawapan',
                ),
                color: p.danger,
                background: fade(p.danger, 0.10),
              )
            else if (message.isPractice)
              _SourceBadge(
                icon: Icons.school_outlined,
                label: _panelText(
                  context,
                  '互动练习',
                  'Practice activity',
                  'Latihan interaktif',
                ),
                color: p.clay,
                background: fade(p.clay, 0.12),
              )
            else if (message.fromModel)
              _SourceBadge(
                icon: Icons.auto_awesome_rounded,
                label: _panelText(
                  context,
                  '本机模型',
                  'On-device model',
                  'Model setempat',
                ),
                color: p.primary,
                background: p.primarySoft,
              )
            else
              _SourceBadge(
                icon: Icons.lightbulb_outline_rounded,
                label: _panelText(
                  context,
                  '规则提示',
                  'Guided hint',
                  'Petunjuk berpandu',
                ),
                color: p.inkSecondary,
                background: p.surfaceMuted,
              ),
          ],
        );
        final Widget column = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            if (showMeta)
              Padding(
                padding: const EdgeInsets.only(
                  left: AppSpace.xs,
                  bottom: AppSpace.xs,
                ),
                child: meta,
              ),
            bubble,
          ],
        );
        if (showAvatarHere) {
          final AyouCharacterState? portrait = character;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (portrait == null)
                AyouMascot(
                  size: _avatarSize,
                  mood: isError ? AyouMood.thinking : AyouMood.idle,
                )
              else
                AyouCharacter(
                  key: ValueKey<String>('ayou.message.avatar.${message.id}'),
                  state: portrait.copyWith(
                    pose: isError
                        ? AyouCharacterPose.listening
                        : AyouCharacterPose.explaining,
                  ),
                  size: avatarHeight,
                ),
              const SizedBox(width: _avatarGap),
              Flexible(child: column),
            ],
          );
        }
        return Padding(
          padding: EdgeInsets.only(left: indent),
          child: Align(alignment: Alignment.centerLeft, child: column),
        );
      },
    );
  }
}

class _SourceBadge extends StatelessWidget {
  const _SourceBadge({
    required this.icon,
    required this.label,
    required this.color,
    required this.background,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.sm,
        vertical: AppSpace.xxs,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 12, color: color),
          const SizedBox(width: AppSpace.xs),
          Flexible(
            child: Text(
              label,
              style: context.tt.labelSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
                height: 1.35,
                letterSpacing: 0.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AyouTypingTile extends StatelessWidget {
  const _AyouTypingTile({super.key, this.character});

  final AyouCharacterState? character;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final String label = _panelText(
      context,
      '阿游正在想…',
      'Ayou is thinking…',
      'Ayou sedang berfikir…',
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (character == null)
          const AyouMascot(size: 30, mood: AyouMood.thinking)
        else
          AyouCharacter(
            key: const ValueKey<String>('ayou.typing.character'),
            state: character!.copyWith(pose: AyouCharacterPose.thinking),
            size: 38,
          ),
        const SizedBox(width: AppSpace.sm),
        Flexible(
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.lg,
              vertical: AppSpace.md,
            ),
            decoration: BoxDecoration(
              color: p.primarySoft,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(AppRadius.xs),
                topRight: const Radius.circular(AppRadius.lg),
                bottomLeft: const Radius.circular(AppRadius.lg),
                bottomRight: const Radius.circular(AppRadius.lg),
              ),
              border: Border.all(
                color: fade(p.primary, 0.16),
                width: AppStroke.hair,
              ),
            ),
            child: Semantics(
              liveRegion: true,
              label: label,
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpace.sm,
                runSpacing: AppSpace.xs,
                children: <Widget>[
                  _AyouDots(color: p.primary),
                  Text(
                    label,
                    style: context.tt.bodySmall?.copyWith(
                      color: p.inkSecondary,
                      fontWeight: FontWeight.w500,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 三颗静止的圆点：加载态不用常驻旋转动画，减少干扰，也让界面更安静。
class _AyouDots extends StatelessWidget {
  const _AyouDots({super.key, required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _dot(0.30),
        const SizedBox(width: AppSpace.xs),
        _dot(0.62),
        const SizedBox(width: AppSpace.xs),
        _dot(1.0),
      ],
    );
  }

  Widget _dot(double opacity) {
    return Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(
        color: fade(color, opacity),
        shape: BoxShape.circle,
      ),
    );
  }
}

class _AyouProgressBar extends StatelessWidget {
  const _AyouProgressBar({super.key, required this.value, required this.color});

  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final double fraction = value.clamp(0.0, 1.0).toDouble();
    return Semantics(
      label: '${(fraction * 100).round()}%',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: SizedBox(
          height: 6,
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              return Stack(
                children: <Widget>[
                  Positioned.fill(
                    child: ColoredBox(color: fade(color, 0.16)),
                  ),
                  Container(
                    width: constraints.maxWidth * fraction,
                    color: color,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SuggestionChip extends StatelessWidget {
  const _SuggestionChip({
    super.key,
    required this.label,
    required this.onTap,
    this.icon = Icons.north_east_rounded,
    this.highlighted = false,
  });

  final String label;
  final VoidCallback onTap;
  final IconData icon;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Material(
      color: highlighted ? p.primarySoft : p.surfaceMuted,
      shape: StadiumBorder(
        side: BorderSide(
          color: highlighted ? fade(p.primary, 0.24) : p.line,
          width: AppStroke.hair,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        splashColor: fade(p.primary, 0.08),
        highlightColor: fade(p.primary, 0.04),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(icon, size: 14, color: p.primary),
                const SizedBox(width: AppSpace.sm),
                Text(
                  label,
                  style: context.tt.labelMedium?.copyWith(
                    color: p.ink,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.2,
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

IconData _quickPlayIcon(String id) {
  switch (id) {
    case 'quiz':
      return Icons.quiz_outlined;
    case 'rolePlay':
      return Icons.theater_comedy_outlined;
    case 'rephrase':
      return Icons.auto_fix_high_rounded;
    case 'cheer':
      return Icons.emoji_events_outlined;
    default:
      return Icons.chat_bubble_outline_rounded;
  }
}
