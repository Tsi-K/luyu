/// 旅语使用的三级中文能力标尺：A1 入门 / A2 基础 / B1 进阶。
///
/// 标尺对齐《欧洲语言共同参考框架》（CEFR）自我评估表与 Companion Volume
/// 的 can-do 描述，用于说明**课程任务难度**，不是官方考试或认证。
/// 内容教研按 [canDoZh] 的任务表现给每条语料定级，依据见
/// `docs/LEVEL_FRAMEWORK.md`；A1 内另设不计入 CEFR 正式等级的零基础启蒙内容。
enum CefrLevel {
  a1('A1'),
  a2('A2'),
  b1('B1');

  const CefrLevel(this.code);

  /// 存进内容包、学习档案与交班记录的稳定代码。
  final String code;

  /// 三档从低到高排列；用于筛选、区间与解锁顺序。
  static const List<CefrLevel> ordered = <CefrLevel>[a1, a2, b1];

  /// 内容包/设置里允许出现的等级代码。
  static const Set<String> codes = <String>{'A1', 'A2', 'B1'};

  /// 严格解析：只接受新三级代码；旧存档用 [migrateStoredCode]。
  static CefrLevel? tryParse(String? raw) {
    switch ((raw ?? '').trim().toUpperCase()) {
      case 'A1':
        return CefrLevel.a1;
      case 'A2':
        return CefrLevel.a2;
      case 'B1':
        return CefrLevel.b1;
      default:
        return null;
    }
  }

  static CefrLevel fromCode(String? raw, {CefrLevel fallback = CefrLevel.a1}) {
    return tryParse(raw) ?? fallback;
  }

  /// 0.7.x 及更早版本把自评水平存成 A0/A1/A2；0.8.0 起改为 A1/A2/B1。
  /// 旧 Pre-A1（A0）并入 A1 入门，A1 / A2 保持不变（沿用原标签不会被
  /// 突然改档），B1 原样保留；未知或损坏值回退到 A1。
  static String migrateStoredCode(String? raw) {
    switch ((raw ?? '').trim().toUpperCase()) {
      case 'B1':
        return 'B1';
      case 'A0':
        return 'A1';
      case 'A2':
        return 'A2';
      case 'A1':
        return 'A1';
      default:
        return 'A1';
    }
  }

  /// 面向学习者的三个字气质名：知道这一档要做到什么。
  String get nickname {
    switch (this) {
      case CefrLevel.a1:
        return '先开口';
      case CefrLevel.a2:
        return '能顶上';
      case CefrLevel.b1:
        return '会兜底';
    }
  }
}
