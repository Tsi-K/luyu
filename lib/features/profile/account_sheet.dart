import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/account.dart';
import '../../core/app_scope.dart';
import '../../core/level_guide.dart';
import '../../core/proficiency.dart';
import '../../data/mock_data.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_select.dart';
import '../../design/widgets/daily_goal_select.dart';
import 'avatar_media.dart';
import 'profile_avatar.dart';
import 'profile_avatar_cropper.dart';

/// 学习档案编辑面板；首次启动与「我的 → 学习档案」共用同一份表单。
Future<void> showAccountSheet(
  BuildContext context, {
  LocalAccount? initial,
  bool firstRun = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    isDismissible: !firstRun,
    enableDrag: !firstRun,
    backgroundColor: context.palette.canvas,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (BuildContext ctx) =>
        AccountSheet(initial: initial, firstRun: firstRun),
  );
}

class AccountSheet extends StatefulWidget {
  const AccountSheet({super.key, this.initial, this.firstRun = false});

  final LocalAccount? initial;

  /// 首次启动引导：允许「以后再说」，避免把人卡死。
  final bool firstRun;

  @override
  State<AccountSheet> createState() => _AccountSheetState();
}

class _AccountSheetState extends State<AccountSheet> {
  late final TextEditingController _name =
      TextEditingController(text: widget.initial?.name ?? '');
  late final TextEditingController _city =
      TextEditingController(text: widget.initial?.city ?? '吉隆坡');
  late final TextEditingController _bio =
      TextEditingController(text: widget.initial?.bio ?? '');
  late String _level;
  late String _roleId;
  late String _avatarId;
  late String _customAvatarBase64;
  bool _pickingAvatar = false;
  int _goalMinutes = 10;
  bool _seeded = false;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_seeded) {
      return;
    }
    _seeded = true;
    _level = widget.initial?.level ?? context.settings.onboardingLevel;
    _avatarId = widget.initial?.avatarId ?? LocalAccount.defaultAvatarId;
    _customAvatarBase64 = widget.initial?.customAvatar ?? '';
    if (_avatarId == LocalAccount.customAvatarId &&
        _customAvatarBase64.isEmpty) {
      _avatarId = LocalAccount.defaultAvatarId;
    }
    _goalMinutes = context.settings.dailyGoalMinutes;
    final String storedRole = widget.initial?.roleId ?? '';
    _roleId = storedRole.trim().isNotEmpty
        ? storedRole
        : context.settings.onboardingRoleId;
    if (MockData.roleById(_roleId) == null) {
      _roleId = 'guide';
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _city.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final String name = _name.text.trim();
    if (name.isEmpty || _saving) {
      return;
    }
    setState(() => _saving = true);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    await context.account.save(
      name: name,
      city: _city.text,
      level: _level,
      roleId: _roleId,
      avatarId: _avatarId,
      customAvatar: _customAvatarBase64,
      bio: _bio.text,
    );
    context.settings.saveOnboardingProfile(
      roleId: _roleId,
      level: _level,
      goalMinutes: _goalMinutes,
    );
    if (!mounted) {
      return;
    }
    Navigator.of(context).pop();
    messenger.showSnackBar(
      SnackBar(content: Text(context.t('account.saved'))),
    );
  }

  Uint8List? get _customAvatarBytes {
    if (_customAvatarBase64.isEmpty) {
      return null;
    }
    try {
      final Uint8List bytes = base64Decode(_customAvatarBase64);
      return bytes.isEmpty ? null : bytes;
    } on FormatException {
      return null;
    }
  }

  Future<void> _pickCustomAvatar() async {
    if (_pickingAvatar) {
      return;
    }
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    setState(() => _pickingAvatar = true);
    try {
      final Uint8List? raw = await chooseAvatarPhotoBytes();
      if (raw == null || !mounted) {
        return;
      }
      final AvatarCropSource source = prepareAvatarCropSource(raw);
      // 进入裁切对话框后不再让表单里的按钮持续转圈（对话框是模态的）。
      if (mounted) {
        setState(() => _pickingAvatar = false);
      }
      final Uint8List? bytes =
          await showAvatarCropDialog(context, source: source);
      if (bytes == null || !mounted) {
        // 取消裁切：不产生新的头像字节，表单里的旧头像保持不变。
        return;
      }
      setState(() {
        _customAvatarBase64 = base64Encode(bytes);
        _avatarId = LocalAccount.customAvatarId;
      });
    } on Object catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text(context.t(avatarImageErrorKey(e)))),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _pickingAvatar = false);
      }
    }
  }

  void _removeCustomAvatar() {
    setState(() {
      _customAvatarBase64 = '';
      if (_avatarId == LocalAccount.customAvatarId) {
        _avatarId = LocalAccount.defaultAvatarId;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Padding(
      padding: EdgeInsets.only(
        left: AppSpace.page,
        right: AppSpace.page,
        top: AppSpace.lg,
        bottom: MediaQuery.of(context).viewInsets.bottom + AppSpace.xl,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              widget.initial == null
                  ? context.t('account.create')
                  : context.t('account.title'),
              style: context.tt.titleLarge,
            ),
            const SizedBox(height: AppSpace.xs),
            Text(
              context.t('account.privacy'),
              style: context.tt.bodySmall?.copyWith(color: p.inkMuted),
            ),
            const SizedBox(height: AppSpace.lg),
            // 首次引导只收集开始学习必需的信息；头像、签名与每日目标
            // 在「我的 → 编辑资料」里随时补充，避免首启面板过长。
            if (!widget.firstRun) ...<Widget>[
              Text(
                context.t('account.avatar'),
                style: context.tt.labelMedium?.copyWith(color: p.inkMuted),
              ),
              const SizedBox(height: AppSpace.sm),
              ProfileAvatarPicker(
                selectedId: _avatarId,
                onSelected: (String id) => setState(() => _avatarId = id),
                customImageBytes: _customAvatarBytes,
                onPickCustom: _pickCustomAvatar,
                onRemoveCustom: _removeCustomAvatar,
                pickingCustom: _pickingAvatar,
              ),
              const SizedBox(height: AppSpace.md),
            ],
            TextField(
              controller: _name,
              autofocus: widget.initial == null,
              style: context.tt.bodyLarge,
              decoration: InputDecoration(
                labelText: context.t('account.name'),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: AppSpace.md),
            TextField(
              controller: _city,
              style: context.tt.bodyLarge,
              decoration: InputDecoration(
                labelText: context.t('account.city'),
                border: const OutlineInputBorder(),
              ),
            ),
            if (!widget.firstRun) ...<Widget>[
              const SizedBox(height: AppSpace.md),
              TextField(
                key: const Key('account.bioField'),
                controller: _bio,
                maxLength: 40,
                maxLines: 2,
                minLines: 1,
                style: context.tt.bodyMedium,
                decoration: InputDecoration(
                  labelText: context.t('account.bio'),
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
            const SizedBox(height: AppSpace.lg),
            Text(
              context.t('account.role'),
              style: context.tt.labelMedium?.copyWith(color: p.inkMuted),
            ),
            const SizedBox(height: AppSpace.xs),
            Text(
              context.t('account.roleHint'),
              style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
            ),
            const SizedBox(height: AppSpace.sm),
            AppSelect<String>(
              fieldKey: const Key('account.roleSelect'),
              semanticLabel: context.t('account.role'),
              value: _roleId,
              options: <AppSelectOption<String>>[
                for (final role in MockData.roles)
                  AppSelectOption<String>(
                    value: role.id,
                    label: role.name.of(context.language),
                    optionKey: ValueKey<String>('account.role.${role.id}'),
                  ),
              ],
              onChanged: (String id) => setState(() => _roleId = id),
            ),
            const SizedBox(height: AppSpace.lg),
            Text(
              context.t('account.level'),
              style: context.tt.labelMedium?.copyWith(color: p.inkMuted),
            ),
            const SizedBox(height: AppSpace.sm),
            AppSelect<String>(
              fieldKey: const Key('account.levelSelect'),
              semanticLabel: context.t('account.level'),
              value: _level,
              options: <AppSelectOption<String>>[
                for (final String level
                    in CefrLevel.ordered.map((CefrLevel l) => l.code))
                  AppSelectOption<String>(
                    value: level,
                    label: levelLabel(context, level),
                    optionKey: ValueKey<String>('account.level.$level'),
                  ),
              ],
              onChanged: (String level) => setState(() => _level = level),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => showLevelGuideSheet(context),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(44, 40),
                ),
                child: Text(context.t('account.levelGuide')),
              ),
            ),
            if (!widget.firstRun) ...<Widget>[
              const SizedBox(height: AppSpace.md),
              Text(
                context.t('account.goal'),
                style: context.tt.labelMedium?.copyWith(color: p.inkMuted),
              ),
              const SizedBox(height: AppSpace.sm),
              DailyGoalSelect(
                fieldKey: const Key('account.goalSelect'),
                value: _goalMinutes,
                onChanged: (int minutes) =>
                    setState(() => _goalMinutes = minutes),
              ),
            ],
            const SizedBox(height: AppSpace.xl),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(context.t('account.save')),
              ),
            ),
            if (widget.firstRun)
              Align(
                alignment: Alignment.center,
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(context.t('account.later')),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
