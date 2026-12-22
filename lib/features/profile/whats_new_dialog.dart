import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_meta.dart';
import '../../core/app_scope.dart';
import '../../design/tokens.dart';
import 'release_notes_view.dart';

/// 读取随安装包内置的完整更新说明。
///
/// 必须显式按 UTF-8 严格解码：任何非法字节都直接报错重试，绝不使用带替换
/// 字符的宽松解码或平台默认编码，避免中文发布说明在弹窗里变成乱码。
Future<String> loadBundledReleaseNotes({
  AssetBundle? bundle,
  String asset = 'assets/release_notes/notes.md',
}) async {
  final ByteData data = await (bundle ?? rootBundle).load(asset);
  final List<int> bytes = data.buffer.asUint8List(
    data.offsetInBytes,
    data.lengthInBytes,
  );
  final String decoded = utf8.decode(bytes, allowMalformed: false);
  final String text =
      decoded.startsWith('\uFEFF') ? decoded.substring(1) : decoded;
  if (text.trim().isEmpty) {
    throw const FormatException('empty release notes');
  }
  return text;
}

/// 「更新内容」弹窗：离线展示当前版本的完整发布说明。
///
/// 与更新检查共用 [ReleaseNotesView] 的 Markdown 排版和内部滚动，但内容来自
/// 安装包内置资源，不依赖 GitHub 是否可访问；也可以注入远端正文（更新检查
/// 已拿到新版说明时）来完整阅读。
class WhatsNewDialog extends StatefulWidget {
  const WhatsNewDialog({
    super.key,
    this.initialNotes,
    this.displayVersion,
    this.notesLoader,
    this.openUrl,
  });

  /// 已有正文（例如更新检查拿到的新版说明）；为空时读取内置资源。
  final String? initialNotes;

  /// 标题旁显示的版本号；默认当前 [AppMeta.version]。
  final String? displayVersion;

  /// 测试可注入的正文读取器。
  final Future<String> Function()? notesLoader;

  /// 测试可注入的外部链接打开行为。
  final Future<bool> Function(Uri uri)? openUrl;

  @override
  State<WhatsNewDialog> createState() => _WhatsNewDialogState();
}

class _WhatsNewDialogState extends State<WhatsNewDialog> {
  late Future<String> _notes = _load();
  late final Future<bool> Function(Uri) _openUrl =
      widget.openUrl ?? _launchExternally;

  static Future<bool> _launchExternally(Uri uri) {
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<String> _load() {
    final String? inline = widget.initialNotes?.trim();
    if (inline != null && inline.isNotEmpty) {
      return Future<String>.value(inline);
    }
    final Future<String> Function()? loader = widget.notesLoader;
    if (loader != null) {
      return loader();
    }
    return loadBundledReleaseNotes();
  }

  @override
  void didUpdateWidget(covariant WhatsNewDialog oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialNotes != widget.initialNotes ||
        oldWidget.notesLoader != widget.notesLoader) {
      _notes = _load();
    }
  }

  void _retry() {
    setState(() {
      _notes = _load();
    });
  }

  Future<void> _open(String url) async {
    final bool ok = await _openUrl(Uri.parse(url));
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(url)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final double screenHeight = MediaQuery.sizeOf(context).height;
    final String version = widget.displayVersion ?? AppMeta.version;
    final double panelHeight =
        (screenHeight * 0.88 - 188).clamp(180.0, 560.0).toDouble();
    return Dialog(
      key: const ValueKey<String>('update.whatsNewDialog'),
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpace.lg,
        vertical: AppSpace.lg,
      ),
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        side: BorderSide(color: p.lineSoft, width: AppStroke.hair),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.lg,
            AppSpace.lg,
            AppSpace.lg,
            AppSpace.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 38,
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: p.primarySoft,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Icon(
                      Icons.auto_stories_rounded,
                      size: 21,
                      color: p.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          context.t('update.whatsNew'),
                          style: context.tt.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          context.tn(
                            'update.whatsNewVersion',
                            <String, String>{'version': version},
                          ),
                          style: context.tt.bodySmall?.copyWith(
                            color: p.inkSecondary,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    key: const ValueKey<String>('update.whatsNewClose'),
                    tooltip: context.t('update.whatsNewClose'),
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon:
                        Icon(Icons.close_rounded, size: 20, color: p.inkMuted),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.md),
              FutureBuilder<String>(
                future: _notes,
                builder: (
                  BuildContext context,
                  AsyncSnapshot<String> snapshot,
                ) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return SizedBox(
                      height: panelHeight,
                      child: Center(
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: p.primary,
                        ),
                      ),
                    );
                  }
                  if (snapshot.hasError || !snapshot.hasData) {
                    return SizedBox(
                      height: panelHeight,
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              Icons.error_outline_rounded,
                              size: 30,
                              color: p.danger,
                            ),
                            const SizedBox(height: AppSpace.sm),
                            Text(
                              context.t('update.whatsNewFailed'),
                              textAlign: TextAlign.center,
                              style: context.tt.bodySmall?.copyWith(
                                color: p.inkSecondary,
                              ),
                            ),
                            const SizedBox(height: AppSpace.sm),
                            OutlinedButton.icon(
                              key: const ValueKey<String>(
                                'update.whatsNewRetry',
                              ),
                              onPressed: _retry,
                              icon: const Icon(Icons.refresh_rounded, size: 17),
                              label: Text(context.t('common.retry')),
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      ReleaseNotesView(
                        notes: snapshot.data!,
                        initialLanguage: context.language,
                        onOpenUrl: (String url) => unawaited(_open(url)),
                        maxHeight: panelHeight,
                        panelKey: const ValueKey<String>(
                          'update.whatsNewNotesPanel',
                        ),
                        scrollKey: const ValueKey<String>(
                          'update.whatsNewScroll',
                        ),
                      ),
                      const SizedBox(height: AppSpace.xs),
                      Row(
                        children: <Widget>[
                          Icon(
                            Icons.offline_pin_outlined,
                            size: 14,
                            color: p.inkMuted,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              context.t('update.whatsNewBuiltIn'),
                              style: context.tt.labelSmall?.copyWith(
                                color: p.inkMuted,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: AppSpace.md),
              Wrap(
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpace.sm,
                runSpacing: AppSpace.xs,
                children: <Widget>[
                  TextButton(
                    key: const ValueKey<String>('update.whatsNewReleases'),
                    onPressed: () => unawaited(_open(AppMeta.releasesUrl)),
                    child: Text(context.t('update.openReleases')),
                  ),
                  FilledButton(
                    key: const ValueKey<String>('update.whatsNewDone'),
                    onPressed: () => Navigator.of(context).maybePop(),
                    child: Text(context.t('update.whatsNewClose')),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
