import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../audio/audio_port.dart';
import '../../audio/audio_scope.dart';
import '../../core/app_scope.dart';

import '../../content/content_models.dart';
import '../../content/content_schema.dart';
import '../../content/content_scope.dart';
import '../../content/guide_photo.dart';
import '../../content/learning_relations.dart';
import '../../core/router.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_chrome.dart';
import '../../design/widgets/app_frame.dart';
import '../../design/widgets/app_list_tile.dart';
import '../../design/widgets/app_tag.dart';
import '../../design/widgets/playing_bars.dart';
import '../../design/widgets/section_header.dart';
import '../follow_read/follow_read_bar.dart';

/// 通用详情页：表达 / 讲解稿 / 对话共用。
///
/// 三条内容各自的数据形状不同，页面上真正不同的只有「正文块」，
/// 标题、拼音、难度、译文、占位音这些骨架是共用的。
class ContentDetailPage extends StatefulWidget {
  const ContentDetailPage.expression({super.key, required ContentItem item})
      : item = item,
        script = null,
        scene = null;

  const ContentDetailPage.guide({super.key, required GuideScript script})
      : item = null,
        script = script,
        scene = null;

  const ContentDetailPage.dialogue({super.key, required DialogueScene scene})
      : item = null,
        script = null,
        scene = scene;

  final ContentItem? item;
  final GuideScript? script;
  final DialogueScene? scene;

  @override
  State<ContentDetailPage> createState() => _ContentDetailPageState();
}

class _ContentDetailPageState extends State<ContentDetailPage> {
  ContentItem? get item => widget.item;
  GuideScript? get script => widget.script;
  DialogueScene? get scene => widget.scene;

  /// 正在播放的内容 id（用于只给被点的那一行点亮播放动效）。
  String? _playingMediaId;

  /// 本页正在使用的播放器；dispose 时停掉，避免退出页面后声音还在响。
  SpeechPlayer? _speech;

  @override
  void dispose() {
    _speech?.stop();
    super.dispose();
  }

  BoardId get _board {
    if (item != null) {
      return BoardId.expressions;
    }
    if (script != null) {
      return BoardId.guide;
    }
    return BoardId.dialogue;
  }

  String get _title {
    if (item != null) {
      return item!.text.zh;
    }
    if (script != null) {
      return script!.title.zh;
    }
    return scene!.title.zh;
  }

  String get _pinyin {
    if (item != null) {
      return item!.text.pinyin;
    }
    if (script != null) {
      return script!.title.pinyin;
    }
    return scene!.title.pinyin;
  }

  String get _level {
    if (item != null) {
      return item!.level;
    }
    if (script != null) {
      return script!.level;
    }
    return scene!.level;
  }

  /// 顶栏标题：用「这一页是什么」而不是内容标题，内容标题已经在正文大标题里。
  String _topTitle(BuildContext context) {
    if (item != null) {
      return context.t('detail.meaning');
    }
    if (script != null) {
      return context.t('detail.scriptTitle');
    }
    return context.t('detail.dialogueTitle');
  }

