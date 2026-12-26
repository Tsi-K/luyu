import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/app.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/design/widgets/app_side_rail.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _account =
    '{"name":"阿明","city":"吉隆坡","level":"A1","createdAt":"2026-01-01T00:00:00.000"}';

Future<void> _pump(WidgetTester tester, Size size) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    'lvyu.account.v1': _account,
    'lvyu.onboarded.v1': true,
    'lvyu.guide.home.v1.seen': true,
  });
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    LvyuApp(
      askProfile: false,
      repository: ContentRepository(
        loader: (String path) async => File(path).readAsStringSync(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Color? _surfaceColor(WidgetTester tester, String key) {
  final AnimatedContainer box =
      tester.widget<AnimatedContainer>(find.byKey(ValueKey<String>(key)));
  return (box.decoration as BoxDecoration?)?.color;
}

void main() {
  testWidgets('手机伸缩标签在切换栏目时移动，并带页面淡入轻移', (
    WidgetTester tester,
  ) async {
    await _pump(tester, const Size(414, 896));
    final Finder highlight =
        find.byKey(const ValueKey<String>('bottomNav.highlight'));
    expect(highlight, findsOneWidget);
    final double startX = tester.getCenter(highlight).dx;

    await tester.tap(find.byKey(const ValueKey<String>('bottomNav.item.2')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 70));
    final double midX = tester.getCenter(highlight).dx;
    final Opacity fade = tester
        .widget<Opacity>(find.byKey(const ValueKey<String>('shell.pageFade')));
    final FractionalTranslation slide = tester.widget<FractionalTranslation>(
      find.byKey(const ValueKey<String>('shell.pageSlide')),
    );
    expect(midX, greaterThan(startX + 1), reason: '高亮应在滑动途中，而不是瞬间跳到目标');
    expect(fade.opacity, lessThan(1.0));
    expect(fade.opacity, greaterThanOrEqualTo(0.72));
    expect(slide.translation.dx.abs(), greaterThan(0.0001));

    await tester.pumpAndSettle();
    final double endX = tester.getCenter(highlight).dx;
    expect(endX, greaterThan(midX + 1));
    expect(
      endX,
      closeTo(
          tester
              .getCenter(find.byKey(const ValueKey<String>('bottomNav.item.2')))
              .dx,
          0.6),
      reason: '伸缩胶囊停在第三个导航项（闯关）的中心',
    );
    expect(
      tester
          .widget<Opacity>(find.byKey(const ValueKey<String>('shell.pageFade')))
          .opacity,
      1.0,
    );
    expect(
      tester
          .widget<FractionalTranslation>(
              find.byKey(const ValueKey<String>('shell.pageSlide')))
          .translation,
      Offset.zero,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('底部导航鼠标悬停有柔和底色与轻微放大，移开后恢复', (
    WidgetTester tester,
  ) async {
    await _pump(tester, const Size(414, 896));
    const String surfaceKey = 'bottomNav.surface.3';
    expect(_surfaceColor(tester, surfaceKey)?.a ?? 0, 0);

    final Offset target = tester
        .getCenter(find.byKey(const ValueKey<String>('bottomNav.item.3')));
    final TestGesture mouse =
        await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: target);
    await mouse.moveTo(target);
    await tester.pumpAndSettle();
    expect(_surfaceColor(tester, surfaceKey)?.a ?? 0, greaterThan(0.04),
        reason: '鼠标指到的导航项应出现品牌色悬停底');
    final AnimatedScale scale = tester.widget<AnimatedScale>(
      find.descendant(
        of: find.byKey(const ValueKey<String>('bottomNav.item.3')),
        matching: find.byType(AnimatedScale),
      ),
    );
    expect(scale.scale, greaterThan(1.0));

    await mouse.moveTo(const Offset(207, 200));
    await tester.pumpAndSettle();
    expect(_surfaceColor(tester, surfaceKey)?.a ?? 0, 0);
    await mouse.removePointer();
    expect(tester.takeException(), isNull);
  });

  testWidgets('桌面伸缩标签先横向收拢再纵向滑落，悬停小票有强调底且不改变导航目标', (
    WidgetTester tester,
  ) async {
    await _pump(tester, const Size(1280, 900));
    final Finder rail = find.byType(AppSideRail);
    final Finder highlight =
        find.byKey(const ValueKey<String>('sideRail.highlight'));
    expect(rail, findsOneWidget);
    expect(highlight, findsOneWidget);
    final Rect startRect = tester.getRect(highlight);
    final double startTop = startRect.top;

    await tester.tap(find.byKey(const ValueKey<String>('sideRail.item.3')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 70));
    final Rect contracting = tester.getRect(highlight);
    expect(contracting.top, closeTo(startTop, 0.8),
        reason: '先留在原行横向收拢，不能直接换行');
    expect(contracting.width, lessThan(startRect.width - 10),
        reason: '宽胶囊必须先真的变窄');

    await tester.pump(const Duration(milliseconds: 200));
    final double midTop = tester.getTopLeft(highlight).dy;
    expect(midTop, greaterThan(startTop + 8),
        reason: '缩成图标核后沿侧栏纵向滑向新标签');

    await tester.pumpAndSettle();
    final double endTop = tester.getTopLeft(highlight).dy;
    expect(endTop, greaterThan(midTop + 1));
    expect(endTop - startTop, closeTo(162, 0.5),
        reason: '新伸缩行距固定54px，第4项与第1项相差3行');

    const String surfaceKey = 'sideRail.surface.4';
    final Color? restColor = _surfaceColor(tester, surfaceKey);
    expect(restColor?.a ?? 0, greaterThan(0.9),
        reason: '未选中项是看得见的暖纸小票，不再用透明底');
    final Offset target =
        tester.getCenter(find.byKey(const ValueKey<String>('sideRail.item.4')));
    final TestGesture mouse =
        await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: target);
    await mouse.moveTo(target);
    await tester.pumpAndSettle();
    expect(_surfaceColor(tester, surfaceKey), isNot(restColor),
        reason: '侧栏悬停小票应获得主题色轻量强调底');
    await mouse.moveTo(const Offset(700, 400));
    await tester.pumpAndSettle();
    expect(_surfaceColor(tester, surfaceKey), restColor);
    await mouse.removePointer();
    expect(tester.takeException(), isNull);
  });
}
