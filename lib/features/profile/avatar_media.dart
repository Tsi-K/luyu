import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// 自定义头像的本地图片处理。
///
/// 选图只发生在用户主动点按「从照片选择」时；图片不会上传。为了让头像能随
/// 本机学习档案一起保存且不吃掉整个存储配额，原图会居中裁成正方形、缩到
/// 256 px，再压缩为 JPEG 存入账号 JSON（仅保存在当前设备）。
const int kAvatarSourceMaxBytes = 12 * 1024 * 1024;
const int kAvatarOutputSize = 256;
const int kAvatarJpegQuality = 82;
const int kAvatarStoredMaxBytes = 512 * 1024;

/// 进入裁切界面前，把原图（已按 EXIF 摆正）的长边限制在工作分辨率内：
/// 既保证上屏与拖拽流畅，也保留足够像素供 256px 头像裁切缩放。
const int kAvatarCropSourceMaxSide = 1600;
const int kAvatarCropSourceJpegQuality = 92;

/// 裁切界面允许的最大放大倍率（相对「短边恰好铺满裁切框」的 1×）。
const double kAvatarCropMaxZoom = 4.0;

enum AvatarImageError { empty, tooLarge, invalid }

class AvatarImageException implements Exception {
  const AvatarImageException(this.reason);

  final AvatarImageError reason;

  @override
  String toString() => 'AvatarImageException(${reason.name})';
}

/// 经过校验、摆正并压到工作分辨率的裁切源图；[width]/[height] 与
/// [bytes] 的真实像素尺寸一致，供裁切界面按原始宽高比铺满方形视口。
@immutable
class AvatarCropSource {
  const AvatarCropSource({
    required this.bytes,
    required this.width,
    required this.height,
  });

  final Uint8List bytes;
  final int width;
  final int height;
}

/// 裁切框在源图里的归一化方框（0..1）；左上角为 [left]/[top]，宽高为
/// [width]/[height]。由于源图与裁切框都是各自方向的完整映射，裁出的像素
/// 区域始终是正方形。
@immutable
class AvatarCropRect {
  const AvatarCropRect({
    required this.left,
    required this.top,
    required this.width,
    required this.height,
  });

  final double left;
  final double top;
  final double width;
  final double height;

  @override
  String toString() =>
      'AvatarCropRect(left: $left, top: $top, width: $width, height: $height)';
}

img.Image _decodeAvatarSource(Uint8List source) {
  if (source.isEmpty) {
    throw const AvatarImageException(AvatarImageError.empty);
  }
  if (source.length > kAvatarSourceMaxBytes) {
    throw const AvatarImageException(AvatarImageError.tooLarge);
  }
  img.Image? decoded;
  try {
    decoded = img.decodeImage(source);
  } on Object {
    decoded = null;
  }
  if (decoded == null || decoded.width < 1 || decoded.height < 1) {
    throw const AvatarImageException(AvatarImageError.invalid);
  }
  return img.bakeOrientation(decoded);
}

/// 把用户选择的图片转成可渲染、可持久保存的方形 JPEG 字节。
///
/// 这是一个纯函数，便于测试任意尺寸、格式错误和超大输入；不访问文件系统、
/// 不使用平台通道。
Uint8List prepareAvatarJpeg(Uint8List source) {
  final img.Image oriented = _decodeAvatarSource(source);
  final img.Image square = img.copyResizeCropSquare(
    oriented,
    size: kAvatarOutputSize,
    interpolation: img.Interpolation.average,
  );
  final Uint8List encoded = img.encodeJpg(
    square,
    quality: kAvatarJpegQuality,
  );
  if (encoded.isEmpty || encoded.length > kAvatarStoredMaxBytes) {
    throw const AvatarImageException(AvatarImageError.tooLarge);
  }
  return encoded;
}

/// 校验并准备裁切源图：EXIF 摆正、长边不超过 [kAvatarCropSourceMaxSide]，
/// 输出独立 JPEG 字节供裁切界面即时渲染。错误类型与 [prepareAvatarJpeg] 一致。
AvatarCropSource prepareAvatarCropSource(Uint8List source) {
  final img.Image oriented = _decodeAvatarSource(source);
  final int longest = math.max(oriented.width, oriented.height);
  int width = oriented.width;
  int height = oriented.height;
  img.Image working = oriented;
  if (longest > kAvatarCropSourceMaxSide) {
    final double ratio = kAvatarCropSourceMaxSide / longest;
    width = math.max(1, (oriented.width * ratio).round());
    height = math.max(1, (oriented.height * ratio).round());
    working = img.copyResize(
      oriented,
      width: width,
      height: height,
      interpolation: img.Interpolation.average,
    );
  }
  final Uint8List encoded = img.encodeJpg(
    working,
    quality: kAvatarCropSourceJpegQuality,
  );
  if (encoded.isEmpty) {
    throw const AvatarImageException(AvatarImageError.invalid);
  }
  return AvatarCropSource(bytes: encoded, width: width, height: height);
}

