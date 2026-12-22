import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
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

enum AvatarImageError { empty, tooLarge, invalid }

class AvatarImageException implements Exception {
  const AvatarImageException(this.reason);

  final AvatarImageError reason;

  @override
  String toString() => 'AvatarImageException(${reason.name})';
}

/// 把用户选择的图片转成可渲染、可持久保存的方形 JPEG 字节。
///
/// 这是一个纯函数，便于测试任意尺寸、格式错误和超大输入；不访问文件系统、
/// 不使用平台通道。
Uint8List prepareAvatarJpeg(Uint8List source) {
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
  final img.Image oriented = img.bakeOrientation(decoded);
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

/// 打开系统文件/照片选择器并读取图片字节（支持 Windows、Android 与 Web）。
Future<Uint8List?> chooseAvatarPhotoBytes() async {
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
