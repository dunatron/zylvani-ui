import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

Widget _harness(Widget child) {
  final theme = ZylvaniThemeData.monoLight();
  return MaterialApp(
    theme: theme.toMaterialTheme(),
    builder: (context, c) => ZylvaniTheme(data: theme, child: c!),
    home: Scaffold(body: Center(child: SizedBox(width: 360, child: child))),
  );
}

TextEditingValue _edit(String text) => TextEditingValue(
  text: text,
  selection: TextSelection.collapsed(offset: text.length),
);

void main() {
  group('AppSearchField', () {
    testWidgets('shows the shortcut hint only while empty', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _harness(
          AppSearchField(controller: controller, shortcut: '/', onClear: () {}),
        ),
      );
      expect(find.text('/'), findsOneWidget);
      expect(find.byTooltip('Clear'), findsNothing);

      await tester.enterText(find.byType(TextField), 'edge');
      await tester.pump();
      expect(find.text('/'), findsNothing);
      expect(find.byTooltip('Clear'), findsOneWidget);
    });

    testWidgets('clear button calls onClear and typing reports changes', (
      tester,
    ) async {
      final controller = TextEditingController(text: 'worker');
      addTearDown(controller.dispose);
      var cleared = 0;
      final changes = <String>[];
      String? submitted;
      await tester.pumpWidget(
        _harness(
          AppSearchField(
            controller: controller,
            onClear: () => cleared++,
            onChanged: changes.add,
            onSubmitted: (v) => submitted = v,
          ),
        ),
      );

      await tester.tap(find.byTooltip('Clear'));
      expect(cleared, 1);

      await tester.enterText(find.byType(TextField), 'vault');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      expect(changes, ['vault']);
      expect(submitted, 'vault');
    });

    testWidgets('without a controller the clear button follows onClear', (
      tester,
    ) async {
      await tester.pumpWidget(_harness(const AppSearchField()));
      expect(find.byTooltip('Clear'), findsNothing);
      expect(find.text('Search…'), findsOneWidget);

      await tester.pumpWidget(_harness(AppSearchField(onClear: () {})));
      expect(find.byTooltip('Clear'), findsOneWidget);
    });
  });

  group('AppCheckbox and AppSwitch', () {
    testWidgets('checkbox toggles from its label and reports the new value', (
      tester,
    ) async {
      final values = <bool?>[];
      await tester.pumpWidget(
        _harness(
          AppCheckbox(
            value: false,
            label: 'Remember me',
            onChanged: values.add,
          ),
        ),
      );
      await tester.tap(find.byType(Checkbox));
      expect(values, [true]);
    });

    testWidgets('disabled checkbox and switch ignore taps', (tester) async {
      await tester.pumpWidget(
        _harness(
          const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppCheckbox(value: true, label: 'Locked', onChanged: null),
              AppSwitch(value: true, label: 'Locked switch', onChanged: null),
            ],
          ),
        ),
      );
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).onChanged, isNull);
      expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);
      await tester.tap(find.byType(Checkbox), warnIfMissed: false);
      await tester.tap(find.byType(Switch), warnIfMissed: false);
      expect(tester.takeException(), isNull);
    });

    testWidgets('switch can be toggled with the keyboard once focused', (
      tester,
    ) async {
      final values = <bool>[];
      await tester.pumpWidget(
        _harness(AppSwitch(value: false, onChanged: values.add)),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(values, [true]);
    });
  });

  group('AppNumberInputFormatter', () {
    String apply(AppNumberInputFormatter f, String text) =>
        f.formatEditUpdate(TextEditingValue.empty, _edit(text)).text;

    test('integer strips letters, symbols, and decimal points', () {
      const f = AppNumberInputFormatter(AppNumberInput.integer);
      expect(apply(f, '1a2b3'), '123');
      expect(apply(f, '12.5'), '125');
      expect(apply(f, '-7'), '7');
      expect(apply(f, ''), '');
    });

    test('decimal keeps only the first decimal point', () {
      const f = AppNumberInputFormatter(AppNumberInput.decimal);
      expect(apply(f, '1.2.3'), '1.23');
      expect(apply(f, '.5'), '.5');
      expect(apply(f, 'abc'), '');
    });

    test('signed keeps a leading minus only', () {
      const f = AppNumberInputFormatter(AppNumberInput.integer, signed: true);
      expect(apply(f, '-42'), '-42');
      expect(apply(f, '4-2'), '42');
      expect(apply(f, '--3'), '-3');
    });

    test('caret moves back past removed characters', () {
      const f = AppNumberInputFormatter(AppNumberInput.integer);
      final result = f.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(
          text: 'a1b2',
          selection: TextSelection.collapsed(offset: 3),
        ),
      );
      expect(result.text, '12');
      expect(result.selection.baseOffset, 1);
    });

    test('keyboard type maps to the matching number kind', () {
      expect(appNumberInputForKeyboard(TextInputType.text), isNull);
      expect(appNumberInputForKeyboard(null), isNull);
      expect(
        appNumberInputForKeyboard(TextInputType.number),
        AppNumberInput.integer,
      );
      expect(
        appNumberInputForKeyboard(
          const TextInputType.numberWithOptions(decimal: true),
        ),
        AppNumberInput.decimal,
      );
    });
  });
}
