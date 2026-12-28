import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

// Coverage for 0.27.0: AppDropdownField and AppProgressMetricBar.

const _longLabel =
    'Northern paddock rotational grazing agreement for the 2026 season';

Widget _wrap(
  Widget child, {
  double scale = 1,
  bool dark = false,
  double width = 400,
}) {
  final themeData = dark
      ? ZylvaniThemeData.monoDark()
      : ZylvaniThemeData.monoLight();
  return MaterialApp(
    theme: themeData.toMaterialTheme(),
    builder: (context, c) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(scale)),
      child: ZylvaniTheme(data: themeData, child: c!),
    ),
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: width, child: child),
      ),
    ),
  );
}

Future<List<String>> _collectOverflows(
  WidgetTester tester,
  Future<void> Function() body,
) async {
  final overflows = <String>[];
  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    final text = details.toString();
    if (text.contains('overflowed')) {
      overflows.add(text.split('\n').first);
    } else {
      previous?.call(details);
    }
  };
  try {
    await body();
  } finally {
    FlutterError.onError = previous;
  }
  final exception = tester.takeException();
  if (exception != null) overflows.add(exception.toString());
  return overflows;
}

List<DropdownMenuItem<String>> _items() => const [
  DropdownMenuItem(value: 'all', child: Text('All agreements')),
  DropdownMenuItem(value: 'long', child: Text(_longLabel)),
  DropdownMenuItem(value: 'done', child: Text('Completed')),
];

