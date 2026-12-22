import 'package:flutter/material.dart';

import '../../core/app_language.dart';
import '../../core/app_scope.dart';
import '../../design/tokens.dart';

/// 把发布正文按三语锚点拆成独立段落。
///
/// v0.9.5 曾由临时三语合并脚本输出 English → 简体中文 → Bahasa Melayu
/// 三段，并以 `<a id="..."></a>` + 三语 `##` 标题分隔；现行口径已回退为
/// 单语中文发布说明并移除该脚本。这里保留对旧三语正文的兼容解析：识别到
/// 分段标题时按语言选取，当前单语正文或普通短正文没有分段标题时原样回退。
Map<AppLanguage, String> releaseNoteSections(String raw) {
  final String notes = raw.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  final RegExp heading = RegExp(
    r'^(?:<a id="[^"]+"></a>\s*)?##\s+(English|简体中文|Bahasa Melayu)\s*$',
    multiLine: true,
  );
  final List<RegExpMatch> matches = heading.allMatches(notes).toList();
  if (matches.isEmpty) {
    return const <AppLanguage, String>{};
  }
  final Map<AppLanguage, String> out = <AppLanguage, String>{};
  for (int i = 0; i < matches.length; i++) {
    final RegExpMatch match = matches[i];
    final int start = match.end;
    final int end =
        i + 1 < matches.length ? matches[i + 1].start : notes.length;
    String text = notes.substring(start, end);
    // 下一段的锚点被归入上一段尾部；去掉锚点与收尾空行。
    text = text.replaceAll(RegExp(r'<a id="[^"]+"></a>'), '').trim();
    final AppLanguage? language = switch (match.group(1)) {
      'English' => AppLanguage.en,
      '简体中文' => AppLanguage.zh,
      'Bahasa Melayu' => AppLanguage.ms,
      _ => null,
    };
    if (language != null && text.isNotEmpty) {
      out[language] = text;
    }
  }
  return out;
}

/// 更新弹窗里的发布说明：单语轻量 Markdown 排版与独立滚动；遇到旧三语
/// 正文时提供语言预览切换。新 Release 不再维护英文 / 马来文发布说明。
class ReleaseNotesView extends StatefulWidget {
  const ReleaseNotesView({
    super.key,
    required this.notes,
    required this.initialLanguage,
    required this.onOpenUrl,
    this.maxHeight = 320,
    this.panelKey = const ValueKey<String>('update.notesPanel'),
    this.scrollKey = const ValueKey<String>('update.notesScroll'),
  });

  final String notes;
  final AppLanguage initialLanguage;
  final ValueChanged<String> onOpenUrl;
  final double maxHeight;
  final Key panelKey;
  final Key scrollKey;

  @override
  State<ReleaseNotesView> createState() => _ReleaseNotesViewState();
}

class _ReleaseNotesViewState extends State<ReleaseNotesView> {
  final ScrollController _scroll = ScrollController();
  late AppLanguage _language = widget.initialLanguage;

