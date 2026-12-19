import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/ai/ayou_chat_models.dart';
import 'package:luyu/core/app_language.dart';
import 'package:luyu/core/app_scope.dart';
import 'package:luyu/core/json_store.dart';
import 'package:luyu/design/app_theme.dart';
import 'package:luyu/design/widgets/app_button.dart';
import 'package:luyu/features/academy/academy_controller.dart';
import 'package:luyu/features/assistant/ayou_ai_service.dart';
import 'package:luyu/features/assistant/ayou_assistant_controller.dart';
import 'package:luyu/features/assistant/ayou_assistant_scope.dart';
import 'package:luyu/features/settings/ayou_model_panel.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _ModelFake extends AyouAiService {
  AyouAiStatus _status = const AyouAiStatus.notDownloaded();
  final Set<String> installed = <String>{};
  String selectedId = defaultAyouChatModelId;
  final List<String> switches = <String>[];
  int downloads = 0;
  bool switchHandled = true;
  bool downloadHandled = true;

  @override
  AyouAiStatus get status => _status;

  void setStatus(AyouAiStatus value) {
    _status = value;
    notifyListeners();
  }

  @override
  List<AyouChatModelSpec> get modelChoices => ayouChatModelCatalog;

  @override
  AyouChatModelSpec? get selectedModelChoice => ayouChatModelById(selectedId);

  @override
  Future<bool> isModelInstalled(String modelId) async =>
      installed.contains(modelId);

  @override
  Future<bool> switchModel(String modelId) async {
    switches.add(modelId);
    if (!switchHandled) {
      return false;
    }
    selectedId = modelId;
    _status = installed.contains(modelId)
        ? AyouAiStatus.ready(
            modelName: ayouChatModelById(modelId)?.displayName,
          )
        : const AyouAiStatus.notDownloaded();
    notifyListeners();
    return true;
  }

  @override
  Future<bool> downloadModel() async {
    downloads += 1;
    if (!downloadHandled) {
      return false;
    }
    installed.add(selectedId);
    _status = AyouAiStatus.ready(
      modelName: ayouChatModelById(selectedId)?.displayName,
    );
    notifyListeners();
    return true;
  }

  @override
  Future<AyouAiReply> reply(AyouAiRequest request) async =>
      const AyouAiReply(text: 'ok');
}

class _Harness {
  _Harness({
    required this.settings,
    required this.learning,
    required this.academy,
    required this.controller,
    required this.service,
  });

  final SettingsController settings;
  final LearningController learning;
  final AcademyController academy;
  final AyouAssistantController controller;
  final _ModelFake service;

  void dispose() {
    controller.dispose();
    academy.dispose();
    service.dispose();
    settings.dispose();
    learning.dispose();
  }
}

