import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/app.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/core/app_language.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/features/assistant/ayou_assistant_scope.dart';
import 'package:lvyu/features/assistant/ayou_assistant_controller.dart';
import 'package:lvyu/features/home/home_page.dart';
import 'package:lvyu/features/profile/account_sheet.dart';
import 'package:lvyu/features/profile/profile_avatar.dart';
import 'package:lvyu/features/profile/profile_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _legacyAccount =
    '{"name":"阿明","city":"吉隆坡","level":"A1","roleId":"guide",'
    '"createdAt":"2026-01-01T00:00:00.000"}';

Widget _app() => LvyuApp(
      askProfile: false,
      repository: ContentRepository(
        loader: (String path) async => File(path).readAsStringSync(),
      ),
    );

Future<void> _pumpApp(
  WidgetTester tester, {
  Size size = const Size(414, 896),
  bool seed = true,
}) async {
  if (seed) {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'lvyu.account.v1': _legacyAccount,
      'lvyu.onboarded.v1': true,
      'lvyu.guide.home.v1.seen': true,
    });
  }
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_app());
  await tester.pumpAndSettle();
}

Future<void> _openMe(WidgetTester tester) async {
  final String prefix = find
          .byKey(const ValueKey<String>('bottomNav.item.4'))
          .evaluate()
          .isNotEmpty
      ? 'bottomNav'
      : 'sideRail';
  await tester.tap(find.byKey(ValueKey<String>('$prefix.item.4')));
  await tester.pumpAndSettle();
  expect(find.byType(ProfilePage), findsOneWidget);
}

