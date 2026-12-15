import 'package:flutter/material.dart';

import '../../../content/content_models.dart';
import '../../../content/guide_photo.dart';
import '../../../core/app_scope.dart';
import '../../../core/router.dart';
import '../../../design/tokens.dart';

/// 口语题与来源讲解的连线：开口之前可以先回去读一遍整篇原稿。
class ScriptLinkCard extends StatelessWidget {
  const ScriptLinkCard({super.key, required this.script});

  final GuideScript script;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Material(
      color: p.primarySoft,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Routes.openGuide(context, script),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.sm),
          child: Row(
            children: <Widget>[
              GuideThumb(id: script.id, size: 46),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      context.t('oral.scriptLink'),
                      style: context.tt.labelSmall?.copyWith(
                        color: p.inkSecondary,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      script.title.zh,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.tt.titleSmall?.copyWith(
                        color: p.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.xs),
              Icon(Icons.chevron_right_rounded, size: 20, color: p.primary),
            ],
          ),
        ),
      ),
    );
  }
}
