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
      final scales = tester.widgetList<AnimatedScale>(find.byType(AnimatedScale));
      expect(scales.any((s) => s.scale < 1.0), isTrue);

      await downGesture.up();
      await tester.pumpAndSettle();
      expect(tapped, 1);

      await pointer.removePointer();
    });

    testWidgets('AppButton disabled state blocks taps and sets forbidden cursor', (
      tester,
    ) async {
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
    });

    testWidgets('ZylvaniInteractiveSurface supports keyboard focus & Enter activation', (
      tester,
    ) async {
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
    });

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
      final midBg =
          tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor;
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
    testWidgets('AppButton height scales between compact and comfortable density', (
      tester,
    ) async {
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
    });
  });

  group('Sliver & overlay transitions', () {
    testWidgets('Collapsible ZylvaniSliverSection animates collapse and expand', (
      tester,
    ) async {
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
    });

    testWidgets('showAppDialog opens with smooth transition and closes cleanly', (
      tester,
    ) async {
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
    });
  });
}
