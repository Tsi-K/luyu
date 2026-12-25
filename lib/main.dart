import 'package:flutter/material.dart';

import 'app.dart';
import 'content/content_repository.dart';
import 'core/account.dart';
import 'core/onboarding_store.dart';
import 'core/windows_legacy_data_migration.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final ContentRepository repository = ContentRepository.bundle();
  // 随包的六份内容（约七百 KB，含千余条示范音索引）可在旧数据迁移期间
  // 并行解析，避免首帧先放「正在准备内容」的转圈页。
  final Future<ContentLoadResult?> contentFuture = _warmContent(repository);
  // 必须先于任何 SharedPreferences 读取：v0.9.8 的 ProductName 更名使旧
  // Windows 数据落在另一个 %APPDATA% 目录；这里一次性合并并归档旧目录。
  await WindowsLegacyDataMigrator.runForCurrentUser();
  final OnboardingStore onboarding = PrefsOnboardingStore();
  final PrefsAccountStore accountStore = PrefsAccountStore();
  final Future<bool?> onboardedFuture = _warmOnboarding(onboarding);
  final Future<_InitialAccount> accountFuture = _warmAccount(accountStore);
  final ContentLoadResult? initialContent = await contentFuture;
  final bool? initialOnboarded = await onboardedFuture;
  final _InitialAccount account = await accountFuture;
  // 三项状态在 runApp 前已确定：返用的已建档用户首帧直接是主框架；
  // 只有确认没看过引导、没有学习档案的新用户才会进入对应流程。
  runApp(
    LvyuApp(
      repository: repository,
      initialContent: initialContent,
      onboardingStore: onboarding,
      initialOnboarded: initialOnboarded,
      accountStore: accountStore,
      initialAccount: account.account,
      accountLoaded: account.loaded,
    ),
  );
}

class _InitialAccount {
  const _InitialAccount({required this.account, required this.loaded});

  final LocalAccount? account;
  final bool loaded;
}

Future<ContentLoadResult?> _warmContent(ContentRepository repository) async {
  try {
    final ContentLoadResult result = await repository.load();
    // 有错误时留给应用内的错误页与重试按钮处理。
    return result.hasErrors ? null : result;
  } on Object {
    return null;
  }
}

Future<bool?> _warmOnboarding(OnboardingStore store) async {
  try {
    return await store.isDone();
  } on Object {
    return null;
  }
}

Future<_InitialAccount> _warmAccount(PrefsAccountStore store) async {
  try {
    return _InitialAccount(account: await store.read(), loaded: true);
  } on Object {
    return const _InitialAccount(account: null, loaded: false);
  }
}
