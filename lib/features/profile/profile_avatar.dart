import 'package:flutter/material.dart';

import '../../core/account.dart';
import '../../core/app_language.dart';
import '../../core/app_scope.dart';
import '../../design/tokens.dart';

/// 内置头像预设：只用 Material 图标与现有 CoverPalette 渐变，不引入图片上传。
class ProfileAvatarPreset {
  const ProfileAvatarPreset({
    required this.id,
    required this.icon,
    required this.zh,
    required this.en,
    required this.ms,
    required this.toneIndex,
  });

  final String id;
  final IconData icon;
  final String zh;
  final String en;
  final String ms;
  final int toneIndex;

  String label(AppLanguage language) {
    switch (language) {
      case AppLanguage.zh:
        return zh;
      case AppLanguage.en:
        return en;
      case AppLanguage.ms:
        return ms;
    }
  }
}

const List<ProfileAvatarPreset> kProfileAvatarPresets = <ProfileAvatarPreset>[
  ProfileAvatarPreset(
    id: 'compass',
    icon: Icons.explore_rounded,
    zh: '探索者',
    en: 'Explorer',
    ms: 'Peneroka',
    toneIndex: 0,
  ),
  ProfileAvatarPreset(
    id: 'guide',
    icon: Icons.flag_rounded,
    zh: '领路人',
    en: 'Guide',
    ms: 'Pemandu',
    toneIndex: 2,
  ),
  ProfileAvatarPreset(
    id: 'coffee',
    icon: Icons.local_cafe_rounded,
    zh: '咖啡时光',
    en: 'Coffee break',
    ms: 'Rehat kopi',
    toneIndex: 1,
  ),
  ProfileAvatarPreset(
    id: 'book',
    icon: Icons.auto_stories_rounded,
    zh: '书页',
    en: 'Book lover',
    ms: 'Pencinta buku',
    toneIndex: 4,
  ),
  ProfileAvatarPreset(
    id: 'mic',
    icon: Icons.mic_rounded,
    zh: '开口派',
    en: 'Speaker',
    ms: 'Petutur',
    toneIndex: 3,
  ),
  ProfileAvatarPreset(
    id: 'leaf',
    icon: Icons.spa_rounded,
    zh: '慢学者',
    en: 'Steady learner',
    ms: 'Pelajar tenang',
    toneIndex: 5,
  ),
  ProfileAvatarPreset(
    id: 'star',
    icon: Icons.star_rounded,
    zh: '追光者',
    en: 'Goal setter',
    ms: 'Perancang',
    toneIndex: 2,
  ),
  ProfileAvatarPreset(
    id: 'heart',
    icon: Icons.favorite_rounded,
    zh: '暖心服务',
    en: 'Service heart',
    ms: 'Hati penyayang',
    toneIndex: 0,
  ),
];

ProfileAvatarPreset profileAvatarPresetFor(String? id) {
  final String wanted = (id == null || id.trim().isEmpty)
      ? LocalAccount.defaultAvatarId
      : id.trim();
  for (final ProfileAvatarPreset preset in kProfileAvatarPresets) {
    if (preset.id == wanted) {
      return preset;
    }
  }
  return kProfileAvatarPresets.first;
}

/// 圆形渐变头像：可用于首页头像、身份卡和选择器。
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.presetId,
    this.size = 56,
    this.selected = false,
    this.onTap,
    this.showEditBadge = false,
    this.tooltip,
  });

  final String? presetId;
  final double size;
  final bool selected;
  final VoidCallback? onTap;
  final bool showEditBadge;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final ProfileAvatarPreset preset = profileAvatarPresetFor(presetId);
    final CoverTone tone = CoverPalette.byIndex(preset.toneIndex);
    final AppPalette p = context.palette;
    final Widget circle = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[tone.base, tone.deep],
        ),
        border: Border.all(
          color: selected ? p.primary : Colors.transparent,
          width: selected ? 3 : 0,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: p.isDark ? 0.26 : 0.12),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Icon(
        preset.icon,
        size: size * 0.46,
        color: Colors.white,
      ),
    );
    final Widget visual = showEditBadge
        ? Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              circle,
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: p.primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: p.surface, width: 2),
                  ),
                  child: Icon(
                    Icons.edit_rounded,
                    size: 11,
                    color: p.onPrimary,
                  ),
                ),
              ),
            ],
          )
        : circle;
    if (onTap == null) {
      return Semantics(
        image: true,
        label: tooltip ?? preset.label(context.language),
        child: visual,
      );
    }
    final Widget interactive = Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        focusColor: Colors.transparent,
        hoverColor: fade(p.primary, 0.08),
        splashColor: fade(p.primary, 0.12),
        child: visual,
      ),
    );
    return Tooltip(
      message: tooltip ?? preset.label(context.language),
      child: Semantics(
        button: true,
        selected: selected,
        label: tooltip ?? preset.label(context.language),
        child: interactive,
      ),
    );
  }
}

/// 头像选择网格：账号编辑表单与「更换头像」弹层共用。
class ProfileAvatarPicker extends StatelessWidget {
  const ProfileAvatarPicker({
    super.key,
    required this.selectedId,
    required this.onSelected,
  });

  final String selectedId;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AppLanguage language = context.language;
    final ProfileAvatarPreset selected = profileAvatarPresetFor(selectedId);
    return Wrap(
      spacing: AppSpace.sm,
      runSpacing: AppSpace.sm,
      children: <Widget>[
        for (final ProfileAvatarPreset preset in kProfileAvatarPresets)
          Semantics(
            button: true,
            selected: preset.id == selected.id,
            label: preset.label(language),
            excludeSemantics: true,
            child: InkWell(
              key: ValueKey<String>('profile.avatarOption.${preset.id}'),
              onTap: () => onSelected(preset.id),
              borderRadius: BorderRadius.circular(AppRadius.md),
              focusColor: Colors.transparent,
              hoverColor: fade(p.primary, 0.06),
              splashColor: fade(p.primary, 0.1),
              child: SizedBox(
                width: 68,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      ProfileAvatar(
                        presetId: preset.id,
                        size: 46,
                        selected: preset.id == selected.id,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        preset.label(language),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: context.tt.labelSmall?.copyWith(
                          color: preset.id == selected.id
                              ? p.primary
                              : p.inkSecondary,
                          fontWeight: preset.id == selected.id
                              ? FontWeight.w700
                              : FontWeight.w500,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
