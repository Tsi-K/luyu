import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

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
      'android/app/src/main/kotlin/my/lvyu/lvyu/MainActivity.kt',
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

  test('Gradle：固定 release 签名、新 applicationId，versionName 由三段 pubspec 版本生成', () {
    expect(gradle, contains('applicationId = "my.lvyu.lvyu"'),
        reason: 'v0.9.9 起安装身份与 namespace、品牌一致，不再保留 luyu 包名');
    expect(gradle, isNot(contains('applicationId = "my.luyu.luyu"')));
    expect(gradle, contains('versionCode = flutter.versionCode'));
    expect(gradle, contains('versionName = flutter.versionName'));
    expect(gradle, isNot(contains('lvyu.versionName')));
    expect(gradle, contains('signingConfigs.getByName("release")'));
    expect(gradle, contains('storeFile = file("lvyu-release.p12")'));
    expect(gradle, contains('storeType = "PKCS12"'));
    expect(gradle, contains('keyAlias = "lvyu"'));
    expect(gradle, contains('androidx.core:core:1.13.1'));
    expect(File('android/app/lvyu-release.p12').existsSync(), isTrue,
        reason: '必须继续使用 v0.1.3+ 以来同一把发布证书，不能换签名');
    final String props = File('android/gradle.properties').readAsStringSync();
    expect(props, isNot(contains('lvyu.versionName')),
        reason: '不再维护四段版本覆盖；三段版本直接来自 pubspec.yaml');
  });

  test('Android 身份对齐：新 applicationId + 新 namespace + 全限定新 Activity 名', () {
    expect(gradle, contains('namespace = "my.lvyu.lvyu"'));
    expect(gradle, contains('applicationId = "my.lvyu.lvyu"'));
    expect(manifest, contains('android:name="my.lvyu.lvyu.MainActivity"'),
        reason: '相对名 .MainActivity 会按旧 applicationId 解析而找不到新包里的类');
    expect(manifest, isNot(contains('android:name=".MainActivity"')));
    expect(manifest,
        contains(r'android:authorities="${applicationId}.fileprovider"'),
        reason:
            '运行时 FileProvider authority 随 applicationId，与 Kotlin packageName 一致');
    expect(activity, startsWith('package my.lvyu.lvyu\n'));
    expect(activity, contains('"my.lvyu/updater"'));
  });

  test('Android 启动器图标使用品牌位图，不再引用旧的占位矢量', () {
    expect(manifest, contains('android:label="旅语 Lvyu"'));
    expect(manifest, contains('android:icon="@mipmap/ic_launcher"'));
    expect(manifest, contains('android:roundIcon="@mipmap/ic_launcher"'));
    expect(
      File('android/app/src/main/res/drawable/launcher_icon.xml').existsSync(),
      isFalse,
    );
    for (final String density in <String>[
      'mdpi',
      'hdpi',
      'xhdpi',
      'xxhdpi',
      'xxxhdpi',
    ]) {
      final File icon = File(
        'android/app/src/main/res/mipmap-$density/ic_launcher.png',
      );
      expect(icon.existsSync(), isTrue, reason: '${icon.path} 应随包提供');
      expect(icon.lengthSync(), greaterThan(1000), reason: icon.path);
    }
  });

  test('Kotlin：包名/版本/签名证书校验完整，覆盖 API 24–27 与 28+', () {
    expect(activity, contains('"my.lvyu/updater"'));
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

  test('Android 系统代理：原生桥读取默认网络代理，更新检查与下载都默认走代理感知客户端', () {
    expect(activity, contains('"getHttpProxy"'));
    expect(activity, contains('ConnectivityManager'));
    expect(activity, contains('connectivity.defaultProxy'));
    expect(activity, contains('Build.VERSION_CODES.M'));
    // 保持 HTTPS：不得为代理/镜像下载打开全局明文流量。
    expect(manifest, isNot(contains('usesCleartextTraffic="true"')));

    final String helper =
        File('lib/core/update_http_client.dart').readAsStringSync();
    expect(helper, contains("MethodChannel('my.lvyu/updater')"));
    expect(helper, contains("'getHttpProxy'"));
    expect(helper, contains(r'PROXY ${proxy.host}:${proxy.port}'));
    expect(helper, contains('Platform.isAndroid'));
    for (final String file in <String>[
      'lib/core/update_checker.dart',
      'lib/core/app_update_controller.dart',
      'lib/core/background_update_manager.dart',
    ]) {
      final String source = File(file).readAsStringSync();
      expect(source, contains('createUpdateHttpClient()'), reason: file);
      expect(source, isNot(contains('?? http.Client()')), reason: file);
    }
  });
}
