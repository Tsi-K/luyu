import 'package:flutter/material.dart';

import '../../content/content_models.dart';
import '../../content/content_purpose.dart';
import '../../content/scene_photo.dart';
import '../../core/app_scope.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_tag.dart';
import '../../design/widgets/character_avatar.dart';
import '../../design/widgets/content_audience_tag.dart';

/// 情景对话头图：把话题照片铺成可沉浸的背景，再叠上标题与两位角色。
///
/// 标题放在图上而非另起一块纯色卡，读者进入页面先「到现场」，再读对话。
class DialogueHero extends StatelessWidget {
  const DialogueHero({super.key, required this.scene});

  final DialogueScene scene;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final String topic = sceneTopicName(scene.topic, context.language);
    return Container(
      key: const ValueKey<String>('detail.dialogueHero'),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: p.lineSoft, width: AppStroke.hair),
      ),
      child: SizedBox(
        height: 232,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            ScenePhoto(
              topic: scene.topic,
              width: double.infinity,
              height: 232,
              gradient: true,
            ),
            // 左侧略压暗，保证长标题与小字在明亮照片上仍可读。
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: <Color>[Color(0x73000000), Color(0x00000000)],
                ),
              ),
            ),
            Positioned(
              left: AppSpace.lg,
              right: AppSpace.lg,
              top: AppSpace.md,
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Wrap(
                          spacing: AppSpace.sm,
                          runSpacing: AppSpace.xs,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpace.sm + 2,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.36),
                                borderRadius:
                                    BorderRadius.circular(AppRadius.pill),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.22),
                                ),
                              ),
                              child: Text(
                                topic,
                                style: context.tt.labelSmall?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ),
                            AppTag(label: scene.level, dense: true),
                            ContentAudienceTag(
                              audience: scene.audience,
                              roleId: scene.roleId,
                            ),
                          ],
                        ),
                      ),
                      // 窄屏隐藏头图右上角角色组：上面的话题/分级/适用标签可换行，
                      // 气泡标题里的小头像继续承担「谁在问 / 谁在答」。
                      if (constraints.maxWidth >= 500) ...<Widget>[
                        const SizedBox(width: AppSpace.sm),
                        const _AvatarPair(),
                      ],
                    ],
                  );
                },
              ),
            ),
            Positioned(
              left: AppSpace.lg,
              right: AppSpace.lg,
              bottom: AppSpace.lg,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    scene.title.zh,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.tt.displaySmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                      shadows: const <Shadow>[
                        Shadow(color: Color(0x66000000), blurRadius: 14),
                      ],
                    ),
                  ),
                  if (scene.title.en.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 4),
                    Text(
                      scene.title.en,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.tt.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.88),
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AvatarPair extends StatelessWidget {
  const _AvatarPair();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(4, 4, 6, 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.34),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: const <Widget>[
          CharacterAvatar(role: DialogueAvatarRole.guide, size: 30),
          SizedBox(width: 3),
          CharacterAvatar(role: DialogueAvatarRole.guest, size: 30),
        ],
      ),
    );
  }
}
