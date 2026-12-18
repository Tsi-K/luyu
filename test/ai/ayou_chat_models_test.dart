import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/ai/ayou_chat_models.dart';
import 'package:luyu/ai/llama_cpp_ffi.dart';

void main() {
  group('端侧聊天模型清单', () {
    test('默认模型是官方 MNN-Pocket 0.3B Q4_1 QAT，长度与 SHA-256 已钉死', () {
      final AyouChatModelSpec spec = ayouChatModelById(defaultAyouChatModelId)!;
      expect(spec, same(mnnPocketQ4Model));
      expect(spec.repository, 'taobao-mnn/MNN-Pocket-0.3B-GGUF');
      expect(spec.fileName, 'MNN-Pocket-0.3B-Instruct-Q4_1.gguf');
      expect(spec.bytes, 191896672);
      expect(spec.sha256,
          'a281c127e388b16537fd3f5d31ab32d3f87739e6dc514ac1093c80d9eac8d097');
      expect(spec.licenseName, 'Apache-2.0');
      expect(spec.isRecommended, isTrue);
      expect(spec.contextSize, 2048);
      expect(spec.maxOutputTokens, 96);
      expect(spec.sizeLabel, '191.9 MB');
      expect(spec.revision, matches(RegExp(r'^[0-9a-f]{40}$')));
    });

    test('可选模型 Qwen2.5-0.5B-Instruct Q4_K_M 已钉死且符合 Apache-2.0', () {
      final AyouChatModelSpec spec =
          ayouChatModelById('qwen2.5-0.5b-instruct-q4_k_m')!;
      expect(spec, same(qwen25HalfBModel));
      expect(spec.repository, 'Qwen/Qwen2.5-0.5B-Instruct-GGUF');
      expect(spec.fileName, 'qwen2.5-0.5b-instruct-q4_k_m.gguf');
      expect(spec.bytes, 491400032);
      expect(spec.sha256,
          '74a4da8c9fdbcd15bd1f6d01d621410d31c6fc00986f5eb687824e7b93d7a9db');
      expect(spec.licenseName, 'Apache-2.0');
      expect(spec.contextSize, 2048);
      expect(spec.revision, matches(RegExp(r'^[0-9a-f]{40}$')));
    });

    test('清单所有 SHA-256 为 64 位小写十六进制、id 唯一、文件名安全', () {
      final Set<String> ids = <String>{};
      for (final AyouChatModelSpec spec in ayouChatModelCatalog) {
        expect(ids.add(spec.id), isTrue);
        expect(spec.sha256, matches(RegExp(r'^[0-9a-f]{64}$')));
        expect(spec.revision, matches(RegExp(r'^[0-9a-f]{40}$')));
        expect(spec.fileName, endsWith('.gguf'));
        expect(spec.fileName, isNot(contains('/')));
        expect(spec.fileName, isNot(contains(r'\')));
        expect(spec.fileName, isNot(contains('..')));
        expect(spec.bytes, greaterThan(100000000));
        expect(spec.contextSize, greaterThanOrEqualTo(2048));
        expect(spec.maxOutputTokens, lessThanOrEqualTo(160));
      }
    });

    test('下载地址按镜像→hf-mirror→官方排序，并指向钉死的 revision', () {
      final List<String> urls = mnnPocketQ4Model.downloadUrls();
      expect(urls.length, greaterThanOrEqualTo(2));
      expect(urls[0],
          contains('hf-mirror.com/taobao-mnn/MNN-Pocket-0.3B-GGUF/resolve/'));
      expect(urls.last, startsWith('https://huggingface.co/'));
      expect(urls.every((String u) => u.contains(mnnPocketQ4Model.revision)),
          isTrue);
      expect(urls.every((String u) => u.endsWith(mnnPocketQ4Model.fileName)),
          isTrue);
      // 自建镜像可注入，末尾斜杠归一化。
      final List<String> custom = mnnPocketQ4Model
          .downloadUrls(hosts: <String>['https://mirror.example.com///']);
      expect(custom.single,
          'https://mirror.example.com/taobao-mnn/MNN-Pocket-0.3B-GGUF/resolve/${mnnPocketQ4Model.revision}/${mnnPocketQ4Model.fileName}');
    });

    test('未知模型 id 返回 null', () {
      expect(ayouChatModelById('not-a-model'), isNull);
    });
  });

  group('llama.cpp FFI ABI 形状', () {
    test('与 b13465 头文件布局常量一致（x64）', () {
      final Map<String, int> abi = LlamaCppAbi.layoutVersion;
      expect(abi['modelParams'], 80);
      expect(abi['contextParams'], 176);
      expect(abi['batch'], 56);
      expect(LlamaCppAbi.build, 'b13465');
    });
  });

  group('Android nativeLibraryDir 定位（/proc/self/maps）', () {
    test('从解压后的 libllama.so 映射提取目录', () {
      const String maps = '''
7b10000000-7b10001000 r--p 00000000 fd:05 12345 /data/app/~~abc==/my.luyu.luyu-xyz==/lib/arm64/libggml-base.so
7b10001000-7b11000000 r-xp 00001000 fd:05 12345 /data/app/~~abc==/my.luyu.luyu-xyz==/lib/arm64/libllama.so
7b11000000-7b11001000 rw-p 00000000 00:00 0 [anon]
''';
      expect(
        extractAndroidNativeLibDirFromMaps(maps),
        '/data/app/~~abc==/my.luyu.luyu-xyz==/lib/arm64',
      );
    });

    test('可回退到 libggml.so；忽略 (deleted) 映射', () {
      const String maps = '''
7b10000000-7b10001000 r-xp 00000000 fd:05 99 /data/app/old/lib/arm64/libllama.so (deleted)
7b10001000-7b10002000 r-xp 00000000 fd:05 99 /data/app/~~def==/my.luyu.luyu-uvw==/lib/arm64/libggml.so
''';
      expect(
        extractAndroidNativeLibDirFromMaps(maps),
        '/data/app/~~def==/my.luyu.luyu-uvw==/lib/arm64',
      );
    });

    test('未解压 APK 直接映射时返回 null（因此需启用 jniLibs.useLegacyPackaging）', () {
      const String maps = '''
7b10000000-7b10001000 r-xp 00000000 fd:05 7 /data/app/~~abc==/my.luyu.luyu-xyz==/base.apk
''';
      expect(extractAndroidNativeLibDirFromMaps(maps), isNull);
      expect(extractAndroidNativeLibDirFromMaps(''), isNull);
    });
  });
}