  /// 顶栏副标题：补上「在哪个场景 / 多长」这类页面级上下文。
  /// 表达页的难度已经作为标签出现在正文里，这里不再重复。
  String? _topSubtitle(BuildContext context) {
    if (item != null) {
      return null;
    }
    if (script != null) {
      final String city = _cityLabel(script!.city);
      return '$city · ${script!.sentences.length} '
          '${context.t('board.unit.items')}';
    }
    return '${scene!.exchanges.length} ${context.t('board.unit.exchanges')}';
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            AppTopBar(
              back: true,
              eyebrow: context.t('${_board.l10nKey}.kicker'),
              title: _topTitle(context),
              subtitle: _topSubtitle(context),
              maxWidth: 860,
            ),
            Expanded(
              child: AppScrollView(
                maxWidth: 860,
                children: <Widget>[
                  _Hero(
                    title: _title,
                    pinyin: context.settings.showPinyin ? _pinyin : '',
                    level: _level,
                    playing: item != null && _playingMediaId == item!.id,
                    onPlay: item == null
                        ? null
                        : () => _play(context, item!.id, item!.text.zh),
                  ),
                  if (script != null) ...<Widget>[
                    const SizedBox(height: AppSpace.md),
                    GuidePhoto(id: script!.id, height: 176),
                  ],
                  const SizedBox(height: AppSpace.lg),
                  ..._body(context),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _body(BuildContext context) {
    if (item != null) {
      return <Widget>[
        _translations(context, item!.text),
        const SizedBox(height: AppSpace.lg),
        const _SubHeader(labelKey: 'follow.training'),
        FollowReadBar(
          target: item!.text.zh,
          mediaId: item!.id,
          sample: item!.text.zh,
          showTarget: false,
          showDemo: false,
        ),
        const SizedBox(height: AppSpace.section),
        _RelatedExpressions(item: item!),
        ..._nextStep(context),
      ];
    }
    if (script != null) {
      return <Widget>[
        _keywords(context, script!.keywords),
        const _SubHeader(labelKey: 'detail.sentences'),
        _SentenceList(
          sentences: script!.sentences,
          playingId: _playingMediaId,
          onPlay: (int index) => _play(
            context,
            script!.sentences[index].id,
            script!.sentences[index].text.zh,
          ),
        ),
        ..._nextStep(context),
      ];
    }
    return <Widget>[
      const _SubHeader(labelKey: 'detail.exchanges'),
      _ExchangeList(
        scene: scene!,
        playingId: _playingMediaId,
        onPlay: (String id, String text) => _play(context, id, text),
      ),
      ..._nextStep(context),
    ];
  }

  /// 把这一页接到下一站：表达 → 场景对话，讲解 → 口语训练，
  /// 对话 → 这个场景里会反复用到的表达。没有对应关系时什么也不加。
  List<Widget> _nextStep(BuildContext context) {
    final ContentBundle bundle = ContentScope.of(context).bundle;
    if (item != null) {
      final ExpressionGroup? group =
          LearningRelations.expressionGroupOf(bundle, item!.id);
      if (group == null) {
        return const <Widget>[];
      }
      final DialogueScene? nextScene =
          LearningRelations.dialogueAfterExpressionGroup(bundle, group.id);
      if (nextScene != null) {
        return <Widget>[
          const SizedBox(height: AppSpace.section),
          _PracticeLinkCard(
            kicker: context.t('detail.useIt'),
            title: nextScene.title.zh,
            body: context.t('detail.useItHint'),
            icon: Icons.forum_outlined,
            onTap: () => Routes.openDialogue(context, nextScene),
          ),
        ];
      }
      if (group.id == 'tour') {
        final GuideScript? nextScript =
            LearningRelations.guideAfterExpressionGroup(bundle, group.id);
        if (nextScript != null) {
          return <Widget>[
            const SizedBox(height: AppSpace.section),
            _PracticeLinkCard(
              kicker: context.t('board.next'),
              title: nextScript.title.zh,
              body: context.t('detail.useItHint'),
              icon: Icons.headphones_rounded,
              onTap: () => Routes.openGuide(context, nextScript),
            ),
          ];
        }
      }
      return const <Widget>[];
    }
    if (script != null) {
      final int? index =
          LearningRelations.guidePracticeIndexForScript(bundle, script!);
      if (index != null) {
        return <Widget>[
          const SizedBox(height: AppSpace.section),
          _PracticeLinkCard(
            kicker: context.t('oral.guide'),
            title: context.t('detail.practiceScript'),
            body: '《${script!.title.zh}》 · '
                '${context.t('detail.practiceScriptHint')}',
            icon: Icons.mic_none_rounded,
            onTap: () async {
              await Routes.openGuidePractice(context, initialIndex: index);
            },
          ),
        ];
      }
      return const <Widget>[];
    }
    final List<ContentItem> sentences =
        LearningRelations.expressionsForDialogue(
      bundle,
      scene!.topic,
    );
    if (sentences.isEmpty) {
      return const <Widget>[];
    }
    return <Widget>[
      const SizedBox(height: AppSpace.section),
      _SubHeader(labelKey: 'detail.relatedInContext'),
      AppCard(
        clip: true,
        padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
        child: Column(
          children: <Widget>[
            for (final ContentItem e in sentences)
              AppListTile(
                title: e.text.zh,
                subtitle: e.text.pinyin.isEmpty ? null : e.text.pinyin,
                showDivider: e != sentences.last,
                trailing: AppTag(label: e.level, dense: true),
                onTap: () => Routes.openExpression(context, e),
              ),
          ],
        ),
      ),
    ];
  }

  // --- 译文 -----------------------------------------------------------------

  Widget _translations(BuildContext context, L10n text) {
    final AppPalette p = context.palette;
    if (text.en.isEmpty && text.ms.isEmpty) {
      return AppCard(
        tone: AppCardTone.muted,
        padding: const EdgeInsets.all(AppSpace.lg),
        child: Text(
          context.t('detail.translationPending'),
          style: context.tt.bodySmall?.copyWith(color: p.inkSecondary),
        ),
      );
    }

    return AppCard(
      padding: const EdgeInsets.all(AppSpace.lg),
      child: Column(
        children: <Widget>[
          if (text.en.isNotEmpty)
            _TranslationRow(
              label: context.t('detail.meaningEn'),
              value: text.en,
              showDivider: text.ms.isNotEmpty,
            ),
          if (text.ms.isNotEmpty)
            _TranslationRow(
              label: context.t('detail.meaningMs'),
              value: text.ms,
              showDivider: false,
            ),
        ],
      ),
    );
  }

  Widget _keywords(BuildContext context, List<String> keywords) {
    if (keywords.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            context.t('detail.keywords'),
            style: context.tt.labelSmall?.copyWith(
              color: context.palette.inkMuted,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            children: <Widget>[
              for (final String keyword in keywords)
                AppTag(label: keyword, dense: true),
            ],
          ),
        ],
      ),
    );
  }

  /// 播放一条内容：优先 media.json 里登记的 mp3，其次浏览器 TTS；
  /// 两者都不可用（桌面端离线构建）时才提示「示范音待接入」。
  Future<void> _play(BuildContext context, String mediaId, String text) async {
    final SpeechPlayer speaker = context.speech;
    _speech = speaker;
    final String? asset =
        ContentScope.maybeOf(context)?.bundle.media.audioFor(mediaId);
    if (mounted) {
      setState(() => _playingMediaId = mediaId);
    }
    try {
      if (asset != null && await speaker.playAsset(asset)) {
        return;
      }
      if (speaker.supportsTts) {
        await speaker.speak(text, rate: context.settings.speechRate);
        return;
      }
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(context.t('detail.playUnavailable')),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
    } finally {
      if (mounted && _playingMediaId == mediaId) {
        setState(() => _playingMediaId = null);
      }
    }
  }
}

// ---------------------------------------------------------------------------
// 骨架块
// ---------------------------------------------------------------------------

class _Hero extends StatelessWidget {
  const _Hero({
    required this.title,
    required this.pinyin,
    required this.level,
    this.playing = false,
    this.onPlay,
  });

  final String title;
  final String pinyin;
  final String level;
  final bool playing;
  final VoidCallback? onPlay;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: p.lineSoft, width: AppStroke.hair),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: p.isDark
              ? <Color>[p.surface, p.surfaceMuted]
              : <Color>[p.surface, fade(p.accentSoft, 0.72)],
        ),
      ),
      child: Stack(
        children: <Widget>[
          Positioned(
            right: -36,
            top: -44,
            child: IgnorePointer(
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: fade(p.primary, p.isDark ? 0.10 : 0.06),
                ),
              ),
            ),
          ),
          Positioned(
            right: 8,
            top: -26,
            child: IgnorePointer(
              child: Text(
                '“',
                style: TextStyle(
                  fontSize: 114,
                  height: 1,
                  fontWeight: FontWeight.w700,
                  color: fade(p.accent, p.isDark ? 0.26 : 0.38),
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
                    if (level.isNotEmpty)
                      AppTag(label: level, dense: true)
                    else
                      const SizedBox.shrink(),
                    const Spacer(),
                    if (onPlay != null)
                      _ListenButton(onTap: onPlay!, playing: playing),
                  ],
                ),
                const SizedBox(height: AppSpace.lg + 2),
                Text(
                  title,
                  style: context.tt.displaySmall?.copyWith(
                    height: 1.42,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
                if (pinyin.isNotEmpty) ...<Widget>[
                  const SizedBox(height: AppSpace.sm),
                  Text(
                    pinyin,
                    style: context.tt.bodyMedium?.copyWith(
                      color: p.inkSecondary,
                      letterSpacing: 0.4,
                      height: 1.6,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 「听一遍」：详情页唯一一个主动播放入口，用描边胶囊而不是实心按钮，
/// 免得和页面主按钮抢视觉重量。
class _ListenButton extends StatelessWidget {
  const _ListenButton({required this.onTap, this.playing = false});

  final VoidCallback onTap;
  final bool playing;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: AnimatedContainer(
          duration: AppMotion.base,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.md,
            vertical: AppSpace.xs,
          ),
          decoration: BoxDecoration(
            color: playing ? p.primarySoft : p.primary,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (playing)
                PlayingBars(size: 14, color: p.primary)
              else
                Icon(Icons.volume_up_outlined, size: 16, color: p.onPrimary),
              const SizedBox(width: AppSpace.xxs),
              Text(
                context.t(playing ? 'detail.playing' : 'detail.listen'),
                style: context.tt.labelSmall?.copyWith(
                  color: playing ? p.primary : p.onPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SubHeader extends StatelessWidget {
  const _SubHeader({required this.labelKey});

  final String labelKey;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.sm, bottom: AppSpace.md),
      child: Text(
        context.t(labelKey),
        style: context.tt.labelSmall?.copyWith(
          color: context.palette.inkMuted,
          letterSpacing: 1.4,
        ),
      ),
    );
  }
}

class _TranslationRow extends StatelessWidget {
  const _TranslationRow({
    required this.label,
    required this.value,
    required this.showDivider,
  });

  final String label;
  final String value;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
      decoration: BoxDecoration(
        border: showDivider
            ? Border(
                bottom: BorderSide(color: p.lineSoft, width: AppStroke.hair),
              )
            : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 56,
            child: Text(
              label,
              style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
            ),
          ),
          Expanded(
            child: Text(value, style: context.tt.bodyMedium),
          ),
        ],
      ),
    );
  }
}

class _SentenceList extends StatelessWidget {
  const _SentenceList({
    required this.sentences,
    required this.onPlay,
    this.playingId,
  });

  final List<ContentItem> sentences;
  final void Function(int index) onPlay;
  final String? playingId;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.lg,
        AppSpace.md,
        AppSpace.lg,
        AppSpace.md,
      ),
      child: Column(
        children: <Widget>[
          for (int i = 0; i < sentences.length; i++)
            InkWell(
              onTap: () => onPlay(i),
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
                decoration: BoxDecoration(
                  border: i < sentences.length - 1
                      ? Border(
                          bottom: BorderSide(
                            color: p.lineSoft,
                            width: AppStroke.hair,
                          ),
                        )
                      : null,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(
                        '${i + 1}'.padLeft(2, '0'),
                        style: context.tt.labelSmall?.copyWith(
                          color: p.inkMuted,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpace.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            sentences[i].text.zh,
                            style: context.tt.bodyLarge?.copyWith(height: 1.6),
                          ),
                          if (context.settings.showPinyin &&
                              sentences[i].text.pinyin.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 3),
                            Text(
                              sentences[i].text.pinyin,
                              style: context.tt.bodySmall?.copyWith(
                                color: p.inkMuted,
                              ),
                            ),
                          ],
                          if (sentences[i].text.en.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 3),
                            Text(
                              sentences[i].text.en,
                              style: context.tt.bodySmall?.copyWith(
                                color: p.inkSecondary,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: AppSpace.xs),
                      child: sentences[i].id == playingId
                          ? PlayingBars(size: 16, color: p.primary)
                          : Icon(
                              Icons.volume_up_outlined,
                              size: 18,
                              color: p.inkMuted,
                            ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ExchangeList extends StatefulWidget {
  const _ExchangeList({
    required this.scene,
    required this.onPlay,
    this.playingId,
  });

  final DialogueScene scene;
  final void Function(String id, String text) onPlay;
  final String? playingId;

  @override
  State<_ExchangeList> createState() => _ExchangeListState();
}

class _ExchangeListState extends State<_ExchangeList> {
  /// 每组对话当前选中的答句下标；默认第一句，点「答法 N」真正替换气泡。
  late List<int> _selected = List<int>.filled(
    widget.scene.exchanges.length,
    0,
  );

  @override
  void didUpdateWidget(covariant _ExchangeList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scene.id != widget.scene.id ||
        oldWidget.scene.exchanges.length != widget.scene.exchanges.length) {
      _selected = List<int>.filled(widget.scene.exchanges.length, 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<DialogueExchange> exchanges = widget.scene.exchanges
        .toList(growable: false)
      ..sort((DialogueExchange a, DialogueExchange b) => a.order - b.order);
    if (_selected.length != exchanges.length) {
      _selected = List<int>.filled(exchanges.length, 0);
    }
    return Column(
      // 让每个气泡行都拿到整行宽度，问句才能贴左缘、答句贴右缘；
      // 默认的 center 会把各自收缩包裹的气泡按自身宽度居中（0.8.0 的位置异常）。
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (int i = 0; i < exchanges.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(height: AppSpace.xs),
          _Bubble(
            bubbleKey: ValueKey<String>('detail.bubble.${exchanges[i].id}.q'),
            side: 'question',
            text: exchanges[i].prompt.text.zh,
            pinyin: exchanges[i].prompt.text.pinyin,
            en: exchanges[i].prompt.text.en,
            first: true,
            playing: '${exchanges[i].id}.q' == widget.playingId,
            onTap: () =>
                widget.onPlay('${exchanges[i].id}.q', exchanges[i].prompt.text.zh),
          ),
          if (exchanges[i].answers.length > 1)
            Padding(
              padding: const EdgeInsets.only(
                top: AppSpace.sm,
                bottom: AppSpace.xxs,
              ),
              child: Align(
                alignment: Alignment.centerRight,
                child: Wrap(
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpace.xs,
                  runSpacing: AppSpace.xs,
                  children: <Widget>[
                    Text(
                      context.t('detail.answerOptions'),
                      style: context.tt.labelSmall?.copyWith(
                        color: context.palette.inkMuted,
                      ),
                    ),
                    for (int j = 0; j < exchanges[i].answers.length; j++)
                      _AnswerChoice(
                        key: ValueKey<String>(
                          'detail.replyOption.${exchanges[i].id}.${j + 1}',
                        ),
                        label: context.tn(
                          'detail.answerOption',
                          <String, String>{'n': '${j + 1}'},
                        ),
                        selected: (_selected[i]).clamp(
                              0,
                              exchanges[i].answers.length - 1,
                            ) ==
                            j,
                        onTap: () => setState(() => _selected[i] = j),
                      ),
                  ],
                ),
              ),
            ),
          Builder(
            builder: (BuildContext context) {
              final int chosen = _selected[i].clamp(
                0,
                exchanges[i].answers.length - 1,
              );
              final ContentItem answer = exchanges[i].answers[chosen];
              return _Bubble(
                bubbleKey: ValueKey<String>(
                  'detail.bubble.${exchanges[i].id}.a${chosen + 1}',
                ),
                side: 'answer',
                text: answer.text.zh,
                pinyin: answer.text.pinyin,
                en: answer.text.en,
                first: true,
                playing:
                    '${exchanges[i].id}.a${chosen + 1}' == widget.playingId,
                onTap: () => widget.onPlay(
                  '${exchanges[i].id}.a${chosen + 1}',
                  answer.text.zh,
                ),
              );
            },
          ),
          const SizedBox(height: AppSpace.md),
        ],
      ],
    );
  }
}

/// 气泡最大宽度：AppScrollView 宽 860、扣掉左右 page padding 后正文可用
/// 820，气泡上限 640，留出对侧呼吸区；长短句都不会拉成通栏。
const double _bubbleMaxWidth = 640;

/// 答组切换按钮：点一下把当前回合的答语气泡真正替换为这一句。
class _AnswerChoice extends StatelessWidget {
  const _AnswerChoice({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: selected ? p.primarySoft : p.surface,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? p.primary : p.line,
            width: AppStroke.hair,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          focusColor: Colors.transparent,
          customBorder: const StadiumBorder(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            child: Text(
              label,
              style: context.tt.labelSmall?.copyWith(
                color: selected ? p.primary : p.inkSecondary,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    this.bubbleKey,
    required this.side,
    required this.text,
    required this.pinyin,
    required this.en,
    required this.first,
    required this.onTap,
    this.playing = false,
  });

  /// 气泡本体的 key，供布局回归测试定位实际着色的气泡矩形。
  final Key? bubbleKey;

  /// question / answer：只决定对齐与强调色，不改变语义。
  final String side;
  final String text;
  final String pinyin;
  final String en;
  final bool first;

  final bool playing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool isAsk = side == 'question';
    final Color bg = isAsk ? p.surface : p.primarySoft;
    final Color fg = isAsk ? p.ink : p.primary;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double available =
            constraints.maxWidth.isFinite ? constraints.maxWidth : 860;
        // 窄屏（<420 可用宽）把对侧留白从 32 收到 16，320 宽设备仍读得舒服。
        final double inset = available < 420 ? AppSpace.lg : AppSpace.x3l;
        final double maxWidth =
            math.min(_bubbleMaxWidth, math.max(0, available - inset));
        return Padding(
          padding: EdgeInsets.only(
            top: AppSpace.xs,
            left: isAsk ? 0 : inset,
            right: isAsk ? inset : 0,
          ),
          child: Align(
            // 问句锚左、答句（含备选说法）锚右：真正的左右交替对话。
            alignment: isAsk ? Alignment.topLeft : Alignment.topRight,
            child: GestureDetector(
              onTap: onTap,
              behavior: HitTestBehavior.opaque,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment:
                      isAsk ? CrossAxisAlignment.start : CrossAxisAlignment.end,
                  children: <Widget>[
                    if (first)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpace.xxs),
                        child: Text(
                          isAsk
                              ? context.t('detail.question')
                              : context.t('detail.answer'),
                          style: context.tt.labelSmall?.copyWith(
                            color: p.inkMuted,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                    Container(
                      key: bubbleKey,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.lg,
                        vertical: AppSpace.md,
                      ),
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(AppRadius.md),
                          topRight: const Radius.circular(AppRadius.md),
                          bottomLeft: Radius.circular(
                              isAsk ? AppRadius.xs : AppRadius.md),
                          bottomRight: Radius.circular(
                              isAsk ? AppRadius.md : AppRadius.xs),
                        ),
                      ),
                      // 无论气泡靠左还是靠右，内部正文、拼音、译文统一左对齐，
                      // 多行中文/英文的左缘才有稳定基线，不会排成右齐参差块。
                      // 右侧小喇叭是「点气泡可听」的显式提示，播放中换成声波。
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  text,
                                  textAlign: TextAlign.start,
                                  style: context.tt.bodyLarge?.copyWith(
                                    color: fg,
                                    height: 1.55,
                                  ),
                                ),
                                if (pinyin.isNotEmpty) ...<Widget>[
                                  const SizedBox(height: 3),
                                  Text(
                                    pinyin,
                                    textAlign: TextAlign.start,
                                    style: context.tt.bodySmall
                                        ?.copyWith(color: p.inkMuted),
                                  ),
                                ],
                                if (en.isNotEmpty) ...<Widget>[
                                  const SizedBox(height: 3),
                                  Text(
                                    en,
                                    textAlign: TextAlign.start,
                                    style: context.tt.bodySmall?.copyWith(
                                      color: isAsk ? p.inkSecondary : p.ink,
                                      height: 1.5,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpace.sm),
                          Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: playing
                                ? PlayingBars(
                                    size: 16,
                                    color: isAsk ? p.primary : p.ink,
                                  )
                                : Icon(
                                    Icons.volume_up_rounded,
                                    size: 16,
                                    color: isAsk ? p.inkMuted : p.primary,
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// 一句话的「同类表达」：从同一组里取相邻的几句，让详情页不至于只剩一行字。
class _RelatedExpressions extends StatelessWidget {
  const _RelatedExpressions({required this.item});

  final ContentItem item;

  @override
  Widget build(BuildContext context) {
    final List<ContentItem> related = <ContentItem>[];
    for (final ExpressionGroup group
        in ContentScope.of(context).bundle.expressions.groups) {
      if (!group.items.any((ContentItem e) => e.id == item.id)) {
        continue;
      }
      for (final ContentItem e in group.items) {
        if (e.id != item.id && related.length < 3) {
          related.add(e);
        }
      }
      break;
    }
    if (related.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SectionHeader(
          title: context.t('detail.related'),
        ),
        AppCard(
          clip: true,
          child: Column(
            children: <Widget>[
              for (final ContentItem e in related)
                AppListTile(
                  title: e.text.zh,
                  subtitle: e.text.pinyin.isEmpty ? null : e.text.pinyin,
                  showDivider: e != related.last,
                  trailing: AppTag(label: e.level, dense: true),
                  onTap: () => Routes.openExpression(context, e, replace: true),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 详情页末尾的「下一站」卡片：一句话说明为什么练、点了去哪。
class _PracticeLinkCard extends StatelessWidget {
  const _PracticeLinkCard({
    required this.kicker,
    required this.title,
    required this.body,
    required this.icon,
    required this.onTap,
  });

  final String kicker;
  final String title;
  final String body;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Material(
      color: p.primarySoft,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.lg),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, size: 19, color: p.primary),
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      kicker,
                      style: context.tt.labelSmall?.copyWith(
                        color: p.inkSecondary,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      title,
                      style: context.tt.titleMedium?.copyWith(
                        color: p.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpace.xs),
                    Text(
                      body,
                      style: context.tt.bodySmall?.copyWith(
                        color: p.inkSecondary,
                        height: 1.6,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.sm),
              Icon(Icons.arrow_forward_rounded, size: 20, color: p.primary),
            ],
          ),
        ),
      ),
    );
  }
}

/// 城市代码 → 中文名。内容契约里城市是固定枚举，UI 侧兜底显示原值。
String _cityLabel(String city) {
  switch (city) {
    case 'kualalumpur':
      return '吉隆坡';
    case 'penang':
      return '槟城';
    case 'melaka':
      return '马六甲';
    case 'sabah':
      return '亚庇';
    default:
      return city;
  }
}
