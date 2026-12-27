import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

// Regression: AppTooltip's overlay used to inherit OverlayPortal's tight,
// screen-sized constraints, so the decorated tooltip box painted across the
// whole viewport (for example hovering the theme menu button in a shell).
void main() {
  const message = 'Theme: System (click to change)';

  Future<void> pumpHost(
    WidgetTester tester, {
    required Alignment alignment,
    String text = message,
    bool preferBelow = true,
  }) async {
    final theme = ZylvaniThemeData.monoDark();
    await tester.pumpWidget(
      MaterialApp(
        theme: theme.toMaterialTheme(),
        home: ZylvaniTheme(
          data: theme,
          child: Scaffold(
            body: Align(
              alignment: alignment,
              child: AppPopoverMenu(
                width: 170,
                entries: [AppMenuItem(label: 'Dark', onSelected: () {})],
                builder: (context, toggle, _) => AppTooltip(
                  message: text,
                  preferBelow: preferBelow,
                  waitDuration: Duration.zero,
                  child: AppIconButton(
                    tooltip: 'Open theme menu',
                    onPressed: toggle,
                    icon: Icons.contrast_outlined,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<TestGesture> hover(WidgetTester tester, Finder target) async {
    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: Offset.zero);
    addTearDown(gesture.removePointer);
    await gesture.moveTo(tester.getCenter(target));
    await tester.pumpAndSettle();
    return gesture;
  }

  Rect tooltipRect(WidgetTester tester, String text) {
    final containers = find.ancestor(
      of: find.text(text),
      matching: find.byType(Container),
    );
    return tester.getRect(containers.first);
  }

  for (final size in [const Size(1440, 900), const Size(390, 844)]) {
    testWidgets(
      'tooltip shrink-wraps its message and stays inside a ${size.width.toInt()}px viewport',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await pumpHost(tester, alignment: Alignment.topRight);
        await hover(tester, find.byType(AppIconButton));

        expect(find.text(message), findsOneWidget);
        final rect = tooltipRect(tester, message);
        // Compact bubble: hugs the message instead of filling the viewport.
        final textSize = tester.getSize(find.text(message));
        expect(rect.width, lessThanOrEqualTo(textSize.width + 24));
        expect(rect.height, lessThanOrEqualTo(textSize.height + 16));
        expect(rect.height, lessThan(size.height / 4));
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(rect.right, lessThanOrEqualTo(size.width));
        expect(rect.top, greaterThanOrEqualTo(0));
        expect(rect.bottom, lessThanOrEqualTo(size.height));
        // Anchored just below the trigger.
        final target = tester.getRect(find.byType(AppIconButton));
        expect(rect.top, greaterThanOrEqualTo(target.bottom));
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('tooltip flips above a trigger at the bottom edge', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await pumpHost(tester, alignment: Alignment.bottomLeft);
    await hover(tester, find.byType(AppIconButton));

    final rect = tooltipRect(tester, message);
    final target = tester.getRect(find.byType(AppIconButton));
    expect(rect.bottom, lessThanOrEqualTo(target.top));
    expect(rect.left, greaterThanOrEqualTo(0));
  });

  testWidgets('long tooltip messages wrap instead of overflowing', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final long = List.filled(12, 'Long tooltip explanation').join(' ');

    await pumpHost(tester, alignment: Alignment.center, text: long);
    await hover(tester, find.byType(AppIconButton));

    final rect = tooltipRect(tester, long);
    expect(rect.width, lessThanOrEqualTo(390 - 16));
    expect(rect.height, greaterThan(40));
    expect(tester.takeException(), isNull);
  });
}
