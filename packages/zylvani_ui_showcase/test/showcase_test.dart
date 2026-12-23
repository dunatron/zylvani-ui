import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:zylvani_ui/zylvani_ui.dart';
import 'package:zylvani_ui_showcase/zylvani_ui_showcase.dart';

void main() {
  testWidgets(
    'ZylvaniDesignSystemPage toggles Dark/Light, switches presets, and filters slivers live',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final controller = ZylvaniShowcaseController();
      addTearDown(controller.dispose);

      final router = GoRouter(
        initialLocation: '/design-system',
        routes: zylvaniShowcaseRoutes(basePath: '/design-system'),
      );
      addTearDown(router.dispose);

      final baseTheme = ZylvaniThemeData.monoDark();
      await tester.pumpWidget(
        MaterialApp.router(
          theme: baseTheme.toMaterialTheme(),
          builder: (context, child) => ZylvaniTheme(
            data: baseTheme,
            child: Scaffold(body: child!),
          ),
          routerConfig: router,
        ),
      );
      await tester.pumpAndSettle();

      // Overview section renders Zeta mark & swatches
      expect(find.text('Overview & Brand'), findsWidgets);
      expect(find.text('WCAG AA CONTRAST'), findsOneWidget);
      expect(find.text('ALL PASS'), findsOneWidget);

      // Toggle to Mono Light
      await tester.tap(find.byKey(const ValueKey('config-mode-light')));
      await tester.pumpAndSettle();
      expect(find.text('ALL PASS'), findsOneWidget);

      // Switch product preset to Build
      await tester.tap(find.byKey(const ValueKey('config-preset-build')));
      await tester.pumpAndSettle();
      expect(find.text('ALL PASS'), findsOneWidget);

      // Switch to Sliver System section
      await tester.tap(find.byKey(const ValueKey('showcase-tab-slivers')));
      await tester.pumpAndSettle();
      expect(find.text('Sliver Design System'), findsOneWidget);
      expect(find.text('ZylvaniSliverPage'), findsOneWidget);

      // Live filter via ZylvaniSliverFilterBar
      await tester.enterText(
        find.byKey(ZylvaniSliverFilterBar.searchFieldKey),
        'Drawer',
      );
      await tester.pumpAndSettle();
      expect(find.text('ZylvaniDrawer'), findsOneWidget);
      expect(find.text('ZylvaniSliverPage'), findsNothing);

      // Non-matching query shows ZylvaniSliverState.empty
      await tester.enterText(
        find.byKey(ZylvaniSliverFilterBar.searchFieldKey),
        'zzzz-no-match',
      );
      await tester.pumpAndSettle();
      expect(find.text('No matching primitives'), findsOneWidget);

      // Reset filters restores catalog
      await tester.tap(find.text('Reset filters'));
      await tester.pumpAndSettle();
      expect(find.text('ZylvaniSliverPage'), findsOneWidget);

      // Switch to Layouts & Overlays tab and open Right Drawer
      await tester.tap(find.byKey(const ValueKey('showcase-tab-layouts')));
      await tester.pumpAndSettle();
      expect(find.text('Interactive Overlay Triggers'), findsOneWidget);
      await tester.tap(find.text('Open Right Drawer'));
      await tester.pumpAndSettle();
      expect(find.text('Inspector Drawer'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // Switch to Controls & Data tab (contains indeterminate Loading button)
      await tester.tap(find.byKey(const ValueKey('showcase-tab-controls')));
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Buttons Matrix'), findsOneWidget);
      expect(find.text('Inputs, Forms & Chips'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Navigation, Feedback & Surfaces'),
        400,
        scrollable: find
            .descendant(
              of: find.byType(ZylvaniSliverPage),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('Navigation, Feedback & Surfaces'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('ZylvaniDataTable'),
        400,
        scrollable: find
            .descendant(
              of: find.byType(ZylvaniSliverPage),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('ZylvaniDataTable'), findsOneWidget);
    },
  );

  testWidgets(
    'Widgets section renders v0.8.0 widgets and opens Command Palette',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final t = ZylvaniThemeData.monoDark();
      await tester.pumpWidget(
        MaterialApp(
          theme: t.toMaterialTheme(),
          home: const Scaffold(
            body: ZylvaniDesignSystemPage(
              initialSection: ZylvaniShowcaseSection.widgets,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Widgets & Patterns'), findsOneWidget);
      expect(find.text('Command Palette, Popover & Toasts'), findsOneWidget);
      expect(find.text('Bento Metric Cards & Sparklines'), findsOneWidget);

      await tester.tap(find.text('Open Command Palette'));
      await tester.pumpAndSettle();
      expect(find.text('Create Workspace'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'States & Motion section renders state matrix & playground without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final t = ZylvaniThemeData.monoDark();
      await tester.pumpWidget(
        MaterialApp(
          theme: t.toMaterialTheme(),
          home: const Scaffold(
            body: ZylvaniDesignSystemPage(
              initialSection: ZylvaniShowcaseSection.statesMotion,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Interactive States & Motion'), findsOneWidget);
      expect(find.text('State Matrix'), findsOneWidget);
      expect(find.text('Motion & Transition Playground'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
