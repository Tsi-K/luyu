import 'package:flutter/material.dart';

import '../../core/app_language.dart';
import '../../core/app_scope.dart';
import '../../core/glyphs.dart';
import '../../core/router.dart';
import '../../data/mock_data.dart';
import '../../data/models.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_button.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_chrome.dart';
import '../../design/widgets/app_dialog.dart';
import '../../design/widgets/app_frame.dart';
import '../../design/widgets/app_tag.dart';
import '../../design/widgets/placeholders.dart';
import '../../design/widgets/section_header.dart';

/// 场景对话学习页：目标 → 对话 → 常用表达 → 生词 → 小测入口。
///
/// 排版取舍：中文原文用 19/1.75 的宽松行高，拼音与译文各自独立成行，
/// 让非母语读者可以「看一行、停一下」，不被三段文字挤在一起。
class LessonPage extends StatelessWidget {
  const LessonPage({super.key, required this.sceneId});

  final String sceneId;

  Scene get _scene => MockData.scenes.firstWhere(
        (Scene s) => s.id == sceneId,
        orElse: () => MockData.scenes.first,
      );

  List<Vocab> get _vocab {
    final Scene scene = _scene;
    return MockData.vocab
        .where((Vocab v) => scene.vocabIds.contains(v.id))
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Scene scene = _scene;
    final AppLanguage lang = context.language;

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            AppTopBar(
              title: scene.titleOf(lang),
              subtitle: '${scene.theme.label} · ${scene.level.code} '
                  '${scene.level.label}',
              back: true,
              border: false,
              actions: <Widget>[
                AppIconButton(
                  icon: Icons.style_outlined,
                  tooltip: context.t('vocab.title'),
                  onPressed: () => Routes.openVocab(context, sceneId: scene.id),
                ),
              ],
            ),
            Expanded(
              child: AppScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.page,
                  0,
                  AppSpace.page,
                  AppSpace.x3l,
                ),
                children: <Widget>[
                  // --- 封面 -------------------------------------------------
                  SceneCover(
                    tone: CoverPalette.byIndex(scene.toneIndex),
                    variant: scene.artVariant,
                    height: 148,
                    width: double.infinity,
                    radius: AppRadius.lg,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpace.lg),
                      child: Align(
                        alignment: Alignment.bottomLeft,
                        child: Wrap(
                          spacing: AppSpace.sm,
                          runSpacing: AppSpace.sm,
                          children: scene.skills
                              .map<Widget>(
                                (SkillArea s) => Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpace.sm + 2,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: fade(Colors.white, 0.2),
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.pill,
                                    ),
                                    border: Border.all(
                                      color: fade(Colors.white, 0.3),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: <Widget>[
                                      Icon(
                                        glyphFor(s.iconKey),
                                        size: 13,
                                        color: Colors.white,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        s.label,
                                        style: context.tt.labelSmall?.copyWith(
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    ),
                  ),

                  // --- 本课目标 ---------------------------------------------
                  SectionHeader(
                    title: context.t('lesson.objectives'),
                    subtitle: scene.subtitleOf(lang),
                  ),
                  AppCard(
                    child: Column(
                      children: <Widget>[
                        for (int i = 0; i < scene.objectives.length; i++)
                          Padding(
                            padding: EdgeInsets.only(
                              bottom: i == scene.objectives.length - 1
                                  ? 0
                                  : AppSpace.md,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Container(
                                  width: 22,
                                  height: 22,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: p.primarySoft,
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.xs,
                                    ),
                                  ),
                                  child: Text(
                                    '${i + 1}',
                                    style: context.tt.labelSmall?.copyWith(
                                      color: p.primaryPressed,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpace.md),
                                Expanded(
                                  child: Text(
                                    scene.objectives[i].of(lang),
                                    style: context.tt.bodyLarge?.copyWith(
                                      height: 1.7,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),

                  // --- 情景对话 ---------------------------------------------
                  SectionHeader(
                    title: context.t('lesson.dialogue'),
                    subtitle: '${scene.dialogue.length} 句 · 点喇叭听发音',
                  ),
                  for (int i = 0; i < scene.dialogue.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpace.md),
                      child: _DialogueBubble(
                        line: scene.dialogue[i],
                        language: lang,
                      ),
                    ),

                  // --- 常用表达 ---------------------------------------------
                  SectionHeader(
                    title: context.t('lesson.phrases'),
                    kicker: context.t('common.learned'),
                  ),
                  AppCard(
                    child: Column(
                      children: <Widget>[
                        for (int i = 0; i < scene.phrases.length; i++)
                          _PhraseRow(
                            phrase: scene.phrases[i],
                            language: lang,
                            showDivider: i < scene.phrases.length - 1,
                          ),
                      ],
                    ),
                  ),

                  // --- 本课生词 ---------------------------------------------
                  SectionHeader(
                    title: context.t('lesson.vocab'),
                    actionLabel: context.t('common.viewAll'),
                    onAction: () =>
                        Routes.openVocab(context, sceneId: scene.id),
                  ),
                  Wrap(
                    spacing: AppSpace.sm,
                    runSpacing: AppSpace.sm,
                    children: _vocab
                        .take(8)
                        .map<Widget>(
                          (Vocab v) => AppTag(
                            label: '${v.zh}  ${v.pinyin}',
                            dense: false,
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: AppSpace.xl),
                  AppButton(
                    label: context.t('vocab.title'),
                    icon: Icons.style_outlined,
                    variant: AppButtonVariant.tonal,
                    expand: true,
                    onPressed: () =>
                        Routes.openVocab(context, sceneId: scene.id),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: p.canvas,
          border: Border(
            top: BorderSide(color: p.line, width: AppStroke.hair),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.page,
              AppSpace.sm + 2,
              AppSpace.page,
              AppSpace.md,
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: AppButton(
                    label: context.t('lesson.practice'),
                    icon: Icons.mic_none_rounded,
                    variant: AppButtonVariant.tonal,
                    onPressed: () =>
                        showAppToast(context, context.t('lesson.audioPending')),
                  ),
                ),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: AppButton(
                    label: context.t('lesson.quiz'),
                    icon: Icons.check_circle_outline_rounded,
                    onPressed: () => Routes.openQuiz(context, scene.id),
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

class _DialogueBubble extends StatelessWidget {
  const _DialogueBubble({required this.line, required this.language});

  final DialogueLine line;
  final AppLanguage language;

  static String _initials(String speaker) {
    final String name = speaker.split('（').first.trim();
    if (name.isEmpty) {
      return '?';
    }
    return name.substring(0, 1);
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool self = line.isSelf;

    final Widget bubble = Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.lg,
        AppSpace.md,
        AppSpace.lg,
        AppSpace.md + 2,
      ),
      decoration: BoxDecoration(
        color: self ? p.primarySoft : p.surface,
        border: Border.all(
          color: self ? Colors.transparent : p.line,
          width: AppStroke.hair,
        ),
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(AppRadius.md),
          topRight: const Radius.circular(AppRadius.md),
          bottomLeft: Radius.circular(self ? AppRadius.md : AppRadius.xs),
          bottomRight: Radius.circular(self ? AppRadius.xs : AppRadius.md),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  line.speaker,
                  style: context.tt.labelSmall?.copyWith(
                    color: self ? p.primaryPressed : p.inkSecondary,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () =>
                    showAppToast(context, context.t('lesson.audioPending')),
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.only(left: AppSpace.sm),
                  child: Icon(
                    Icons.volume_up_rounded,
                    size: 18,
                    color: self ? p.primaryPressed : p.inkMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            line.zh,
            style: context.tt.titleMedium?.copyWith(
              fontSize: 19,
              height: 1.75,
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            line.pinyin,
            style: context.tt.labelMedium?.copyWith(
              color: self ? p.primaryPressed : p.clay,
              letterSpacing: 0.3,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            line.translation(language),
            style: context.tt.bodySmall?.copyWith(
              color: p.inkSecondary,
              height: 1.6,
            ),
          ),
          if (line.note != null) ...<Widget>[
            const SizedBox(height: AppSpace.sm),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 2,
                  height: 30,
                  color: p.accent,
                  margin: const EdgeInsets.only(right: AppSpace.sm),
                ),
                Expanded(
                  child: Text(
                    line.note!,
                    style: context.tt.labelSmall?.copyWith(
                      color: p.inkMuted,
                      height: 1.6,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: self ? MainAxisAlignment.end : MainAxisAlignment.start,
      children: <Widget>[
        if (!self) ...<Widget>[
          AvatarMark(
            initials: _initials(line.speaker),
            size: 30,
            toneIndex: 2,
          ),
          const SizedBox(width: AppSpace.sm),
        ],
        Flexible(child: bubble),
        if (self) ...<Widget>[
          const SizedBox(width: AppSpace.sm),
          const AvatarMark(initials: '你', size: 30, toneIndex: 1),
        ],
      ],
    );
  }
}

class _PhraseRow extends StatelessWidget {
  const _PhraseRow({
    required this.phrase,
    required this.language,
    required this.showDivider,
  });

  final Phrase phrase;
  final AppLanguage language;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
      decoration: BoxDecoration(
        border: showDivider
            ? Border(bottom: BorderSide(color: p.line, width: AppStroke.hair))
            : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  phrase.zh,
                  style: context.tt.titleSmall?.copyWith(
                    fontSize: 16.5,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  phrase.pinyin,
                  style: context.tt.labelSmall?.copyWith(color: p.clay),
                ),
                const SizedBox(height: 4),
                Text(
                  language == AppLanguage.ms ? phrase.ms : phrase.en,
                  style: context.tt.bodySmall?.copyWith(
                    color: p.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () =>
                showAppToast(context, context.t('lesson.audioPending')),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.only(left: AppSpace.sm, top: 2),
              child: Icon(
                Icons.volume_up_rounded,
                size: 18,
                color: p.inkMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
