import 'package:flutter/material.dart';

import '../../../core/app_scope.dart';
import '../../../design/tokens.dart';
import '../../../design/widgets/app_card.dart';

/// 示例答案折叠卡。
///
/// 默认藏起来：先自己说一遍再看，是口语练习里最便宜也最有效的一条纪律。
/// 没有答案（教研未审校）时明确说明原因，不给空白框。
class AnswerReveal extends StatefulWidget {
  const AnswerReveal({super.key, required this.answer, this.title});

  final String answer;
  final String? title;

  @override
  State<AnswerReveal> createState() => _AnswerRevealState();
}

class _AnswerRevealState extends State<AnswerReveal> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final String title = widget.title ?? context.t('practice.sample');

    if (widget.answer.trim().isEmpty) {
      return AppCard(
        tone: AppCardTone.muted,
        padding: const EdgeInsets.all(AppSpace.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(Icons.lock_clock_rounded, size: 18, color: p.inkMuted),
            const SizedBox(width: AppSpace.sm),
            Expanded(
              child: Text(
                context.t('oral.samplePending'),
                style: context.tt.bodySmall?.copyWith(color: p.inkMuted),
              ),
            ),
          ],
        ),
      );
    }

    if (_open) {
      return AppCard(
        padding: const EdgeInsets.all(AppSpace.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(Icons.format_quote_rounded, size: 18, color: p.primary),
                const SizedBox(width: AppSpace.sm),
                Text(
                  title,
                  style: context.tt.labelSmall?.copyWith(
                    color: p.inkMuted,
                    letterSpacing: 1.2,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => setState(() => _open = false),
                  child: Text(context.t('practice.hide')),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.sm),
            SelectableText(
              widget.answer,
              style: context.tt.bodyLarge?.copyWith(height: 1.7),
            ),
          ],
        ),
      );
    }

    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () => setState(() => _open = true),
        icon: const Icon(Icons.visibility_outlined, size: 18),
        label: Text(title),
      ),
    );
  }
}
