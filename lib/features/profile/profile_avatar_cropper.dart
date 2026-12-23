import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../design/tokens.dart';
import 'avatar_media.dart';

/// 打开头像裁切对话框。只有用户点「确认」才返回编码好的 256px 方形 JPEG；
/// 取消、点遮罩或系统返回键都返回 null，不产生也不保存任何字节。
Future<Uint8List?> showAvatarCropDialog(
  BuildContext context, {
  required AvatarCropSource source,
}) {
  return showDialog<Uint8List>(
    context: context,
    builder: (BuildContext dialogContext) {
      return Dialog(
        key: const Key('profile.avatarCropDialog'),
        backgroundColor: dialogContext.palette.surface,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(
          horizontal: AppSpace.lg,
          vertical: AppSpace.lg,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: AvatarCropDialog(source: source),
        ),
      );
    },
  );
}

/// 本地头像裁切器：方形工作区 + 圆形实时取景框与右上角小圆预览。
///
/// - 用 Flutter 自带的 [InteractiveViewer] 实现单指/鼠标拖拽平移、双指/
///   触控板/滚轮缩放；另外提供不依赖手势的放大、缩小、重置按钮与滑杆，
///   方便大字号、键盘和读屏用户操作；
/// - 图像不经过平台通道也不上传：确认时仅用已摆正的工作图按当前变换裁出
///   256px 方形 JPEG，兼容 Web、Android 与 Windows。
class AvatarCropDialog extends StatefulWidget {
  const AvatarCropDialog({super.key, required this.source});

  final AvatarCropSource source;

  @override
  State<AvatarCropDialog> createState() => _AvatarCropDialogState();
}

class _AvatarCropDialogState extends State<AvatarCropDialog> {
  late final TransformationController _controller;
  double _side = 0;
  double _childWidth = 0;
  double _childHeight = 0;
  double _zoom = 1;

