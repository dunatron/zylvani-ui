import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

Widget _wrap(
  Widget child, {
  ZylvaniThemeData? theme,
  bool disableAnimations = false,
  Size size = const Size(1280, 800),
}) {
  final t = theme ?? ZylvaniThemeData.monoDark();
  return MediaQuery(
    data: MediaQueryData(size: size, disableAnimations: disableAnimations),
    child: MaterialApp(
      theme: t.toMaterialTheme(),
      home: ZylvaniTheme(
        data: t,
        child: Scaffold(body: Center(child: child)),
      ),
    ),
  );
}

void main() {
  group('Interactive states (hover, press, focus, disabled)', () {
    testWidgets('AppButton responds to pointer hover, press, and tap', (
      tester,
    ) async {
      var tapped = 0;
      await tester.pumpWidget(
        _wrap(
          AppButton(
            label: 'Deploy',
            variant: AppButtonVariant.secondary,
            onPressed: () => tapped++,
          ),
        ),
      );

      final buttonFinder = find.byType(AppButton);
      final center = tester.getCenter(buttonFinder);

      // Hover via mouse pointer
      final pointer = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await pointer.addPointer(location: Offset.zero);
      await tester.pump();
      await pointer.moveTo(center);
      await tester.pumpAndSettle();

      // Press down -> subtle tactile AnimatedScale < 1.0
      final downGesture = await tester.startGesture(center);
      await tester.pump(const Duration(milliseconds: 50));
      final scales = tester.widgetList<AnimatedScale>(
        find.byType(AnimatedScale),
      );
      expect(scales.any((s) => s.scale < 1.0), isTrue);

      await downGesture.up();
      await tester.pumpAndSettle();
      expect(tapped, 1);

      await pointer.removePointer();
    });

    testWidgets(
      'AppButton disabled state blocks taps and sets forbidden cursor',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            const AppButton(
              label: 'Disabled',
              variant: AppButtonVariant.primary,
              onPressed: null,
            ),
          ),
        );

        final detector = tester.widget<FocusableActionDetector>(
          find.byType(FocusableActionDetector),
        );
        expect(detector.enabled, isFalse);
        expect(detector.mouseCursor, SystemMouseCursors.forbidden);
      },
    );

    testWidgets(
      'ZylvaniInteractiveSurface supports keyboard focus & Enter activation',
      (tester) async {
        var activated = 0;
        final focusNode = FocusNode();
        addTearDown(focusNode.dispose);

        await tester.pumpWidget(
          _wrap(
            ZylvaniInteractiveSurface(
              focusNode: focusNode,
              onTap: () => activated++,
              padding: const EdgeInsets.all(12),
              child: const Text('Interactive Tile'),
            ),
          ),
        );

        focusNode.requestFocus();
        await tester.pumpAndSettle();
        expect(focusNode.hasFocus, isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(activated, 1);
      },
    );

    testWidgets('AppSelectableChip toggles and respects forcedStates', (
      tester,
    ) async {
      bool? lastVal;
      await tester.pumpWidget(
        _wrap(
          AppSelectableChip(
            label: const Text('Slivers'),
            selected: false,
            forcedStates: const {WidgetState.focused},
            onSelected: (v) => lastVal = v,
          ),
        ),
      );

      final ring = tester.widget<KeyboardFocusRing>(
        find.byType(KeyboardFocusRing),
      );
      expect(ring.forced, isTrue);

      await tester.tap(find.text('Slivers'));
      await tester.pumpAndSettle();
      expect(lastVal, isTrue);
    });
  });

  group('Smooth theme transitions & reduced motion', () {
    testWidgets('ZylvaniThemeOverride smoothly interpolates Dark -> Light', (
      tester,
    ) async {
      var dark = true;
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) {
            final target = dark
                ? ZylvaniThemeData.monoDark()
                : ZylvaniThemeData.monoLight();
            return MediaQuery(
              data: const MediaQueryData(size: Size(1024, 768)),
              child: MaterialApp(
                home: ZylvaniThemeOverride(
                  animate: true,
                  apply: (_) => target,
                  child: Builder(
                    builder: (innerContext) {
                      final bg = ZylvaniTheme.of(innerContext).colors.bg;
                      return Scaffold(
                        backgroundColor: bg,
                        body: AppButton(
                          label: 'Toggle',
                          onPressed: () => setState(() => dark = !dark),
                        ),
                      );
                    },
                  ),
                ),
              ),
            );
          },
        ),
      );

      final darkBg = ZylvaniThemeData.monoDark().colors.bg;
      final lightBg = ZylvaniThemeData.monoLight().colors.bg;

      expect(
        tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
        darkBg,
      );

      await tester.tap(find.text('Toggle'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Mid-transition color is interpolated between darkBg and lightBg
      final midBg = tester
          .widget<Scaffold>(find.byType(Scaffold))
          .backgroundColor;
      expect(midBg, isNot(darkBg));
      expect(midBg, isNot(lightBg));

      await tester.pumpAndSettle();
      expect(
        tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
        lightBg,
      );
    });

    testWidgets('Reduced motion disables AnimatedZylvaniTheme interpolation', (
      tester,
    ) async {
      var dark = true;
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) {
            final target = dark
                ? ZylvaniThemeData.monoDark()
                : ZylvaniThemeData.monoLight();
            return MediaQuery(
              data: const MediaQueryData(
                size: Size(1024, 768),
                disableAnimations: true,
              ),
              child: MaterialApp(
                home: ZylvaniThemeOverride(
                  animate: true,
                  apply: (_) => target,
                  child: Builder(
                    builder: (innerContext) {
                      final bg = ZylvaniTheme.of(innerContext).colors.bg;
                      return Scaffold(
                        backgroundColor: bg,
                        body: AppButton(
                          label: 'Toggle',
                          onPressed: () => setState(() => dark = !dark),
                        ),
                      );
                    },
                  ),
                ),
              ),
            );
          },
        ),
      );

      await tester.tap(find.text('Toggle'));
      await tester.pump();
      expect(
        tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
        ZylvaniThemeData.monoLight().colors.bg,
      );
    });
  });

  group('Density scaling', () {
    testWidgets(
      'AppButton height scales between compact and comfortable density',
      (tester) async {
        final compactTheme = ZylvaniThemeData.monoDark(
          config: const ZylvaniThemeConfig(density: ZylvaniDensity.compact),
        );
        final comfortableTheme = ZylvaniThemeData.monoDark(
          config: const ZylvaniThemeConfig(density: ZylvaniDensity.comfortable),
        );

        await tester.pumpWidget(
          _wrap(
            AppButton(label: 'Density Test', onPressed: () {}),
            theme: compactTheme,
          ),
        );
        final compactHeight = tester.getSize(find.byType(AppButton)).height;

        await tester.pumpWidget(
          _wrap(
            AppButton(label: 'Density Test', onPressed: () {}),
            theme: comfortableTheme,
          ),
        );
        await tester.pumpAndSettle();
        final comfortableHeight = tester.getSize(find.byType(AppButton)).height;

        expect(comfortableHeight, greaterThan(compactHeight));
      },
    );
  });

  group('Sliver & overlay transitions', () {
    testWidgets(
      'Collapsible ZylvaniSliverSection animates collapse and expand',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            ZylvaniSliverPage(
              slivers: [
                ZylvaniSliverSection(
                  title: 'Animated Section',
                  collapsible: true,
                  sticky: false,
                  sliver: const SliverToBoxAdapter(
                    child: Text('Section Content Body'),
                  ),
                ),
              ],
            ),
          ),
        );

        expect(find.text('Section Content Body'), findsOneWidget);

        await tester.tap(find.text('Animated Section'));
        await tester.pumpAndSettle();
        expect(find.text('Section Content Body'), findsNothing);

        await tester.tap(find.text('Animated Section'));
        await tester.pumpAndSettle();
        expect(find.text('Section Content Body'), findsOneWidget);
      },
    );

    testWidgets(
      'showAppDialog opens with smooth transition and closes cleanly',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            Builder(
              builder: (context) => AppButton(
                label: 'Open Dialog',
                onPressed: () {
                  showAppDialog<void>(
                    context: context,
                    title: 'Polished Dialog',
                    body: const Text('Dialog body copy'),
                    actions: [
                      AppButton(
                        label: 'Dismiss',
                        onPressed: () =>
                            Navigator.of(context, rootNavigator: true).pop(),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Dialog'));
        await tester.pumpAndSettle();
        expect(find.text('Polished Dialog'), findsOneWidget);

        await tester.tap(find.text('Dismiss'));
        await tester.pumpAndSettle();
        expect(find.text('Polished Dialog'), findsNothing);
      },
    );
  });

  group('v0.6.0 motion, sliding pill, and zero-shift chips', () {
    testWidgets(
      'AppSelectableChip preserves exact width and visible high-contrast label when toggled',
      (tester) async {
        var selected = false;
        late StateSetter setStateFn;
        await tester.pumpWidget(
          _wrap(
            StatefulBuilder(
              builder: (context, setState) {
                setStateFn = setState;
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppSelectableChip(
                      key: const ValueKey('chip-mono'),
                      label: const Text('Mono'),
                      selected: selected,
                      onSelected: (v) => setState(() => selected = v),
                    ),
                    const SizedBox(width: 8),
                    AppSelectableChip(
                      key: const ValueKey('chip-neighbor'),
                      label: const Text('WCAG AA'),
                      selected: false,
                      onSelected: (_) {},
                    ),
                  ],
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        final chipFinder = find.byKey(const ValueKey('chip-mono'));
        final neighborFinder = find.byKey(const ValueKey('chip-neighbor'));
        final initialWidth = tester.getSize(chipFinder).width;
        final initialNeighborLeft = tester.getTopLeft(neighborFinder).dx;

        // Toggle selected on
        setStateFn(() => selected = true);
        await tester.pumpAndSettle();

        expect(find.text('Mono'), findsOneWidget);
        expect(tester.getSize(chipFinder).width, closeTo(initialWidth, 0.01));
        expect(
          tester.getTopLeft(neighborFinder).dx,
          closeTo(initialNeighborLeft, 0.01),
        );

        // Verify borderless AnimatedContainer & visible high-contrast text
        final container = tester.widget<AnimatedContainer>(
          find.descendant(
            of: chipFinder,
            matching: find.byType(AnimatedContainer),
          ),
        );
        final dec = container.decoration as BoxDecoration;
        expect(dec.border, isNull);
        expect(container.duration, ZylvaniPrimitiveMotion.fast);

        final textStyleWidget = tester.widget<AnimatedDefaultTextStyle>(
          find.descendant(
            of: chipFinder,
            matching: find.byType(AnimatedDefaultTextStyle),
          ),
        );
        final bg = dec.color!;
        final fg = textStyleWidget.style.color!;
        // Foreground text must be distinctly different from background fill
        expect(fg, isNot(equals(bg)));
      },
    );

    testWidgets(
      'AppSegmentedControl slides borderless pill cleanly across variable-width tabs',
      (tester) async {
        final handle = tester.ensureSemantics();
        try {
          var current = 'All';
          await tester.pumpWidget(
            _wrap(
              StatefulBuilder(
                builder: (context, setState) => AppSegmentedControl<String>(
                  label: 'Category filter',
                  semanticsIdentifier: 'filter-tabs',
                  selected: current,
                  options: const [
                    AppSegmentedOption(value: 'All', label: 'All'),
                    AppSegmentedOption(value: 'Slivers', label: 'Slivers'),
                    AppSegmentedOption(value: 'Overlays', label: 'Overlays'),
                    AppSegmentedOption(value: 'Controls', label: 'Controls'),
                  ],
                  onChanged: (v) => setState(() => current = v),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final pillFinder = find.byKey(AppSegmentedControl.slidingPillKey);
          expect(pillFinder, findsOneWidget);
          final pillInitial = tester.widget<AnimatedPositioned>(pillFinder);
          expect(pillInitial.duration, ZylvaniPrimitiveMotion.normal);
          final leftAll = pillInitial.left!;
          final widthAll = pillInitial.width!;

          // Switch to 'Overlays' (wider label further right)
          await tester.tap(find.text('Overlays'));
          await tester.pumpAndSettle();

          final pillMoved = tester.widget<AnimatedPositioned>(pillFinder);
          expect(pillMoved.left!, greaterThan(leftAll));
          expect(pillMoved.width!, greaterThan(widthAll));

          // Verify zero borders on the sliding pill
          final pillDecor = tester.widget<DecoratedBox>(
            find.descendant(
              of: pillFinder,
              matching: find.byType(DecoratedBox),
            ),
          );
          final boxDec = pillDecor.decoration as BoxDecoration;
          expect(boxDec.border, isNull);
          expect(boxDec.boxShadow, isNull);
        } finally {
          handle.dispose();
        }
      },
    );

    testWidgets(
      'ZylvaniInteractiveSurface animates at 180ms and honors disableAnimations',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            ZylvaniInteractiveSurface(
              onTap: () {},
              borderWidth: 0,
              child: const Text('Motion Check'),
            ),
          ),
        );
        final animated = tester.widget<AnimatedContainer>(
          find.byType(AnimatedContainer),
        );
        expect(animated.duration, ZylvaniPrimitiveMotion.fast);
        expect((animated.decoration as BoxDecoration).border, isNull);

        await tester.pumpWidget(
          _wrap(
            ZylvaniInteractiveSurface(
              onTap: () {},
              borderWidth: 0,
              child: const Text('Motion Check'),
            ),
            disableAnimations: true,
          ),
        );
        final reduced = tester.widget<AnimatedContainer>(
          find.byType(AnimatedContainer),
        );
        expect(reduced.duration, Duration.zero);
      },
    );

    testWidgets(
      'Material FilterChip under monoDark theme keeps readable contrast and zero width shift',
      (tester) async {
        var selected = false;
        await tester.pumpWidget(
          _wrap(
            StatefulBuilder(
              builder: (context, setState) => FilterChip(
                label: const Text('DTCG'),
                selected: selected,
                onSelected: (v) => setState(() => selected = v),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final beforeWidth = tester.getSize(find.byType(FilterChip)).width;

        await tester.tap(find.text('DTCG'));
        await tester.pumpAndSettle();
        final afterWidth = tester.getSize(find.byType(FilterChip)).width;
        expect(afterWidth, closeTo(beforeWidth, 0.01));

        final chipTheme = Theme.of(
          tester.element(find.byType(FilterChip)),
        ).chipTheme;
        expect(chipTheme.showCheckmark, isFalse);
        expect(
          chipTheme.secondaryLabelStyle?.color,
          isNot(equals(chipTheme.selectedColor)),
        );
      },
    );
  });
  group('Pointer vs keyboard :focus-visible semantics (v0.6.1)', () {
    bool hasPaintedFocusRing(WidgetTester tester, Finder scope) {
      final paints = tester.widgetList<CustomPaint>(
        find.descendant(of: scope, matching: find.byType(CustomPaint)),
      );
      return paints.any((cp) => cp.foregroundPainter is FocusRingPainter);
    }

    testWidgets(
      'Pointer click on AppSegmentedControl does NOT paint a focus ring; Tab DOES and pointer clears it',
      (tester) async {
        ZylvaniFocusVisibility.resetForTesting(showFocusRing: false);
        var selected = 'All';

        await tester.pumpWidget(
          _wrap(
            StatefulBuilder(
              builder: (context, setState) => AppSegmentedControl<String>(
                selected: selected,
                options: const [
                  AppSegmentedOption(value: 'All', label: 'All'),
                  AppSegmentedOption(value: 'Slivers', label: 'Slivers'),
                  AppSegmentedOption(value: 'Controls', label: 'Controls'),
                ],
                onChanged: (v) => setState(() => selected = v),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final controlFinder = find.byType(AppSegmentedControl<String>);

        // Pointer click selects and focuses the segment, but MUST NOT paint a focus ring.
        await tester.tap(find.text('Slivers'));
        await tester.pumpAndSettle();
        expect(selected, 'Slivers');
        expect(ZylvaniFocusVisibility.showFocusRing.value, isFalse);
        expect(hasPaintedFocusRing(tester, controlFinder), isFalse);

        // Pressing Tab/Arrow enables keyboard focus-visible mode and paints the ring.
        await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowRight);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        expect(selected, 'Controls');
        expect(ZylvaniFocusVisibility.showFocusRing.value, isTrue);
        expect(hasPaintedFocusRing(tester, controlFinder), isTrue);

        // Subsequent pointer click immediately clears the focus ring.
        await tester.tap(find.text('All'));
        await tester.pumpAndSettle();
        expect(selected, 'All');
        expect(ZylvaniFocusVisibility.showFocusRing.value, isFalse);
        expect(hasPaintedFocusRing(tester, controlFinder), isFalse);
      },
    );

    testWidgets(
      'Pointer click on AppSelectableChip and ZylvaniInteractiveSurface never paints a focus ring; Tab shows it',
      (tester) async {
        ZylvaniFocusVisibility.resetForTesting(showFocusRing: false);
        var chipSelected = false;
        final surfaceNode = FocusNode();
        addTearDown(surfaceNode.dispose);

        await tester.pumpWidget(
          _wrap(
            StatefulBuilder(
              builder: (context, setState) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppSelectableChip(
                    label: const Text('Mono'),
                    selected: chipSelected,
                    onSelected: (v) => setState(() => chipSelected = v),
                  ),
                  const SizedBox(height: 12),
                  ZylvaniInteractiveSurface(
                    focusNode: surfaceNode,
                    onTap: () {},
                    child: const Text('Card Surface'),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final chipFinder = find.byType(AppSelectableChip);
        final surfaceFinder = find.ancestor(
          of: find.text('Card Surface'),
          matching: find.byType(ZylvaniInteractiveSurface),
        );

        // Clicking chip with pointer does not paint focus ring.
        await tester.tap(find.text('Mono'));
        await tester.pumpAndSettle();
        expect(chipSelected, isTrue);
        expect(hasPaintedFocusRing(tester, chipFinder), isFalse);

        // Focusing surface via pointer does not paint focus ring.
        await tester.tap(find.text('Card Surface'));
        surfaceNode.requestFocus();
        await tester.pumpAndSettle();
        expect(surfaceNode.hasFocus, isTrue);
        expect(hasPaintedFocusRing(tester, surfaceFinder), isFalse);

        // Pressing Tab enables focus-visible mode -> focused surface paints focus ring.
        await tester.sendKeyDownEvent(LogicalKeyboardKey.tab);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.tab);
        surfaceNode.requestFocus();
        await tester.pumpAndSettle();
        expect(ZylvaniFocusVisibility.showFocusRing.value, isTrue);
        expect(hasPaintedFocusRing(tester, surfaceFinder), isTrue);

        // Pointer down clears focus ring immediately.
        final gesture = await tester.startGesture(const Offset(5, 5));
        await tester.pumpAndSettle();
        await gesture.up();
        await tester.pumpAndSettle();
        expect(ZylvaniFocusVisibility.showFocusRing.value, isFalse);
        expect(hasPaintedFocusRing(tester, surfaceFinder), isFalse);
      },
    );

    testWidgets(
      'Hovering an active AppSegmentedControl tab does not stack a conflicting hover fill',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            AppSegmentedControl<String>(
              selected: 'All',
              options: const [
                AppSegmentedOption(value: 'All', label: 'All'),
                AppSegmentedOption(value: 'Slivers', label: 'Slivers'),
              ],
              onChanged: (_) {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        final pointer = await tester.createGesture(
          kind: PointerDeviceKind.mouse,
        );
        await pointer.addPointer(location: Offset.zero);
        await tester.pump();

        // Hover over active "All" segment -> segment's own AnimatedContainer stays transparent.
        await pointer.moveTo(tester.getCenter(find.text('All')));
        await tester.pumpAndSettle();
        final activeContainer = tester.widget<AnimatedContainer>(
          find
              .ancestor(
                of: find.text('All'),
                matching: find.byType(AnimatedContainer),
              )
              .first,
        );
        expect(
          (activeContainer.decoration as BoxDecoration).color,
          Colors.transparent,
        );

        // Hover over inactive "Slivers" segment -> paints translucent hover fill.
        await pointer.moveTo(tester.getCenter(find.text('Slivers')));
        await tester.pumpAndSettle();
        final inactiveContainer = tester.widget<AnimatedContainer>(
          find
              .ancestor(
                of: find.text('Slivers'),
                matching: find.byType(AnimatedContainer),
              )
              .first,
        );
        expect(
          (inactiveContainer.decoration as BoxDecoration).color,
          isNot(Colors.transparent),
        );

        await pointer.removePointer();
      },
    );
  });
}
