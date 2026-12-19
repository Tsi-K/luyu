import 'package:flutter/material.dart';

import '../../core/app_language.dart';
import '../tokens.dart';
import 'app_card.dart';

/// 一次练习结果的可信度等级。
///
/// 它描述的是「这个分数有多值得参考」，不是「学习者表现好不好」。
enum ScoreConfidenceLevel {
  /// 录音完整、条件良好，结论可以放心参考。
  high,

  /// 录音可用，但识别文字与参考内容重合有限，结论只能供参考。
  medium,

  /// 录音条件有限或只测到一部分，只能大概看看。
  low,
}

/// 分维结果：一个维度 = 名称 + 分值（可缺省）+ 这维在测什么 + 观察到的证据。
///
/// 设计约束：
///   - **时长不是维度**；时长只允许出现在 [ScoreResultCard.facts] 的事实记录里。
///   - 没有测到的维度用 `value: null` 渲染成「本次未测」，不拿 0 分冒充低分。
@immutable
class ScoreDimensionView {
  const ScoreDimensionView({
    required this.key,
    required this.label,
    required this.meaning,
    this.value,
    this.weightLabel,
    this.evidence,
    this.isFocus = false,
  });

  /// 语义键（content / pronunciation / fluency …），用于测试定位与埋点，不直接显示。
  final String key;

  /// 维度名，例如「内容覆盖」「发音」「流利」。
  final String label;

  /// 这维到底在评什么（一句人话），必须回答「不是什么」。
  final String meaning;

  /// 0–100；`null` = 本次未测（不要用 0 代替）。
  final int? value;

  /// 可选的权重标签（如「占 40%」）；不传则不显示，避免数字噪音。
  final String? weightLabel;

  /// 观察到的证据，例如「说到 3/4 个要点 · 漏：观景台」。
  final String? evidence;

  /// 是否是当前最该先练的一维（加暖色标记与「先练这里」）。
  final bool isFocus;
}

/// 一条可执行的下一步建议。
@immutable
class ScoreSuggestionView {
  const ScoreSuggestionView({required this.title, required this.detail});

  /// 动词开头的短句，例如「补上 2 个要点」。
  final String title;

  /// 具体怎么做（可直接照做的一句话），可带缺失词。
  final String detail;
}

/// 「本次未出分」结果卡：只展示不出分的原因、可确认的录音事实与可做的事。
///
/// 没有综合分、没有分维进度条、没有可信度标签——未测就是未测，
/// 不能用 0 分或封顶低分代替。适用于无 ASR 终稿 / 无参考文本 / 全程无声。
class UnscoredResultCard extends StatelessWidget {
  const UnscoredResultCard({
    super.key,
    required this.kindLabel,
    required this.reason,
    this.facts = const <String>[],
    this.suggestions = const <ScoreSuggestionView>[],
    this.footnote,
    this.secondaryActionLabel,
    this.onSecondaryAction,
    this.secondaryActionIcon = Icons.refresh_rounded,
    this.language = AppLanguage.zh,
  });

  /// 练习种类 + 「本次未出分」。
  final String kindLabel;

  /// 为什么本次不出分（明确、不指责学习者）。
  final String reason;

  /// 录音事实（时长、检测到发声、参考示例时长等），不是分数。
  final List<String> facts;

  /// 下一步可以做的事；第一条应是最重要的（例如下载模型后再测）。
  final List<ScoreSuggestionView> suggestions;

