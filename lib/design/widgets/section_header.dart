import 'package:flutter/material.dart';

import '../app_density.dart';
import '../tokens.dart';

/// 区块标题：小写眉标 + 主标题 + 右侧「查看全部」。
/// 统一使用它，可以保证每个页面的节奏一致。
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.kicker,
    this.actionLabel,
    this.onAction,
    this.subtitle,
  });

  final String title;
  final String? kicker;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AppDensity density = AppDensity.of(context);
    return Padding(
      padding: EdgeInsets.only(
        bottom: density.compact ? AppSpace.sm : AppSpace.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (kicker != null)
                  Padding(
                    padding: EdgeInsets.only(
                      bottom: density.compact ? AppSpace.xs : AppSpace.sm,
                    ),
                    child:
                        Text(kicker!.toUpperCase(), style: AppType.eyebrow(p)),
                  ),
                if (p.fizz case final AppFizzTheme fizz)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: <Widget>[
                      Container(
                        width: 4,
                        height: density.compact ? 22 : 26,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(99),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: <Color>[
                              fizz.pop(0),
                              fizz.pop(1),
                              fizz.pop(2),
                              fizz.pop(3),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpace.sm + 2),
                      Expanded(
                        child: Text(title, style: context.tt.headlineMedium),
                      ),
                    ],
                  )
                else
                  Text(title, style: context.tt.headlineMedium),
                if (subtitle != null) ...<Widget>[
                  SizedBox(height: density.compact ? 1 : 2),
                  Text(subtitle!, style: context.tt.bodySmall),
                ],
              ],
            ),
          ),
          if (actionLabel != null && onAction != null)
            Padding(
              padding: const EdgeInsets.only(left: AppSpace.md, bottom: 2),
              child: InkWell(
                onTap: onAction,
                borderRadius: BorderRadius.circular(AppRadius.xs),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.xs,
                    vertical: AppSpace.xs,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        actionLabel!,
                        style: TextStyle(
                          fontSize: density.compact ? 12.5 : 13,
                          height: 1.3,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.3,
                          color: p.primary,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 17,
                        color: p.primary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 小型数据块（进度页/首页指标用）：大数字 + 单位 + 说明。
class MetricBlock extends StatelessWidget {
  const MetricBlock({
    super.key,
    required this.value,
    required this.unit,
    required this.label,
    this.color,
  });

  final String value;
  final String unit;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AppDensity density = AppDensity.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: 3,
          children: <Widget>[
            Text(
              value,
              style: TextStyle(
                fontSize: density.compact ? 22 : 26,
                height: 1.1,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.2,
                color: color ?? p.ink,
              ),
            ),
            Text(
              unit,
              style: TextStyle(
                fontSize: density.compact ? 11.5 : 12,
                height: 1.4,
                fontWeight: FontWeight.w500,
                color: color ?? p.inkMuted,
              ),
            ),
          ],
        ),
        SizedBox(height: density.compact ? 2 : 4),
        Text(label, style: context.tt.bodySmall),
      ],
    );
  }
}
