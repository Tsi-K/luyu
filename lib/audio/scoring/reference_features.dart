import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart';

/// 一句示范音的参考特征（由 `tools/score_features.py` 离线生成）。
class ReferenceItem {
  const ReferenceItem({
    required this.id,
    required this.durationMs,
    required this.syllables,
    required this.scriptId,
    required this.text,
    required this.frames,
    required this.energy,
  });

  final String id;
  final int durationMs;
  final int syllables;
  final String scriptId;

  /// 这句示范音的原文，用来按显示文本反查 media id。
  final String text;
  final List<Float32List> frames;
  final Float32List energy;
}

/// 读取 assets/content/features/guide_mfcc.json，一次加载常驻内存。
class ReferenceFeatures {
  ReferenceFeatures._(this.items);

  final Map<String, ReferenceItem> items;

  static ReferenceFeatures? _cache;
  static Future<ReferenceFeatures>? _loading;

  static const String assetPath = 'assets/content/features/guide_mfcc.json';

  static Future<ReferenceFeatures> load() {
    final ReferenceFeatures? cache = _cache;
    if (cache != null) {
      return Future<ReferenceFeatures>.value(cache);
    }
    return _loading ??= _load();
  }

  static Future<ReferenceFeatures> _load() async {
    final String raw = await rootBundle.loadString(assetPath);
    final Map<String, dynamic> json = jsonDecode(raw) as Map<String, dynamic>;
    final Map<String, dynamic> items = json['items'] as Map<String, dynamic>;
    final Map<String, ReferenceItem> parsed = <String, ReferenceItem>{};
    items.forEach((String id, dynamic value) {
      final Map<String, dynamic> m = value as Map<String, dynamic>;
      parsed[id] = ReferenceItem(
        id: id,
        durationMs: (m['durMs'] as num).toInt(),
        syllables: (m['syllables'] as num?)?.toInt() ?? 0,
        scriptId: m['script'] as String? ?? '',
        text: m['zh'] as String? ?? '',
        frames: _decodeFrames(
          m['mfcc'] as String,
          (m['scale'] as num).toDouble(),
          (m['frames'] as num).toInt(),
        ),
        energy: _decodeInt8(m['energy'] as String)
                .map((int v) => v / 127 * 20)
                .toList(growable: false)
                .cast<Float32List>()
                .isEmpty
            ? Float32List(0)
            : Float32List.fromList(
                _decodeInt8(m['energy'] as String)
                    .map((int v) => v / 127 * 20)
                    .toList(growable: false),
              ),
      );
    });
    final ReferenceFeatures loaded = ReferenceFeatures._(parsed);
    _cache = loaded;
    return loaded;
  }

  static List<int> _decodeInt8(String base64Text) {
    final Uint8List bytes = base64Decode(base64Text);
    final Int8List signed =
        bytes.buffer.asInt8List(bytes.offsetInBytes, bytes.lengthInBytes);
    return signed.toList(growable: false);
  }

  static List<Float32List> _decodeFrames(
    String base64Text,
    double scale,
    int frames,
  ) {
    final List<int> flat = _decodeInt8(base64Text);
    final List<Float32List> out = <Float32List>[];
    for (int i = 0; i < frames; i++) {
      final Float32List row = Float32List(13);
      for (int c = 0; c < 13; c++) {
        final int idx = i * 13 + c;
        row[c] = (idx < flat.length ? flat[idx] : 0) * scale / 127;
      }
      out.add(row);
    }
    return out;
  }
}
