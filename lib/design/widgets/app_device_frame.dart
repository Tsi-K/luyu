import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../tokens.dart';

/// 「一台设备里的 App」外壳。
///
/// 这是一个手机应用，所以桌面浏览器上不该把界面拉成 1280 宽：视口 ≥
/// [AppLayout.frameBreakpoint] 时，整个 Navigator（页面、顶栏、底栏、弹层、
/// 对话框）都被收进一台 420 宽、圆角 28、带轻微投影的手机框，框外只留品牌
/// 底色与极淡的蜡染弧线；窄屏则原样全屏，不做任何包装。
///
/// 接在 `MaterialApp.builder` 上，因此**所有**路由与弹层天然落在框内。
class AppDeviceFrame extends StatelessWidget {
  const AppDeviceFrame({super.key, required this.child});

  /// 手机框根节点。测试用它判断「桌面端是否出现手机框」。
  static const Key frameKey = Key('luyu.device-frame');

  /// 框高上限：约 420 × 2.1，超过就上下留白，而不是把手机拉成一条。
  static const double _maxFrameHeight = 880;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final MediaQueryData media = MediaQuery.of(context);
    final AppPalette palette = AppPalette.of(context);

    // 视口够宽、且扣掉上下留白后仍像一台手机，才包壳。
    final bool framed = media.size.width >= AppLayout.frameBreakpoint &&
        media.size.height > AppLayout.frameInset * 2 + 320;
    if (!framed) {
      return child;
    }

    final double frameWidth = AppLayout.frameWidth;
    // 高度跟视口走，但封在 420 × 880（≈ 1:2.1）：1080p 屏上不至于变成一根长条。
    final double frameHeight = math.min(
      media.size.height - AppLayout.frameInset * 2,
      _maxFrameHeight,
    );
    final BorderRadius radius = BorderRadius.circular(AppLayout.frameRadius);

    // 框内就是一块 420 宽的屏幕：同步 MediaQuery，让 isWide、safeBottom、
    // 以及键盘 inset 都按手机算，页面逻辑无需感知外壳的存在。
    final MediaQueryData inner = media.copyWith(
      size: Size(frameWidth, frameHeight),
      padding: EdgeInsets.zero,
      viewPadding: EdgeInsets.zero,
      viewInsets: EdgeInsets.zero,
    );

    return ColoredBox(
      color: palette.canvas,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          DecoratedBox(decoration: BoxDecoration(color: palette.canvas)),
          // 两团极淡的品牌光：左上绿松石、右下暖砂；不铺满、不抢镜。
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(-0.62, -0.86),
                radius: 1.0,
                colors: <Color>[
                  fade(palette.primary, palette.isDark ? 0.17 : 0.11),
                  fade(palette.primary, 0),
                ],
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0.82, 0.94),
                radius: 0.9,
                colors: <Color>[
                  fade(palette.accent, palette.isDark ? 0.12 : 0.13),
                  fade(palette.accent, 0),
                ],
              ),
            ),
          ),
          IgnorePointer(
            child: CustomPaint(
              painter: _BatikWash(
                fade(palette.primary, palette.isDark ? 0.09 : 0.10),
              ),
            ),
          ),
          Center(
            child: SizedBox(
              key: frameKey,
              width: frameWidth,
              height: frameHeight,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: palette.canvas,
                  borderRadius: radius,
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: fade(
                        const Color(0xFF0B1F1C),
                        palette.isDark ? 0.55 : 0.16,
                      ),
                      blurRadius: 64,
                      spreadRadius: -8,
                      offset: const Offset(0, 28),
                    ),
                    BoxShadow(
                      color: fade(
                        const Color(0xFF0B1F1C),
                        palette.isDark ? 0.30 : 0.06,
                      ),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: radius,
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      MediaQuery(data: inner, child: child),
                      // 描边画在内容之上，避免被页面底色盖住。
                      IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: radius,
                            border: Border.all(
                              color: palette.isDark
                                  ? fade(palette.accent, 0.24)
                                  : fade(palette.line, 0.9),
                              width: AppStroke.thick,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 框外纹样：两组同心细弧，取自蜡染的圆点母题，压到几乎看不见。
class _BatikWash extends CustomPainter {
  const _BatikWash(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = AppStroke.hair
      ..color = color;

    final Offset topLeft = Offset(size.width * 0.04, size.height * 0.08);
    for (int i = 1; i <= 8; i++) {
      canvas.drawCircle(topLeft, i * 78, stroke);
    }

    final Offset bottomRight = Offset(size.width * 0.98, size.height * 0.92);
    for (int i = 1; i <= 6; i++) {
      canvas.drawCircle(bottomRight, i * 104, stroke);
    }
  }

  @override
  bool shouldRepaint(_BatikWash oldDelegate) => oldDelegate.color != color;
}
