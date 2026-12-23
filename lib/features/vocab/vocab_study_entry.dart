import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../design/app_density.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_card.dart';
import 'vocab_l10n.dart';
import 'vocab_page.dart';

/// 打开专用的「从头开始学词」一轮学习。
///
/// 独立命名路由 `vocab-study`，不改现有 `Routes.openVocab` /
/// `Routes.openVocabReview` 的语义；lead 如需集中管理，可在 `router.dart`
/// 增加 `Routes.openVocabStudy` 并转发到同样的 [VocabPage] 参数。
Future<void> openVocabStudy(BuildContext context) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (BuildContext context) => const VocabPage(study: true),
      settings: const RouteSettings(name: 'vocab-study'),
    ),
  );
}

/// 首页 / 我的页复用的专用「开始学词」入口卡。
///
/// 词库为空时副标题引导先收词；点进去由生词页空态引导打开「收录词语」，
/// 不会进入没有卡片的空跑学习。
class VocabStudyEntryCard extends StatelessWidget {
  const VocabStudyEntryCard({super.key});

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AppDensity density = AppDensity.of(context);
    final double iconBox = density.compact ? 38 : 44;
    final LearningController learning = context.learning;
    final int savedCount = learning.savedCount;
    final int learningCount = learning.learningVocabCount;
    final int dueCount = learning.dueVocabCount;
    final String summary;
    if (savedCount == 0) {
      summary = vocabT(context, 'vocab.study.homeEmpty');
    } else if (learningCount == 0) {
      summary = vocabTn(
        context,
        'vocab.study.masteredSummary',
        <String, String>{'n': '$savedCount'},
      );
    } else {
      summary = vocabTn(
        context,
        'vocab.study.summary',
        <String, String>{
          'learning': '$learningCount',
          'due': '$dueCount',
        },
      );
    }
    return AppCard(
      padding: EdgeInsets.all(density.cardPaddingTight),
      onTap: () => openVocabStudy(context),
      backgroundColor: p.primarySoft,
      borderColor: fade(p.primary, 0.16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Container(
            width: iconBox,
            height: iconBox,
            decoration: BoxDecoration(
              color: p.primary,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(
              Icons.school_rounded,
              size: density.compact ? 20 : 22,
              color: p.onPrimary,
            ),
          ),
          SizedBox(width: density.compact ? AppSpace.sm : AppSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  vocabT(context, 'vocab.study.kicker'),
                  style: context.tt.labelSmall?.copyWith(
                    color: p.primary,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                  ),
                ),
                SizedBox(height: density.compact ? 1 : 3),
                Text(
                  vocabT(context, 'vocab.study.start'),
                  style: context.tt.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 1.4,
                  ),
                ),
                SizedBox(height: density.compact ? 1 : 3),
                Text(
                  summary,
                  style: context.tt.bodySmall?.copyWith(
                    color: p.inkSecondary,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.sm),
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: fade(p.primary, 0.14),
            ),
            child: Icon(
              Icons.arrow_forward_rounded,
              size: 17,
              color: p.primary,
            ),
          ),
        ],
      ),
    );
  }
}