  @override
  void initState() {
    super.initState();
    _controller = TransformationController();
    _controller.addListener(_onTransformChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final double side = _viewportSideOf(context);
    if (_side <= 0 || (_side - side).abs() > 0.5) {
      _side = side;
      _configureForSide();
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onTransformChanged);
    _controller.dispose();
    super.dispose();
  }

  /// 在给定屏幕里为方形取景框选一个能完整容纳整个对话框的边长：
  /// 宽度不超过 320，窄屏时自动收缩，矮屏时为标题、滑杆和底部按钮留空间。
  static double _viewportSideOf(BuildContext context) {
    final Size screen = MediaQuery.sizeOf(context);
    const double dialogInset = AppSpace.lg;
    final double dialogWidth =
        math.min(420.0, math.max(0.0, screen.width - dialogInset * 2));
    final double contentWidth = dialogWidth - AppSpace.xl * 2;
    final double heightBudget = screen.height - 300.0;
    return math.max(
      140.0,
      math.min(320.0, math.min(contentWidth, heightBudget)),
    );
  }

  void _configureForSide() {
    final double w = widget.source.width.toDouble();
    final double h = widget.source.height.toDouble();
    final double aspect = w / h;
    _childWidth = aspect >= 1 ? _side * aspect : _side;
    _childHeight = aspect >= 1 ? _side : _side / aspect;
    _zoom = 1;
    _controller.value = _initialTransform();
  }

  Matrix4 _initialTransform() {
    return Matrix4.identity()
      ..translate((_side - _childWidth) / 2, (_side - _childHeight) / 2);
  }

  void _onTransformChanged() {
    final double next = _controller.value
        .getMaxScaleOnAxis()
        .clamp(1.0, kAvatarCropMaxZoom)
        .toDouble();
    if ((next - _zoom).abs() > 0.002 && mounted) {
      setState(() => _zoom = next);
    }
  }

  void _resetCrop() {
    _controller.value = _initialTransform();
  }

  /// 以视口中心为焦点缩放到 [target]；并夹紧平移量，保证图片始终盖满视口，
  /// 不会露出取景框底色。
  void _setZoom(double target) {
    if (_side <= 0) {
      return;
    }
    final Matrix4 current = _controller.value;
    final double scale = math.max(current.getMaxScaleOnAxis(), 0.0001);
    final double tx = current.storage[12];
    final double ty = current.storage[13];
    final double nextScale = target.clamp(1.0, kAvatarCropMaxZoom).toDouble();
    final double ratio = nextScale / scale;
    final double center = _side / 2;
    double nextTx = center - (center - tx) * ratio;
    double nextTy = center - (center - ty) * ratio;
    final double minTx = _side - nextScale * _childWidth;
    final double minTy = _side - nextScale * _childHeight;
    nextTx = nextTx.clamp(math.min(minTx, 0.0), 0.0).toDouble();
    nextTy = nextTy.clamp(math.min(minTy, 0.0), 0.0).toDouble();
    _controller.value = Matrix4.identity()
      ..translate(nextTx, nextTy)
      ..scale(nextScale);
  }

  void _confirm() {
    if (_side <= 0) {
      return;
    }
    final Matrix4 matrix = _controller.value;
    final AvatarCropRect crop = avatarCropRectForTransform(
      sourceWidth: widget.source.width,
      sourceHeight: widget.source.height,
      viewportSide: _side,
      scale: matrix.getMaxScaleOnAxis(),
      offsetX: matrix.storage[12],
      offsetY: matrix.storage[13],
    );
    try {
      final Uint8List bytes = encodeAvatarCropJpeg(
        source: widget.source,
        crop: crop,
      );
      Navigator.of(context).pop(bytes);
    } on Object catch (error) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(context.t(avatarImageErrorKey(error)))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final double side = _side;
    final Widget viewport = SizedBox(
      key: const Key('profile.avatarCropViewport'),
      width: side,
      height: side,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: ColoredBox(
          color: const Color(0xFF14181C),
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              InteractiveViewer(
                key: const Key('profile.avatarCropViewer'),
                transformationController: _controller,
                constrained: false,
                minScale: 1.0,
                maxScale: kAvatarCropMaxZoom,
                boundaryMargin: EdgeInsets.zero,
                panEnabled: true,
                scaleEnabled: true,
                child: SizedBox(
                  width: _childWidth,
                  height: _childHeight,
                  child: Image.memory(
                    widget.source.bytes,
                    fit: BoxFit.fill,
                    width: _childWidth,
                    height: _childHeight,
                    gaplessPlayback: true,
                    filterQuality: FilterQuality.high,
                    excludeFromSemantics: true,
                  ),
                ),
              ),
              IgnorePointer(
                child: CustomPaint(
                  key: const Key('profile.avatarCropMask'),
                  painter: _AvatarCropMaskPainter(
                    scrim:
                        Colors.black.withValues(alpha: p.isDark ? 0.46 : 0.52),
                    ring: Colors.white.withValues(alpha: 0.94),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.all(AppSpace.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      context.t('profile.avatarCropTitle'),
                      style: context.tt.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.t('profile.avatarCropHint'),
                      style: context.tt.bodySmall?.copyWith(
                        color: p.inkSecondary,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.md),
              _AvatarCropLivePreview(
                key: const Key('profile.avatarCropPreview'),
                source: widget.source,
                controller: _controller,
                viewportSide: side,
                childWidth: _childWidth,
                childHeight: _childHeight,
                diameter: 56,
              ),
            ],
          ),
          const SizedBox(height: AppSpace.lg),
          Center(
            child: Semantics(
              image: true,
              label: context.t('profile.avatarCropViewportLabel'),
              child: viewport,
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          Row(
            children: <Widget>[
              IconButton(
                key: const Key('profile.avatarCropZoomOut'),
                tooltip: context.t('profile.avatarCropZoomOut'),
                onPressed: _zoom <= 1.001 ? null : () => _setZoom(_zoom - 0.25),
                icon: const Icon(Icons.remove_circle_outline_rounded, size: 20),
                color: p.inkSecondary,
                disabledColor: fade(p.inkMuted, 0.45),
                padding: EdgeInsets.zero,
                constraints:
                    const BoxConstraints.tightFor(width: 44, height: 44),
              ),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 3.5,
                    activeTrackColor: p.primary,
                    inactiveTrackColor: fade(p.ink, p.isDark ? 0.22 : 0.14),
                    thumbColor: p.primary,
                    overlayColor: fade(p.primary, 0.14),
                    overlayShape: const RoundSliderOverlayShape(
                      overlayRadius: 16,
                    ),
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 8,
                    ),
                  ),
                  child: Slider(
                    key: const Key('profile.avatarCropZoomSlider'),
                    value: _zoom.clamp(1.0, kAvatarCropMaxZoom).toDouble(),
                    min: 1.0,
                    max: kAvatarCropMaxZoom,
                    divisions: 12,
                    label: '${(_zoom * 100).round()}%',
                    semanticFormatterCallback: (double value) => context.tn(
                      'profile.avatarCropZoomValue',
                      <String, String>{
                        'n': '${(value * 100).round()}',
                      },
                    ),
                    onChanged: _setZoom,
                  ),
                ),
              ),
              IconButton(
                key: const Key('profile.avatarCropZoomIn'),
                tooltip: context.t('profile.avatarCropZoomIn'),
                onPressed: _zoom >= kAvatarCropMaxZoom - 0.001
                    ? null
                    : () => _setZoom(_zoom + 0.25),
                icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
                color: p.inkSecondary,
                disabledColor: fade(p.inkMuted, 0.45),
                padding: EdgeInsets.zero,
                constraints:
                    const BoxConstraints.tightFor(width: 44, height: 44),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          Row(
            children: <Widget>[
              IconButton(
                key: const Key('profile.avatarCropReset'),
                tooltip: context.t('profile.avatarCropReset'),
                onPressed: _resetCrop,
                icon: const Icon(Icons.restart_alt_rounded, size: 21),
                color: p.inkSecondary,
                padding: EdgeInsets.zero,
                constraints:
                    const BoxConstraints.tightFor(width: 44, height: 44),
              ),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: OutlinedButton(
                  key: const Key('profile.avatarCropCancel'),
                  onPressed: () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 46),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.md,
                    ),
                    foregroundColor: p.inkSecondary,
                    side: BorderSide(color: p.line),
                  ),
                  child: Text(
                    context.t('common.cancel'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: FilledButton(
                  key: const Key('profile.avatarCropConfirm'),
                  onPressed: _confirm,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 46),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.md,
                    ),
                    backgroundColor: p.primary,
                    foregroundColor: p.onPrimary,
                  ),
                  child: Text(
                    context.t('common.confirm'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 顶部 56px 小圆预览：实时镜像主工作区的同一份变换，便于确认圆形头像观感。
class _AvatarCropLivePreview extends StatelessWidget {
  const _AvatarCropLivePreview({
    super.key,
    required this.source,
    required this.controller,
    required this.viewportSide,
    required this.childWidth,
    required this.childHeight,
    required this.diameter,
  });

  final AvatarCropSource source;
  final TransformationController controller;
  final double viewportSide;
  final double childWidth;
  final double childHeight;
  final double diameter;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final double factor = viewportSide <= 0 ? 0 : diameter / viewportSide;
    return Semantics(
      image: true,
      label: context.t('profile.avatarCropLivePreview'),
      child: Container(
        width: diameter,
        height: diameter,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: p.primary, width: 2),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: fade(p.primary, p.isDark ? 0.30 : 0.20),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: ClipOval(
          child: ColoredBox(
            color: const Color(0xFF14181C),
            child: AnimatedBuilder(
              animation: controller,
              builder: (BuildContext context, Widget? _) {
                final Matrix4 matrix = controller.value;
                final double scale = matrix.getMaxScaleOnAxis();
                final double tx = matrix.storage[12] * factor;
                final double ty = matrix.storage[13] * factor;
                return ClipRect(
                  child: Transform(
                    alignment: Alignment.topLeft,
                    transform: Matrix4.identity()
                      ..translate(tx, ty)
                      ..scale(scale),
                    child: SizedBox(
                      width: childWidth * factor,
                      height: childHeight * factor,
                      child: Image.memory(
                        source.bytes,
                        fit: BoxFit.fill,
                        width: childWidth * factor,
                        height: childHeight * factor,
                        gaplessPlayback: true,
                        filterQuality: FilterQuality.low,
                        excludeFromSemantics: true,
                      ),
                    ),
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

/// 取景遮罩：圆外压暗、圆边描一圈亮线，让用户一眼看到最终圆形头像范围。
class _AvatarCropMaskPainter extends CustomPainter {
  const _AvatarCropMaskPainter({required this.scrim, required this.ring});

  final Color scrim;
  final Color ring;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = size.center(Offset.zero);
    final double radius = math.max(0.0, size.shortestSide / 2 - 1.75);
    final Rect oval = Rect.fromCircle(center: center, radius: radius);
    final Path mask = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addOval(oval);
    canvas.drawPath(mask, Paint()..color = scrim);
    canvas.drawOval(
      oval,
      Paint()
        ..color = ring
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
  }

  @override
  bool shouldRepaint(covariant _AvatarCropMaskPainter oldDelegate) {
    return oldDelegate.scrim != scrim || oldDelegate.ring != ring;
  }
}
