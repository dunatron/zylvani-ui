import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/zylvani_ui.dart';
import 'package:zylvani_ui_showcase/zylvani_ui_showcase.dart';

// Fails when any showcase section reports an overflow error at phone widths
// (390px and 320px) with default and 2x text, in dark and light modes.

void main() {
  for (final section in ZylvaniShowcaseSection.values) {
    for (final width in [390.0, 320.0]) {
      for (final scale in [1.0, 2.0]) {
        for (final dark in [true, false]) {
          testWidgets(
            'showcase SECTION has no overflow at WIDTHpx, SCALEx text, MODE',
            (tester) async {
              tester.view.physicalSize = Size(width, 844);
              tester.view.devicePixelRatio = 1.0;
              addTearDown(tester.view.reset);
              final overflows = <String>[];
              final previous = FlutterError.onError;
              FlutterError.onError = (details) {
                final text = details.toString();
                if (text.contains('overflowed')) {
                  final message = text
                      .split('\n')
                      .firstWhere((l) => l.contains('overflowed'));
                  final location = RegExp(r'lib/[a-z_/]+\.dart:\d+:\d+')
                      .allMatches(text)
                      .map((m) => m.group(0))
                      .take(2)
                      .join(' ');
                  overflows.add(message + ' ' + location);
                } else {
                  previous?.call(details);
                }
              };
              try {
                final theme = dark
                    ? ZylvaniThemeData.monoDark()
                    : ZylvaniThemeData.monoLight();
                await tester.pumpWidget(
                  MaterialApp(
                    theme: theme.toMaterialTheme(),
                    builder: (context, child) => MediaQuery(
                      data: MediaQuery.of(
                        context,
                      ).copyWith(textScaler: TextScaler.linear(scale)),
                      child: ZylvaniTheme(data: theme, child: child!),
                    ),
                    home: Scaffold(
                      body: ZylvaniDesignSystemPage(initialSection: section),
                    ),
                  ),
                );
                await tester.pump(const Duration(milliseconds: 400));
                final scrollable = find.descendant(
                  of: find.byType(ZylvaniSliverPage),
                  matching: find.byType(Scrollable),
                );
                if (scrollable.evaluate().isNotEmpty) {
                  for (var i = 0; i < 80; i++) {
                    await tester.drag(
                      scrollable.first,
                      const Offset(0, -600),
                      warnIfMissed: false,
                    );
                    await tester.pump(const Duration(milliseconds: 100));
                  }
                }
              } finally {
                FlutterError.onError = previous;
              }
              expect(
                overflows.toSet().toList(),
                isEmpty,
                reason: 'Overflow in showcase section',
              );
            },
          );
        }
      }
    }
  }
}
