import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

// Regression coverage for 0.26.4:
// - TagChip must not overflow on narrow viewports at 2x text scale, must grow
//   vertically instead of clipping, and must keep its 1x proportions.
// - AppCommandPalette footer keycaps must use Material icons instead of
//   Unicode arrow/return glyphs that render as missing-glyph boxes.

Widget _wrap(
  Widget child,
  double scale, {
  required bool dark,
  bool scroll = true,
}) {
  final themeData = dark
      ? ZylvaniThemeData.monoDark()
      : ZylvaniThemeData.monoLight();
  final body = scroll ? SingleChildScrollView(child: child) : child;
  return MaterialApp(
    theme: themeData.toMaterialTheme(),
    builder: (context, c) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(scale)),
      child: ZylvaniTheme(data: themeData, child: c!),
    ),
    home: Scaffold(body: body),
  );
}

Future<List<String>> _pumpAndCollectOverflows(
  WidgetTester tester,
  Widget widget, {
  bool settle = false,
}) async {
  final overflows = <String>[];
  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    final text = details.toString();
    if (text.contains('overflowed')) {
      overflows.add(
        text.split('\n').firstWhere((line) => line.contains('overflowed')),
      );
    } else {
      previous?.call(details);
    }
  };
  try {
    await tester.pumpWidget(widget);
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump(const Duration(milliseconds: 400));
    }
  } finally {
    FlutterError.onError = previous;
  }
  final exception = tester.takeException();
  if (exception != null) {
    overflows.add(exception.toString());
  }
  return overflows;
}

const _chips = Wrap(
  spacing: 8,
  runSpacing: 8,
  children: [
    TagChip(labelKey: 'env', value: 'production'),
    TagChip(labelKey: 'Score', value: '82/100'),
    TagChip(
      labelKey: 'Savings',
      value: '38% vs 12400t full context window budget',
    ),
    TagChip(
      labelKey: 'region-with-a-very-long-key-name',
      value: 'ap-southeast-2-availability-zone-b',
    ),
  ],
);

const _items = <AppCommandItem>[
  AppCommandItem(id: 'a', label: 'Refresh current view', group: 'Actions'),
  AppCommandItem(id: 'b', label: 'New project', group: 'Actions'),
  AppCommandItem(id: 'c', label: 'Go to Governance', group: 'Navigation'),
];

const _viewports = <(Size, double)>[
  (Size(320, 780), 1.0),
  (Size(320, 780), 2.0),
  (Size(390, 844), 1.0),
  (Size(390, 844), 2.0),
];

void main() {
  for (final (size, scale) in _viewports) {
    for (final dark in [true, false]) {
      final label =
          '${size.width.toInt()}x${size.height.toInt()} at ${scale}x text, '
          '${dark ? 'dark' : 'light'}';

      testWidgets('TagChip has no overflow at $label', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final direct = await _pumpAndCollectOverflows(
          tester,
          _wrap(_chips, scale, dark: dark),
        );
        expect(direct, isEmpty, reason: 'TagChip overflowed at $label');

        // Showcase card inset: 16 px page gutter + 20 px card padding.
        final inCard = await _pumpAndCollectOverflows(
          tester,
          _wrap(
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 36),
              child: _chips,
            ),
            scale,
            dark: dark,
          ),
        );
        expect(
          inCard,
          isEmpty,
          reason: 'TagChip overflowed in a card at $label',
        );

        for (final element in find.byType(TagChip).evaluate()) {
          final rect = tester.getRect(find.byWidget(element.widget).first);
          expect(rect.right, lessThanOrEqualTo(size.width + 0.5));
        }
      });

      testWidgets('AppCommandPalette footer keycaps at $label', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final overflows = await _pumpAndCollectOverflows(
          tester,
          _wrap(
            const AppCommandPalette(items: _items),
            scale,
            dark: dark,
            scroll: false,
          ),
          settle: true,
        );
        expect(overflows, isEmpty, reason: 'Palette overflowed at $label');
        _expectIconKeycaps();
      });
    }
  }

  testWidgets('AppCommandPalette footer keycaps at 1440x900', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final overflows = await _pumpAndCollectOverflows(
      tester,
      _wrap(
        const AppCommandPalette(items: _items),
        1.0,
        dark: true,
        scroll: false,
      ),
      settle: true,
    );
    expect(overflows, isEmpty);
    _expectIconKeycaps();
  });

  testWidgets('TagChip keeps its 1x size and grows at 2x text', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    const chip = TagChip(labelKey: 'env', value: 'production');
    await tester.pumpWidget(
      _wrap(
        const Align(alignment: Alignment.topLeft, child: chip),
        1.0,
        dark: true,
      ),
    );
    await tester.pump();
    final oneX = tester.getSize(find.byType(TagChip));
    expect(oneX.height, 20.0);

    await tester.pumpWidget(
      _wrap(
        const Align(alignment: Alignment.topLeft, child: chip),
        2.0,
        dark: true,
      ),
    );
    await tester.pump();
    final twoX = tester.getSize(find.byType(TagChip));
    expect(twoX.height, greaterThan(20.0));
    expect(twoX.width, greaterThan(oneX.width));
    expect(tester.takeException(), isNull);
  });

  testWidgets('TagChip in a horizontal scroll keeps its intrinsic width', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final overflows = await _pumpAndCollectOverflows(
      tester,
      _wrap(
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: const Row(
            children: [
              TagChip(
                labelKey: 'region',
                value: 'ap-southeast-2-availability-zone-b',
              ),
            ],
          ),
        ),
        1.0,
        dark: false,
        scroll: false,
      ),
    );
    expect(overflows, isEmpty);
    expect(tester.getSize(find.byType(TagChip)).width, greaterThan(320));
  });
}

void _expectIconKeycaps() {
  for (final glyph in ['↑', '↓', '↵', '⏎']) {
    expect(find.text(glyph), findsNothing, reason: 'raw glyph $glyph shown');
  }
  expect(find.byIcon(Icons.arrow_upward), findsOneWidget);
  expect(find.byIcon(Icons.arrow_downward), findsOneWidget);
  expect(find.byIcon(Icons.keyboard_return), findsOneWidget);
  expect(find.text('Navigate'), findsOneWidget);
  expect(find.text('Select'), findsOneWidget);
}