Future<void> _scrollProfileTo(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(
    target,
    220,
    scrollable: find
        .descendant(
          of: find.byType(ProfilePage),
          matching: find.byType(Scrollable),
        )
        .first,
    maxScrolls: 60,
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('旧存档补默认头像与空签名；更换头像同步首页与我的并跨重启保留', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester);
    await _openMe(tester);
    BuildContext profile = tester.element(find.byType(ProfilePage));
    expect(AppScope.of(profile).account.account!.avatarId, 'compass');
    expect(AppScope.of(profile).account.account!.bio, '');
    ProfileAvatar avatar = tester.widget<ProfileAvatar>(
      find.byKey(const Key('profile.avatar')),
    );
    expect(avatar.presetId, 'compass');

    await tester.tap(find.byKey(const Key('profile.avatar')));
    await tester.pumpAndSettle();
    expect(find.text('更换头像'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey<String>('profile.avatarOption.guide')),
    );
    await tester.pumpAndSettle();
    expect(AppScope.of(profile).account.account!.avatarId, 'guide');
    await tester.tap(find.byKey(const Key('profile.avatarDone')));
    await tester.pumpAndSettle();
    expect(find.text('头像已更新'), findsOneWidget);

    avatar = tester.widget<ProfileAvatar>(
      find.byKey(const Key('profile.avatar')),
    );
    expect(avatar.presetId, 'guide');

    // 首页右上头像使用同一份档案，不再固定为首字圆形。
    await tester.tap(find.byKey(const ValueKey<String>('bottomNav.item.0')));
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
    final Finder homeAvatar = find.descendant(
      of: find.byKey(const ValueKey<String>('home.avatar')),
      matching: find.byType(ProfileAvatar),
    );
    expect(homeAvatar, findsOneWidget);
    expect(tester.widget<ProfileAvatar>(homeAvatar).presetId, 'guide');

    // 重新挂载应用读取同一份本机偏好：头像仍保留。
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await _pumpApp(tester, seed: false);
    await _openMe(tester);
    profile = tester.element(find.byType(ProfilePage));
    expect(AppScope.of(profile).account.account!.avatarId, 'guide');
    avatar = tester.widget<ProfileAvatar>(
      find.byKey(const Key('profile.avatar')),
    );
    expect(avatar.presetId, 'guide');
    expect(tester.takeException(), isNull);
  });

  testWidgets('编辑资料：头像、个性签名与每日目标一并保存并在身份卡展示', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester);
    await _openMe(tester);
    await tester.tap(find.byKey(const Key('profile.editProfile')));
    await tester.pumpAndSettle();
    expect(find.byType(AccountSheet), findsOneWidget);

    final Finder coffee =
        find.byKey(const ValueKey<String>('profile.avatarOption.coffee'));
    await tester.ensureVisible(coffee);
    await tester.pumpAndSettle();
    await tester.tap(coffee);
    await tester.pumpAndSettle();

    final Finder bioField = find.byKey(const Key('account.bioField'));
    await tester.ensureVisible(bioField);
    await tester.pumpAndSettle();
    await tester.enterText(bioField, '每天开口，服务更从容');
    await tester.pumpAndSettle();

    final Finder goalField = find.byKey(const Key('account.goalSelect'));
    await tester.ensureVisible(goalField);
    await tester.pumpAndSettle();
    expect(
        find.byKey(const ValueKey<String>('dailyGoal.option.20')), findsNothing,
        reason: '档案里的每日目标也收在下拉菜单，不再平铺 ChoiceChip');
    await tester.tap(goalField);
    await tester.pumpAndSettle();
    final Finder goal20 =
        find.byKey(const ValueKey<String>('dailyGoal.option.20'));
    await tester.ensureVisible(goal20);
    await tester.pumpAndSettle();
    await tester.tap(goal20);
    await tester.pumpAndSettle();

    final Finder save = find.widgetWithText(FilledButton, '保存');
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();

    final BuildContext profile = tester.element(find.byType(ProfilePage));
    final AppScope scope = AppScope.of(profile);
    expect(scope.account.account!.avatarId, 'coffee');
    expect(scope.account.account!.bio, '每天开口，服务更从容');
    expect(scope.settings.dailyGoalMinutes, 20);
    expect(find.text('每天开口，服务更从容'), findsOneWidget);
    expect(find.text('20 分钟/天'), findsWidgets);
    expect(find.byKey(const Key('profile.dailyGoalTile')), findsNothing,
        reason: '每日目标只保留顶栏快捷入口与学习档案，不在页内重复列表行');
    expect(
      tester
          .widget<ProfileAvatar>(find.byKey(const Key('profile.avatar')))
          .presetId,
      'coffee',
    );
    expect(find.textContaining('已加入'), findsOneWidget);

    // 本地档案已写入新增字段。
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String raw = prefs.getString('lvyu.account.v1') ?? '';
    expect(raw, contains('"avatarId":"coffee"'));
    expect(raw, contains('每天开口，服务更从容'));
    expect(scope.settings.dailyGoalMinutes, 20);
    expect(tester.takeException(), isNull);
  });

  testWidgets('学习偏好即时生效并写入本机：每日目标、拼音、示范音语速与阿游提醒', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester, size: const Size(1280, 800));
    await _openMe(tester);
    final BuildContext profile = tester.element(find.byType(ProfilePage));
    final AppScope scope = AppScope.of(profile);

    // 每日目标：顶栏「学习目标」是唯一快捷入口，直接复用现有目标选择面板。
    expect(find.byKey(const Key('profile.dailyGoalTile')), findsNothing,
        reason: '页内不再重复每日目标列表行');
    await tester.tap(find.byKey(const ValueKey<String>('profile.quick.goal')));
    await tester.pumpAndSettle();
    expect(find.text('每日学习目标'), findsOneWidget);
    expect(find.byKey(const Key('dailyGoal.select')), findsOneWidget);
    await tester.tap(find.byKey(const Key('dailyGoal.select')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('dailyGoal.option.30')),
    );
    await tester.pumpAndSettle();
    expect(scope.settings.dailyGoalMinutes, 30);
    expect(find.text('30 分钟/天'), findsWidgets);
    expect(find.textContaining('每日目标已设为 30 分钟'), findsOneWidget);

    // 拼音显示：点开关或整行都可切换。
    final Finder pinyinSwitch = find.byKey(const Key('profile.pinyinSwitch'));
    await _scrollProfileTo(tester, pinyinSwitch);
    expect(tester.widget<Switch>(pinyinSwitch).value, isTrue);
    await tester.tap(pinyinSwitch);
    await tester.pumpAndSettle();
    expect(scope.settings.showPinyin, isFalse);
    expect(tester.widget<Switch>(pinyinSwitch).value, isFalse);

    // 示范音语速。
    final Finder rateTile = find.byKey(const Key('profile.speechRateTile'));
    await _scrollProfileTo(tester, rateTile);
    await tester.tap(rateTile);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('speechRate.select')), findsOneWidget);
    // v0.9.15：语速三档直接平铺为分段控件，一点 0.8× 即选中并关闭面板。
    await tester.tap(
      find.byKey(const ValueKey<String>('speechRate.option.0.8')),
    );
    await tester.pumpAndSettle();
    expect(scope.settings.speechRate, 0.8);
    expect(find.text('0.8× 慢速跟读'), findsOneWidget);

    // 阿游主动提醒：与全局助手使用同一份静音状态。
    final Finder reminderSwitch =
        find.byKey(const Key('profile.ayouReminderSwitch'));
    await _scrollProfileTo(tester, reminderSwitch);
    final AyouAssistantController controller =
        AyouAssistantScope.read(profile)!;
    expect(controller.muted, isFalse);
    expect(tester.widget<Switch>(reminderSwitch).value, isTrue);
    await tester.tap(reminderSwitch);
    await tester.pumpAndSettle();
    expect(controller.muted, isTrue);
    expect(tester.widget<Switch>(reminderSwitch).value, isFalse);
    expect(
      find.descendant(
        of: find.byKey(const Key('profile.ayouReminderTile')),
        matching: find.text('已静音'),
      ),
      findsOneWidget,
      reason: '阿游提醒状态收紧为短标签，不再占两行解释',
    );

    // 重新挂载：设置与非敏感偏好保持。
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await _pumpApp(tester, seed: false);
    await _openMe(tester);
    final BuildContext restored = tester.element(find.byType(ProfilePage));
    final AppScope restoredScope = AppScope.of(restored);
    expect(restoredScope.settings.dailyGoalMinutes, 30);
    expect(restoredScope.settings.showPinyin, isFalse);
    expect(restoredScope.settings.speechRate, 0.8);
    expect(AyouAssistantScope.read(restored)!.muted, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('新增个人信息与偏好文案完整跟随英文、马来文界面', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester);
    await _openMe(tester);
    final BuildContext profile = tester.element(find.byType(ProfilePage));
    final SettingsController settings = AppScope.of(profile).settings;

    settings.setLanguage(AppLanguage.en);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Edit profile'), findsOneWidget);
    expect(find.textContaining('Add a one-line personal note'), findsOneWidget);
    await _scrollProfileTo(tester, find.text('Learning preferences'));
    expect(find.text('Show pinyin'), findsOneWidget);
    expect(find.text('Demo audio speed'), findsOneWidget);
    expect(find.text('Ayou proactive reminders'), findsOneWidget);
    expect(find.text('Text size & font'), findsOneWidget);
    expect(find.text('Daily study goal'), findsNothing,
        reason: '页内不再重复每日学习目标入口');
    expect(
        find.textContaining('Me manages your learner identity'), findsNothing,
        reason: '删去整段说明性小字');

    settings.setLanguage(AppLanguage.ms);
    await tester.pumpAndSettle();
    expect(find.text('Pilihan pembelajaran'), findsOneWidget);
    expect(find.text('Tunjukkan pinyin'), findsOneWidget);
    expect(find.text('Kelajuan audio demo'), findsOneWidget);
    expect(find.text('Peringatan aktif Ayou'), findsOneWidget);
    expect(find.text('Saiz teks & fon'), findsOneWidget);
    tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byType(ProfilePage),
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position
        .jumpTo(0);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Sunting profil'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