void main() {
  group('AppDropdownField', () {
    testWidgets('isExpanded defaults to true', (tester) async {
      await tester.pumpWidget(
        _wrap(
          AppDropdownField<String>(
            items: _items(),
            value: 'all',
            onChanged: (_) {},
          ),
        ),
      );
      final button = tester.widget<DropdownButton<String>>(
        find.byType(DropdownButton<String>),
      );
      expect(button.isExpanded, isTrue);
      final field = tester.widget<AppDropdownField<String>>(
        find.byType(AppDropdownField<String>),
      );
      expect(field.isExpanded, isTrue);
      expect(field.dense, isFalse);
      expect(field.enabled, isTrue);
    });

    testWidgets('isExpanded can be turned off', (tester) async {
      await tester.pumpWidget(
        _wrap(
          AppDropdownField<String>(
            items: _items(),
            value: 'all',
            isExpanded: false,
            onChanged: (_) {},
          ),
        ),
      );
      final field = tester.widget<AppDropdownField<String>>(
        find.byType(AppDropdownField<String>),
      );
      expect(field.isExpanded, isFalse);
      // A bounded parent still fills the width so the widest item cannot
      // overflow; nothing overflowed during layout.
      expect(tester.takeException(), isNull);
    });

    for (final width in [320.0, 390.0]) {
      for (final dark in [false, true]) {
        testWidgets('long labels do not overflow at ${width.toInt()}px, 2x text, '
            '${dark ? 'dark' : 'light'}', (tester) async {
          tester.view.physicalSize = Size(width, 800);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          final overflows = await _collectOverflows(tester, () async {
            await tester.pumpWidget(
              _wrap(
                Column(
                  children: [
                    AppDropdownField<String>(
                      items: _items(),
                      value: 'long',
                      label: 'Agreement with a very long filter label',
                      helperText:
                          'Helper text that is also quite long for a narrow field',
                      dense: true,
                      prefixIcon: const Icon(Icons.filter_list),
                      onChanged: (_) {},
                    ),
                    AppDropdownField<String>(
                      items: _items(),
                      hint: _longLabel,
                      errorText: 'Choose an agreement before continuing',
                      onChanged: (_) {},
                    ),
                    AppDropdownField<String>.options(
                      options: const [
                        AppDropdownOption(value: 'long', label: _longLabel),
                      ],
                      value: 'long',
                      onChanged: (_) {},
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: AppDropdownField<String>(
                            items: _items(),
                            value: 'long',
                            dense: true,
                            onChanged: (_) {},
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: AppDropdownField<String>(
                            items: _items(),
                            value: 'long',
                            dense: true,
                            onChanged: (_) {},
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                scale: 2,
                dark: dark,
                width: width,
              ),
            );
            await tester.pumpAndSettle();
          });
          expect(overflows, isEmpty);

          // Open the menu and make sure menu rows do not overflow either.
          final menuOverflows = await _collectOverflows(tester, () async {
            await tester.tap(find.byType(AppDropdownField<String>).first);
            await tester.pumpAndSettle();
          });
          expect(menuOverflows, isEmpty);
          expect(find.text('Completed'), findsWidgets);
        });
      }
    }

    testWidgets('reports selection changes', (tester) async {
      String? selected = 'all';
      await tester.pumpWidget(
        _wrap(
          StatefulBuilder(
            builder: (context, setState) => AppDropdownField<String>(
              items: _items(),
              value: selected,
              onChanged: (v) => setState(() => selected = v),
            ),
          ),
        ),
      );
      await tester.tap(find.byType(AppDropdownField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Completed').last);
      await tester.pumpAndSettle();
      expect(selected, 'done');
    });

    testWidgets('typed options constructor reports selection', (tester) async {
      String? selected;
      await tester.pumpWidget(
        _wrap(
          AppDropdownField<String>.options(
            options: const [
              AppDropdownOption(value: 'a', label: 'Alpha'),
              AppDropdownOption(value: 'b', label: 'Beta'),
            ],
            hint: 'Pick one',
            onChanged: (v) => selected = v,
          ),
        ),
      );
      expect(find.text('Pick one'), findsOneWidget);
      await tester.tap(find.byType(AppDropdownField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Beta').last);
      await tester.pumpAndSettle();
      expect(selected, 'b');
    });

    testWidgets('disabled state ignores taps', (tester) async {
      var calls = 0;
      await tester.pumpWidget(
        _wrap(
          AppDropdownField<String>(
            items: _items(),
            value: 'all',
            enabled: false,
            onChanged: (_) => calls++,
          ),
        ),
      );
      final button = tester.widget<DropdownButton<String>>(
        find.byType(DropdownButton<String>),
      );
      expect(button.onChanged, isNull);
      await tester.tap(find.byType(AppDropdownField<String>));
      await tester.pumpAndSettle();
      expect(calls, 0);
      expect(find.text('Completed'), findsNothing);
    });

    testWidgets('null onChanged disables the field', (tester) async {
      await tester.pumpWidget(
        _wrap(AppDropdownField<String>(items: _items(), value: 'all')),
      );
      final button = tester.widget<DropdownButton<String>>(
        find.byType(DropdownButton<String>),
      );
      expect(button.onChanged, isNull);
    });

    testWidgets('form validation shows the validator message', (tester) async {
      final formKey = GlobalKey<FormState>();
      await tester.pumpWidget(
        _wrap(
          Form(
            key: formKey,
            child: AppDropdownField<String>(
              items: _items(),
              hint: 'Choose',
              label: 'Agreement',
              validator: (v) => v == null ? 'Required' : null,
              onChanged: (_) {},
            ),
          ),
        ),
      );
      expect(find.text('Required'), findsNothing);
      expect(formKey.currentState!.validate(), isFalse);
      await tester.pumpAndSettle();
      expect(find.text('Required'), findsOneWidget);
    });

    testWidgets('explicit errorText is shown', (tester) async {
      await tester.pumpWidget(
        _wrap(
          AppDropdownField<String>(
            items: _items(),
            value: 'all',
            errorText: 'Server rejected this choice',
            onChanged: (_) {},
          ),
        ),
      );
      expect(find.text('Server rejected this choice'), findsOneWidget);
    });

    testWidgets('unknown value falls back to hint without throwing', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          AppDropdownField<String>(
            items: _items(),
            value: 'missing',
            hint: 'Choose',
            onChanged: (_) {},
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Choose'), findsOneWidget);
    });

    testWidgets('survives an unbounded width parent', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  AppDropdownField<String>(
                    items: _items(),
                    value: 'long',
                    onChanged: (_) {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(AppDropdownField<String>)).width,
        AppDropdownField.unboundedWidth,
      );
    });

    for (final dark in [false, true]) {
      testWidgets('uses theme tokens in ${dark ? 'dark' : 'light'}', (
        tester,
      ) async {
        await tester.pumpWidget(
          _wrap(
            AppDropdownField<String>(
              items: _items(),
              value: 'all',
              onChanged: (_) {},
            ),
            dark: dark,
          ),
        );
        final themeData = dark
            ? ZylvaniThemeData.monoDark()
            : ZylvaniThemeData.monoLight();
        final decorator = tester.widget<InputDecorator>(
          find.byType(InputDecorator),
        );
        expect(decorator.decoration.fillColor, themeData.input.fillColor);
        final enabled =
            decorator.decoration.enabledBorder! as OutlineInputBorder;
        expect(enabled.borderSide.color, themeData.input.borderColor);
        final button = tester.widget<DropdownButton<String>>(
          find.byType(DropdownButton<String>),
        );
        expect(button.dropdownColor, themeData.colors.raised);
      });
    }

    testWidgets('exposes semantics label and identifier', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _wrap(
          AppDropdownField<String>(
            items: _items(),
            value: 'all',
            semanticLabel: 'Agreement filter',
            semanticsIdentifier: 'agreement-filter',
            onChanged: (_) {},
          ),
        ),
      );
      final node = tester.getSemantics(
        find.bySemanticsLabel(RegExp('Agreement filter')),
      );
      expect(node.label, contains('Agreement filter'));
      expect(node.identifier, 'agreement-filter');
      handle.dispose();
    });
  });

  group('AppProgressMetricBar', () {
    double fillFraction(WidgetTester tester) {
      final fill = tester.getSize(find.byKey(AppProgressMetricBar.fillKey));
      final track = tester.getSize(
        find.descendant(
          of: find.byType(AppProgressMetricBar),
          matching: find.byType(ClipRRect),
        ),
      );
      return fill.width / track.width;
    }

    for (final entry in {
      0.0: 0.0,
      0.5: 0.5,
      1.0: 1.0,
      -0.2: 0.0,
      1.5: 1.0,
      double.nan: 0.0,
      double.infinity: 0.0,
      double.negativeInfinity: 0.0,
    }.entries) {
      testWidgets('value ${entry.key} renders fraction ${entry.value}', (
        tester,
      ) async {
        await tester.pumpWidget(
          _wrap(AppProgressMetricBar(label: 'Delivered', value: entry.key)),
        );
        expect(tester.takeException(), isNull);
        expect(fillFraction(tester), closeTo(entry.value, 0.001));
        expect(find.text('${(entry.value * 100).round()}%'), findsOneWidget);
      });
    }

    test('clampValue guards non-finite and out-of-range input', () {
      expect(AppProgressMetricBar.clampValue(double.nan), 0);
      expect(AppProgressMetricBar.clampValue(-0.2), 0);
      expect(AppProgressMetricBar.clampValue(1.5), 1);
      expect(AppProgressMetricBar.clampValue(0.25), 0.25);
    });

    testWidgets('custom valueLabel, subtitle, and trailingNote render', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const AppProgressMetricBar(
            label: 'Contract fulfilment',
            value: 0.6,
            valueLabel: '12 / 20 delivered',
            subtitle: 'Season 2026',
            trailingNote: '8 remaining',
          ),
        ),
      );
      expect(find.text('Contract fulfilment'), findsOneWidget);
      expect(find.text('12 / 20 delivered'), findsOneWidget);
      expect(find.text('60%'), findsNothing);
      expect(find.text('Season 2026'), findsOneWidget);
      expect(find.text('8 remaining'), findsOneWidget);
    });

    testWidgets('showPercentage false hides the readout', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const AppProgressMetricBar(
            label: 'Slices',
            value: 0.4,
            showPercentage: false,
          ),
        ),
      );
      expect(find.text('40%'), findsNothing);
    });

    testWidgets('fraction constructor computes and guards the ratio', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          Column(
            children: [
              AppProgressMetricBar.fraction(
                label: 'Quota',
                current: 3,
                total: 4,
              ),
              AppProgressMetricBar.fraction(
                label: 'Empty',
                current: 3,
                total: 0,
              ),
              AppProgressMetricBar.fraction(
                label: 'Count',
                current: 5,
                total: 8,
                showPercentage: false,
              ),
            ],
          ),
        ),
      );
      expect(find.text('75%'), findsOneWidget);
      expect(find.text('0%'), findsOneWidget);
      expect(find.text('5 / 8'), findsOneWidget);
    });

    for (final dark in [false, true]) {
      testWidgets(
        'all tones use semantic colours in ${dark ? 'dark' : 'light'}',
        (tester) async {
          final themeData = dark
              ? ZylvaniThemeData.monoDark()
              : ZylvaniThemeData.monoLight();
          final expected = {
            AppProgressBarTone.accent: themeData.colors.accent,
            AppProgressBarTone.success: themeData.colors.success,
            AppProgressBarTone.warning: themeData.colors.warn,
            AppProgressBarTone.danger: themeData.colors.error,
          };
          for (final tone in AppProgressBarTone.values) {
            await tester.pumpWidget(
              _wrap(
                AppProgressMetricBar(label: 'Tone', value: 0.5, tone: tone),
                dark: dark,
              ),
            );
            final box = tester.widget<DecoratedBox>(
              find.descendant(
                of: find.byKey(AppProgressMetricBar.fillKey),
                matching: find.byType(DecoratedBox),
              ),
            );
            expect((box.decoration as BoxDecoration).color, expected[tone]);
          }
        },
      );
    }

    testWidgets('compact uses a thinner bar and custom barHeight wins', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const Column(
            children: [
              AppProgressMetricBar(label: 'Regular', value: 0.5),
              AppProgressMetricBar(label: 'Compact', value: 0.5, compact: true),
              AppProgressMetricBar(label: 'Tall', value: 0.5, barHeight: 12),
            ],
          ),
        ),
      );
      final heights = tester
          .widgetList<SizedBox>(find.byKey(AppProgressMetricBar.fillKey))
          .map((s) => s.height)
          .toList();
      expect(heights, [8.0, 6.0, 12.0]);
    });

    for (final width in [320.0, 390.0]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets(
          'header does not overflow at ${width.toInt()}px, ${scale}x text',
          (tester) async {
            tester.view.physicalSize = Size(width, 900);
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.reset);
            final overflows = await _collectOverflows(tester, () async {
              await tester.pumpWidget(
                _wrap(
                  const Column(
                    children: [
                      AppProgressMetricBar(
                        label: _longLabel,
                        value: 0.42,
                        subtitle: _longLabel,
                        trailingNote: _longLabel,
                      ),
                      AppProgressMetricBar(
                        label: _longLabel,
                        value: 0.9,
                        valueLabel:
                            '1,240 of 1,380 hectares delivered this season',
                        tone: AppProgressBarTone.warning,
                        compact: true,
                      ),
                    ],
                  ),
                  width: width,
                  scale: scale,
                ),
              );
              await tester.pumpAndSettle();
            });
            expect(overflows, isEmpty);
          },
        );
      }
    }

    testWidgets('single-line readout is pinned to the trailing edge at 600px', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _wrap(
          const Column(
            children: [
              AppProgressMetricBar(
                label: 'Services',
                value: 1,
                valueLabel: '6 / 6 healthy',
              ),
              AppProgressMetricBar(
                label: 'Backups',
                value: 1,
                valueLabel: '4 / 4 verified',
              ),
              AppProgressMetricBar(label: 'Rollout', value: 0.42),
            ],
          ),
          width: 600,
        ),
      );
      await tester.pumpAndSettle();
      for (final readout in ['6 / 6 healthy', '4 / 4 verified', '42%']) {
        final text = find.text(readout);
        final bar = find.ancestor(
          of: text,
          matching: find.byType(AppProgressMetricBar),
        );
        final barRect = tester.getRect(bar);
        final textRect = tester.getRect(text);
        expect(barRect.width, 600);
        expect(
          barRect.right - textRect.right,
          lessThan(1.0),
          reason: '"$readout" should end at the trailing edge of the bar',
        );
        // The label stays on the leading edge, on the same line.
        final label = find.descendant(
          of: bar,
          matching: find.byType(Text),
        );
        final labelRect = tester.getRect(label.first);
        expect(labelRect.left - barRect.left, lessThan(1.0));
        expect((labelRect.center.dy - textRect.center.dy).abs(), lessThan(4.0));
      }
    });

    testWidgets('header still stacks the readout below the label at 2x text', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _wrap(
          const AppProgressMetricBar(
            label: _longLabel,
            value: 0.9,
            valueLabel: '1,240 of 1,380 hectares delivered this season',
          ),
          width: 320,
          scale: 2,
        ),
      );
      await tester.pumpAndSettle();
      final labelRect = tester.getRect(find.text(_longLabel));
      final readoutRect = tester.getRect(
        find.text('1,240 of 1,380 hectares delivered this season'),
      );
      expect(readoutRect.top, greaterThanOrEqualTo(labelRect.bottom));
    });

    testWidgets('exposes semantics label and percentage value', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _wrap(
          const AppProgressMetricBar(
            label: 'Milestone progress',
            value: 0.25,
            semanticsIdentifier: 'milestone-progress',
          ),
        ),
      );
      final node = tester.getSemantics(
        find.bySemanticsLabel('Milestone progress'),
      );
      expect(node.value, contains('25%'));
      expect(node.identifier, 'milestone-progress');
      expect(node.label, 'Milestone progress');
      handle.dispose();
    });
  });
}
