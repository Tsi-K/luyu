import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_chrome.dart';
import '../courses/courses_page.dart';
import '../home/home_page.dart';
import '../profile/profile_page.dart';
import '../progress/progress_page.dart';

/// 主框架：四个一级页面用 IndexedStack 常驻，切换时保留滚动位置与状态。
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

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