/// 由裁切界面 InteractiveViewer 的平移/缩放结果，换算成源图上的归一化方框。
///
/// 界面把源图按原始宽高比放进裁切子控件：短边恰好等于 [viewportSide]，
/// 长边按比例更长；1× 时整张图在视口里居中。变换矩阵只有缩放 [scale]
/// 与平移 [offsetX]/[offsetY]（视口坐标 = 子坐标 × scale + offset）。
AvatarCropRect avatarCropRectForTransform({
  required int sourceWidth,
  required int sourceHeight,
  required double viewportSide,
  required double scale,
  required double offsetX,
  required double offsetY,
}) {
  if (sourceWidth < 1 || sourceHeight < 1 || viewportSide <= 0) {
    throw ArgumentError('invalid avatar crop geometry');
  }
  final double w = sourceWidth.toDouble();
  final double h = sourceHeight.toDouble();
  final double aspect = w / h;
  final double displayWidth =
      aspect >= 1 ? viewportSide * aspect : viewportSide;
  final double displayHeight =
      aspect >= 1 ? viewportSide : viewportSide / aspect;
  final double safeScale = math.max(scale, 0.0001);
  final double width =
      (viewportSide / safeScale / displayWidth).clamp(0.0, 1.0);
  final double height =
      (viewportSide / safeScale / displayHeight).clamp(0.0, 1.0);
  final double left =
      (-offsetX / safeScale / displayWidth).clamp(0.0, 1.0 - width);
  final double top =
      (-offsetY / safeScale / displayHeight).clamp(0.0, 1.0 - height);
  return AvatarCropRect(left: left, top: top, width: width, height: height);
}

/// 按裁切框把源图裁成 [kAvatarOutputSize] 方形 JPEG；只有用户确认裁切时
/// 才调用，因此取消/关闭裁切界面不会产生任何头像字节。
Uint8List encodeAvatarCropJpeg({
  required AvatarCropSource source,
  required AvatarCropRect crop,
}) {
  if (!crop.left.isFinite ||
      !crop.top.isFinite ||
      !crop.width.isFinite ||
      !crop.height.isFinite ||
      crop.width <= 0 ||
      crop.height <= 0) {
    throw const AvatarImageException(AvatarImageError.invalid);
  }
  final img.Image? decoded = img.decodeImage(source.bytes);
  if (decoded == null || decoded.width < 1 || decoded.height < 1) {
    throw const AvatarImageException(AvatarImageError.invalid);
  }
  final double w = decoded.width.toDouble();
  final double h = decoded.height.toDouble();
  final double widthNorm = crop.width.clamp(0.0001, 1.0);
  final double heightNorm = crop.height.clamp(0.0001, 1.0);
  final double leftNorm = crop.left.clamp(0.0, 1.0 - widthNorm);
  final double topNorm = crop.top.clamp(0.0, 1.0 - heightNorm);
  final int x = (leftNorm * w).round().clamp(0, decoded.width - 1);
  final int y = (topNorm * h).round().clamp(0, decoded.height - 1);
  final int cropWidth = (widthNorm * w).round().clamp(1, decoded.width - x);
  final int cropHeight = (heightNorm * h).round().clamp(1, decoded.height - y);
  final img.Image cropped = img.copyCrop(
    decoded,
    x: x,
    y: y,
    width: cropWidth,
    height: cropHeight,
  );
  final img.Image square = img.copyResize(
    cropped,
    width: kAvatarOutputSize,
    height: kAvatarOutputSize,
    interpolation: img.Interpolation.average,
  );
  final Uint8List encoded = img.encodeJpg(
    square,
    quality: kAvatarJpegQuality,
  );
  if (encoded.isEmpty || encoded.length > kAvatarStoredMaxBytes) {
    throw const AvatarImageException(AvatarImageError.tooLarge);
  }
  return encoded;
}

/// 测试替身：真实运行时为 null，始终走系统文件/照片选择器。
@visibleForTesting
Future<Uint8List?> Function()? debugAvatarPhotoPickerOverride;

/// 打开系统文件/照片选择器并读取图片字节（支持 Windows、Android 与 Web）。
Future<Uint8List?> chooseAvatarPhotoBytes() async {
  final Future<Uint8List?> Function()? override =
      debugAvatarPhotoPickerOverride;
  if (override != null) {
    return override();
  }
  final PlatformFile? file = await FilePicker.pickFile(type: FileType.image);
  if (file == null) {
    return null;
  }
  final int? known = await file.length();
  if (known != null && known > kAvatarSourceMaxBytes) {
    throw const AvatarImageException(AvatarImageError.tooLarge);
  }
  final Uint8List raw = await file.readAsBytes();
  if (raw.length > kAvatarSourceMaxBytes) {
    throw const AvatarImageException(AvatarImageError.tooLarge);
  }
  return raw;
}

Future<Uint8List?> pickAndPrepareCustomAvatar() async {
  final Uint8List? raw = await chooseAvatarPhotoBytes();
  if (raw == null) {
    return null;
  }
  return prepareAvatarJpeg(raw);
}

/// 把处理失败原因映射到本地化提示键；读取/解码失败不给用户看技术堆栈。
String avatarImageErrorKey(Object error) {
  return error is AvatarImageException &&
          error.reason == AvatarImageError.tooLarge
      ? 'profile.avatarTooLarge'
      : 'profile.avatarInvalid';
}
