import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/account.dart';
import '../../core/app_language.dart';
import '../../core/app_scope.dart';
import '../../design/tokens.dart';

/// 内置头像预设：Material 图标 + CoverPalette 渐变；也支持用户自己的本机照片。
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
    this.imageBytes,
  });

  final String? presetId;
  final double size;
  final bool selected;
  final VoidCallback? onTap;
  final bool showEditBadge;
  final String? tooltip;

  /// 自定义头像的方形 JPEG 字节；非空时显示照片，否则显示预设图标。
  /// 只在当前设备渲染与保存，不上传。
  final Uint8List? imageBytes;

  @override
  Widget build(BuildContext context) {
    final ProfileAvatarPreset preset = profileAvatarPresetFor(presetId);
    final CoverTone tone = CoverPalette.byIndex(preset.toneIndex);
    final AppPalette p = context.palette;
    final Uint8List? photo =
        imageBytes != null && imageBytes!.isNotEmpty ? imageBytes : null;
    final bool usesPhoto = photo != null;
    final String semanticLabel = tooltip ??
        (usesPhoto
            ? context.t('profile.avatarCustom')
            : preset.label(context.language));
    final double innerSize = size - (selected ? 6 : 0);
    final Widget circle = Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(selected ? 3 : 0),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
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
      child: ClipOval(
        child: usesPhoto
            ? Image.memory(
                photo,
                gaplessPlayback: true,
                fit: BoxFit.cover,
                width: innerSize,
                height: innerSize,
                filterQuality: FilterQuality.medium,
                errorBuilder: (_, __, ___) => _presetCircle(
                  icon: preset.icon,
                  tone: tone,
                  size: innerSize,
                ),
              )
            : _presetCircle(
                icon: preset.icon,
                tone: tone,
                size: innerSize,
              ),
      ),
    );
    final Widget visual = showEditBadge
        ? Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              circle,
              Positioned(
                // 右下角编辑徽标必须完整落在头像外框内；旧版超出 2px 又被
                // Material 的 CircleBorder 裁剪，只剩一个青色半圆。
                right: 0,
                bottom: 0,
                child: Container(
                  key: const ValueKey<String>('profile.avatarEditBadge'),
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
        label: semanticLabel,
        child: visual,
      );
    }
    final Widget interactive = Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      // 不裁剪 Stack：编辑徽标叠在头像右下角，必须保留完整图标。
      clipBehavior: Clip.none,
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
      message: semanticLabel,
      child: Semantics(
        button: true,
        selected: selected,
        label: semanticLabel,
        child: interactive,
      ),
    );
  }

  static Widget _presetCircle({
    required IconData icon,
    required CoverTone tone,
    required double size,
  }) {
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[tone.base, tone.deep],
        ),
      ),
      child: SizedBox(
        width: size,
        height: size,
        child: Center(
          child: Icon(
            icon,
            size: size * 0.46,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

/// 头像选择网格：内置预设 + 用户保存过的自定义照片 + 选图按钮。
///
/// 账号编辑表单与「更换头像」弹层共用。选图/归一化由调用方通过
/// [onPickCustom] 异步完成，避免 UI 组件直接依赖平台插件。
class ProfileAvatarPicker extends StatelessWidget {
  const ProfileAvatarPicker({
    super.key,
    required this.selectedId,
    required this.onSelected,
    this.customImageBytes,
    this.onPickCustom,
    this.onRemoveCustom,
    this.pickingCustom = false,
  });

  final String selectedId;
  final ValueChanged<String> onSelected;
  final Uint8List? customImageBytes;

  /// 打开本机照片选择并保存；由账号表单 / 更换头像弹层提供。
  final VoidCallback? onPickCustom;

  /// 移除已保存自定义照片；没有照片或不允许删除时为 null。
  final VoidCallback? onRemoveCustom;
  final bool pickingCustom;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AppLanguage language = context.language;
    final Uint8List? photo =
        customImageBytes == null || customImageBytes!.isEmpty
            ? null
            : customImageBytes;
    final bool customSelected = photo != null && selectedId == 'custom';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
      spacing: AppSpace.sm,
      runSpacing: AppSpace.sm,
      children: <Widget>[
            if (photo != null)
              _AvatarOption(
                id: 'custom',
                label: context.t('profile.avatarPhotoOption'),
                selected: customSelected,
                imageBytes: photo,
                onTap: () => onSelected('custom'),
              ),
        for (final ProfileAvatarPreset preset in kProfileAvatarPresets)
              _AvatarOption(
                id: preset.id,
            label: preset.label(language),
                selected: preset.id == selectedId,
                presetId: preset.id,
                onTap: () => onSelected(preset.id),
              ),
          ],
        ),
        if (onPickCustom != null) ...<Widget>[
          const SizedBox(height: AppSpace.md),
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              OutlinedButton.icon(
                key: const ValueKey<String>('profile.avatarPickCustom'),
                onPressed: pickingCustom ? null : onPickCustom,
                icon: pickingCustom
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.add_photo_alternate_outlined, size: 18),
                label: Text(
                  context.t(pickingCustom
                      ? 'profile.avatarUploading'
                      : photo == null
                          ? 'profile.avatarPick'
                          : 'profile.avatarReplace'),
                ),
              ),
              if (photo != null && onRemoveCustom != null)
                TextButton(
                  key: const ValueKey<String>('profile.avatarRemoveCustom'),
                  onPressed: pickingCustom ? null : onRemoveCustom,
                  child: Text(context.t('profile.avatarRemove')),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.xs),
          Text(
            context.t('profile.avatarStoredLocally'),
            style: context.tt.labelSmall?.copyWith(
              color: p.inkMuted,
              height: 1.4,
            ),
          ),
        ],
      ],
    );
  }
}

class _AvatarOption extends StatelessWidget {
  const _AvatarOption({
    required this.id,
    required this.label,
    required this.selected,
    required this.onTap,
    this.presetId,
    this.imageBytes,
  });

  final String id;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? presetId;
  final Uint8List? imageBytes;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
            excludeSemantics: true,
            child: InkWell(
        key: ValueKey<String>('profile.avatarOption.$id'),
        onTap: onTap,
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
                  presetId: presetId ?? id,
                  imageBytes: imageBytes,
                        size: 46,
                  selected: selected,
                      ),
                      const SizedBox(height: 6),
                      Text(
                  label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: context.tt.labelSmall?.copyWith(
                    color: selected ? p.primary : p.inkSecondary,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                          height: 1.25,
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
