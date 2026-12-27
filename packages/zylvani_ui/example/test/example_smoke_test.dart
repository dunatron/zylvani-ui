import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui_example/main.dart';

void main() {
  testWidgets('example renders and toggles theme', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const ZylvaniUiExampleApp());
    await tester.pumpAndSettle();
    expect(find.text('zylvani_ui example'), findsOneWidget);
    await tester.tap(find.text('Deploy'));
    await tester.pump();
    expect(find.text('1'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.dark_mode_outlined));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.light_mode_outlined), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
