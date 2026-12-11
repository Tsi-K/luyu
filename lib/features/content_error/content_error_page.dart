import 'package:flutter/material.dart';

import '../../content/content_validator.dart';
import '../../design/tokens.dart';

/// 内容加载失败页。
///
/// 出现的两种可能：资源没打进包（`assets/content/` 忘了声明），或者 JSON 不符合
/// 契约。两种都必须在开发阶段被看见，所以这里把问题原样列出来，不做「友好化」。
class ContentErrorPage extends StatelessWidget {
  const ContentErrorPage({
    super.key,
    this.message,
    this.issues = const <ContentIssue>[],
    this.onRetry,
  });

  final String? message;
  final List<ContentIssue> issues;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final List<ContentIssue> errors = issues
        .where((ContentIssue i) => i.severity == IssueSeverity.error)
        .toList(growable: false);

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpace.x2l),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: p.danger.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Icon(Icons.report_outlined, color: p.danger),
                  ),
                  const SizedBox(height: AppSpace.lg),
                  Text(
                    '内容没有加载成功',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: p.ink,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: AppSpace.sm),
                  Text(
                    '应用需要读取 assets/content/ 下的内容文件。请确认 '
                    'pubspec.yaml 已声明该目录，并重新运行 python tools/content_build.py。',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: p.inkSecondary,
                          height: 1.7,
                        ),
                  ),
                  if (message != null) ...<Widget>[
                    const SizedBox(height: AppSpace.lg),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppSpace.md),
                      decoration: BoxDecoration(
                        color: p.surfaceMuted,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        border: Border.all(color: p.lineSoft),
                      ),
                      child: SelectableText(
                        message!,
                        style: const TextStyle(fontSize: 12.5, height: 1.5),
                      ),
                    ),
                  ],
                  if (errors.isNotEmpty) ...<Widget>[
                    const SizedBox(height: AppSpace.lg),
                    Text(
                      '${errors.length} 个错误',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: p.ink,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: AppSpace.sm),
                    for (final ContentIssue issue in errors.take(12))
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpace.sm),
                        child: Text(
                          '${issue.code}  ${issue.path}：${issue.message}',
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.5,
                            color: p.inkSecondary,
                          ),
                        ),
                      ),
                  ],
                  if (onRetry != null) ...<Widget>[
                    const SizedBox(height: AppSpace.x2l),
                    FilledButton.icon(
                      onPressed: onRetry,
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('重新加载'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
