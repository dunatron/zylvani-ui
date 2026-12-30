import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

Widget _wrap(
  Widget child, {
  double scale = 1,
  TextDirection direction = TextDirection.ltr,
}) {
  final theme = ZylvaniThemeData.monoLight();
  return MaterialApp(
    theme: theme.toMaterialTheme(),
    builder: (context, c) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(scale),
        size: const Size(390, 844),
      ),
      child: Directionality(
        textDirection: direction,
        child: ZylvaniTheme(data: theme, child: c!),
      ),
    ),
    home: Scaffold(
      body: SingleChildScrollView(
        child: Padding(padding: const EdgeInsets.all(16), child: child),
      ),
    ),
  );
}

void _setSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

RenderParagraph _paragraph(WidgetTester tester, String text) =>
    tester.renderObject<RenderParagraph>(
      find.descendant(of: find.text(text), matching: find.byType(RichText)),
    );

void main() {
  for (final direction in TextDirection.values) {
    testWidgets('DenseListTile separates trailing content in $direction', (
      tester,
    ) async {
      _setSize(tester);
      const details = Key('details');
      const trailing = Key('trailing');
      await tester.pumpWidget(
        _wrap(
          const DenseListTile(
            title: Text(
              'A very long organisation and project name that fills the row',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text('Details', key: details),
            trailing: Text('Update', key: trailing),
          ),
          direction: direction,
        ),
      );
      final column = find
          .ancestor(of: find.byKey(details), matching: find.byType(Column))
          .first;
      final d = tester.getRect(column);
      final t = tester.getRect(find.byKey(trailing));
      final gap = direction == TextDirection.ltr
          ? t.left - d.right
          : d.left - t.right;
      expect(gap, closeTo(12, 0.01));
      expect(tester.takeException(), isNull);
    });

    testWidgets('DenseListTile without trailing adds no gap in $direction', (
      tester,
    ) async {
      _setSize(tester);
      await tester.pumpWidget(
        _wrap(
          const DenseListTile(title: Text('Only details', key: Key('title'))),
          direction: direction,
        ),
      );
      final row = find
          .ancestor(
            of: find.byKey(const Key('title')),
            matching: find.byType(Row),
          )
          .first;
      expect(tester.widget<Row>(row).children.length, 1);
      final expanded = find
          .descendant(of: row, matching: find.byType(Expanded))
          .first;
      expect(tester.getSize(expanded).width, tester.getSize(row).width);
    });
  }

  for (final width in [390.0, 200.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        'AppMetricTile shows full money at width $width, scale $scale',
        (tester) async {
          _setSize(tester);
          const amounts = [
            r'NZ$ 6,900.00',
            r'-NZ$123,456,789.00',
            'EUR\u00A0143,520.00',
          ];
          for (final amount in amounts) {
            await tester.pumpWidget(
              _wrap(
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: SizedBox(
                    width: width - 32,
                    child: AppMetricTile(
                      label: 'Waived / shadow value',
                      value: amount,
                    ),
                  ),
                ),
                scale: scale,
              ),
            );
            final text = find.text(amount);
            expect(text, findsOneWidget);
            final paragraph = _paragraph(tester, amount);
            expect(paragraph.didExceedMaxLines, isFalse);
            final tile = tester.getRect(find.byType(AppMetricTile));
            final rect = tester.getRect(text);
            expect(rect.left, greaterThanOrEqualTo(tile.left));
            expect(rect.right, lessThanOrEqualTo(tile.right + 0.5));
            expect(rect.top, greaterThanOrEqualTo(tile.top));
            expect(rect.bottom, lessThanOrEqualTo(tile.bottom + 0.5));
            expect(
              paragraph.size.width,
              greaterThanOrEqualTo(
                paragraph.getMaxIntrinsicWidth(double.infinity) - 0.5,
              ),
            );
            expect(tester.takeException(), isNull);
          }
        },
      );
    }
  }

  testWidgets('AppMetricTile preserves normal size and wraps text values', (
    tester,
  ) async {
    _setSize(tester);
    await tester.pumpWidget(
      _wrap(const AppMetricTile(label: 'Open', value: '9', unit: '%')),
    );
    final value = _paragraph(tester, '9');
    expect(
      tester.getRect(find.text('9')).width,
      closeTo(value.size.width, .01),
    );
    expect(
      tester.getRect(find.text('%')).left,
      greaterThan(tester.getRect(find.text('9')).left),
    );

    const status = 'Waiting for confirmation from several connected services';
    await tester.pumpWidget(
      _wrap(const AppMetricTile(label: 'Status', value: status), scale: 2),
    );
    final paragraph = _paragraph(tester, status);
    expect(paragraph.didExceedMaxLines, isFalse);
    expect(paragraph.size.height, greaterThan(100));
    expect(tester.takeException(), isNull);
  });
}
