import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'core/app_scope.dart';
import 'design/app_theme.dart';
import 'design/widgets/app_device_frame.dart';
import 'features/onboarding/onboarding_page.dart';

/// 应用根组件。
///
/// 职责只有三件事：
///   1. 创建并持有两个 Controller（设置 / 学习进度）；
///   2. 用 [AppScope] 把它们注入到整棵树；
///   3. 把主题与主题模式接到 MaterialApp 上。
class LuyuApp extends StatefulWidget {
  const LuyuApp({super.key});

  @override
  State<LuyuApp> createState() => _LuyuAppState();
}

class _LuyuAppState extends State<LuyuApp> {
  final SettingsController _settings = SettingsController();
  final LearningController _learning = LearningController();

  @override
  void dispose() {
    _settings.dispose();
    _learning.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      settings: _settings,
      learning: _learning,
      child: AnimatedBuilder(
        animation: _settings,
        builder: (BuildContext context, Widget? child) {
          return MaterialApp(
            title: '旅语 Luyu',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: _settings.themeMode,
            scrollBehavior: const AppScrollBehavior(),
            // 桌面 / 平板浏览器里把整个应用收进一台手机，窄屏则原样全屏。
            builder: (BuildContext context, Widget? child) =>
                AppDeviceFrame(child: child ?? const SizedBox.shrink()),
            home: const OnboardingPage(),
          );
        },
      ),
    );
  }
}

/// 允许鼠标拖拽滚动，桌面与 Web 上演示手感更接近移动端。
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const <PointerDeviceKind>{
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };
}
