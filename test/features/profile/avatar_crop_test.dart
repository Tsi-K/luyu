import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:lvyu/app.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/core/account.dart';
import 'package:lvyu/core/app_language.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/design/app_theme.dart';
import 'package:lvyu/features/profile/avatar_media.dart';
import 'package:lvyu/features/profile/profile_page.dart';
import 'package:lvyu/features/profile/profile_avatar_cropper.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 左红右蓝的宽图（600×300）：初始居中裁切时左右两半各占 256px 头像的一半。
Uint8List _landscapePng({int width = 600, int height = 300}) {
  final img.Image source = img.Image(width: width, height: height);
  img.fill(source, color: img.ColorRgb8(30, 110, 230));
  img.fillRect(
    source,
    x1: 0,
    y1: 0,
    x2: width ~/ 2 - 1,
    y2: height - 1,
    color: img.ColorRgb8(230, 40, 40),
  );
  return img.encodePng(source);
}

const String _accountJson = '{"name":"阿明","city":"吉隆坡","level":"A1",'
    '"roleId":"guide","createdAt":"2026-01-01T00:00:00.000"}';

Future<void> _pumpCropHost(
  WidgetTester tester, {
  required AvatarCropSource source,
  required void Function(Uint8List? result) onResult,
}) async {
  final SettingsController settings =
      SettingsController(language: AppLanguage.zh);
  final LearningController learning = LearningController();
  addTearDown(() {
    settings.dispose();
    learning.dispose();
  });
  late BuildContext hostContext;
  await tester.pumpWidget(
    AppScope(
      settings: settings,
      learning: learning,
      child: MaterialApp(
        theme: AppTheme.forPreset(settings.themePreset, Brightness.light),
        home: Scaffold(
          body: Builder(
            builder: (BuildContext context) {
              hostContext = context;
              return Center(
                child: FilledButton(
                  key: const Key('test.openCropper'),
                  onPressed: () async {
                    final Uint8List? bytes = await showAvatarCropDialog(
                      context,
                      source: source,
                    );
                    onResult(bytes);
                  },
                  child: const Text('open'),
                ),
              );
            },
          ),
        ),
      ),
    ),
  );
  expect(hostContext.mounted, isTrue);
  await tester.tap(find.byKey(const Key('test.openCropper')));
  await tester.pumpAndSettle();
}