  final String? footnote;
  final String? secondaryActionLabel;
  final VoidCallback? onSecondaryAction;
  final IconData secondaryActionIcon;
  final AppLanguage language;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final _ScoreCopy copy = _ScoreCopy.of(language);
    final bool hasAction =
        secondaryActionLabel != null && onSecondaryAction != null;
    return AppCard(
      key: const ValueKey<String>('score.unscoredCard'),
      padding: const EdgeInsets.all(AppSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            kindLabel.toUpperCase(),
            style: context.tt.labelSmall?.copyWith(
              color: p.inkMuted,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpace.md),
          Container(
            key: const ValueKey<String>('score.unscoredBadge'),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.sm + 2,
              vertical: 5,
            ),
            decoration: BoxDecoration(
              color: p.surfaceMuted,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(color: p.line, width: AppStroke.hair),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(Icons.info_outline_rounded,
                    size: 14, color: p.inkSecondary),
                const SizedBox(width: 5),
                Text(
                  copy.unscoredBadge,
                  style: context.tt.labelMedium?.copyWith(
                    color: p.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.sm + 2),
          Text(
            copy.whyNoScore,
            style: context.tt.titleSmall?.copyWith(
              color: p.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            reason,
            key: const ValueKey<String>('score.unscoredReason'),
            style: context.tt.bodySmall?.copyWith(
              color: p.inkSecondary,
              height: 1.6,
            ),
          ),
          if (facts.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpace.md),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.md,
                vertical: AppSpace.sm + 2,
              ),
              decoration: BoxDecoration(
                color: p.surfaceMuted,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    copy.factsTitle,
                    style: context.tt.labelSmall?.copyWith(
                      color: p.inkMuted,
                      letterSpacing: 0.8,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    facts.join(' · '),
                    key: const ValueKey<String>('score.facts'),
                    style: context.tt.bodySmall?.copyWith(
                      color: p.inkSecondary,
                      height: 1.55,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (suggestions.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpace.lg),
            Container(height: AppStroke.hair, color: p.lineSoft),
            const SizedBox(height: AppSpace.md),
            Row(
              children: <Widget>[
                Icon(Icons.tips_and_updates_outlined,
                    size: 17, color: p.accent),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    copy.nextStepsTitle,
                    key: const ValueKey<String>('score.suggestions'),
                    style: context.tt.titleSmall?.copyWith(
                      color: p.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.sm),
            for (int i = 0; i < suggestions.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(height: AppSpace.sm + 2),
              _SuggestionRow(index: i + 1, suggestion: suggestions[i]),
            ],
          ],
          if (hasAction) ...<Widget>[
            const SizedBox(height: AppSpace.lg),
            _ActionButton(
              key: const ValueKey<String>('score.secondaryAction'),
              label: secondaryActionLabel!,
              icon: secondaryActionIcon,
              onPressed: onSecondaryAction!,
              primary: false,
            ),
          ],
          if (footnote != null && footnote!.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpace.md),
            Text(
              footnote!,
              style: context.tt.labelSmall?.copyWith(
                color: p.inkMuted,
                height: 1.5,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 可信度说明：等级 + 原因（+ 可选：怎样让下次更可信）。
@immutable
class ScoreConfidenceView {
  const ScoreConfidenceView({
    required this.level,
    required this.reason,
    this.tip,
  });

  final ScoreConfidenceLevel level;

  /// 为什么是这个可信度，例如「本次只评声音表现，没有核对说的内容」。
  final String reason;

  /// 怎样让下一次更可信；可为空。
  final String? tip;
}

/// 评分结果卡：主分 → 可信度 → 分维解释 → 可执行建议 → 记录事实 → 免责声明。
///
/// 适用于跟读、口语闯关与讲解练习。组件只负责呈现，不计算分值；
/// 文案由调用方按当前界面语言准备好（动态文案），固定标签在组件内三语化。
///
/// 信息层级（从上到下）：
///   1. 主分：大号数字 + 满分 + 一句定性（如「表达平稳」），上方标明分数种类；
///   2. 可信度：等级 + 原因（+ 建议），与主分放在同一张卡里，避免被折叠忽略；
///   3. 分维：每维一行「名称 / 权重 / 分值 / 进度条 / 这维看什么 / 证据」，
///      未测的维度显示「本次未测」；最该练的一维标「先练这里」；
///   4. 建议：最多 2 条，编号、动词开头、具体到能直接照做；
///   5. 录音事实（时长等）：只做记录，明确标注「不计分」；
///   6. 计算公式提示与免责声明。
class ScoreResultCard extends StatelessWidget {
  const ScoreResultCard({
    super.key,
    required this.kindLabel,
    required this.score,
    this.scoreMax = 100,
    this.bandLabel,
    required this.confidence,
    required this.dimensions,
    this.facts = const <String>[],
    this.suggestions = const <ScoreSuggestionView>[],
    this.footnote,
    this.primaryActionLabel,
    this.onPrimaryAction,
    this.primaryActionIcon = Icons.refresh_rounded,
    this.secondaryActionLabel,
    this.onSecondaryAction,
    this.secondaryActionIcon = Icons.arrow_forward_rounded,
    this.language = AppLanguage.zh,
    this.showFormulaNote = true,
  });

  /// 分数种类，例如「口语闯关 · 本机参考分」「跟读 · 本机参考分」。
  /// 不要只写「本次得分」——必须让人一眼看出这是练习参考。
  final String kindLabel;

  /// 主分（整数，0–[scoreMax]）。
  final int score;

  final int scoreMax;

  /// 一句定性，例如「表达平稳」「要点基本说到」；不传则只显示数字。
  final String? bandLabel;

  final ScoreConfidenceView confidence;

  /// 建议 2–4 维；超过 4 维会稀释重点。
  final List<ScoreDimensionView> dimensions;

  /// 录音事实（时长、语速、参考示例长度…）。**只作记录，不计分。**
  final List<String> facts;

  /// 下一步怎么练；建议 1–2 条，按优先级排序。
  final List<ScoreSuggestionView> suggestions;

  /// 免责声明，例如「本机练习参考，不是官方考试分」。
  final String? footnote;

  final String? primaryActionLabel;
  final VoidCallback? onPrimaryAction;
  final IconData primaryActionIcon;
  final String? secondaryActionLabel;
  final VoidCallback? onSecondaryAction;
  final IconData secondaryActionIcon;

  final AppLanguage language;

  /// 是否在卡片底部显示「时长不计分」的公式提示。
  final bool showFormulaNote;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final _ScoreCopy copy = _ScoreCopy.of(language);
    final bool hasPrimary =
        primaryActionLabel != null && onPrimaryAction != null;
    final bool hasSecondary =
        secondaryActionLabel != null && onSecondaryAction != null;

    return AppCard(
      key: const ValueKey<String>('score.resultCard'),
      padding: const EdgeInsets.all(AppSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            kindLabel.toUpperCase(),
            style: context.tt.labelSmall?.copyWith(
              color: p.inkMuted,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          // --- 1. 主分 -------------------------------------------------------
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpace.md,
            runSpacing: AppSpace.xs,
            children: <Widget>[
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: <Widget>[
                  Text(
                    '$score',
                    key: const ValueKey<String>('score.mainValue'),
                    style: context.tt.displayLarge?.copyWith(
                      fontSize: 44,
                      height: 1.05,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.6,
                      color: p.ink,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                  const SizedBox(width: 3),
                  Text(
                    '/ $scoreMax',
                    style: context.tt.titleSmall?.copyWith(
                      color: p.inkMuted,
                      fontWeight: FontWeight.w500,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                ],
              ),
              if (bandLabel != null && bandLabel!.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.sm + 2,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: p.primarySoft,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    bandLabel!,
                    style: context.tt.labelMedium?.copyWith(
                      color: p.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          // --- 2. 可信度 -----------------------------------------------------
          _ConfidencePanel(confidence: confidence, copy: copy),
          const SizedBox(height: AppSpace.lg),
          // --- 3. 分维 -------------------------------------------------------
          for (int i = 0; i < dimensions.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: AppSpace.md),
            _DimensionBlock(
              dimension: dimensions[i],
              copy: copy,
            ),
          ],
          // --- 4. 可执行建议 --------------------------------------------------
          if (suggestions.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpace.lg),
            Container(height: AppStroke.hair, color: p.lineSoft),
            const SizedBox(height: AppSpace.md),
            Row(
              children: <Widget>[
                Icon(Icons.tips_and_updates_outlined,
                    size: 17, color: p.accent),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    copy.suggestionsTitle,
                    key: const ValueKey<String>('score.suggestions'),
                    style: context.tt.titleSmall?.copyWith(
                      color: p.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.sm),
            for (int i = 0; i < suggestions.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(height: AppSpace.sm + 2),
              _SuggestionRow(index: i + 1, suggestion: suggestions[i]),
            ],
          ],
          // --- 5. 录音事实（不计分） -------------------------------------------
          if (facts.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpace.lg),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.md,
                vertical: AppSpace.sm + 2,
              ),
              decoration: BoxDecoration(
                color: p.surfaceMuted,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    copy.factsTitle,
                    key: const ValueKey<String>('score.factsTitle'),
                    style: context.tt.labelSmall?.copyWith(
                      color: p.inkMuted,
                      letterSpacing: 0.8,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    facts.join(' · '),
                    key: const ValueKey<String>('score.facts'),
                    style: context.tt.bodySmall?.copyWith(
                      color: p.inkSecondary,
                      height: 1.55,
                    ),
                  ),
                ],
              ),
            ),
          ],
          // --- 6. 公式提示 + 免责声明 -------------------------------------------
          if (showFormulaNote) ...<Widget>[
            const SizedBox(height: AppSpace.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(Icons.info_outline_rounded,
                      size: 14, color: p.inkMuted),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    copy.formulaNote,
                    key: const ValueKey<String>('score.formulaNote'),
                    style: context.tt.labelSmall?.copyWith(
                      color: p.inkMuted,
                      height: 1.5,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (footnote != null && footnote!.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpace.xs),
            Text(
              footnote!,
              style: context.tt.labelSmall?.copyWith(
                color: p.inkMuted,
                height: 1.5,
                letterSpacing: 0.3,
              ),
            ),
          ],
          // --- 行动 ----------------------------------------------------------
          if (hasPrimary || hasSecondary) ...<Widget>[
            const SizedBox(height: AppSpace.lg),
            Wrap(
              spacing: AppSpace.sm,
              runSpacing: AppSpace.sm,
              children: <Widget>[
                if (hasPrimary)
                  _ActionButton(
                    key: const ValueKey<String>('score.primaryAction'),
                    label: primaryActionLabel!,
                    icon: primaryActionIcon,
                    onPressed: onPrimaryAction!,
                  ),
                if (hasSecondary)
                  _ActionButton(
                    key: const ValueKey<String>('score.secondaryAction'),
                    label: secondaryActionLabel!,
                    icon: secondaryActionIcon,
                    onPressed: onSecondaryAction!,
                    primary: false,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// 卡片内的行动按钮：与 AppButton 同样的胶囊层级与主/次色，
/// 但标签可换行、宽度随内容收缩，窄屏 + 大字号下长译文不会溢出。
class _ActionButton extends StatelessWidget {
  const _ActionButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.primary = true,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color bg = primary ? p.primary : Colors.transparent;
    final Color fg = primary ? p.onPrimary : p.ink;
    return Semantics(
      button: true,
      enabled: true,
      label: label,
      child: Material(
        color: bg,
        shape: StadiumBorder(
          side: primary
              ? BorderSide.none
              : BorderSide(color: p.line, width: AppStroke.hair),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.lg,
                vertical: AppSpace.sm,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(icon, size: 18, color: fg),
                  const SizedBox(width: AppSpace.xs + 2),
                  Flexible(
                    child: Text(
                      label,
                      style: context.tt.labelLarge?.copyWith(
                        color: fg,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ConfidencePanel extends StatelessWidget {
  const _ConfidencePanel({required this.confidence, required this.copy});

  final ScoreConfidenceView confidence;
  final _ScoreCopy copy;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final (String levelLabel, Color bg, Color fg, IconData icon) =
        switch (confidence.level) {
      ScoreConfidenceLevel.high => (
          copy.confHigh,
          p.primarySoft,
          p.primary,
          Icons.verified_outlined,
        ),
      ScoreConfidenceLevel.medium => (
          copy.confMedium,
          p.accentSoft,
          p.ink,
          Icons.info_outline_rounded,
        ),
      ScoreConfidenceLevel.low => (
          copy.confLow,
          p.surfaceMuted,
          p.inkSecondary,
          Icons.help_outline_rounded,
        ),
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpace.sm + 2),
      decoration: BoxDecoration(
        color: p.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: p.lineSoft, width: AppStroke.hair),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpace.xs + 2,
            runSpacing: 4,
            children: <Widget>[
              Text(
                copy.confidenceLabel,
                style: context.tt.labelMedium?.copyWith(
                  color: p.inkSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Container(
                key: const ValueKey<String>('score.confidenceLevel'),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.sm,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(icon, size: 13, color: fg),
                    const SizedBox(width: 4),
                    Text(
                      levelLabel,
                      style: context.tt.labelSmall?.copyWith(
                        color: fg,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            confidence.reason,
            key: const ValueKey<String>('score.confidenceReason'),
            style: context.tt.bodySmall?.copyWith(
              color: p.ink,
              height: 1.5,
            ),
          ),
          if (confidence.tip != null && confidence.tip!.isNotEmpty) ...<Widget>[
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(Icons.lightbulb_outline_rounded,
                      size: 13, color: p.inkMuted),
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    confidence.tip!,
                    style: context.tt.labelSmall?.copyWith(
                      color: p.inkMuted,
                      height: 1.5,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _DimensionBlock extends StatelessWidget {
  const _DimensionBlock({required this.dimension, required this.copy});

  final ScoreDimensionView dimension;
  final _ScoreCopy copy;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final int? value = dimension.value;
    final bool measured = value != null;
    final Color barColor = dimension.isFocus ? p.accent : p.primary;
    final double fraction =
        value != null ? (value.clamp(0, 100) / 100).toDouble() : 0;

    return Semantics(
      container: true,
      label: measured
          ? '${dimension.label}: $value / 100'
          : '${dimension.label}: ${copy.notMeasured}',
      child: Column(
        key: ValueKey<String>('score.dim.${dimension.key}'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Expanded(
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpace.xs + 2,
                  runSpacing: 2,
                  children: <Widget>[
                    Text(
                      dimension.label,
                      style: context.tt.titleSmall?.copyWith(
                        color: p.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (dimension.isFocus)
                      Container(
                        key: const ValueKey<String>('score.focusBadge'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: p.accentSoft,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Text(
                          copy.focusBadge,
                          style: context.tt.labelSmall?.copyWith(
                            color: p.ink,
                            fontWeight: FontWeight.w700,
                            fontSize: 10.5,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    if (dimension.weightLabel != null)
                      Text(
                        dimension.weightLabel!,
                        style: context.tt.labelSmall?.copyWith(
                          color: p.inkMuted,
                          letterSpacing: 0.3,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.sm),
              if (measured)
                Text(
                  '$value',
                  style: context.tt.titleMedium?.copyWith(
                    color: p.ink,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.sm,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: p.surfaceMuted,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(color: p.line, width: AppStroke.hair),
                  ),
                  child: Text(
                    copy.notMeasured,
                    style: context.tt.labelSmall?.copyWith(
                      color: p.inkMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          if (measured)
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: TweenAnimationBuilder<double>(
                key: ValueKey<String>('score.bar.${dimension.key}'),
                tween: Tween<double>(begin: 0, end: fraction),
                duration: AppMotion.resolve(context, AppMotion.slow * 2),
                curve: AppMotion.enter,
                builder: (BuildContext context, double value, Widget? _) {
                  return LinearProgressIndicator(
                    value: value,
                    minHeight: 6,
                    backgroundColor: p.surfaceMuted,
                    valueColor: AlwaysStoppedAnimation<Color>(barColor),
                  );
                },
              ),
            )
          else
            Container(
              height: 6,
              decoration: BoxDecoration(
                color: p.surfaceMuted,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(color: p.lineSoft, width: AppStroke.hair),
              ),
            ),
          const SizedBox(height: 6),
          Text(
            dimension.meaning,
            style: context.tt.labelSmall?.copyWith(
              color: p.inkSecondary,
              height: 1.5,
              letterSpacing: 0.25,
              fontSize: 12,
            ),
          ),
          if (dimension.evidence != null &&
              dimension.evidence!.isNotEmpty) ...<Widget>[
            const SizedBox(height: 2),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(Icons.insights_outlined,
                      size: 13, color: p.inkMuted),
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    dimension.evidence!,
                    style: context.tt.labelSmall?.copyWith(
                      color: p.inkMuted,
                      height: 1.5,
                      letterSpacing: 0.2,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SuggestionRow extends StatelessWidget {
  const _SuggestionRow({required this.index, required this.suggestion});

  final int index;
  final ScoreSuggestionView suggestion;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 22,
          height: 22,
          margin: const EdgeInsets.only(top: 1),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: p.primarySoft,
            shape: BoxShape.circle,
          ),
          child: Text(
            '$index',
            style: context.tt.labelSmall?.copyWith(
              color: p.primary,
              fontWeight: FontWeight.w700,
              fontSize: 11.5,
              height: 1,
            ),
          ),
        ),
        const SizedBox(width: AppSpace.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                suggestion.title,
                style: context.tt.bodyMedium?.copyWith(
                  color: p.ink,
                  fontWeight: FontWeight.w600,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                suggestion.detail,
                style: context.tt.bodySmall?.copyWith(
                  color: p.inkSecondary,
                  height: 1.55,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 组件内置的固定标签（三语）。动态文案由调用方传入。
class _ScoreCopy {
  const _ScoreCopy({
    required this.confidenceLabel,
    required this.confHigh,
    required this.confMedium,
    required this.confLow,
    required this.notMeasured,
    required this.focusBadge,
    required this.suggestionsTitle,
    required this.factsTitle,
    required this.formulaNote,
    required this.unscoredBadge,
    required this.whyNoScore,
    required this.nextStepsTitle,
  });

  final String confidenceLabel;
  final String confHigh;
  final String confMedium;
  final String confLow;
  final String notMeasured;
  final String focusBadge;
  final String suggestionsTitle;
  final String factsTitle;
  final String formulaNote;
  final String unscoredBadge;
  final String whyNoScore;
  final String nextStepsTitle;

  static _ScoreCopy of(AppLanguage language) {
    switch (language) {
      case AppLanguage.en:
        return const _ScoreCopy(
          confidenceLabel: 'Confidence',
          confHigh: 'High',
          confMedium: 'Medium',
          confLow: 'Low',
          notMeasured: 'Not assessed',
          focusBadge: 'Start here',
          suggestionsTitle: 'Practice next',
          factsTitle: 'RECORDING FACTS · NOT SCORED',
          formulaNote:
              'Speaking time is recorded for context only and never adds or removes points.',
          unscoredBadge: 'No score this time',
          whyNoScore: 'Why there is no score',
          nextStepsTitle: 'What you can do next',
        );
      case AppLanguage.ms:
        return const _ScoreCopy(
          confidenceLabel: 'Keyakinan',
          confHigh: 'Tinggi',
          confMedium: 'Sederhana',
          confLow: 'Rendah',
          notMeasured: 'Tidak diukur',
          focusBadge: 'Mula di sini',
          suggestionsTitle: 'Latihan seterusnya',
          factsTitle: 'FAKTA RAKAMAN · TIDAK DIKIRA',
          formulaNote:
              'Tempoh bercakap dicatatkan sebagai konteks sahaja dan tidak menambah atau mengurangkan markah.',
          unscoredBadge: 'Tiada markah kali ini',
          whyNoScore: 'Kenapa tiada markah',
          nextStepsTitle: 'Apa yang boleh anda buat seterusnya',
        );
      case AppLanguage.zh:
        return const _ScoreCopy(
          confidenceLabel: '可信度',
          confHigh: '高',
          confMedium: '中',
          confLow: '低',
          notMeasured: '本次未测',
          focusBadge: '先练这里',
          suggestionsTitle: '下一步这样练',
          factsTitle: '录音记录 · 不计分',
          formulaNote: '时长只记录你说了多久，不计入分数，也不影响主分。',
          unscoredBadge: '本次未出分',
          whyNoScore: '为什么本次不出分',
          nextStepsTitle: '接下来可以这样做',
        );
    }
  }
}
