import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:lvyu/app.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/core/account.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/features/profile/avatar_media.dart';
import 'package:lvyu/features/profile/profile_avatar.dart';
import 'package:lvyu/features/profile/profile_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 构造左右两色的宽图：居中裁方时保留中间交界，方便验证不是拉伸整张图。
Uint8List _landscapePng() {
  final img.Image source = img.Image(width: 600, height: 300);
  img.fill(source, color: img.ColorRgb8(30, 110, 230));
  img.fillRect(
    source,
    x1: 0,
    y1: 0,
    x2: 299,
    y2: 299,
    color: img.ColorRgb8(230, 40, 40),
  );
  return img.encodePng(source);
}

String _storedAccountJson(String customBase64, {String avatarId = 'custom'}) {
  return jsonEncode(<String, Object?>{
    'name': '阿明',
    'city': '吉隆坡',
    'level': 'A1',
    'roleId': 'guide',
    'avatarId': avatarId,
    'customAvatar': customBase64,
    'bio': '',
    'createdAt': '2026-01-01T00:00:00.000',
  });
}

void main() {
  test('自定义头像本地归一化：居中裁成 256 方形 JPEG，保留中心主体', () {
    final Uint8List normalized = prepareAvatarJpeg(_landscapePng());
    expect(normalized.length, lessThan(kAvatarStoredMaxBytes));
    expect(normalized.sublist(0, 2), <int>[0xFF, 0xD8],
        reason: '应输出 JPEG，适合小体积持久化');
    final img.Image decoded = img.decodeJpg(normalized)!;
    expect(decoded.width, kAvatarOutputSize);
    expect(decoded.height, kAvatarOutputSize);
    final img.Pixel left = decoded.getPixel(40, 128);
    final img.Pixel right = decoded.getPixel(216, 128);
    expect(left.r, greaterThan(left.b), reason: '原图左半红色落在裁切后左侧');
    expect(right.b, greaterThan(right.r), reason: '原图右半蓝色落在裁切后右侧，说明是居中方形裁切');
  });

  test('自定义头像拒绝空/损坏/超限输入，错误只返回本地化提示键', () {
    expect(
      () => prepareAvatarJpeg(Uint8List(0)),
      throwsA(isA<AvatarImageException>().having(
          (AvatarImageException e) => e.reason,
          'reason',
          AvatarImageError.empty)),
    );
    expect(
      () => prepareAvatarJpeg(Uint8List.fromList(<int>[1, 2, 3, 4, 5])),
      throwsA(isA<AvatarImageException>().having(
          (AvatarImageException e) => e.reason,
          'reason',
          AvatarImageError.invalid)),
    );
    final Uint8List oversized = Uint8List(kAvatarSourceMaxBytes + 1);
    Object error;
    try {
      prepareAvatarJpeg(oversized);
      error = const Object();
    } catch (e) {
      error = e;
    }
    expect(error, isA<AvatarImageException>());
    expect(avatarImageErrorKey(error), 'profile.avatarTooLarge');
    expect(
        avatarImageErrorKey(
            const AvatarImageException(AvatarImageError.invalid)),
        'profile.avatarInvalid');
  });

  test('自定义头像随账号 JSON 保存/读取；损坏、超长与缺失数据回退默认预设', () async {
    final Uint8List jpeg = prepareAvatarJpeg(_landscapePng());
    final String base64Jpeg = base64Encode(jpeg);
    SharedPreferences.setMockInitialValues(<String, Object>{
      'lvyu.account.v1': _storedAccountJson(base64Jpeg),
    });
    final AccountController controller = AccountController();
    addTearDown(controller.dispose);
    await controller.load();
    expect(controller.account!.avatarId, 'custom');
    expect(controller.account!.customAvatar, base64Jpeg);
    expect(controller.account!.customAvatarBytes, jpeg);

    // 切回预设不应删掉用户拍过的照片，之后可重新选回「我的照片」。
    await controller.updatePersonalization(avatarId: 'guide');
    expect(controller.account!.avatarId, 'guide');
    expect(controller.account!.customAvatarBytes, jpeg);
    await controller.updatePersonalization(avatarId: 'custom');
    expect(controller.account!.avatarId, 'custom');
    // 移除照片同时从 custom 回退到默认方向标。
    await controller.updatePersonalization(
        avatarId: 'custom', customAvatar: '');
    expect(controller.account!.avatarId, 'compass');
    expect(controller.account!.customAvatar, isEmpty);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final LocalAccount stored = LocalAccount.fromJson(
      jsonDecode(prefs.getString('lvyu.account.v1')!) as Map<String, Object?>,
    );
    expect(stored.avatarId, 'compass');
    expect(stored.customAvatar, '');

    expect(
      LocalAccount.fromJson(<String, Object?>{
        'name': '阿明',
        'avatarId': 'custom',
        'customAvatar': '%%%not-base64%%%',
      }).avatarId,
      LocalAccount.defaultAvatarId,
    );
    expect(
      LocalAccount.fromJson(<String, Object?>{
        'name': '阿明',
        'avatarId': 'custom',
        'customAvatar': List<String>.filled(
          LocalAccount.customAvatarMaxEncodedLength + 1,
          'A',
        ).join(),
      }).avatarId,
      LocalAccount.defaultAvatarId,
    );
  });

  testWidgets('自定义头像显示在「我的」与首页，编辑徽标完整位于头像内（不再半圆）', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 1000);
    addTearDown(tester.view.reset);
    final Uint8List jpeg = prepareAvatarJpeg(_landscapePng());
    final String encoded = base64Encode(jpeg);
    SharedPreferences.setMockInitialValues(<String, Object>{
      'lvyu.account.v1': _storedAccountJson(encoded),
      'lvyu.onboarded.v1': true,
    });
    await tester.pumpWidget(LvyuApp(
      askProfile: false,
      repository: ContentRepository(
        loader: (String path) async => File(path).readAsStringSync(),
      ),
    ));
    await tester.pumpAndSettle();

    final Finder avatarFinder = find.descendant(
      of: find.byKey(const ValueKey<String>('home.avatar')),
      matching: find.byType(ProfileAvatar),
    );
    ProfileAvatar avatar = tester.widget<ProfileAvatar>(avatarFinder);
    expect(avatar.imageBytes, jpeg, reason: '首页右上头像显示同一张自定义照片');
    expect(avatar.presetId, 'custom');

    await tester.tap(find.byKey(const ValueKey<String>('sideRail.item.4')));
    await tester.pumpAndSettle();
    final Finder profileAvatar = find.byKey(const Key('profile.avatar'));
    avatar = tester.widget<ProfileAvatar>(profileAvatar);
    expect(avatar.imageBytes, jpeg);
    expect(
      find.descendant(of: profileAvatar, matching: find.byType(Image)),
      findsOneWidget,
    );
    final Rect avatarRect = tester.getRect(profileAvatar);
    final Rect badgeRect = tester.getRect(
      find.byKey(const ValueKey<String>('profile.avatarEditBadge')),
    );
    expect(badgeRect.right, lessThanOrEqualTo(avatarRect.right + 0.1));
    expect(badgeRect.bottom, lessThanOrEqualTo(avatarRect.bottom + 0.1));
    expect(badgeRect.width, 22);
    expect(badgeRect.height, 22,
        reason: '整个圆形编辑徽标完整叠在头像内，不再被 CircleBorder 裁成半圆');

    await tester.tap(profileAvatar);
    await tester.pumpAndSettle();
    expect(find.text('我的照片'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('profile.avatarPickCustom')),
        findsOneWidget);
    expect(find.byKey(const ValueKey<String>('profile.avatarOption.custom')),
        findsOneWidget);
    expect(find.byKey(const ValueKey<String>('profile.avatarRemoveCustom')),
        findsOneWidget);

    // 切回内置预设：两侧头像立即换成图标，照片仍可用于重新选回。
    await tester.tap(
      find.byKey(const ValueKey<String>('profile.avatarOption.guide')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile.avatarDone')));
    await tester.pumpAndSettle();
    final BuildContext profileContext =
        tester.element(find.byType(ProfilePage));
    final LocalAccount current = AppScope.of(profileContext).account.account!;
    expect(current.avatarId, 'guide');
    expect(current.customAvatarBytes, jpeg, reason: '换回预设不销毁用户的照片数据，可再切回自定义');
    avatar = tester.widget<ProfileAvatar>(profileAvatar);
    expect(avatar.imageBytes, isNull);
    expect(avatar.presetId, 'guide');
    expect(
      find.descendant(of: profileAvatar, matching: find.byType(Image)),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });
}
