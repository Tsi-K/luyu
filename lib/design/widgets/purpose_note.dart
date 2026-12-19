import 'package:flutter/material.dart';

import '../tokens.dart';

/// 模块用途小字：回答「这里能练什么、什么时候用得上」。
///
/// 样式刻意比正文轻：一行信息图标 + 小号低对比文字，换行后仍与正文左缘对齐；
/// 不放在卡片里抢视觉层级，也不替代标题。
class PurposeNote extends StatelessWidget {
  const PurposeNote(
    this.text, {
    super.key,
    this.icon = Icons.info_outline_rounded,
    this.color,
    this.margin = EdgeInsets.zero,
  });

  final String text;
  final IconData icon;
  final Color? color;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color ink = color ?? p.inkMuted;
    return Padding(
      padding: margin,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 14, color: ink),
          ),
          const SizedBox(width: AppSpace.sm),
          Expanded(
            child: Text(
              text,
              style: context.tt.bodySmall?.copyWith(
                color: p.inkSecondary,
                height: 1.55,
                fontSize: 12.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
