import 'package:flutter/material.dart';

import '../../core/account.dart';
import '../../core/app_scope.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_chrome.dart';
import '../courses/courses_page.dart';
import '../home/home_page.dart';
import '../profile/account_sheet.dart';
import '../profile/profile_page.dart';
import '../progress/progress_page.dart';

/// 主框架：四个一级页面用 IndexedStack 常驻，切换时保留滚动位置与状态。
class AppShell extends StatefulWidget {
  const AppShell({super.key, this.askProfile = true});

  /// 首次进入是否自动弹出学习档案；测试里关掉，避免挡住底部导航。
  final bool askProfile;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;
  bool _askedProfile = false;

  @override
  void initState() {
    super.initState();
    if (widget.askProfile) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _maybeAskProfile());
    }
  }

  /// 第一次打开：如果没有学习档案，就先把「称呼 / 城市 / 水平」问清楚；
  /// 之后再打开直接进主框架，改档案去「我的」。
  Future<void> _maybeAskProfile() async {
    if (!mounted || _askedProfile) {
      return;
    }
    final AccountController account = context.account;
    if (!account.isLoaded) {
      await Future<void>.delayed(const Duration(milliseconds: 400));
    }
    if (!mounted || _askedProfile || account.hasAccount) {
      return;
    }
    _askedProfile = true;
    await showAccountSheet(context, firstRun: true);
  }

  @override
  Widget build(BuildContext context) {
    final List<AppNavItem> items = <AppNavItem>[
      AppNavItem(
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
        label: context.t('nav.home'),
      ),
      AppNavItem(
        icon: Icons.menu_book_outlined,
        activeIcon: Icons.menu_book_rounded,
        label: context.t('nav.courses'),
      ),
      AppNavItem(
        icon: Icons.insights_outlined,
        activeIcon: Icons.insights_rounded,
        label: context.t('nav.progress'),
      ),
      AppNavItem(
        icon: Icons.person_outline_rounded,
        activeIcon: Icons.person_rounded,
        label: context.t('nav.profile'),
      ),
    ];

    return Scaffold(
      backgroundColor: context.palette.canvas,
      body: IndexedStack(
        index: _index,
        children: const <Widget>[
          HomePage(),
          CoursesPage(embedded: true),
          ProgressPage(embedded: true),
          ProfilePage(embedded: true),
        ],
      ),
      bottomNavigationBar: AppBottomNav(
        items: items,
        currentIndex: _index,
        onSelect: (int value) => setState(() => _index = value),
      ),
    );
  }
}
