import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/content/content_schema.dart';

void main() {
  test('id 规则接受四类合法 id，拒绝中文与大写', () {
    expect(ContentSchema.isValidId('exp.polite.01'), isTrue);
    expect(ContentSchema.isValidId('gd.klcc.p1'), isTrue);
    expect(ContentSchema.isValidId('dlg.directions.01.a1'), isTrue);
    expect(ContentSchema.isValidId('itin.a'), isTrue);
    expect(ContentSchema.isValidId('vocab.shuangfengta'), isTrue);
    expect(ContentSchema.isValidId('礼貌用语'), isFalse);
    expect(ContentSchema.isValidId('Exp.Polite.01'), isFalse);
    expect(ContentSchema.isValidId('exp.polite.01 '), isFalse);
  });

  test('难度枚举只有三档', () {
    expect(ContentSchema.levels, <String>{'A1', 'A2', 'B1'});
    expect(ContentSchema.isValidLevel('A1'), isTrue);
    expect(ContentSchema.isValidLevel('B1'), isTrue);
    expect(ContentSchema.isValidLevel('A0'), isFalse);
    expect(ContentSchema.isValidLevel('A2'), isTrue);
    expect(ContentSchema.isValidLevel('B2'), isFalse);
  });

  test('音频与图片路径必须在 assets 下且扩展名合法', () {
    expect(ContentSchema.isValidAudioPath('assets/audio/exp/polite_01.mp3'),
        isTrue);
    expect(
        ContentSchema.isValidAudioPath('assets/audio/polite_01.wav'), isFalse);
    expect(ContentSchema.isValidAudioPath('lib/audio/polite_01.mp3'), isFalse);
    expect(
        ContentSchema.isValidImagePath('assets/images/guide/klcc.jpg'), isTrue);
    expect(ContentSchema.isValidImagePath('assets/images/guide/klcc.gif'),
        isFalse);
  });

  test('旧货币写法能被识别出来', () {
    expect(ContentSchema.legacyCurrency.hasMatch('门票 35 元'), isTrue);
    expect(ContentSchema.legacyCurrency.hasMatch('多少人民币一斤'), isTrue);
    expect(ContentSchema.legacyCurrency.hasMatch('门票 RM35'), isFalse);
  });

  test('板板块枚举与 wire 值一一对应', () {
    expect(BoardId.values, hasLength(4));
    expect(BoardId.dialogue.wireName, 'dialogue');
    expect(BoardIdXExtensionValue.check(), isTrue);
  });
}

/// 小工具：确认 extension 的 l10nKey 形态稳定，页面文案键不会漂移。
class BoardIdXExtensionValue {
  static bool check() {
    return BoardId.guide.l10nKey == 'board.guide' &&
        BoardIdX.fromWire('oral') == BoardId.oral &&
        BoardIdX.fromWire('nope') == null;
  }
}
