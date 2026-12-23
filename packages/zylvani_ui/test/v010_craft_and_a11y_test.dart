import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

Widget _wrap(
  Widget child, {
  bool dark = true,
  double textScale = 1.0,
  bool disableAnimations = false,
}) {
  final t = dark ? ZylvaniThemeData.monoDark() : ZylvaniThemeData.monoLight();
  return MaterialApp(
    theme: t.toMaterialTheme(),
    home: MediaQuery(
      data: MediaQueryData(
        size: const Size(1280, 900),
        textScaler: TextScaler.linear(textScale),
        disableAnimations: disableAnimations,
      ),
      child: Scaffold(body: Center(child: child)),
    ),
  );
}

void main() {
  setUp(() {
    ZylvaniFocusVisibility.resetForTesting();
  });

  group('ZylvaniInteractiveSurface craft & :focus-visible', () {
    testWidgets('activates via Enter and Space and uses token motion', (
      tester,
    ) async {
      var taps = 0;
      final focusNode = FocusNode();
      addTearDown(focusNode.dispose);

      await tester.pumpWidget(
        _wrap(
          ZylvaniInteractiveSurface(
            focusNode: focusNode,
            semanticLabel: 'Run build',
            semanticsIdentifier: 'run-build-tile',
            onTap: () => taps++,
            child: const Padding(
              padding: EdgeInsets.all(12),
              child: Text('Run build'),
            ),
          ),
        ),
      );

      focusNode.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(taps, 1);

      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(taps, 2);
    });

    testWidgets('suppresses focus ring on pointer click, shows on Tab nav', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          ZylvaniInteractiveSurface(
            semanticLabel: 'Surface',
            onTap: () {},
            child: const Padding(
              padding: EdgeInsets.all(12),
              child: Text('Surface'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Surface'));
      await tester.pump();
      expect(ZylvaniFocusVisibility.showFocusRing.value, isFalse);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(ZylvaniFocusVisibility.showFocusRing.value, isTrue);
    });
  });

  group('Overlay FocusScope trapping & Escape dismissal', () {
    testWidgets(
      'AppModalDialog traps focus in FocusScope and dismisses on Esc',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            Builder(
              builder: (context) => AppButton(
                label: 'Open modal',
                onPressed: () => showAppModalDialog<void>(
                  context: context,
                  title: 'Confirm deploy',
                  body: const Text('Deploy v0.10.0 to production?'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open modal'));
        await tester.pumpAndSettle();

        expect(find.text('Confirm deploy'), findsOneWidget);
        expect(
          find.ancestor(
            of: find.text('Confirm deploy'),
            matching: find.byType(FocusScope),
          ),
          findsWidgets,
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.text('Confirm deploy'), findsNothing);
      },
    );

    testWidgets(
      'AppSideDrawer traps focus in FocusScope and dismisses on Esc',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            Builder(
              builder: (context) => AppButton(
                label: 'Open drawer',
                onPressed: () => showAppSideDrawer<void>(
                  context: context,
                  title: 'Inspector',
                  body: const Text('Drawer body'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open drawer'));
        await tester.pumpAndSettle();

        expect(find.text('Inspector'), findsOneWidget);
        expect(
          find.ancestor(
            of: find.text('Inspector'),
            matching: find.byType(FocusScope),
          ),
          findsWidgets,
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.text('Inspector'), findsNothing);
      },
    );

    testWidgets(
      'AppCommandPalette traps focus, supports Home/End, and dismisses on Esc',
      (tester) async {
        AppCommandItem? picked;
        await tester.pumpWidget(
          _wrap(
            Builder(
              builder: (context) => AppButton(
                label: 'Open palette',
                onPressed: () async {
                  picked = await showAppCommandPalette(
                    context: context,
                    items: const [
                      AppCommandItem(id: 'a', label: 'Alpha'),
                      AppCommandItem(id: 'b', label: 'Beta'),
                      AppCommandItem(id: 'c', label: 'Gamma'),
                    ],
                  );
                },
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open palette'));
        await tester.pumpAndSettle();

        expect(find.byType(AppCommandPalette), findsOneWidget);
        expect(
          find.ancestor(
            of: find.byType(AppCommandPalette),
            matching: find.byType(FocusScope),
          ),
          findsWidgets,
        );

        // Jump to End ('Gamma') and activate with Enter
        await tester.sendKeyEvent(LogicalKeyboardKey.end);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(picked?.id, 'c');
        expect(find.byType(AppCommandPalette), findsNothing);

        // Open again and dismiss on Escape
        await tester.tap(find.text('Open palette'));
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.byType(AppCommandPalette), findsNothing);
      },
    );

    testWidgets(
      'AppPopoverMenu traps focus, navigates with Arrows/Home/End, activates & dismisses on Esc',
      (tester) async {
        String? selected;
        await tester.pumpWidget(
          _wrap(
            AppPopoverMenu(
              entries: [
                AppMenuItem(
                  label: 'Duplicate',
                  onSelected: () => selected = 'duplicate',
                ),
                AppMenuItem(
                  label: 'Archive',
                  onSelected: () => selected = 'archive',
                ),
                AppMenuItem(
                  label: 'Delete',
                  destructive: true,
                  onSelected: () => selected = 'delete',
                ),
              ],
              builder: (_, toggle, _) =>
                  AppButton(label: 'Actions', onPressed: toggle),
            ),
          ),
        );

        // Open and navigate with ArrowDown -> ArrowDown -> Enter ('Archive')
        await tester.tap(find.text('Actions'));
        await tester.pumpAndSettle();
        expect(find.text('Duplicate'), findsOneWidget);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(selected, 'archive');
        expect(find.text('Duplicate'), findsNothing);

        // Open again and dismiss with Escape
        await tester.tap(find.text('Actions'));
        await tester.pumpAndSettle();
        expect(find.text('Duplicate'), findsOneWidget);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.text('Duplicate'), findsNothing);
      },
    );
  });

  group('Roving Arrow / Home / End keyboard navigation', () {
    testWidgets('AppSelect navigates options with ArrowDown/End/Enter/Escape', (
      tester,
    ) async {
      String? value = 'us';
      await tester.pumpWidget(
        _wrap(
          StatefulBuilder(
            builder: (_, setState) => SizedBox(
              width: 260,
              child: AppSelect<String>(
                label: 'Region',
                value: value,
                options: const [
                  AppSelectOption(value: 'us', label: 'US East'),
                  AppSelectOption(value: 'eu', label: 'EU Central'),
                  AppSelectOption(value: 'ap', label: 'AP South'),
                ],
                onChanged: (v) => setState(() => value = v),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('US East'));
      await tester.pumpAndSettle();
      expect(find.text('AP South'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(value, 'ap');
    });

    testWidgets('AppRadioList moves focus and selection with Arrows/Home/End', (
      tester,
    ) async {
      String selected = 'a';
      await tester.pumpWidget(
        _wrap(
          StatefulBuilder(
            builder: (_, setState) => SizedBox(
              width: 300,
              child: AppRadioList<String>(
                label: 'Plan',
                value: selected,
                options: const [
                  AppRadioOption(value: 'a', label: 'Starter'),
                  AppRadioOption(value: 'b', label: 'Pro'),
                  AppRadioOption(value: 'c', label: 'Enterprise'),
                ],
                onChanged: (v) => setState(() => selected = v),
              ),
            ),
          ),
        ),
      );

      // Focus first radio via Tab
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(selected, 'b');

      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.pump();
      expect(selected, 'c');

      await tester.sendKeyEvent(LogicalKeyboardKey.home);
      await tester.pump();
      expect(selected, 'a');
    });

    testWidgets(
      'AppToggleButtonGroup roves focus with Arrows and toggles with Space',
      (tester) async {
        Set<String> active = {'bold'};
        await tester.pumpWidget(
          _wrap(
            StatefulBuilder(
              builder: (_, setState) => AppToggleButtonGroup<String>(
                options: const [
                  AppToggleOption(value: 'bold', label: 'Bold'),
                  AppToggleOption(value: 'italic', label: 'Italic'),
                  AppToggleOption(value: 'code', label: 'Code'),
                ],
                selected: active,
                onChanged: (next) => setState(() => active = next),
              ),
            ),
          ),
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pump();
        expect(active, containsAll(['bold', 'italic']));
      },
    );

    testWidgets(
      'AppAccordion moves between headers with ArrowDown/Up/Home/End',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            const SizedBox(
              width: 400,
              child: AppAccordion(
                items: [
                  AppAccordionItem(title: 'Section 1', body: Text('Body 1')),
                  AppAccordionItem(title: 'Section 2', body: Text('Body 2')),
                  AppAccordionItem(title: 'Section 3', body: Text('Body 3')),
                ],
              ),
            ),
          ),
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        // Jump to End (Section 3) and toggle open with Enter
        await tester.sendKeyEvent(LogicalKeyboardKey.end);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(find.text('Body 3'), findsOneWidget);
      },
    );

    testWidgets('AppRating adjusts score with ArrowRight/ArrowLeft/Home/End', (
      tester,
    ) async {
      double rating = 2;
      await tester.pumpWidget(
        _wrap(
          StatefulBuilder(
            builder: (_, setState) => AppRating(
              value: rating,
              onChanged: (v) => setState(() => rating = v),
            ),
          ),
        ),
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(rating, 3);

      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.pump();
      expect(rating, 5);

      await tester.sendKeyEvent(LogicalKeyboardKey.home);
      await tester.pump();
      expect(rating, 1);
    });

    testWidgets(
      'AppSplitPane divider resizes with Arrows and toggles collapse on Home',
      (tester) async {
        final controller = AppSplitPaneController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          _wrap(
            SizedBox(
              width: 900,
              height: 300,
              child: AppSplitPane.multi(
                controller: controller,
                panes: const [
                  AppSplitPaneItem(title: 'Nav', child: Text('Nav')),
                  AppSplitPaneItem(title: 'Main', child: Text('Main')),
                  AppSplitPaneItem(title: 'Detail', child: Text('Detail')),
                ],
              ),
            ),
          ),
        );

        final initialLeft = controller.fractions[0];
        // Focus first divider via Tab
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        expect(controller.fractions[0], greaterThan(initialLeft));

        // Press Home to collapse pane 0, then ArrowRight to expand it back
        await tester.sendKeyEvent(LogicalKeyboardKey.home);
        await tester.pumpAndSettle();
        expect(controller.fractions[0], closeTo(0.0, 1e-3));

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        expect(controller.fractions[0], greaterThan(0.1));
      },
    );
  });

  group('2.0x Text-Scale Overflow Gate', () {
    testWidgets(
      'renders core and v0.7-v0.9 widgets at 2.0x text scale with zero overflow',
      (tester) async {
        final errors = <FlutterErrorDetails>[];
        final oldOnError = FlutterError.onError;
        FlutterError.onError = (d) => errors.add(d);
        addTearDown(() => FlutterError.onError = oldOnError);

        await tester.pumpWidget(
          _wrap(
            SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: SizedBox(
                width: 900,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        AppButton(label: 'Primary', onPressed: () {}),
                        AppBadge(label: 'Active', onTap: () {}),
                        const AppStatusPill(
                          label: 'Healthy',
                          tone: AppStatusTone.operational,
                        ),
                        const AppCopyChip(
                          displayLabel: 'zv_live_9102',
                          value: 'zv_live_9102',
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    FilterChipGroup<String>(
                      options: const [
                        FilterChipOption(value: 'all', label: 'All'),
                        FilterChipOption(value: 'open', label: 'Open'),
                      ],
                      selected: 'all',
                      onChanged: (_) {},
                    ),
                    const SizedBox(height: 16),
                    AppFilterBar(
                      activeFilters: const [
                        AppFilterChipItem(
                          id: 'env',
                          label: 'Env',
                          value: 'Prod',
                        ),
                      ],
                      onRemoveFilter: (_) {},
                      onClearAll: () {},
                    ),
                    const SizedBox(height: 16),
                    AppRadioList<String>(
                      label: 'Tier',
                      value: 'pro',
                      options: const [
                        AppRadioOption(value: 'pro', label: 'Pro Plan'),
                        AppRadioOption(value: 'ent', label: 'Enterprise'),
                      ],
                      onChanged: (_) {},
                    ),
                    const SizedBox(height: 16),
                    AppToggleButtonGroup<String>(
                      options: const [
                        AppToggleOption(value: 'a', label: 'Day'),
                        AppToggleOption(value: 'b', label: 'Week'),
                      ],
                      selected: const {'a'},
                      onChanged: (_) {},
                    ),
                    const SizedBox(height: 16),
                    const AppAccordion(
                      items: [
                        AppAccordionItem(
                          title: 'Deployment notes',
                          body: Text('Zero-downtime rollout.'),
                          initiallyExpanded: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    AppRating(value: 4, onChanged: (_) {}),
                    const SizedBox(height: 16),
                    const AppBanner(
                      title: 'Maintenance window',
                      body: 'Scheduled for Sunday 02:00 UTC.',
                    ),
                    const SizedBox(height: 16),
                    const AppToast(
                      title: 'Saved',
                      description: 'Configuration updated.',
                    ),
                    const SizedBox(height: 16),
                    const AppKeyValueList(
                      items: [
                        AppKeyValueItem(
                          label: 'Region',
                          value: 'ap-southeast-2',
                          copyable: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const MetricStat(
                      label: 'Requests',
                      value: '142.8k',
                      deltaLabel: '+12%',
                      deltaTone: MetricDeltaTone.up,
                    ),
                    const SizedBox(height: 16),
                    AppPagination(
                      currentPage: 2,
                      totalPages: 5,
                      onPageChanged: (_) {},
                    ),
                    const SizedBox(height: 16),
                    const AppSparkline(values: [12, 18, 15, 24, 21, 30]),
                  ],
                ),
              ),
            ),
            textScale: 2.0,
            disableAnimations: true,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          errors,
          isEmpty,
          reason: errors.map((e) => e.exceptionAsString()).join('\n'),
        );
      },
    );
  });

  group('Dual-Theme (Light + Dark) Render Gate', () {
    for (final isDark in [true, false]) {
      testWidgets(
        'renders v0.7-v0.9 suite cleanly in ${isDark ? 'dark' : 'light'} theme',
        (tester) async {
          final errors = <FlutterErrorDetails>[];
          final oldOnError = FlutterError.onError;
          FlutterError.onError = (d) => errors.add(d);
          addTearDown(() => FlutterError.onError = oldOnError);

          await tester.pumpWidget(
            _wrap(
              SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: 800,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppButton(
                        label: 'Danger action',
                        variant: AppButtonVariant.danger,
                        onPressed: () {},
                      ),
                      const SizedBox(height: 12),
                      AppTabBar(
                        tabs: const [
                          AppTab(label: 'Overview'),
                          AppTab(label: 'Logs'),
                        ],
                        selectedIndex: 0,
                        onChanged: (_) {},
                      ),
                      const SizedBox(height: 12),
                      AppSegmentedControl<String>(
                        options: const [
                          AppSegmentedOption(value: '24h', label: '24h'),
                          AppSegmentedOption(value: '7d', label: '7d'),
                        ],
                        selected: '24h',
                        onChanged: (_) {},
                      ),
                      const SizedBox(height: 12),
                      const AppTreeView<String>(
                        nodes: [
                          AppTreeNode(
                            id: 'root',
                            label: 'Workspace',
                            children: [
                              AppTreeNode(id: 'child', label: 'main.dart'),
                            ],
                          ),
                        ],
                        initialExpandedIds: {'root'},
                      ),
                      const SizedBox(height: 12),
                      const AppSegmentedBar(
                        segments: [
                          AppSegmentedBarSegment(label: 'Compute', value: 60),
                          AppSegmentedBarSegment(label: 'Storage', value: 40),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              dark: isDark,
              disableAnimations: true,
            ),
          );
          await tester.pumpAndSettle();

          expect(
            errors,
            isEmpty,
            reason: errors.map((e) => e.exceptionAsString()).join('\n'),
          );
        },
      );
    }
  });

  group('Semantics Gate', () {
    testWidgets('AppBanner & AppToast expose liveRegion semantics', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();

      await tester.pumpWidget(
        _wrap(
          const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppBanner(title: 'Heads up', body: 'Reconnecting...'),
              SizedBox(height: 12),
              AppToast(title: 'Copied', description: 'Token copied.'),
            ],
          ),
        ),
      );

      final bannerNode = tester.getSemantics(find.byType(AppBanner));
      expect(
        bannerNode.flagsCollection.isLiveRegion,
        isTrue,
        reason: 'AppBanner must expose liveRegion: true',
      );

      final toastNode = tester.getSemantics(find.byType(AppToast));
      expect(
        toastNode.flagsCollection.isLiveRegion,
        isTrue,
        reason: 'AppToast must expose liveRegion: true',
      );
      handle.dispose();
    });

    testWidgets('Composite widgets expose toggled/checked/expanded semantics', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();

      await tester.pumpWidget(
        _wrap(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppToggleButtonGroup<String>(
                options: const [
                  AppToggleOption(
                    value: 'a',
                    label: 'Alpha',
                    semanticsIdentifier: 'toggle-a',
                  ),
                ],
                selected: const {'a'},
                onChanged: (_) {},
              ),
              const SizedBox(height: 12),
              const AppAccordion(
                items: [
                  AppAccordionItem(
                    title: 'Details',
                    body: Text('More info'),
                    initiallyExpanded: true,
                  ),
                ],
              ),
            ],
          ),
        ),
      );

      final toggleSemantics = tester.getSemantics(find.text('Alpha'));
      expect(toggleSemantics.flagsCollection.isToggled, Tristate.isTrue);

      final accSemantics = tester.getSemantics(find.text('Details'));
      expect(accSemantics.flagsCollection.isExpanded, Tristate.isTrue);
      handle.dispose();
    });
  });
}
