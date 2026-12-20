import 'package:flutter/material.dart';

import '../../content/content_models.dart';
import '../../content/content_schema.dart';
import '../../content/content_scope.dart';
import '../../core/app_language.dart';
import '../../core/app_scope.dart';
import '../../core/router.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_hover_scale.dart';

/// 四个课程模块统一的顺序与视觉语言。
const List<BoardId> kCourseBoardOrder = <BoardId>[
  BoardId.expressions,
  BoardId.guide,
  BoardId.dialogue,
  BoardId.oral,
];

BoardId nextCourseBoard(BoardId board) {
  final int index = kCourseBoardOrder.indexOf(board);
  if (index < 0) {
    return kCourseBoardOrder.first;
  }
  return kCourseBoardOrder[(index + 1) % kCourseBoardOrder.length];
}

IconData courseBoardIcon(BoardId board) {
  switch (board) {
    case BoardId.expressions:
      return Icons.chat_bubble_outline_rounded;
    case BoardId.guide:
      return Icons.headphones_rounded;
    case BoardId.dialogue:
      return Icons.forum_outlined;
    case BoardId.oral:
      return Icons.mic_none_rounded;
  }
}

/// 真实内容包统计（不写死九组 / 二十四篇 / 十二场景等旧数字）。
String courseModuleCountLine(
  BuildContext context,
  ContentBundle bundle,
  BoardId board,
) {
  switch (board) {
    case BoardId.expressions:
      return context.tn('board.expressions.count', <String, String>{
        'groups': '${bundle.expressions.groups.length}',
        'items': '${bundle.expressions.itemCount}',
      });
    case BoardId.guide:
      final int sentences = bundle.guide.scripts
          .fold<int>(0, (int sum, GuideScript s) => sum + s.sentences.length);
      return context.tn('board.guide.count', <String, String>{
        'scripts': '${bundle.guide.scripts.length}',
        'sentences': '$sentences',
      });
    case BoardId.dialogue:
      return context.tn('board.dialogue.count', <String, String>{
        'scenes': '${bundle.dialogue.scenes.length}',
        'exchanges': '${bundle.dialogue.exchangeCount}',
      });
    case BoardId.oral:
      return context.tn('board.oral.count', <String, String>{
        'tasks': '${bundle.oral.tasks.length}',
      });
  }
}

/// 模块用途说明：四个独立模块页共用同一套三语口径。
String courseModulePurpose(BuildContext context, BoardId board) {
  final String zh;
  final String en;
  final String ms;
  switch (board) {
    case BoardId.expressions:
      zh = '这一板块集中练能直接说出口的短句：逐句听、跟读，再按场景和岗位找到最贴近现场的一组。';
      en =
          'Ready-to-use sentences for the front line: listen, shadow, then find the set closest to your role and setting.';
      ms =
          'Ayat sedia guna untuk barisan hadapan: dengar, ikut sebut, kemudian cari set yang paling rapat dengan peranan dan situasi anda.';
      break;
    case BoardId.guide:
      zh = '这一板块练成段讲解：用中文把景点、美食与手艺的看点和来历讲清楚，适合带团与景点讲解。';
      en =
          'Full spoken presentations: explain the highlight, story and practical details of places, food and crafts in Chinese.';
      ms =
          'Pembentangan lisan penuh: terangkan tarikan, kisah dan maklumat praktikal tempat, makanan dan kraftangan dalam bahasa Cina.';
      break;
    case BoardId.dialogue:
      zh = '这一板块练一问一答：先听懂客人问什么，再比较不同答法，点气泡就能听示范。可按主题、人群、等级或岗位找到下一场要练的情景。';
      en =
          'Question-and-answer practice: understand the guest first, compare replies, then tap a bubble to hear the model. Filter by topic, audience, level or role to pick your next scene.';
      ms =
          'Latihan soal jawab: fahami tetamu dahulu, bandingkan jawapan, kemudian ketik gelembung untuk mendengar contoh. Tapis ikut topik, khalayak, tahap atau peranan untuk memilih senario seterusnya.';
      break;
    case BoardId.oral:
      zh = '这一板块练独立开口：给自己录音并听回放，系统按要点覆盖和识别文字给出参考，不代替老师评分。';
      en =
          'Independent speaking: record, play back and get a reference score from key points and an on-device transcript — not a teacher’s grade.';
      ms =
          'Pertuturan bebas: rakam, main semula dan dapatkan skor rujukan daripada isi utama serta transkripsi pada peranti — bukan gred guru.';
      break;
  }
  switch (context.language) {
    case AppLanguage.zh:
      return zh;
    case AppLanguage.en:
      return en;
    case AppLanguage.ms:
      return ms;
  }
}

/// 四个独立模块页共用封面：编号、图标、口号、标题、说明与真实进度。
class CourseModuleHero extends StatelessWidget {
  const CourseModuleHero({
    super.key,
    required this.board,
    required this.countLine,
    required this.done,
    required this.total,
  });

