/// 内容适用对象：让「通用」「职业」「其他」在列表与详情里一眼可辨。
///
/// 数据里 `audience` 只描述这条内容本身；界面再结合当前档案岗位，把 `role`
/// 呈现为「我的职业」或「其他职业」，而不是把岗位标签写死在内容里。
enum ContentAudience { general, role, other }

extension ContentAudienceX on ContentAudience {
  String get wireName => name;

  static ContentAudience fromWire(Object? value, {String? roleId}) {
    switch (value) {
      case 'role':
        return ContentAudience.role;
      case 'other':
        return ContentAudience.other;
      case 'general':
        return ContentAudience.general;
      default:
        final String role = (roleId ?? '').trim();
        return role.isEmpty ? ContentAudience.general : ContentAudience.role;
    }
  }
}