  @override
  void didUpdateWidget(covariant ReleaseNotesView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.notes != widget.notes ||
        oldWidget.initialLanguage != widget.initialLanguage) {
      _language = widget.initialLanguage;
      if (_scroll.hasClients) {
        _scroll.jumpTo(0);
      }
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Map<AppLanguage, String> sections = releaseNoteSections(widget.notes);
    final List<AppLanguage> available = <AppLanguage>[
      for (final AppLanguage lang in AppLanguage.values)
        if ((sections[lang] ?? '').trim().isNotEmpty) lang,
    ];
    final AppLanguage selected = available.contains(_language)
        ? _language
        : (available.isNotEmpty ? available.first : _language);
    final String body = available.isEmpty
        ? widget.notes.trim()
        : sections[selected] ?? sections[available.first] ?? '';

    return Container(
      key: widget.panelKey,
      constraints: BoxConstraints(maxHeight: widget.maxHeight),
      decoration: BoxDecoration(
        color: p.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: p.lineSoft, width: AppStroke.hair),
      ),
      padding: const EdgeInsets.fromLTRB(
        AppSpace.md,
        AppSpace.md,
        AppSpace.xs,
        AppSpace.sm,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.article_outlined, size: 17, color: p.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  context.t('update.notes'),
                  style: context.tt.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (available.length > 1)
                Padding(
                  padding: const EdgeInsets.only(right: AppSpace.sm),
                  child: Wrap(
                    spacing: 4,
                    children: <Widget>[
                      for (final AppLanguage lang in available)
                        _NotesLanguageTab(
                          language: lang,
                          selected: selected == lang,
                          onTap: () => setState(() => _language = lang),
                        ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          Flexible(
            child: Scrollbar(
              controller: _scroll,
              thumbVisibility: true,
              child: SingleChildScrollView(
                key: widget.scrollKey,
                controller: _scroll,
                padding: const EdgeInsets.only(
                  right: AppSpace.sm + 2,
                  bottom: AppSpace.xs,
                ),
                child: ReleaseNotesMarkdown(
                  markdown: body,
                  onOpenUrl: widget.onOpenUrl,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NotesLanguageTab extends StatelessWidget {
  const _NotesLanguageTab({
    required this.language,
    required this.selected,
    required this.onTap,
  });

  final AppLanguage language;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final String short = switch (language) {
      AppLanguage.zh => '中文',
      AppLanguage.en => 'EN',
      AppLanguage.ms => 'BM',
    };
    return Tooltip(
      message: language.nativeLabel,
      child: Semantics(
        button: true,
        selected: selected,
        label: language.nativeLabel,
        excludeSemantics: true,
        child: InkWell(
          key: ValueKey<String>('update.notes.lang.${language.code}'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: AnimatedContainer(
            duration: AppMotion.resolve(context, AppMotion.fast),
            constraints: const BoxConstraints(minHeight: 32, minWidth: 40),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: selected ? p.primarySoft : p.surface,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(
                color: selected ? fade(p.primary, 0.45) : p.line,
                width: AppStroke.hair,
              ),
            ),
            child: Text(
              short,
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

/// 轻量 Markdown 渲染：标题、段落、列表、引用、表格与行内加粗 / 代码 / 链接。
///
/// 只针对发布说明的常见子集，不引入额外依赖；原始 `<a id>` 锚点不展示。
class ReleaseNotesMarkdown extends StatelessWidget {
  const ReleaseNotesMarkdown({
    super.key,
    required this.markdown,
    required this.onOpenUrl,
  });

  final String markdown;
  final ValueChanged<String> onOpenUrl;

  @override
  Widget build(BuildContext context) {
    final String normalized =
        markdown.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final TextStyle body =
        (context.tt.bodySmall ?? const TextStyle(fontSize: 12.5)).copyWith(
      color: context.palette.inkSecondary,
      height: 1.65,
      fontSize: 13,
    );
    final List<Widget> blocks = <Widget>[];
    final List<String> lines = normalized.split('\n');
    final List<String> code = <String>[];
    bool inCode = false;

    void flushCode() {
      if (code.isEmpty) {
        return;
      }
      blocks.add(_codeBlock(context, code.join('\n')));
      code.clear();
    }

    for (final String rawLine in lines) {
      final String trimmed = rawLine.trim();
      if (trimmed.startsWith('```')) {
        if (inCode) {
          flushCode();
          inCode = false;
        } else {
          inCode = true;
        }
        continue;
      }
      if (inCode) {
        code.add(rawLine);
        continue;
      }
      if (trimmed.isEmpty ||
          RegExp(r'^<a id="[^"]+"></a>$').hasMatch(trimmed) ||
          RegExp(r'^-{3,}$').hasMatch(trimmed)) {
        continue;
      }
      if (trimmed.startsWith('### ')) {
        blocks.add(_heading(
            context, trimmed.substring(4).trim(), context.tt.titleSmall, 1.45,
            top: AppSpace.sm, bottom: 4));
        continue;
      }
      if (trimmed.startsWith('## ')) {
        blocks.add(_heading(
            context, trimmed.substring(3).trim(), context.tt.titleSmall, 1.45,
            top: AppSpace.sm + 2, bottom: 6));
        continue;
      }
      if (trimmed.startsWith('# ')) {
        blocks.add(_heading(
            context, trimmed.substring(2).trim(), context.tt.titleMedium, 1.4,
            top: 0, bottom: AppSpace.sm));
        continue;
      }
      if (trimmed.startsWith('> ')) {
        final String quote = trimmed.substring(2).trim();
        blocks.add(Padding(
          padding: const EdgeInsets.only(bottom: 6, left: 2),
          child: Container(
            padding: const EdgeInsets.only(left: AppSpace.sm),
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(color: context.palette.primary, width: 3),
              ),
            ),
            child: _rich(context, quote, body, onOpenUrl),
          ),
        ));
        continue;
      }
      if (trimmed.startsWith('|')) {
        if (RegExp(r'^\|?[\s:|-]+\|?$').hasMatch(trimmed)) {
          continue;
        }
        final String row = trimmed
            .split('|')
            .map((String s) => s.trim())
            .where((String s) => s.isNotEmpty)
            .join(' · ');
        blocks.add(Padding(
          padding: const EdgeInsets.only(bottom: 3),
          child: _rich(context, row, body, onOpenUrl),
        ));
        continue;
      }
      final RegExpMatch? bullet =
          RegExp(r'^(\s*)[-*+]\s+(.*)$').firstMatch(rawLine);
      if (bullet != null) {
        final int level = (bullet.group(1)?.length ?? 0) >= 2 ? 1 : 0;
        blocks.add(_bullet(
          context,
          bullet.group(2) ?? '',
          body,
          onOpenUrl,
          level: level,
        ));
        continue;
      }
      final RegExpMatch? numbered =
          RegExp(r'^(\d+)\.\s+(.*)$').firstMatch(trimmed);
      if (numbered != null) {
        blocks.add(_numbered(
          context,
          numbered.group(1) ?? '1',
          numbered.group(2) ?? '',
          body,
          onOpenUrl,
        ));
        continue;
      }
      blocks.add(Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: _rich(context, trimmed, body, onOpenUrl),
      ));
    }
    if (inCode) {
      flushCode();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: blocks,
    );
  }

  Widget _heading(
    BuildContext context,
    String text,
    TextStyle? style,
    double height, {
    required double top,
    required double bottom,
  }) {
    return Padding(
      padding: EdgeInsets.only(top: top, bottom: bottom),
      child: Text(
        text,
        style: style?.copyWith(
          color: context.palette.ink,
          fontWeight: FontWeight.w700,
          height: height,
        ),
      ),
    );
  }

  Widget _bullet(
    BuildContext context,
    String text,
    TextStyle body,
    ValueChanged<String> onOpenUrl, {
    int level = 0,
  }) {
    final AppPalette p = context.palette;
    return Padding(
      padding: EdgeInsets.only(
        left: level * 16.0,
        bottom: 5,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Container(
              width: 4,
              height: 4,
              decoration: BoxDecoration(
                color: p.primary,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(child: _rich(context, text, body, onOpenUrl)),
        ],
      ),
    );
  }

  Widget _numbered(
    BuildContext context,
    String number,
    String text,
    TextStyle body,
    ValueChanged<String> onOpenUrl,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 24,
            child: Text(
              '$number.',
              style: body.copyWith(
                color: context.palette.primary,
                fontWeight: FontWeight.w700,
                height: 1.65,
              ),
            ),
          ),
          Expanded(child: _rich(context, text, body, onOpenUrl)),
        ],
      ),
    );
  }

  Widget _codeBlock(BuildContext context, String source) {
    final AppPalette p = context.palette;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(AppSpace.sm),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: p.lineSoft, width: AppStroke.hair),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Text(
          source,
          style: context.tt.bodySmall?.copyWith(
            fontFamily: 'monospace',
            color: p.ink,
            height: 1.5,
          ),
        ),
      ),
    );
  }

  Widget _rich(
    BuildContext context,
    String text,
    TextStyle body,
    ValueChanged<String> onOpenUrl,
  ) {
    return RichText(
      textScaler: MediaQuery.textScalerOf(context),
      text: TextSpan(
        style: body,
        children: _inlineSpans(context, text, body, onOpenUrl),
      ),
    );
  }

  List<InlineSpan> _inlineSpans(
    BuildContext context,
    String text,
    TextStyle body,
    ValueChanged<String> onOpenUrl,
  ) {
    final AppPalette p = context.palette;
    final RegExp token = RegExp(
      r'\*\*([^*]+)\*\*|`([^`]+)`|\[([^\]]+)\]\(([^)]+)\)',
    );
    final List<InlineSpan> spans = <InlineSpan>[];
    int cursor = 0;
    for (final RegExpMatch match in token.allMatches(text)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, match.start)));
      }
      if (match.group(1) != null) {
        spans.add(TextSpan(
          text: match.group(1),
          style: body.copyWith(
            fontWeight: FontWeight.w700,
            color: p.ink,
          ),
        ));
      } else if (match.group(2) != null) {
        spans.add(TextSpan(
          text: match.group(2),
          style: body.copyWith(
            fontFamily: 'monospace',
            fontSize: (body.fontSize ?? 13) - 0.5,
            color: p.ink,
            backgroundColor: p.surface,
          ),
        ));
      } else if (match.group(3) != null && match.group(4) != null) {
        final String label = match.group(3)!;
        final String url = match.group(4)!.trim();
        spans.add(WidgetSpan(
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          child: Semantics(
            link: true,
            label: label,
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: url.startsWith('#') ? null : () => onOpenUrl(url),
                child: Text(
                  label,
                  style: body.copyWith(
                    color: p.primary,
                    fontWeight: FontWeight.w600,
                    decoration: TextDecoration.underline,
                    decorationColor: p.primary,
                  ),
                ),
              ),
            ),
          ),
        ));
      }
      cursor = match.end;
    }
    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }
    return spans;
  }
}
