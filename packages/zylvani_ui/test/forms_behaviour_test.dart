import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

Widget _harness(Widget child, {Size size = const Size(1200, 900)}) {
  final theme = ZylvaniThemeData.monoDark();
  return MaterialApp(
    theme: theme.toMaterialTheme(),
    builder: (context, c) => ZylvaniTheme(data: theme, child: c!),
    home: MediaQuery(
      data: MediaQueryData(size: size),
      child: Scaffold(
        body: Center(
          child: SizedBox(width: size.width - 40, child: child),
        ),
      ),
    ),
  );
}

void main() {
  group('FormTextField', () {
    testWidgets('reports typing and submission through callbacks', (
      tester,
    ) async {
      final changes = <String>[];
      String? submitted;
      await tester.pumpWidget(
        _harness(
          FormTextField(
            label: 'Project name',
            hint: 'my-project',
            onChanged: changes.add,
            onSubmitted: (v) => submitted = v,
          ),
        ),
      );

      expect(find.text('Project name'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'alpha');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();

      expect(changes, ['alpha']);
      expect(submitted, 'alpha');
    });

    testWidgets('disabled field ignores input and shows its reason tooltip', (
      tester,
    ) async {
      final changes = <String>[];
      await tester.pumpWidget(
        _harness(
          FormTextField(
            label: 'Slug',
            enabled: false,
            disabledTooltip: 'Only owners can rename',
            onChanged: changes.add,
          ),
        ),
      );

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.enabled, isFalse);
      await tester.enterText(find.byType(TextField), 'changed');
      expect(changes, isEmpty);
      expect(
        tester.widget<AppTooltip>(find.byType(AppTooltip)).message,
        'Only owners can rename',
      );
    });

    testWidgets('shows error and help text, and updates the counter', (
      tester,
    ) async {
      await tester.pumpWidget(
        _harness(
          const FormTextField(
            label: 'Description',
            helpText: 'Shown on the overview',
            maxLength: 20,
          ),
        ),
      );
      expect(find.text('Shown on the overview'), findsOneWidget);
      expect(find.text('0 / 20'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'hello');
      await tester.pump();
      expect(find.text('5 / 20'), findsOneWidget);

      await tester.pumpWidget(
        _harness(
          const FormTextField(
            label: 'Description',
            helpText: 'Shown on the overview',
            errorText: 'Description is required',
          ),
        ),
      );
      expect(find.text('Description is required'), findsOneWidget);
    });

    testWidgets('secret field starts masked and Reveal toggles visibility', (
      tester,
    ) async {
      await tester.pumpWidget(
        _harness(const FormTextField(label: 'API key', obscureText: true)),
      );

      expect(
        tester.widget<TextField>(find.byType(TextField)).obscureText,
        isTrue,
      );
      expect(find.text('Reveal'), findsOneWidget);

      await tester.tap(find.text('Reveal'));
      await tester.pump();
      expect(
        tester.widget<TextField>(find.byType(TextField)).obscureText,
        isFalse,
      );
      expect(find.text('Hide'), findsOneWidget);

      await tester.tap(find.text('Hide'));
      await tester.pump();
      expect(
        tester.widget<TextField>(find.byType(TextField)).obscureText,
        isTrue,
      );
    });

    testWidgets('read-only field keeps its value and stays focusable', (
      tester,
    ) async {
      final controller = TextEditingController(text: 'fixed');
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _harness(
          FormTextField(
            label: 'Endpoint',
            controller: controller,
            readOnly: true,
            unitSuffix: 'ms',
          ),
        ),
      );
      expect(tester.widget<TextField>(find.byType(TextField)).readOnly, isTrue);
      expect(find.text('ms'), findsOneWidget);
      expect(controller.text, 'fixed');
    });
  });

  group('FormSwitchRow', () {
    testWidgets('tapping the switch reports the toggled value', (tester) async {
      final values = <bool>[];
      await tester.pumpWidget(
        _harness(
          FormSwitchRow(
            title: 'Email alerts',
            description: 'Send a digest every morning',
            value: false,
            onChanged: values.add,
          ),
        ),
      );

      expect(find.text('Email alerts'), findsOneWidget);
      expect(find.text('Send a digest every morning'), findsOneWidget);
      await tester.tap(find.byType(Switch));
      expect(values, [true]);
    });

    testWidgets('disabled row does not toggle and exposes the reason', (
      tester,
    ) async {
      final values = <bool>[];
      await tester.pumpWidget(
        _harness(
          FormSwitchRow(
            title: 'Billing',
            value: true,
            enabled: false,
            disabledTooltip: 'Managed by your plan',
            onChanged: values.add,
          ),
        ),
      );

      expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);
      await tester.tap(find.byType(Switch), warnIfMissed: false);
      expect(values, isEmpty);
      expect(find.byType(AppTooltip), findsOneWidget);
    });

    testWidgets('null onChanged disables the switch', (tester) async {
      await tester.pumpWidget(
        _harness(
          const FormSwitchRow(title: 'Locked', value: false, onChanged: null),
        ),
      );
      expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);
    });
  });

  group('FormSegmented', () {
    const options = [
      FormOption(id: 'daily', label: 'Daily'),
      FormOption(id: 'weekly', label: 'Weekly'),
      FormOption(id: 'monthly', label: 'Monthly', enabled: false),
    ];

    testWidgets('selecting an enabled option reports its id', (tester) async {
      final picked = <String>[];
      await tester.pumpWidget(
        _harness(
          FormSegmented(
            label: 'Interval',
            options: options,
            value: 'daily',
            onChanged: picked.add,
          ),
        ),
      );

      expect(find.text('Interval'), findsWidgets);
      await tester.tap(find.text('Weekly'));
      expect(picked, ['weekly']);

      await tester.tap(find.text('Monthly'));
      expect(picked, ['weekly']);
    });

    testWidgets('disabled control ignores taps on every option', (
      tester,
    ) async {
      final picked = <String>[];
      await tester.pumpWidget(
        _harness(
          FormSegmented(
            options: options,
            value: 'daily',
            enabled: false,
            onChanged: picked.add,
          ),
        ),
      );
      await tester.tap(find.text('Weekly'));
      await tester.tap(find.text('Daily'));
      expect(picked, isEmpty);
    });
  });

  group('FormCheckboxGroup', () {
    const options = [
      FormOption(id: 'a', label: 'Errors'),
      FormOption(id: 'b', label: 'Warnings'),
      FormOption(
        id: 'c',
        label: 'Audit',
        enabled: false,
        disabledReason: 'Requires admin',
      ),
    ];

    testWidgets(
      'toggling options adds and removes ids without mutating input',
      (tester) async {
        final input = <String>{'a'};
        final emitted = <Set<String>>[];
        await tester.pumpWidget(
          _harness(
            FormCheckboxGroup(
              options: options,
              values: input,
              onChanged: emitted.add,
            ),
          ),
        );

        await tester.tap(find.text('Warnings'));
        expect(emitted.single, {'a', 'b'});
        await tester.tap(find.text('Errors'));
        expect(emitted.last, isEmpty);
        expect(input, {'a'});
      },
    );

    testWidgets('Select all selects only enabled options', (tester) async {
      final emitted = <Set<String>>[];
      await tester.pumpWidget(
        _harness(
          FormCheckboxGroup(
            options: options,
            values: const {},
            onChanged: emitted.add,
          ),
        ),
      );

      await tester.tap(find.text('Audit'));
      expect(emitted, isEmpty);

      await tester.tap(find.text('Select all'));
      expect(emitted.single, {'a', 'b'});
    });

    testWidgets(
      'Select all is disabled once every enabled option is selected',
      (tester) async {
        final emitted = <Set<String>>[];
        await tester.pumpWidget(
          _harness(
            FormCheckboxGroup(
              options: options,
              values: const {'a', 'b'},
              onChanged: emitted.add,
            ),
          ),
        );
        await tester.tap(find.text('Select all'));
        expect(emitted, isEmpty);
      },
    );
  });

  group('FormActionBar', () {
    testWidgets('dirty state fires primary and cancel', (tester) async {
      var primary = 0;
      var cancel = 0;
      await tester.pumpWidget(
        _harness(
          FormActionBar(
            primaryLabel: 'Save changes',
            placement: FormActionBarPlacement.header,
            onPrimary: () => primary++,
            onCancel: () => cancel++,
          ),
        ),
      );
      await tester.tap(find.text('Save changes'));
      await tester.tap(find.text('Cancel'));
      expect(primary, 1);
      expect(cancel, 1);
    });

    testWidgets('saving blocks cancel and shows the saving copy when sticky', (
      tester,
    ) async {
      var cancel = 0;
      var primary = 0;
      await tester.pumpWidget(
        _harness(
          FormActionBar(
            primaryLabel: 'Save',
            status: FormActionBarStatus.saving,
            placement: FormActionBarPlacement.sticky,
            onPrimary: () => primary++,
            onCancel: () => cancel++,
          ),
        ),
      );
      expect(find.text('Saving…'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.tap(find.text('Save'), warnIfMissed: false);
      expect(cancel, 0);
      expect(primary, 0);
    });

    testWidgets(
      'saved disables primary and cancel; error shows message and allows retry',
      (tester) async {
        var primary = 0;
        await tester.pumpWidget(
          _harness(
            FormActionBar(
              primaryLabel: 'Save',
              status: FormActionBarStatus.saved,
              placement: FormActionBarPlacement.sticky,
              savedMessage: 'All changes saved',
              onPrimary: () => primary++,
              onCancel: () {},
            ),
          ),
        );
        expect(find.text('All changes saved'), findsOneWidget);
        await tester.tap(find.text('Save'), warnIfMissed: false);
        expect(primary, 0);

        await tester.pumpWidget(
          _harness(
            FormActionBar(
              primaryLabel: 'Save',
              status: FormActionBarStatus.error,
              placement: FormActionBarPlacement.sticky,
              errorMessage: 'Name already taken',
              onPrimary: () => primary++,
              onCancel: () {},
            ),
          ),
        );
        expect(find.text('Name already taken'), findsOneWidget);
        await tester.tap(find.text('Save'));
        expect(primary, 1);
      },
    );
  });
}
