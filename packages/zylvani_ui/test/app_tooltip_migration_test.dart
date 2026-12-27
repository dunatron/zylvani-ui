import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

void main() {
  testWidgets('AppHelpTip uses a compact AppTooltip bubble', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final theme = ZylvaniThemeData.monoDark();
    await tester.pumpWidget(
      MaterialApp(
        theme: theme.toMaterialTheme(),
        home: ZylvaniTheme(
          data: theme,
          child: const Scaffold(
            body: Center(
              child: AppHelpTip(
                message: 'Full help text for this field.',
                summary: 'Short help',
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.byType(Tooltip), findsNothing);
    expect(find.byType(AppTooltip), findsOneWidget);

    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: Offset.zero);
    addTearDown(gesture.removePointer);
    await gesture.moveTo(tester.getCenter(find.byType(AppHelpTip)));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pumpAndSettle();

    expect(find.text('Short help'), findsOneWidget);
    final bubble = tester.getRect(
      find
          .ancestor(
            of: find.text('Short help'),
            matching: find.byType(Container),
          )
          .first,
    );
    expect(bubble.width, lessThan(400));
    expect(bubble.height, lessThan(80));
    expect(tester.takeException(), isNull);
  });

  testWidgets('truncated crumb shows a compact AppTooltip on long-press', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final theme = ZylvaniThemeData.monoDark();
    final labelKey = GlobalKey<CrumbLabelState>();
    const text = 'A very long breadcrumb label that must truncate';
    await tester.pumpWidget(
      MaterialApp(
        theme: theme.toMaterialTheme(),
        home: ZylvaniTheme(
          data: theme,
          child: Scaffold(
            body: Center(
              child: SizedBox(
                width: 80,
                child: CrumbLabel(
                  text,
                  key: labelKey,
                  style: const TextStyle(fontSize: 14),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.byType(Tooltip), findsNothing);
    expect(labelKey.currentState!.showFull(), isTrue);
    await tester.pumpAndSettle();

    expect(find.text(text), findsWidgets);
    final bubble = tester.getRect(
      find
          .ancestor(of: find.text(text).last, matching: find.byType(Container))
          .first,
    );
    expect(bubble.width, lessThanOrEqualTo(390 - 16));
    expect(bubble.height, lessThan(844 / 3));
    expect(bubble.left, greaterThanOrEqualTo(0));
    expect(bubble.right, lessThanOrEqualTo(390));
    expect(tester.takeException(), isNull);
  });
}
