import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/app.dart';
import 'package:lvyu/audio/audio_fake.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/core/account.dart';
import 'package:lvyu/core/onboarding_store.dart';
import 'package:lvyu/features/home/home_page.dart';
import 'package:lvyu/features/onboarding/onboarding_page.dart';
import 'package:lvyu/features/profile/account_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 返用的账号；只在内存里控制何时读完，不接触真实用户档案。
const String _accountJson = '{"name":"阿明","city":"吉隆坡","level":"A1",'
    '"createdAt":"2026-01-01T00:00:00.000"}';

ContentRepository _fileRepository() => ContentRepository(
      loader: (String path) async => File(path).readAsStringSync(),
    );

class _DeferredOnboarding implements OnboardingStore {
  final Completer<bool> gate = Completer<bool>();

  @override
  Future<bool> isDone() => gate.future;

  @override
  Future<void> markDone() async {}
}

class _LoadedOnboarding implements OnboardingStore {
  @override
  Future<bool> isDone() async => true;

  @override
  Future<void> markDone() async {}
}

class _DelayedAccountStore implements AccountStore {
  final Completer<LocalAccount?> gate = Completer<LocalAccount?>();
  int reads = 0;

  @override
  Future<LocalAccount?> read() {
    reads++;
    return gate.future;
  }

  @override
  Future<void> write(LocalAccount account) async {}

  @override
  Future<void> clear() async {}
}

Widget _app({
  required ContentRepository repository,
  OnboardingStore? onboardingStore,
  AccountStore? accountStore,
  ContentLoadResult? initialContent,
  bool? initialOnboarded,
  LocalAccount? initialAccount,
  bool accountLoaded = false,
  bool askProfile = false,
}) {
  return LvyuApp(
    repository: repository,
    onboardingStore: onboardingStore,
    accountStore: accountStore,
    initialContent: initialContent,
    initialOnboarded: initialOnboarded,
    initialAccount: initialAccount,
    accountLoaded: accountLoaded,
    recorder: FakeRecorder(),
    player: FakeSpeechPlayer(),
    askProfile: askProfile,
  );
}

void _phoneView(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('已看过引导：读取状态未返回时只显示静态启动底色，不闪首次引导也不转圈', (
    WidgetTester tester,
  ) async {
    _phoneView(tester);
    SharedPreferences.setMockInitialValues(<String, Object>{
      'lvyu.account.v1': _accountJson,
      'lvyu.guide.home.v1.seen': true,
      'lvyu.guide.coachmark.v1.seen': true,
    });
    final _DeferredOnboarding onboarding = _DeferredOnboarding();
    await tester.pumpWidget(
      _app(repository: _fileRepository(), onboardingStore: onboarding),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byType(OnboardingPage), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('让每一句开口，都更从容。'), findsOneWidget);
    expect(find.text('旅语 Lvyu'), findsOneWidget);

    onboarding.gate.complete(true);
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byType(OnboardingPage), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('只有读取结果明确为未看过时才进入首次引导页', (WidgetTester tester) async {
    _phoneView(tester);
    SharedPreferences.setMockInitialValues(<String, Object>{
      'lvyu.guide.coachmark.v1.seen': true,
    });
    final _DeferredOnboarding onboarding = _DeferredOnboarding();
    await tester.pumpWidget(
      _app(repository: _fileRepository(), onboardingStore: onboarding),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(OnboardingPage), findsNothing);
    expect(find.text('让每一句开口，都更从容。'), findsOneWidget);

    onboarding.gate.complete(false);
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingPage), findsOneWidget);
    expect(find.byType(HomePage), findsNothing);
  });

  testWidgets('已建档用户遇慢盘读取超过旧 400ms 阈值也不会被弹出首次建档引导', (
    WidgetTester tester,
  ) async {
    _phoneView(tester);
    SharedPreferences.setMockInitialValues(<String, Object>{
      'lvyu.guide.home.v1.seen': true,
      'lvyu.guide.coachmark.v1.seen': true,
    });
    final _DelayedAccountStore account = _DelayedAccountStore();
    await tester.pumpWidget(
      _app(
        repository: _fileRepository(),
        onboardingStore: _LoadedOnboarding(),
        accountStore: account,
        askProfile: true,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(AccountSheet), findsNothing);
    expect(account.reads, 1, reason: '根组件与首次引导应共用同一次读取');

    account.gate.complete(
      LocalAccount.fromJson(jsonDecode(_accountJson) as Map<String, Object?>),
    );
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byType(AccountSheet), findsNothing);
    expect(find.textContaining('阿明'), findsWidgets);
  });

  testWidgets('确认无学习档案的新用户仍会看到首次建档引导', (WidgetTester tester) async {
    _phoneView(tester);
    SharedPreferences.setMockInitialValues(<String, Object>{
      'lvyu.guide.home.v1.seen': true,
      'lvyu.guide.coachmark.v1.seen': true,
    });
    final _DelayedAccountStore account = _DelayedAccountStore();
    await tester.pumpWidget(
      _app(
        repository: _fileRepository(),
        onboardingStore: _LoadedOnboarding(),
        accountStore: account,
        askProfile: true,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(AccountSheet), findsNothing);
    account.gate.complete(null);
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.byType(AccountSheet), findsOneWidget);
    expect(find.text('阿明'), findsNothing);
  });

  testWidgets('生产入口预热完成时首帧直接是带档案的主框架，无加载页与引导闪现', (WidgetTester tester) async {
    _phoneView(tester);
    SharedPreferences.setMockInitialValues(<String, Object>{
      'lvyu.guide.home.v1.seen': true,
      'lvyu.guide.coachmark.v1.seen': true,
    });
    final ContentRepository repository = _fileRepository();
    final ContentLoadResult content = (await tester.runAsync(repository.load))!;
    final LocalAccount account = LocalAccount.fromJson(
      jsonDecode(_accountJson) as Map<String, Object?>,
    );
    await tester.pumpWidget(
      _app(
        repository: repository,
        onboardingStore: _DeferredOnboarding(),
        initialContent: content,
        initialOnboarded: true,
        initialAccount: account,
        accountLoaded: true,
      ),
    );
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byType(OnboardingPage), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('让每一句开口，都更从容。'), findsNothing);
    expect(find.textContaining('阿明'), findsWidgets);
    await tester.pumpAndSettle();
    expect(find.byType(AccountSheet), findsNothing);
  });
}
