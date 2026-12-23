import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

Widget _wrap(Widget child) {
  return ZylvaniTheme(
    data: ZylvaniThemeData.monoDark(),
    child: MaterialApp(
      theme: ZylvaniThemeData.monoDark().toMaterialTheme(),
      home: Scaffold(
        body: SingleChildScrollView(
          child: Padding(padding: const EdgeInsets.all(16), child: child),
        ),
      ),
    ),
  );
}

void main() {
  group('Unified sliding-pill AppTabBar', () {
    testWidgets(
      'paints borderless sliding tonal pill matching AppSegmentedControl',
      (tester) async {
        var selected = 0;
        await tester.pumpWidget(
          _wrap(
            StatefulBuilder(
              builder: (context, setState) => AppTabBar(
                selectedIndex: selected,
                semanticsIdentifierPrefix: 'demo-tab',
                onChanged: (i) => setState(() => selected = i),
                tabs: const [
                  AppTab(label: 'Overview', id: 'overview'),
                  AppTab(label: 'Configuration', id: 'config'),
                  AppTab(label: 'Audit', id: 'audit'),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final pillFinder = find.byKey(AppTabBar.slidingPillKey);
        expect(pillFinder, findsOneWidget);
        final initialPill = tester.widget<AnimatedPositioned>(pillFinder);
        expect(initialPill.duration, ZylvaniPrimitiveMotion.normal);
        expect(initialPill.curve, ZylvaniPrimitiveMotion.emphasizedCurve);
        final startLeft = initialPill.left!;

        await tester.tap(find.text('Configuration'));
        await tester.pumpAndSettle();

        expect(selected, 1);
        final movedPill = tester.widget<AnimatedPositioned>(pillFinder);
        expect(movedPill.left!, greaterThan(startLeft));

        // Pointer tap must not trigger keyboard focus ring.
        expect(ZylvaniFocusVisibility.showFocusRing.value, isFalse);
      },
    );

    test(
      'ZylvaniThemeData.toMaterialTheme configures borderless pill TabBarThemeData',
      () {
        final mat = ZylvaniThemeData.monoDark().toMaterialTheme();
        expect(mat.tabBarTheme.dividerHeight, 0);
        expect(mat.tabBarTheme.indicator, isA<BoxDecoration>());
        final dec = mat.tabBarTheme.indicator! as BoxDecoration;
        expect(dec.borderRadius, isNotNull);
      },
    );
  });

  group('v0.7.0 Input Types', () {
    testWidgets(
      'AppPasswordField toggles visibility and updates strength indicator',
      (tester) async {
        final controller = TextEditingController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          _wrap(
            AppPasswordField(
              controller: controller,
              label: 'Secret',
              showStrengthIndicator: true,
              semanticsIdentifier: 'test-password',
            ),
          ),
        );

        expect(
          tester.widget<TextField>(find.byType(TextField)).obscureText,
          isTrue,
        );
        await tester.enterText(find.byType(TextField), 'StrongP@ss1234');
        await tester.pumpAndSettle();
        expect(find.text('Strong'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.visibility_outlined));
        await tester.pumpAndSettle();
        expect(
          tester.widget<TextField>(find.byType(TextField)).obscureText,
          isFalse,
        );
      },
    );

    testWidgets('AppTextArea updates live character counter', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const AppTextArea(
            label: 'Notes',
            maxLength: 20,
            semanticsIdentifier: 'test-textarea',
          ),
        ),
      );
      expect(find.text('0 / 20'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Hello world');
      await tester.pumpAndSettle();
      expect(find.text('11 / 20'), findsOneWidget);
    });

    testWidgets('AppSelect opens overlay, filters, and selects option', (
      tester,
    ) async {
      String? selected = 'a';
      await tester.pumpWidget(
        _wrap(
          StatefulBuilder(
            builder: (context, setState) => AppSelect<String>(
              label: 'Region',
              value: selected,
              searchable: true,
              semanticsIdentifier: 'test-select',
              options: const [
                AppSelectOption(value: 'a', label: 'Sydney'),
                AppSelectOption(value: 'b', label: 'Frankfurt'),
              ],
              onChanged: (v) => setState(() => selected = v),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Sydney'));
      await tester.pumpAndSettle();
      expect(find.text('Frankfurt'), findsOneWidget);

      await tester.tap(find.text('Frankfurt'));
      await tester.pumpAndSettle();
      expect(selected, 'b');
    });

    testWidgets(
      'AppNumberStepper increments, decrements, and respects bounds',
      (tester) async {
        var val = 2;
        await tester.pumpWidget(
          _wrap(
            StatefulBuilder(
              builder: (context, setState) => AppNumberStepper(
                value: val,
                min: 1,
                max: 3,
                suffix: 'x',
                semanticsIdentifier: 'test-stepper',
                onChanged: (v) => setState(() => val = v),
              ),
            ),
          ),
        );

        expect(find.text('2x'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.add_rounded));
        await tester.pumpAndSettle();
        expect(val, 3);
        await tester.tap(find.byIcon(Icons.add_rounded));
        await tester.pumpAndSettle();
        expect(val, 3);
        await tester.tap(find.byIcon(Icons.remove_rounded));
        await tester.pumpAndSettle();
        expect(val, 2);
      },
    );

    testWidgets('AppTagInput adds and removes tags', (tester) async {
      var tags = ['alpha'];
      await tester.pumpWidget(
        _wrap(
          StatefulBuilder(
            builder: (context, setState) => AppTagInput(
              tags: tags,
              semanticsIdentifier: 'test-tags',
              onChanged: (next) => setState(() => tags = next),
            ),
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), 'beta');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(tags, ['alpha', 'beta']);

      await tester.tap(find.byIcon(Icons.close_rounded).first);
      await tester.pumpAndSettle();
      expect(tags, ['beta']);
    });

    testWidgets(
      'AppRadioGroup, AppCheckboxTile, AppSwitchTile, AppSlider, AppDatePickerField',
      (tester) async {
        var radio = 'one';
        var checked = false;
        var switched = false;
        var slider = 50.0;
        DateTime? date = DateTime(2026, 12, 20);

        await tester.pumpWidget(
          _wrap(
            StatefulBuilder(
              builder: (context, setState) => Column(
                children: [
                  AppRadioList<String>(
                    value: radio,
                    options: const [
                      AppRadioOption(value: 'one', label: 'Option One'),
                      AppRadioOption(value: 'two', label: 'Option Two'),
                    ],
                    onChanged: (v) => setState(() => radio = v),
                  ),
                  AppCheckboxTile(
                    title: 'Accept terms',
                    value: checked,
                    onChanged: (v) => setState(() => checked = v),
                  ),
                  AppSwitchTile(
                    title: 'Enable alerts',
                    value: switched,
                    onChanged: (v) => setState(() => switched = v),
                  ),
                  AppSlider(
                    label: 'Limit',
                    value: slider,
                    onChanged: (v) => setState(() => slider = v),
                  ),
                  AppDatePickerField(
                    label: 'Release',
                    value: date,
                    onChanged: (d) => setState(() => date = d),
                  ),
                ],
              ),
            ),
          ),
        );

        await tester.tap(find.text('Option Two'));
        await tester.tap(find.text('Accept terms'));
        await tester.tap(find.text('Enable alerts'));
        await tester.pumpAndSettle();

        expect(radio, 'two');
        expect(checked, isTrue);
        expect(switched, isTrue);
        expect(find.text('50'), findsOneWidget);
        expect(find.text('Dec 20, 2026'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.close_rounded));
        await tester.pumpAndSettle();
        expect(date, isNull);
      },
    );
  });

  group('v0.7.0 Widgets', () {
    testWidgets('AppAccordion expands and collapses', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const AppAccordion(
            items: [
              AppAccordionItem(title: 'First Panel', body: Text('Hidden body')),
            ],
          ),
        ),
      );
      expect(find.text('Hidden body'), findsNothing);
      await tester.tap(find.text('First Panel'));
      await tester.pumpAndSettle();
      expect(find.text('Hidden body'), findsOneWidget);
    });

    testWidgets(
      'AppAvatar, AppAvatarGroup, AppBreadcrumb, AppPagination, AppProgressBar, AppBanner, AppSkeleton, AppStepper',
      (tester) async {
        var page = 1;
        var step = 1;
        var dismissed = false;
        var crumbTapped = false;

        await tester.pumpWidget(
          _wrap(
            StatefulBuilder(
              builder: (context, setState) => Column(
                children: [
                  const AppAvatarGroup(
                    maxVisible: 2,
                    avatars: [
                      AppAvatar(initials: 'AA', status: AppAvatarStatus.online),
                      AppAvatar(initials: 'BB'),
                      AppAvatar(initials: 'CC'),
                      AppAvatar(initials: 'DD'),
                    ],
                  ),
                  AppBreadcrumb(
                    segments: [
                      AppBreadcrumbSegment(
                        label: 'Home',
                        onTap: () => crumbTapped = true,
                      ),
                      const AppBreadcrumbSegment(label: 'Current'),
                    ],
                  ),
                  AppPagination(
                    currentPage: page,
                    totalPages: 10,
                    onPageChanged: (p) => setState(() => page = p),
                  ),
                  const AppProgressBar(label: 'Build', value: 0.6),
                  if (!dismissed)
                    AppBanner(
                      title: 'Notice',
                      tone: AppBannerTone.info,
                      onDismiss: () => setState(() => dismissed = true),
                    ),
                  const AppSkeleton.line(width: 100),
                  const AppSkeleton.box(height: 20),
                  const AppSkeleton.circle(size: 24),
                  AppStepper(
                    currentStep: step,
                    onStepTapped: (i) => setState(() => step = i),
                    steps: const [
                      AppStep(title: 'One'),
                      AppStep(title: 'Two'),
                      AppStep(title: 'Three'),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );

        expect(find.text('+2'), findsOneWidget);
        expect(find.text('60%'), findsOneWidget);

        await tester.tap(find.text('Home'));
        expect(crumbTapped, isTrue);

        await tester.tap(
          find.descendant(
            of: find.byType(AppPagination),
            matching: find.text('2'),
          ),
        );
        await tester.pump();
        expect(page, 2);

        await tester.tap(find.text('One'));
        await tester.pump();
        expect(step, 0);

        await tester.tap(find.byIcon(Icons.close_rounded));
        await tester.pump();
        expect(dismissed, isTrue);
      },
    );
  });
}
