import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'json_store.dart';

/// 交班条上的一栏。
class ShiftRecordField {
  const ShiftRecordField({required this.label, required this.text});

  final String label;
  final String text;

  Map<String, dynamic> toJson() =>
      <String, dynamic>{'label': label, 'text': text};

  factory ShiftRecordField.fromJson(Map<String, dynamic> json) =>
      ShiftRecordField(
        label: '${json['label'] ?? ''}',
        text: '${json['text'] ?? ''}',
      );
}

/// 一次已经交给下一班的交班条。
class ShiftRecord {
  const ShiftRecord({
    required this.id,
    required this.taskId,
    required this.taskTitle,
    required this.roleId,
    required this.roleName,
    required this.levelCode,
    required this.completedAt,
    required this.fields,
    required this.pathTags,
  });

  final String id;
  final String taskId;
  final String taskTitle;
  final String roleId;
  final String roleName;
  final String levelCode;
  final DateTime completedAt;
  final List<ShiftRecordField> fields;
  final List<String> pathTags;

  String get recipient =>
      fields.isEmpty ? '' : fields.first.text;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'taskId': taskId,
        'taskTitle': taskTitle,
        'roleId': roleId,
        'roleName': roleName,
        'levelCode': levelCode,
        'completedAt': completedAt.toIso8601String(),
        'fields': fields
            .map((ShiftRecordField f) => f.toJson())
            .toList(growable: false),
        'pathTags': pathTags,
      };

  factory ShiftRecord.fromJson(Map<String, dynamic> json) {
    final List<dynamic> rawFields =
        json['fields'] is List<dynamic> ? json['fields'] as List<dynamic> : <dynamic>[];
    final List<dynamic> rawTags =
        json['pathTags'] is List<dynamic> ? json['pathTags'] as List<dynamic> : <dynamic>[];
    return ShiftRecord(
      id: '${json['id'] ?? ''}',
      taskId: '${json['taskId'] ?? ''}',
      taskTitle: '${json['taskTitle'] ?? ''}',
      roleId: '${json['roleId'] ?? ''}',
      roleName: '${json['roleName'] ?? ''}',
      levelCode: '${json['levelCode'] ?? 'A1'}',
      completedAt:
          DateTime.tryParse('${json['completedAt'] ?? ''}') ?? DateTime(2000),
      fields: rawFields
          .whereType<Map<dynamic, dynamic>>()
          .map((Map<dynamic, dynamic> f) =>
              ShiftRecordField.fromJson(Map<String, dynamic>.from(f)))
          .toList(growable: false),
      pathTags: rawTags.map((dynamic t) => '$t').toList(growable: false),
    );
  }
}

/// 交班档案：本机保存，不上传云端。
class ShiftController extends ChangeNotifier {
  ShiftController({JsonStore? store})
      : _store = store ?? const PrefsJsonStore('luyu.shifts.v1');

  final JsonStore _store;
  final List<ShiftRecord> _records = <ShiftRecord>[];
  bool _loaded = false;

  bool get loaded => _loaded;
  List<ShiftRecord> get records => List<ShiftRecord>.unmodifiable(_records);

  int get totalCompleted => _records.length;

  bool isCompleted(String taskId, String levelCode) => _records.any(
        (ShiftRecord r) => r.taskId == taskId && r.levelCode == levelCode,
      );

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final String? raw = await _store.read();
      if (raw == null || raw.isEmpty) return;
      final dynamic decoded = jsonDecode(raw);
      if (decoded is! List<dynamic>) return;
      _records
        ..clear()
        ..addAll(decoded
            .whereType<Map<dynamic, dynamic>>()
            .map((Map<dynamic, dynamic> m) =>
                ShiftRecord.fromJson(Map<String, dynamic>.from(m))));
      notifyListeners();
    } catch (_) {
      // 档案损坏时从空档案开始，不影响训练。
    }
  }

  Future<void> addRecord(ShiftRecord record) async {
    _records.add(record);
    notifyListeners();
    await _persist();
  }

  Future<void> clear() async {
    _records.clear();
    notifyListeners();
    await _store.write(null);
  }

  Future<void> _persist() async {
    try {
      await _store.write(
        jsonEncode(
          _records.map((ShiftRecord r) => r.toJson()).toList(growable: false),
        ),
      );
    } catch (_) {
      // 写入失败不能拖垮界面；下一次交班会再试。
    }
  }
}
