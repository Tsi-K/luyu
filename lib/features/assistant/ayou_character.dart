import 'package:flutter/material.dart';

import '../../core/app_language.dart';
import '../../design/tokens.dart';
import 'ayou_character_models.dart';
import 'ayou_character_painter.dart';

/// 阿游人形卡通角色。
///
/// 完全由矢量 [CustomPainter] 绘制，不依赖外部图片、字体图标或第三方包。
/// 默认只在造型/动作变化时播放有限次动作循环（避免常驻动画抢注意力，也让
/// 页面与测试可以自然静止）；画册或展示场景可显式设置 [loop] 持续循环。
/// 系统开启「减少动态效果」时自动退回静态代表帧。
class AyouCharacter extends StatefulWidget {
  const AyouCharacter({
    super.key,
    required this.state,
    this.size = 108,
    this.animate = true,
    this.loop = false,
    this.showTimeCharm = true,
  });

  final AyouCharacterState state;

  /// 角色高度（逻辑像素）；宽度固定为高度的 0.8，保持 120 × 150 画布比例。
  final double size;
  final bool animate;
  final bool loop;
  final bool showTimeCharm;

  @override
  State<AyouCharacter> createState() => _AyouCharacterState();
}

class _AyouCharacterState extends State<AyouCharacter>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _initialized = false;
  bool _lastEnabled = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _cycleDuration(widget.state.pose),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool enabled = _motionEnabled;
    if (!_initialized || enabled != _lastEnabled) {
      _initialized = true;
      _lastEnabled = enabled;
      _syncMotion(enabled, restart: true);
    }
  }

  @override
  void didUpdateWidget(covariant AyouCharacter oldWidget) {
    super.didUpdateWidget(oldWidget);
    final bool changed = oldWidget.state.pose != widget.state.pose ||
        oldWidget.animate != widget.animate ||
        oldWidget.loop != widget.loop;
    if (changed) {
      _syncMotion(_motionEnabled, restart: true);
    }
  }

  bool get _motionEnabled {
    final bool reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ??
        WidgetsBinding.instance.platformDispatcher.accessibilityFeatures
            .disableAnimations;
    return widget.animate &&
        !reduceMotion &&
        TickerMode.of(context) &&
        widget.size > 0;
  }

  Duration _cycleDuration(AyouCharacterPose pose) {
    switch (pose) {
      case AyouCharacterPose.idle:
        return const Duration(milliseconds: 3000);
      case AyouCharacterPose.greeting:
        return const Duration(milliseconds: 760);
      case AyouCharacterPose.explaining:
        return const Duration(milliseconds: 1100);
      case AyouCharacterPose.happy:
        return const Duration(milliseconds: 680);
      case AyouCharacterPose.listening:
        return const Duration(milliseconds: 950);
      case AyouCharacterPose.thinking:
        return const Duration(milliseconds: 1100);
      case AyouCharacterPose.reminding:
        return const Duration(milliseconds: 820);
      case AyouCharacterPose.sleepy:
        return const Duration(milliseconds: 2600);
    }
  }

  int _cycles(AyouCharacterPose pose) {
    if (widget.loop) {
      return 1;
    }
    switch (pose) {
      case AyouCharacterPose.idle:
      case AyouCharacterPose.sleepy:
        return 1;
      default:
        return 2;
    }
  }

  void _syncMotion(bool enabled, {required bool restart}) {
    if (!enabled) {
      _controller.stop();
      _controller.value = 0;
      return;
    }
    final Duration cycle = _cycleDuration(widget.state.pose);
    if (widget.loop) {
      _controller.duration = cycle;
      if (restart || !_controller.isAnimating) {
        _controller.repeat();
      }
      return;
    }
    _controller.duration = cycle * _cycles(widget.state.pose);
    if (restart || !_controller.isAnimating) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.size <= 0) {
      return const SizedBox.shrink();
    }
    final bool animateNow = _motionEnabled;
    final int cycles = _cycles(widget.state.pose);
    return Semantics(
      container: true,
      image: true,
      label: ayouCharacterStateSemantics(widget.state),
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: SizedBox(
            width: widget.size * 0.8,
            height: widget.size,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (BuildContext context, Widget? _) {
                final double phase =
                    animateNow ? ((_controller.value * cycles) % 1.0) : 0.0;
                return AnimatedSwitcher(
                  duration: animateNow
                      ? const Duration(milliseconds: 240)
                      : Duration.zero,
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (Widget child, Animation<double> anim) {
                    return FadeTransition(
                      opacity: anim,
                      child: ScaleTransition(
                        alignment: Alignment.bottomCenter,
                        scale:
                            Tween<double>(begin: 0.94, end: 1.0).animate(anim),
                        child: child,
                      ),
                    );
                  },
                  child: CustomPaint(
                    key: ValueKey<String>(
                      '${widget.state.look.name}:${widget.state.pose.name}',
                    ),
                    painter: AyouCharacterPainter(
                      look: widget.state.look,
                      pose: widget.state.pose,
                      period: widget.state.period,
                      phase: phase,
                      longStudy: widget.state.longStudy,
                      showTimeCharm: widget.showTimeCharm,
                    ),
                    child: const SizedBox.expand(),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// 给时间挂饰选一个语义一致的 Material 图标（面板提示条使用）。
IconData ayouTimeReminderIcon(AyouTimeReminderKind kind) {
  switch (kind) {
    case AyouTimeReminderKind.morning:
      return Icons.wb_sunny_rounded;
    case AyouTimeReminderKind.noon:
      return Icons.lunch_dining_rounded;
    case AyouTimeReminderKind.afternoon:
      return Icons.local_cafe_rounded;
    case AyouTimeReminderKind.evening:
      return Icons.wb_twilight_rounded;
    case AyouTimeReminderKind.night:
      return Icons.bedtime_rounded;
    case AyouTimeReminderKind.longStudy:
      return Icons.hourglass_bottom_rounded;
  }
}

/// 面板与欢迎区共用的小便笺：显示当前时段提醒，可来自控制器或外部注入。
class AyouTimeReminderPill extends StatelessWidget {
  const AyouTimeReminderPill({
    super.key,
    required this.state,
    this.compact = false,
    this.maxWidth = 380,
  });

  final AyouCharacterState state;
  final bool compact;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: p.primarySoft,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(
            color: fade(p.primary, p.isDark ? 0.32 : 0.2),
            width: AppStroke.hair,
          ),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? AppSpace.sm : AppSpace.md,
            vertical: compact ? 5 : AppSpace.xs + 1,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                ayouTimeReminderIcon(state.reminderKind),
                size: compact ? 15 : 17,
                color: p.primary,
              ),
              const SizedBox(width: AppSpace.sm),
              Flexible(
                child: Text(
                  state.reminderText,
                  key: const ValueKey<String>('ayou.timeReminder.text'),
                  style:
                      (compact ? context.tt.labelSmall : context.tt.bodySmall)
                          ?.copyWith(
                    color: p.ink,
                    height: compact ? 1.4 : 1.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 给语义标签、日志与画册用的完整角色说明。
String ayouCharacterStateSemantics(AyouCharacterState state) {
  final AppLanguage language = state.language;
  return '${state.lookInfo.name(language)} · '
      '${ayouCharacterPoseLabel(state.pose, language)} · '
      '${state.reminderText}';
}
