import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

void main() {
  group('Zeta ZylvaniMark & ZylvaniLogo', () {
    for (final (modeName, theme) in [
      ('Mono Dark', ZylvaniThemeData.monoDark()),
      ('Mono Light', ZylvaniThemeData.monoLight()),
    ]) {
      testWidgets('renders mark and wordmark in $modeName', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme.toMaterialTheme(),
            builder: (context, child) =>
                ZylvaniTheme(data: theme, child: child!),
            home: const Scaffold(
              body: Column(
                children: [
                  ZylvaniMark(size: 32),
                  ZylvaniLogo(size: 24, productName: 'Desk'),
                ],
              ),
            ),
          ),
        );

        expect(find.byType(ZylvaniMark), findsNWidgets(2));
        expect(find.text('Zylvani'), findsOneWidget);
        expect(find.text('Desk'), findsOneWidget);
      });
    }
  });
}
