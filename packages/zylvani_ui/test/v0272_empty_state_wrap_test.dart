import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

// Regression coverage for 0.27.2: empty-state descriptions must wrap in full
// (compact framed cards used to clamp the body to two lines), and metric tile
// subtitles may use a second line before ellipsizing.

Widget _wrap(Widget child, double scale, Size size) {
  final themeData = ZylvaniThemeData.monoLight();
  return MaterialApp(
    theme: themeData.toMaterialTheme(),
    builder: (context, c) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(scale),
        size: size,
      ),
      child: ZylvaniTheme(data: themeData, child: c!),
    ),
    home: Scaffold(
      body: SingleChildScrollView(
        child: Padding(padding: const EdgeInsets.all(16), child: child),
      ),
    ),
  );
}

const _body =
    'Grant portal access to an organisation contact so they can review milestones, invoices, and shared files.';

void main() {
  for (final scale in [1.0, 2.0]) {
    for (final compact in [true, false]) {
      testWidgets(
        'AppEmptyState body wraps fully at 390px, scale $scale, compact $compact',
        (tester) async {
          tester.view.physicalSize = const Size(390, 844);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          await tester.pumpWidget(
            _wrap(
              AppEmptyState(
                title: 'No client portal users yet',
                body: _body,
                primaryLabel: 'Give portal access',
                onPrimary: () {},
                compact: compact,
                framed: true,
              ),
              scale,
              const Size(390, 844),
            ),
          );
          final paragraph = tester.renderObject<RenderParagraph>(
            find.descendant(of: find.text(_body), matching: find.byType(RichText), matchRoot: true).first,
          );
          expect(paragraph.didExceedMaxLines, isFalse);
          // Full text height: compare against an unconstrained layout of the same text.
          final painter = TextPainter(
            text: TextSpan(text: _body, style: paragraph.text.style),
            textDirection: TextDirection.ltr,
            textScaler: TextScaler.linear(scale),
          )..layout(maxWidth: paragraph.size.width);
          expect(paragraph.size.height, greaterThanOrEqualTo(painter.height - 0.5));
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('AppMetricTile subtitle can wrap onto a second line at 2x text', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const subtitle = 'NZ\$ 0.00 paid · NZ\$ 0.00 open';
    await tester.pumpWidget(
      _wrap(
        const AppMetricTile(
          label: 'Recognized revenue',
          value: 'NZ\$ 0.00',
          subtitle: subtitle,
        ),
        2.0,
        const Size(390, 844),
      ),
    );
    final paragraph = tester.renderObject<RenderParagraph>(
      find.descendant(of: find.text(subtitle), matching: find.byType(RichText), matchRoot: true).first,
    );
    expect(paragraph.didExceedMaxLines, isFalse);
    expect(paragraph.size.height, greaterThan(40), reason: 'subtitle wraps onto more than one line');
    expect(tester.takeException(), isNull);
  });
}