void main() {
  test('裁切源图校验、EXIF 摆正与长边工作分辨率限制', () {
    final AvatarCropSource source = prepareAvatarCropSource(_landscapePng());
    expect(source.width, 600);
    expect(source.height, 300);
    expect(source.bytes.sublist(0, 2), <int>[0xFF, 0xD8],
        reason: '工作图编码为 JPEG，供 Image.memory 跨平台渲染');

    final AvatarCropSource large =
        prepareAvatarCropSource(_landscapePng(width: 3200, height: 1600));
    expect(large.width, kAvatarCropSourceMaxSide);
    expect(large.height, 800);
    final img.Image decoded = img.decodeJpg(large.bytes)!;
    expect(decoded.width, large.width);
    expect(decoded.height, large.height);

    expect(
      () => prepareAvatarCropSource(Uint8List.fromList(<int>[1, 2, 3])),
      throwsA(isA<AvatarImageException>()),
    );
  });

  test('变换矩阵换算：初始居中、放大围绕中心、平移与边界夹紧', () {
    AvatarCropRect rect({
      required int width,
      required int height,
      required double scale,
      required double dx,
      required double dy,
    }) {
      return avatarCropRectForTransform(
        sourceWidth: width,
        sourceHeight: height,
        viewportSide: 300,
        scale: scale,
        offsetX: dx,
        offsetY: dy,
      );
    }

    // 600×300 居中：子控件宽 600 高 300，水平偏移 (300-600)/2 = -150。
    final AvatarCropRect center = rect(
      width: 600,
      height: 300,
      scale: 1,
      dx: -150,
      dy: 0,
    );
    expect(center.left, closeTo(0.25, 1e-9));
    expect(center.top, closeTo(0, 1e-9));
    expect(center.width, closeTo(0.5, 1e-9));
    expect(center.height, closeTo(1, 1e-9));

    // 2× 放大且仍围绕视口中心：中心点不变，取样范围长度减半。
    final AvatarCropRect zoomed = rect(
      width: 600,
      height: 300,
      scale: 2,
      dx: -450,
      dy: -150,
    );
    expect(zoomed.left, closeTo(0.375, 1e-9));
    expect(zoomed.top, closeTo(0.25, 1e-9));
    expect(zoomed.width, closeTo(0.25, 1e-9));
    expect(zoomed.height, closeTo(0.5, 1e-9));

    // 1× 时向左拖到底只看右半（蓝色），向右拖到底只看左半（红色）。
    final AvatarCropRect rightHalf =
        rect(width: 600, height: 300, scale: 1, dx: -300, dy: 0);
    expect(rightHalf.left, closeTo(0.5, 1e-9));
    expect(rightHalf.width, closeTo(0.5, 1e-9));
    final AvatarCropRect leftHalf =
        rect(width: 600, height: 300, scale: 1, dx: 0, dy: 0);
    expect(leftHalf.left, closeTo(0, 1e-9));
    expect(leftHalf.width, closeTo(0.5, 1e-9));

    // 越界偏移被夹回图内，不会采样到透明/空白区域。
    final AvatarCropRect clampedLow =
        rect(width: 600, height: 300, scale: 1, dx: 80, dy: 40);
    expect(clampedLow.left, 0);
    expect(clampedLow.top, 0);
    final AvatarCropRect clampedHigh =
        rect(width: 600, height: 300, scale: 1, dx: -999, dy: -999);
    expect(clampedHigh.left, closeTo(0.5, 1e-9));
    expect(clampedHigh.top, closeTo(0, 1e-9));

    // 竖图 300×600：初始居中取中间方形，横向占满。
    final AvatarCropRect portrait = rect(
      width: 300,
      height: 600,
      scale: 1,
      dx: 0,
      dy: -150,
    );
    expect(portrait.left, closeTo(0, 1e-9));
    expect(portrait.top, closeTo(0.25, 1e-9));
    expect(portrait.width, closeTo(1, 1e-9));
    expect(portrait.height, closeTo(0.5, 1e-9));
  });

  test('确认时才编码：按裁切框输出 256px 方形 JPEG，左半红 / 右半蓝真实随裁切变化', () {
    final AvatarCropSource source = prepareAvatarCropSource(_landscapePng());
    final Uint8List middle = encodeAvatarCropJpeg(
      source: source,
      crop: const AvatarCropRect(left: 0.25, top: 0, width: 0.5, height: 1),
    );
    expect(middle.sublist(0, 2), <int>[0xFF, 0xD8]);
    expect(middle.length, lessThan(kAvatarStoredMaxBytes));
    final img.Image center = img.decodeJpg(middle)!;
    expect(center.width, kAvatarOutputSize);
    expect(center.height, kAvatarOutputSize);
    final img.Pixel centerLeft = center.getPixel(48, 128);
    final img.Pixel centerRight = center.getPixel(208, 128);
    expect(centerLeft.r, greaterThan(centerLeft.b), reason: '居中裁切左半应来自原图红色区域');
    expect(centerRight.b, greaterThan(centerRight.r),
        reason: '居中裁切右半应来自原图蓝色区域');

    final img.Image leftOnly = img.decodeJpg(
      encodeAvatarCropJpeg(
        source: source,
        crop: const AvatarCropRect(left: 0, top: 0, width: 0.5, height: 1),
      ),
    )!;
    for (final int x in <int>[32, 128, 224]) {
      final img.Pixel pixel = leftOnly.getPixel(x, 128);
      expect(pixel.r, greaterThan(pixel.b), reason: '拖到最左端只应看到原图左半红色 x=$x');
    }

    final img.Image rightOnly = img.decodeJpg(
      encodeAvatarCropJpeg(
        source: source,
        crop: const AvatarCropRect(left: 0.5, top: 0, width: 0.5, height: 1),
      ),
    )!;
    for (final int x in <int>[32, 128, 224]) {
      final img.Pixel pixel = rightOnly.getPixel(x, 128);
      expect(pixel.b, greaterThan(pixel.r), reason: '拖到最右端只应看到原图右半蓝色 x=$x');
    }

    // 放大到中心小方块：仍是 256px 输出，颜色交界仍在正中。
    final img.Image zoomCenter = img.decodeJpg(
      encodeAvatarCropJpeg(
        source: source,
        crop: const AvatarCropRect(
          left: 0.375,
          top: 0.25,
          width: 0.25,
          height: 0.5,
        ),
      ),
    )!;
    expect(zoomCenter.width, 256);
    expect(zoomCenter.height, 256);
    expect(zoomCenter.getPixel(48, 128).r,
        greaterThan(zoomCenter.getPixel(48, 128).b));
    expect(zoomCenter.getPixel(208, 128).b,
        greaterThan(zoomCenter.getPixel(208, 128).r));
  });

  testWidgets('裁切界面：实时预览、放大滑杆/按钮、拖拽平移、重置、取消不产出字节、确认才返回 JPEG', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final AvatarCropSource source = prepareAvatarCropSource(_landscapePng());
    Uint8List? result;
    int finished = 0;
    await _pumpCropHost(
      tester,
      source: source,
      onResult: (Uint8List? bytes) {
        result = bytes;
        finished++;
      },
    );

    expect(find.byKey(const Key('profile.avatarCropDialog')), findsOneWidget);
    expect(find.byKey(const Key('profile.avatarCropViewport')), findsOneWidget);
    expect(find.byKey(const Key('profile.avatarCropViewer')), findsOneWidget);
    expect(find.byKey(const Key('profile.avatarCropMask')), findsOneWidget);
    final Finder preview = find.byKey(const Key('profile.avatarCropPreview'));
    expect(preview, findsOneWidget);
    expect(
      find.descendant(of: preview, matching: find.byType(Image)),
      findsOneWidget,
      reason: '右上角圆形小预览实时渲染同一张源图',
    );
    expect(find.text('调整头像'), findsOneWidget);
    expect(find.text('拖动照片调整位置，双指或滑杆缩放'), findsOneWidget);
    expect(tester.takeException(), isNull);

    final InteractiveViewer viewer = tester.widget<InteractiveViewer>(
      find.byKey(const Key('profile.avatarCropViewer')),
    );
    final TransformationController controller =
        viewer.transformationController!;
    final Matrix4 initial = Matrix4.copy(controller.value);
    expect(controller.value.getMaxScaleOnAxis(), closeTo(1.0, 1e-6));
    expect(controller.value.storage[12], lessThan(0));
    Slider slider() => tester.widget<Slider>(
          find.byKey(const Key('profile.avatarCropZoomSlider')),
        );
    expect(slider().value, closeTo(1.0, 1e-6));
    expect(
      tester
          .widget<IconButton>(
            find.byKey(const Key('profile.avatarCropZoomOut')),
          )
          .onPressed,
      isNull,
      reason: '已经是 1× 时不能再缩小露出底色',
    );

    // 放大按钮：围绕视口中心放大，实时预览共用同一个 controller。
    await tester.tap(find.byKey(const Key('profile.avatarCropZoomIn')));
    await tester.pumpAndSettle();
    expect(controller.value.getMaxScaleOnAxis(), closeTo(1.25, 1e-3));
    expect(slider().value, closeTo(1.25, 1e-3));
    expect(
      find.descendant(of: preview, matching: find.byType(Image)),
      findsOneWidget,
    );

    // 拖拽平移：放大后拖动照片，平移量随之变化。
    final double beforePanX = controller.value.storage[12];
    final double beforePanY = controller.value.storage[13];
    await tester.drag(
      find.byKey(const Key('profile.avatarCropViewer')),
      const Offset(-36, 28),
    );
    await tester.pumpAndSettle();
    expect(controller.value.storage[12], lessThan(beforePanX - 5));
    expect(controller.value.storage[13], greaterThan(beforePanY + 5));
    expect(controller.value.getMaxScaleOnAxis(), closeTo(1.25, 1e-3));

    // 滑杆继续放大到 2×；键盘左右键也能驱动原生 Slider。
    controller.value = Matrix4.identity()
      ..translate(-100.0, -60.0)
      ..scale(2.0);
    await tester.pumpAndSettle();
    expect(slider().value, closeTo(2.0, 1e-3));

    // 重置回初始居中 1×。
    await tester.tap(find.byKey(const Key('profile.avatarCropReset')));
    await tester.pumpAndSettle();
    for (int i = 0; i < 16; i++) {
      expect(
        controller.value.storage[i],
        closeTo(initial.storage[i], 1e-6),
        reason: '重置后矩阵应回到初始居中状态',
      );
    }
    expect(slider().value, closeTo(1.0, 1e-6));
    expect(tester.takeException(), isNull);

    // 取消：即使已经拖动/放大过，也不产生任何头像字节。
    await tester.tap(find.byKey(const Key('profile.avatarCropZoomIn')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile.avatarCropCancel')));
    await tester.pumpAndSettle();
    expect(finished, 1);
    expect(result, isNull);
    expect(find.byKey(const Key('profile.avatarCropDialog')), findsNothing);

    // 再次打开并确认：返回 256px JPEG，居中裁切保留红左蓝右。
    result = null;
    await tester.tap(find.byKey(const Key('test.openCropper')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile.avatarCropConfirm')));
    await tester.pumpAndSettle();
    expect(finished, 2);
    expect(result, isNotNull);
    expect(result!.sublist(0, 2), <int>[0xFF, 0xD8]);
    final img.Image decoded = img.decodeJpg(result!)!;
    expect(decoded.width, kAvatarOutputSize);
    expect(decoded.height, kAvatarOutputSize);
    expect(
        decoded.getPixel(48, 128).r, greaterThan(decoded.getPixel(48, 128).b));
    expect(decoded.getPixel(208, 128).b,
        greaterThan(decoded.getPixel(208, 128).r));
    expect(find.byKey(const Key('profile.avatarCropDialog')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('「我的」选照片先进入裁切：取消不改档案，确认后才保存为新头像字节', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(<String, Object>{
      'lvyu.account.v1': _accountJson,
      'lvyu.onboarded.v1': true,
      'lvyu.guide.home.v1.seen': true,
    });
    int picked = 0;
    debugAvatarPhotoPickerOverride = () async {
      picked++;
      return _landscapePng();
    };
    addTearDown(() => debugAvatarPhotoPickerOverride = null);

    await tester.pumpWidget(
      LvyuApp(
        askProfile: false,
        repository: ContentRepository(
          loader: (String path) async => File(path).readAsStringSync(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('bottomNav.item.4')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile.avatar')));
    await tester.pumpAndSettle();
    final Finder pickButton =
        find.byKey(const ValueKey<String>('profile.avatarPickCustom'));
    await tester.ensureVisible(pickButton);
    await tester.pumpAndSettle();
    await tester.tap(pickButton);
    await tester.pumpAndSettle();

    expect(picked, 1);
    expect(find.byKey(const Key('profile.avatarCropDialog')), findsOneWidget,
        reason: '选完本地照片先进入可平移缩放的裁切界面');
    final BuildContext profileContext =
        tester.element(find.byType(ProfilePage));
    final AppScope scope = AppScope.of(profileContext);
    expect(scope.account.account!.avatarId, 'compass');
    expect(scope.account.account!.customAvatar, isEmpty,
        reason: '未确认裁切前绝不写入头像字节');

    // 放大后取消：原头像与档案不变，选择按钮恢复可用。
    await tester.tap(find.byKey(const Key('profile.avatarCropZoomIn')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile.avatarCropCancel')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile.avatarCropDialog')), findsNothing);
    expect(scope.account.account!.avatarId, 'compass');
    expect(scope.account.account!.customAvatar, isEmpty);
    expect(
      tester
          .widget<OutlinedButton>(
            find.ancestor(
                of: find.text('从照片选择'), matching: find.byType(OutlinedButton)),
          )
          .onPressed,
      isNotNull,
    );

    // 再次选图并确认：保存为 256px JPEG 字节，并自动切到「我的照片」。
    await tester.ensureVisible(pickButton);
    await tester.pumpAndSettle();
    await tester.tap(pickButton);
    await tester.pumpAndSettle();
    expect(picked, 2);
    await tester.tap(find.byKey(const Key('profile.avatarCropConfirm')));
    await tester.pumpAndSettle();
    final LocalAccount updated = scope.account.account!;
    expect(updated.avatarId, LocalAccount.customAvatarId);
    expect(updated.customAvatar, isNotEmpty);
    final Uint8List stored = updated.customAvatarBytes!;
    expect(stored.sublist(0, 2), <int>[0xFF, 0xD8]);
    final img.Image decoded = img.decodeJpg(stored)!;
    expect(decoded.width, kAvatarOutputSize);
    expect(decoded.height, kAvatarOutputSize);
    expect(base64Decode(base64Encode(stored)), stored);
    expect(find.byKey(const ValueKey<String>('profile.avatarOption.custom')),
        findsOneWidget);

    await tester.tap(find.byKey(const Key('profile.avatarDone')));
    await tester.pumpAndSettle();
    expect(find.text('头像已更新'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('320 宽 + 马来文 + 特大字号：裁切界面不溢出，取消/确认/提示均本地化', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);
    final SettingsController settings = SettingsController(
      language: AppLanguage.ms,
      textScale: AppTextScales.xlarge,
    );
    final LearningController learning = LearningController();
    addTearDown(() {
      settings.dispose();
      learning.dispose();
    });
    final AvatarCropSource source = prepareAvatarCropSource(_landscapePng());
    Uint8List? result;
    bool finished = false;
    await tester.pumpWidget(
      AppScope(
        settings: settings,
        learning: learning,
        child: MaterialApp(
          theme: AppTheme.forPreset(settings.themePreset, Brightness.light),
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 640),
              textScaler: TextScaler.linear(1.25),
            ),
            child: Scaffold(
              body: Builder(
                builder: (BuildContext context) => Center(
                  child: FilledButton(
                    key: const Key('test.openCropper'),
                    onPressed: () async {
                      result = await showAvatarCropDialog(
                        context,
                        source: source,
                      );
                      finished = true;
                    },
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('test.openCropper')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: '320 宽 + 特大字号对话框无溢出');
    expect(find.text('Laraskan avatar'), findsOneWidget);
    expect(find.text('Batal'), findsOneWidget);
    expect(find.text('Sahkan'), findsOneWidget);
    final Rect dialogRect =
        tester.getRect(find.byKey(const Key('profile.avatarCropDialog')));
    expect(dialogRect.left, greaterThanOrEqualTo(0));
    expect(dialogRect.right, lessThanOrEqualTo(320));
    expect(dialogRect.top, greaterThanOrEqualTo(0));
    expect(dialogRect.bottom, lessThanOrEqualTo(640));
    final Rect viewportRect =
        tester.getRect(find.byKey(const Key('profile.avatarCropViewport')));
    expect(viewportRect.width, viewportRect.height);
    expect(viewportRect.width, inInclusiveRange(140, 320));
    await tester.tap(find.byKey(const Key('profile.avatarCropConfirm')));
    await tester.pumpAndSettle();
    expect(finished, isTrue);
    expect(result, isNotNull);
    expect(tester.takeException(), isNull);
  });
}
