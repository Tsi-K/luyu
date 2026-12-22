import '../core/app_language.dart';

/// 把内容 / 档案里混用的城市 id、英文名或中文名统一成界面语言的显示名。
///
/// 这里只处理界面元信息（副标题、筛选与标签）；中文句子、讲解稿和练习目标句
/// 里的地名仍是学习内容，不经过这里替换。
String localizedPlaceName(String raw, AppLanguage language) {
  final String value = raw.trim();
  if (value.isEmpty) {
    return value;
  }
  final String key = value.toLowerCase().replaceAll(RegExp(r'[\s_-]+'), '');
  switch (key) {
    case 'kualalumpur':
    case 'kl':
    case '吉隆坡':
      return _pick(language, '吉隆坡', 'Kuala Lumpur', 'Kuala Lumpur');
    case 'penang':
    case 'pulaupinang':
    case '槟城':
      return _pick(language, '槟城', 'Penang', 'Pulau Pinang');
    case 'melaka':
    case 'malacca':
    case '马六甲':
      return _pick(language, '马六甲', 'Melaka', 'Melaka');
    case 'sabah':
    case '亚庇':
    case '沙巴':
      return _pick(language, '沙巴', 'Sabah', 'Sabah');
    case 'sarawak':
    case '砂拉越':
      return _pick(language, '砂拉越', 'Sarawak', 'Sarawak');
    case 'terengganu':
    case '登嘉楼':
      return _pick(language, '登嘉楼', 'Terengganu', 'Terengganu');
    case 'kelantan':
    case '吉兰丹':
      return _pick(language, '吉兰丹', 'Kelantan', 'Kelantan');
    default:
      return value;
  }
}

String _pick(AppLanguage language, String zh, String en, String ms) {
  switch (language) {
    case AppLanguage.zh:
      return zh;
    case AppLanguage.en:
      return en;
    case AppLanguage.ms:
      return ms;
  }
}
