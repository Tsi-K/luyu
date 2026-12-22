/// 发布信息与版本号（发版时同步改这里与 pubspec.yaml）。
///
/// 版本号只在这里维护一处：发版时改 `version`，同时把 `pubspec.yaml` 的
/// `version:` 一起改（CI 用 pubspec 的版本决定构建号，检查更新用这里的值
/// 与 GitHub Release 的 tag 比较）。
class AppMeta {
  const AppMeta._();

  /// 与 `pubspec.yaml` 的 `version:` 保持一致（不含构建号）。
  static const String version = '0.9.8';

  static const String owner = 'Tsi-K';
  static const String repo = 'lvyu';

  /// GitHub 上历史版本的仓库路径。远端仓库尚未改名时，检查更新会回退到这里，
  /// 保证老用户仍能发现新版；不得用它拼装新的品牌文案。
  static const String legacyRepo = 'lu' 'yu';

  /// 仓库地址，用于「我的 → 关于」与网页版的更新说明。
  static const String repoUrl = 'https://github.com/Tsi-K/lvyu';

  static const String releasesUrl = '$repoUrl/releases';
}
