import 'dart:convert';

import 'package:flutter/services.dart';

import 'content_models.dart';
import 'content_schema.dart';
import 'content_validator.dart';

/// 资源加载函数。测试里换成读文件的实现，就不用起一个 Flutter 引擎。
typedef AssetLoader = Future<String> Function(String path);

/// 一次加载的结果：内容 + 校验问题。
///
/// 分成「内容」与「问题」两半，是为了让 UI 能决定：有错误就进错误页，
/// 只有警告就正常进应用（未翻译、缺音频都不该挡路）。
class ContentLoadResult {
  const ContentLoadResult({required this.bundle, required this.issues});

  final ContentBundle bundle;
  final List<ContentIssue> issues;

  bool get hasErrors =>
      issues.any((ContentIssue i) => i.severity == IssueSeverity.error);

  bool get hasWarnings =>
      issues.any((ContentIssue i) => i.severity == IssueSeverity.warning);
}

/// 内容仓库：只负责「把 JSON 拿进来、解析成模型、跑一遍校验」。
///
/// 不做缓存到磁盘，也不做增量更新 —— 首版内容随包发布，改内容靠重新构建。
class ContentRepository {
  ContentRepository({required this.loader});

  /// 生产环境用 Flutter 的资源包。
  factory ContentRepository.bundle([AssetLoader? loader]) {
    return ContentRepository(
      loader: loader ?? (String path) => rootBundle.loadString(path),
    );
  }

  final AssetLoader loader;

  static const String expressionsPath = 'assets/content/expressions.json';
  static const String guidePath = 'assets/content/guide.json';
  static const String dialoguePath = 'assets/content/dialogue.json';
  static const String oralPath = 'assets/content/oral.json';
  static const String lexiconPath = 'assets/content/lexicon.json';
  static const String mediaPath = 'assets/content/media.json';

  static const List<String> modulePaths = <String>[
    expressionsPath,
    guidePath,
    dialoguePath,
    oralPath,
    lexiconPath,
    mediaPath,
  ];

  Future<ContentLoadResult>? _future;

  /// 同一实例只加载一次；失败不缓存，重试时重新读。
  Future<ContentLoadResult> load() {
    return _future ??= _load().catchError((Object error) {
      _future = null;
      throw error;
    });
  }

  Future<ContentLoadResult> _load() async {
    final Map<String, Object?> json = <String, Object?>{};
    for (final String path in modulePaths) {
      json[path] = _decode(path, await _read(path));
    }
    final ContentBundle bundle = ContentBundle.fromJson(
      expressions: json[expressionsPath],
      guide: json[guidePath],
      dialogue: json[dialoguePath],
      oral: json[oralPath],
      lexicon: json[lexiconPath],
      media: json[mediaPath],
    );
    return ContentLoadResult(
      bundle: bundle,
      issues: ContentValidator.validate(bundle),
    );
  }

  Future<String> _read(String path) async {
    try {
      return await loader(path);
    } catch (error) {
      throw ContentFormatException(path, '资源读取失败：$error');
    }
  }

  Object? _decode(String path, String raw) {
    try {
      return jsonDecode(raw);
    } on FormatException catch (error) {
      throw ContentFormatException(path, 'JSON 解析失败：${error.message}');
    }
  }
}