  final BoardId board;
  final String countLine;
  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final double ratio = total == 0 ? 0 : (done / total).clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: Container(
        decoration: BoxDecoration(color: p.primary),
        child: Stack(
          children: <Widget>[
            Positioned(
              right: -10,
              top: -28,
              child: ExcludeSemantics(
                child: Text(
                  '${board.index + 1}'.padLeft(2, '0'),
                  style: const TextStyle(
                    fontSize: 118,
                    height: 1,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -4,
                    color: Color(0x1AFFFFFF),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpace.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: p.onPrimary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          courseBoardIcon(board),
                          size: 18,
                          color: p.onPrimary,
                        ),
                      ),
                      const SizedBox(width: AppSpace.sm),
                      Expanded(
                        child: Text(
                          context.t('${board.l10nKey}.kicker'),
                          style: context.tt.labelSmall?.copyWith(
                            color: p.onPrimary.withValues(alpha: 0.9),
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.9,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.lg),
                  Text(
                    context.t('${board.l10nKey}.title'),
                    style: context.tt.headlineLarge?.copyWith(
                      color: p.onPrimary,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: AppSpace.sm),
                  Text(
                    context.t('${board.l10nKey}.lead'),
                    style: context.tt.bodyMedium?.copyWith(
                      color: p.onPrimary.withValues(alpha: 0.86),
                      height: 1.65,
                    ),
                  ),
                  const SizedBox(height: AppSpace.lg),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          countLine,
                          style: context.tt.labelSmall?.copyWith(
                            color: p.onPrimary.withValues(alpha: 0.9),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Text(
                        context
                            .t('home.route.done')
                            .replaceAll('{done}', '$done')
                            .replaceAll('{total}', '$total'),
                        style: context.tt.labelSmall?.copyWith(
                          color: p.onPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.sm),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    child: SizedBox(
                      height: 5,
                      child: Stack(
                        children: <Widget>[
                          Container(
                            color: p.onPrimary.withValues(alpha: 0.22),
                          ),
                          FractionallySizedBox(
                            widthFactor: ratio,
                            child: Container(color: p.onPrimary),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 模块页底部的「接下来」卡：四站共用同一路由映射与 chevron。
class CourseNextStepCard extends StatelessWidget {
  const CourseNextStepCard({super.key, required this.board});

  final BoardId board;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final BoardId next = nextCourseBoard(board);
    return AppHoverScale(
      hoverScale: 1.012,
      pressedScale: 0.994,
      child: Material(
        color: p.primarySoft,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey<String>('course.next.${next.wireName}'),
          onTap: () => Routes.openBoard(context, next),
          focusColor: Colors.transparent,
          hoverColor: fade(p.primary, 0.04),
          splashColor: fade(p.primary, 0.08),
          highlightColor: fade(p.primary, 0.05),
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.lg),
            child: Row(
              children: <Widget>[
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    courseBoardIcon(next),
                    size: 19,
                    color: p.primary,
                  ),
                ),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        context.t('board.next'),
                        style: context.tt.labelSmall?.copyWith(
                          color: p.inkSecondary,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        context.t('${next.l10nKey}.title'),
                        style: context.tt.titleMedium?.copyWith(
                          color: p.ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, size: 20, color: p.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 模块页统一进度值：内容包与学习记录同源。
int courseModuleDoneCount(
  LearningController learning,
  ContentBundle bundle,
  BoardId board,
) {
  switch (board) {
    case BoardId.expressions:
      return bundle.expressions.groups
          .expand((ExpressionGroup g) => g.items)
          .where((ContentItem i) => learning.isItemDone(i.id))
          .length
          .clamp(0, bundle.expressions.itemCount);
    case BoardId.guide:
      return bundle.guide.scripts
          .where((GuideScript s) => learning.isItemDone(s.id))
          .length
          .clamp(0, bundle.guide.scripts.length);
    case BoardId.dialogue:
      return bundle.dialogue.scenes
          .where((DialogueScene s) => learning.isItemDone(s.id))
          .length
          .clamp(0, bundle.dialogue.scenes.length);
    case BoardId.oral:
      final Set<String> ids =
          bundle.oral.tasks.map((OralTask t) => t.id).toSet();
      return ids.where(learning.isItemDone).length.clamp(0, ids.length);
  }
}

int courseModuleTotalCount(ContentBundle bundle, BoardId board) {
  switch (board) {
    case BoardId.expressions:
      return bundle.expressions.itemCount;
    case BoardId.guide:
      return bundle.guide.scripts.length;
    case BoardId.dialogue:
      return bundle.dialogue.scenes.length;
    case BoardId.oral:
      return bundle.oral.tasks.length;
  }
}

/// 在模块页内部读取当前包与进度，减少各页重复样板。
CourseModuleProgress courseModuleProgress(
  BuildContext context,
  BoardId board,
) {
  final ContentBundle bundle = ContentScope.of(context).bundle;
  return CourseModuleProgress(
    done: courseModuleDoneCount(context.learning, bundle, board),
    total: courseModuleTotalCount(bundle, board),
  );
}

class CourseModuleProgress {
  const CourseModuleProgress({required this.done, required this.total});

  final int done;
  final int total;
}