Future<_Harness> _pump(
  WidgetTester tester, {
  AppLanguage language = AppLanguage.zh,
  _ModelFake? service,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(800, 1600);
  addTearDown(tester.view.reset);
  final _ModelFake fake = service ?? _ModelFake();
  final SettingsController settings = SettingsController(language: language);
  final LearningController learning = LearningController();
  final AcademyController academy = AcademyController(store: MemoryJsonStore());
  final AyouAssistantController controller = AyouAssistantController(
    aiService: fake,
    academy: academy,
  );
  final _Harness harness = _Harness(
    settings: settings,
    learning: learning,
    academy: academy,
    controller: controller,
    service: fake,
  );
  addTearDown(harness.dispose);
  await tester.pumpWidget(
    AppScope(
      settings: settings,
      learning: learning,
      child: AyouAssistantScope(
        controller: controller,
        child: MaterialApp(
          theme: AppTheme.forPreset(
            settings.themePreset,
            Brightness.light,
          ),
          home: const Scaffold(
            body: SingleChildScrollView(
              child: AyouModelSettingsPanel(),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return harness;
}

Finder _action(String id) =>
    find.byKey(ValueKey<String>('settings.aiModel.$id.action'));

String _statusText(WidgetTester tester) => tester
    .widget<Text>(
      find.byKey(const ValueKey<String>('settings.aiModel.status')),
    )
    .data!;

void main() {
  testWidgets('设置页模型面板：两种模型可选，下载后使用，切换已下载模型不重复下载', (
    WidgetTester tester,
  ) async {
    final _Harness h = await _pump(tester);

    expect(
      find.byKey(ValueKey<String>('settings.aiModel.${mnnPocketQ4Model.id}')),
      findsOneWidget,
    );
    expect(
      find.byKey(ValueKey<String>('settings.aiModel.${qwen25HalfBModel.id}')),
      findsOneWidget,
    );
    expect(find.text('推荐'), findsOneWidget);
    expect(find.text('191.9 MB'), findsOneWidget);
    expect(_statusText(tester), contains('尚未加载模型'));
    expect(h.service.switches, isEmpty);
    expect(h.service.downloads, 0);

    final Finder mnn = _action(mnnPocketQ4Model.id);
    final Finder qwen = _action(qwen25HalfBModel.id);
    expect(tester.widget<AppButton>(mnn).onPressed, isNotNull);
    expect(
      find.descendant(of: mnn, matching: find.text('下载并使用')),
      findsOneWidget,
    );

    await tester.tap(qwen);
    await tester.pumpAndSettle();
    expect(h.service.switches, <String>[qwen25HalfBModel.id]);
    expect(h.service.downloads, 1);
    expect(h.service.selectedId, qwen25HalfBModel.id);
    expect(h.service.installed, <String>{qwen25HalfBModel.id});
    expect(tester.widget<AppButton>(qwen).onPressed, isNull);
    expect(
      find.descendant(of: qwen, matching: find.text('正在使用')),
      findsOneWidget,
    );
    expect(_statusText(tester), contains('已就绪'));
    // 切到 Qwen 后未安装的 MNN 仍可下载。
    expect(
      find.descendant(of: mnn, matching: find.text('下载并使用')),
      findsOneWidget,
    );

    await tester.tap(mnn);
    await tester.pumpAndSettle();
    expect(
      h.service.switches,
      <String>[qwen25HalfBModel.id, mnnPocketQ4Model.id],
    );
    expect(h.service.downloads, 2);
    expect(h.service.selectedId, mnnPocketQ4Model.id);
    expect(h.service.installed.length, 2);
    expect(
      find.descendant(of: qwen, matching: find.text('切换使用')),
      findsOneWidget,
    );

    await tester.tap(qwen);
    await tester.pumpAndSettle();
    expect(
      h.service.switches,
      <String>[
        qwen25HalfBModel.id,
        mnnPocketQ4Model.id,
        qwen25HalfBModel.id,
      ],
    );
    expect(h.service.downloads, 2, reason: '切换已下载模型不应再次下载');
    expect(h.service.selectedId, qwen25HalfBModel.id);
    expect(
      find.descendant(of: qwen, matching: find.text('正在使用')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: mnn, matching: find.text('切换使用')),
      findsOneWidget,
    );
  });

  testWidgets('设置页模型面板：加载中显示进度并禁用按钮，切换失败给出提示', (
    WidgetTester tester,
  ) async {
    final _ModelFake fake = _ModelFake()
      ..setStatus(
        const AyouAiStatus.loading(
          modelName: 'MNN-Pocket',
          progress: 0.42,
        ),
      );
    final _Harness loading = await _pump(tester, service: fake);
    expect(_statusText(tester), contains('42%'));
    expect(
      find.byKey(const ValueKey<String>('settings.aiModel.progress')),
      findsOneWidget,
    );
    expect(
      tester.widget<AppButton>(_action(mnnPocketQ4Model.id)).onPressed,
      isNull,
    );
    expect(
      tester.widget<AppButton>(_action(qwen25HalfBModel.id)).onPressed,
      isNull,
    );
    loading.service.setStatus(const AyouAiStatus.notDownloaded());
    await tester.pumpAndSettle();

    loading.service.switchHandled = false;
    await tester.tap(_action(qwen25HalfBModel.id));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('settings.aiModel.notice')),
      findsOneWidget,
    );
    expect(find.textContaining('请稍后再切换'), findsOneWidget);
    expect(loading.service.selectedId, defaultAyouChatModelId);
    expect(loading.service.downloads, 0);
  });

  testWidgets('设置页模型面板：English / Bahasa Melayu 文案完整且不溢出', (
    WidgetTester tester,
  ) async {
    await _pump(tester, language: AppLanguage.en);
    expect(find.text('Recommended'), findsOneWidget);
    expect(find.text('Not downloaded'), findsOneWidget);
    expect(find.text('Download and use'), findsNWidgets(2));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await _pump(tester, language: AppLanguage.ms);
    expect(find.text('Disyorkan'), findsOneWidget);
    expect(find.text('Belum dimuat turun'), findsOneWidget);
    expect(find.text('Muat turun dan guna'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
}
