import 'package:flutter/material.dart';

import '../../content/content_taxonomy.dart';
import '../../core/app_scope.dart';
import 'app_tag.dart';

/// 当前档案岗位：优先用学习档案里的 roleId，旧档案则退回引导时保存的岗位。
String currentContentRole(BuildContext context) {
  final String fromAccount =
      context.account.account?.roleId.trim() ?? '';
  return fromAccount.isNotEmpty
      ? fromAccount
      : context.settings.onboardingRoleId.trim();
}

/// 内容排序：通用 → 我的职业 → 其他职业 → 其他。
int contentAudienceRank(
  ContentAudience audience,
  String? roleId,
  String currentRole,
) {
  if (audience == ContentAudience.general) {
    return 0;
  }
  if (audience == ContentAudience.other) {
    return 3;
  }
  return currentRole.isNotEmpty && roleId == currentRole ? 1 : 2;
}

/// 通用 / 职业 / 其他标签。
///
/// 职业内容若正好对应档案岗位，用主色与「我的职业」强化；其他岗位只做低对比
/// 的「其他职业」，通用内容排在最前，其他职业仍保留为可选内容。
class ContentAudienceTag extends StatelessWidget {
  const ContentAudienceTag({
    super.key,
    required this.audience,
    this.roleId,
    this.dense = true,
  });

  final ContentAudience audience;
  final String? roleId;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final String currentRole = currentContentRole(context);
    final bool mine = audience == ContentAudience.role &&
        currentRole.isNotEmpty &&
        roleId == currentRole;
    final String label;
    final AppTagTone tone;
    final IconData? icon;
    switch (audience) {
      case ContentAudience.general:
        label = context.t('taxonomy.general');
        tone = AppTagTone.neutral;
        icon = Icons.public_rounded;
        break;
      case ContentAudience.role:
        if (mine) {
          label = context.t('taxonomy.myRole');
          tone = AppTagTone.primary;
          icon = Icons.work_rounded;
        } else if (currentRole.isEmpty) {
          label = context.t('taxonomy.role');
          tone = AppTagTone.neutral;
          icon = Icons.work_outline_rounded;
        } else {
          label = context.t('taxonomy.otherRole');
          tone = AppTagTone.neutral;
          icon = Icons.work_outline_rounded;
        }
        break;
      case ContentAudience.other:
        label = context.t('taxonomy.other');
        tone = AppTagTone.sand;
        icon = Icons.auto_awesome_outlined;
        break;
    }
    return AppTag(
      label: label,
      tone: tone,
      dense: dense,
      icon: icon,
    );
  }
}
