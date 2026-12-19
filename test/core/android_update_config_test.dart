import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/core/app_meta.dart';
import 'package:luyu/core/update_checker.dart';

/// 本机/CI 不含 Android SDK 时仍要守住应用内更新的原生契约：
/// 权限、FileProvider、签名核验分支、固定 release 签名与构建号来源。
void main() {
  late String manifest;
  late String filePaths;
  late String gradle;
  late String activity;

  setUpAll(() {
    manifest =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    filePaths =
        File('android/app/src/main/res/xml/file_paths.xml').readAsStringSync();
    gradle = File('android/app/build.gradle.kts').readAsStringSync();
    activity = File(
      'android/app/src/main/kotlin/my/luyu/luyu/MainActivity.kt',
    ).readAsStringSync();
  });

  test('Manifest：录音/联网/安装权限、FileProvider 与安装器可见性齐全', () {
    expect(manifest, contains('android.permission.RECORD_AUDIO'));
    expect(manifest, contains('android.permission.INTERNET'),
        reason: 'release 包下载识别模型与 APK 都依赖 INTERNET');
    expect(manifest, contains('android.permission.REQUEST_INSTALL_PACKAGES'));
    expect(manifest, contains('androidx.core.content.FileProvider'));
    expect(manifest,
        contains(r'android:authorities="${applicationId}.fileprovider"'));
    expect(manifest, contains('android:exported="false"'));
    expect(manifest, contains('android:grantUriPermissions="true"'));
    expect(
      manifest,
      contains('android.support.FILE_PROVIDER_PATHS'),
    );
    expect(manifest, contains('@xml/file_paths'));
    expect(manifest, contains('android.intent.action.VIEW'));
    expect(manifest, contains('application/vnd.android.package-archive'));
    expect(
      RegExp(r'<manifest[^>]*>').firstMatch(manifest)!.group(0),
      isNot(contains('package=')),
      reason: 'namespace/applicationId 由 Gradle 提供，避免清单硬编码漂移',
    );
  });

  test('FileProvider 只暴露 cacheDir/updates，与 Dart 下载目录一致', () {
    expect(filePaths, contains('<cache-path'));
    expect(filePaths, contains('name="updates"'));
    expect(filePaths, contains('path="updates/"'));
    expect(filePaths, isNot(contains('path="."')));
    expect(filePaths, isNot(contains('<root-path')));
    expect(filePaths, isNot(contains('external-path')));
  });

  test('Gradle：固定 release 签名与 applicationId，versionName 与发布版本同步', () {
    expect(gradle, contains('applicationId = "my.luyu.luyu"'));
    expect(gradle, contains('versionCode = flutter.versionCode'));
    expect(gradle, contains('luyu.versionName'));
    expect(gradle,
        contains('versionName = fullVersionName ?: flutter.versionName'));
    expect(gradle, contains('signingConfigs.getByName("release")'));
    expect(gradle, contains('storeFile = file("luyu-release.p12")'));
    expect(gradle, contains('storeType = "PKCS12"'));
    expect(gradle, contains('keyAlias = "luyu"'));
    expect(gradle, contains('androidx.core:core:1.13.1'));
    expect(File('android/app/luyu-release.p12').existsSync(), isTrue,
        reason: '必须继续使用 v0.1.3+ 以来同一把发布证书，不能换签名');
    final String props = File('android/gradle.properties').readAsStringSync();
    final RegExpMatch? version = RegExp(
      r'^luyu\.versionName\s*=\s*(\S+)\s*$',
      multiLine: true,
    ).firstMatch(props);
    expect(version, isNotNull, reason: '必须配置与发布标签一致的 Android versionName');
    expect(version!.group(1), AppMeta.version);
    expect(
      ReleaseInfo(
        tag: 'v${AppMeta.version}',
        pageUrl: AppMeta.releasesUrl,
        notes: '',
        assets: const <String, String>{},
      ).version,
      version.group(1),
      reason: '旧版 Android 安装器会把 Release 标签版本与 APK 的 versionName 逐字比较',
    );
  });

  test('Kotlin：包名/版本/签名证书校验完整，覆盖 API 24–27 与 28+', () {
    expect(activity, contains('"my.luyu/updater"'));
    expect(activity, contains('getPackageArchiveInfo'));
    expect(activity, contains('GET_SIGNING_CERTIFICATES'));
    expect(activity, contains('apkContentsSigners'));
    expect(activity, contains('info.signatures'));
    expect(activity, contains('GET_SIGNATURES'));
    expect(activity, contains('info.longVersionCode'));
    expect(activity, contains('info.versionCode.toLong()'));
    expect(activity, contains('archiveVersion <= installedVersion'));
    expect(activity, contains('archive.packageName != packageName'));
    expect(activity, contains('archive.versionName != expectedVersionName'));
    expect(activity, contains('installedDigests != archiveDigests'));
    expect(activity, contains('MessageDigest.getInstance("SHA-256")'));
    expect(activity, contains('canRequestPackageInstalls()'));
    expect(activity, contains('ACTION_MANAGE_UNKNOWN_APP_SOURCES'));
    expect(activity, contains('FileProvider.getUriForFile'));
    expect(activity, contains(r'$packageName.fileprovider'));
    expect(activity, contains('FLAG_GRANT_READ_URI_PERMISSION'));
    expect(activity, contains('application/vnd.android.package-archive'));
    expect(activity, contains('signature_mismatch'));
    expect(activity, contains('cacheDir, "updates"'));
    // API<28 查询当前包签名时也必须带 GET_SIGNATURES，否则老机永远验签失败。
    final RegExp currentInfo = RegExp(
      r'private fun currentPackageInfo[\s\S]*?private fun signerDigests',
    );
    final RegExpMatch? match = currentInfo.firstMatch(activity);
    expect(match, isNotNull);
    expect(match!.group(0), contains('PackageManager.GET_SIGNATURES'));
    expect(match.group(0), isNot(contains('else {\n            0\n')));
  });
}
