import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

Widget _wrap(Widget child, {bool dark = true}) {
  final t = dark ? ZylvaniThemeData.monoDark() : ZylvaniThemeData.monoLight();
  return MaterialApp(
    theme: t.toMaterialTheme(),
    home: Scaffold(body: Center(child: child)),
  );
}

void main() {
  group('AppSplitPane.multi & backwards-compatible AppSplitPane', () {
    testWidgets('uses equal split by default and normalizes custom fractions', (
      tester,
    ) async {
      final controller = AppSplitPaneController();
      await tester.pumpWidget(
        _wrap(
          SizedBox(
            width: 900,
            height: 300,
            child: AppSplitPane.multi(
              controller: controller,
              panes: const [
                AppSplitPaneItem(child: Text('P1')),
                AppSplitPaneItem(child: Text('P2')),
                AppSplitPaneItem(child: Text('P3')),
              ],
            ),
          ),
        ),
      );

      expect(controller.fractions.length, 3);
      for (final f in controller.fractions) {
        expect(f, closeTo(1 / 3, 1e-3));
      }
      controller.dispose();
    });

    testWidgets(
      'locks inner content at minContentExtent while slot shrinks (slide-over-top), collapses to 0, and double-click restores',
      (tester) async {
        final controller = AppSplitPaneController();
        final leftInnerKey = GlobalKey();
        final leftOuterKey = GlobalKey();

        await tester.pumpWidget(
          _wrap(
            SizedBox(
              width: 730, // 700 available after 2px border + 2 * 14px dividers
              height: 300,
              child: AppSplitPane.multi(
                semanticsIdentifier: 'multi-split',
                controller: controller,
                panes: [
                  AppSplitPaneItem(
                    id: 'left',
                    title: 'Explorer',
                    initialFraction: 0.30, // 210px > 180px min
                    minContentExtent: 180,
                    child: SizedBox(
                      key: leftInnerKey,
                      child: const ColoredBox(
                        color: Colors.transparent,
                        child: Text('Explorer Content'),
                      ),
                    ),
                  ),
                  AppSplitPaneItem(
                    id: 'mid',
                    title: 'Editor',
                    initialFraction: 0.40,
                    minContentExtent: 200,
                    child: Container(
                      key: leftOuterKey,
                      child: const Text('Editor Content'),
                    ),
                  ),
                  const AppSplitPaneItem(
                    id: 'right',
                    title: 'Inspector',
                    initialFraction: 0.30,
                    minContentExtent: 200,
                    child: Text('Inspector Content'),
                  ),
                ],
              ),
            ),
          ),
        );

        // Initial left width is ~270px (>= 200px minContentExtent).
        expect(tester.getSize(find.byKey(leftInnerKey)).width, closeTo(210, 2));

        // Shrink left pane to 12% (~108px < 200px minContentExtent).
        controller.setFractions(const [0.12, 0.58, 0.30], animate: false);
        await tester.pump();

        // Inner content MUST stop resizing and stay locked at 200px!
        expect(tester.getSize(find.byKey(leftInnerKey)).width, closeTo(180, 1));
        // ClipRect ancestor clips the visible slot to ~108px.
        final clipRect = find.ancestor(
          of: find.byKey(leftInnerKey),
          matching: find.byType(ClipRect),
        );
        expect(clipRect, findsOneWidget);
        expect(tester.getSize(clipRect).width, closeTo(84, 2));

        // Collapse left pane all the way to 0.
        controller.collapse(0, animate: false);
        await tester.pump();
        expect(controller.isCollapsed(0), isTrue);
        expect(find.byKey(leftInnerKey), findsNothing);

        // Double-tap first divider restores left pane!
        final divider0 = find.bySemanticsLabel('Reveal Explorer divider');
        expect(divider0, findsOneWidget);
        await tester.tap(divider0);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tap(divider0);
        await tester.pumpAndSettle();

        expect(controller.isCollapsed(0), isFalse);
        expect(find.byKey(leftInnerKey), findsOneWidget);

        // Reset restores initial fractions.
        controller.reset(animate: false);
        await tester.pump();
        expect(controller.fractions[0], closeTo(0.30, 1e-3));
        expect(controller.fractions[1], closeTo(0.40, 1e-3));
        expect(controller.fractions[2], closeTo(0.30, 1e-3));

        controller.dispose();
      },
    );

    testWidgets(
      'continuous single-gesture drag from collapsed left pane never drops drag',
      (tester) async {
        final controller = AppSplitPaneController();
        const availableWidth = 900.0 - 28.0; // 2 dividers * 14px

        await tester.pumpWidget(
          _wrap(
            SizedBox(
              width: 900,
              height: 400,
              child: AppSplitPane.multi(
                controller: controller,
                semanticsIdentifier: 'drag-left-collapsed',
                initialFractions: const [0.25, 0.50, 0.25],
                panes: const [
                  AppSplitPaneItem(
                    title: 'Explorer',
                    minContentExtent: 200,
                    child: Text('Left Pane'),
                  ),
                  AppSplitPaneItem(
                    title: 'Editor',
                    minContentExtent: 220,
                    child: Text('Center Pane'),
                  ),
                  AppSplitPaneItem(
                    title: 'Inspector',
                    minContentExtent: 200,
                    child: Text('Right Pane'),
                  ),
                ],
              ),
            ),
          ),
        );

        // Fully collapse the left pane to 0.0.
        controller.collapse(0, animate: false);
        await tester.pumpAndSettle();
        expect(controller.isCollapsed(0), isTrue);

        // Start ONE continuous pointer gesture on divider 0 and drag 300px right.
        final divider0 = find.byKey(const ValueKey('split-divider-gesture-0'));
        expect(divider0, findsOneWidget);
        final gesture = await tester.startGesture(tester.getCenter(divider0));
        await tester.pump();
        for (var i = 0; i < 12; i++) {
          await gesture.moveBy(const Offset(25, 0));
          await tester.pump();
        }
        await gesture.up();
        await tester.pumpAndSettle();

        expect(controller.isCollapsed(0), isFalse);
        expect(controller.fractions[0] * availableWidth, greaterThan(200.0));
      },
    );

    testWidgets(
      'continuous single-gesture drag from collapsed right pane never drops drag',
      (tester) async {
        final controller = AppSplitPaneController();
        const availableWidth = 900.0 - 28.0;

        await tester.pumpWidget(
          _wrap(
            SizedBox(
              width: 900,
              height: 400,
              child: AppSplitPane.multi(
                controller: controller,
                semanticsIdentifier: 'drag-right-collapsed',
                initialFractions: const [0.25, 0.50, 0.25],
                panes: const [
                  AppSplitPaneItem(
                    title: 'Explorer',
                    minContentExtent: 200,
                    child: Text('Left Pane'),
                  ),
                  AppSplitPaneItem(
                    title: 'Editor',
                    minContentExtent: 220,
                    child: Text('Center Pane'),
                  ),
                  AppSplitPaneItem(
                    title: 'Inspector',
                    minContentExtent: 200,
                    child: Text('Right Pane'),
                  ),
                ],
              ),
            ),
          ),
        );

        // Fully collapse the right pane to 0.0.
        controller.collapse(2, animate: false);
        await tester.pumpAndSettle();
        expect(controller.isCollapsed(2), isTrue);

        // Start ONE continuous pointer gesture on divider 1 and drag 300px left.
        final divider1 = find.byKey(const ValueKey('split-divider-gesture-1'));
        expect(divider1, findsOneWidget);
        final gesture = await tester.startGesture(tester.getCenter(divider1));
        await tester.pump();
        for (var i = 0; i < 12; i++) {
          await gesture.moveBy(const Offset(-25, 0));
          await tester.pump();
        }
        await gesture.up();
        await tester.pumpAndSettle();

        expect(controller.isCollapsed(2), isFalse);
        expect(controller.fractions[2] * availableWidth, greaterThan(200.0));
      },
    );

    testWidgets('backwards-compatible two-pane AppSplitPane resizes via drag', (
      tester,
    ) async {
      double? ratio;
      await tester.pumpWidget(
        _wrap(
          SizedBox(
            width: 514,
            height: 200,
            child: AppSplitPane(
              initialRatio: 0.5,
              onRatioChanged: (r) => ratio = r,
              left: const Text('Left'),
              right: const Text('Right'),
            ),
          ),
        ),
      );

      final divider = find.bySemanticsLabel('Resize divider');
      await tester.drag(divider, const Offset(50, 0));
      await tester.pumpAndSettle();
      expect(ratio, isNotNull);
      expect(ratio!, greaterThan(0.55));
    });
  });

  testWidgets('AppSurfaceCard renders variants and triggers onTap', (
    tester,
  ) async {
    var tapped = 0;
    await tester.pumpWidget(
      _wrap(
        AppSurfaceCard(
          variant: AppSurfaceCardVariant.outlined,
          header: const Text('Header'),
          footer: const Text('Footer'),
          onTap: () => tapped++,
          child: const Text('Body'),
        ),
      ),
    );
    expect(find.text('Header'), findsOneWidget);
    expect(find.text('Body'), findsOneWidget);
    expect(find.text('Footer'), findsOneWidget);
    await tester.tap(find.text('Body'));
    await tester.pump();
    expect(tapped, 1);
  });

  testWidgets('AppDivider renders plain, labeled, and vertical variants', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppDivider(),
            SizedBox(height: 8),
            AppDivider(label: 'OR'),
            SizedBox(height: 8),
            SizedBox(height: 24, child: AppDivider(axis: Axis.vertical)),
          ],
        ),
      ),
    );
    expect(find.text('OR'), findsOneWidget);
  });

  testWidgets('AppTooltip shows floating message & shortcut on hover', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const AppTooltip(
          message: 'Open Search',
          shortcutKeys: ['⌘', 'K'],
          waitDuration: Duration.zero,
          child: Text('Trigger'),
        ),
      ),
    );

    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: Offset.zero);
    await tester.pump();
    await gesture.moveTo(tester.getCenter(find.text('Trigger')));
    await tester.pumpAndSettle();

    expect(find.text('Open Search'), findsOneWidget);
    expect(find.text('⌘'), findsOneWidget);

    await gesture.moveTo(Offset.zero);
    await tester.pumpAndSettle();
    expect(find.text('Open Search'), findsNothing);
  });

  testWidgets('showAppSideDrawer opens and closes cleanly', (tester) async {
    await tester.pumpWidget(
      _wrap(
        Builder(
          builder: (context) => AppButton(
            label: 'Launch Drawer',
            onPressed: () => showAppSideDrawer<void>(
              context: context,
              title: 'Inspector',
              body: const Text('Drawer Body'),
              footer: const Text('Drawer Footer'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Launch Drawer'));
    await tester.pumpAndSettle();
    expect(find.text('Inspector'), findsOneWidget);
    expect(find.text('Drawer Body'), findsOneWidget);
    expect(find.text('Drawer Footer'), findsOneWidget);

    await tester.tap(
      find.byWidgetPredicate(
        (w) => w is AppTooltip && w.message == 'Close drawer',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Drawer Body'), findsNothing);
  });

  testWidgets(
    'showAppConfirmDialog returns true on confirm and false on cancel',
    (tester) async {
      bool? result;
      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (context) => AppButton(
              label: 'Ask Confirm',
              onPressed: () async {
                result = await showAppConfirmDialog(
                  context: context,
                  title: 'Delete Workspace?',
                  message: 'This cannot be undone.',
                  confirmLabel: 'Delete',
                  destructive: true,
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('Ask Confirm'));
      await tester.pumpAndSettle();
      expect(find.text('Delete Workspace?'), findsOneWidget);

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(result, isTrue);

      await tester.tap(find.text('Ask Confirm'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(result, isFalse);
    },
  );

  testWidgets('AppTreeView expands, collapses, and selects nodes', (
    tester,
  ) async {
    String? selected;
    const nodes = [
      AppTreeNode<String>(
        id: 'root',
        label: 'packages',
        children: [
          AppTreeNode<String>(id: 'leaf', label: 'app_split_pane.dart'),
        ],
      ),
    ];

    await tester.pumpWidget(
      _wrap(
        SizedBox(
          width: 260,
          child: StatefulBuilder(
            builder: (context, setState) => AppTreeView<String>(
              nodes: nodes,
              selectedId: selected,
              onSelected: (node) => setState(() => selected = node.id),
            ),
          ),
        ),
      ),
    );

    expect(find.text('packages'), findsOneWidget);
    expect(find.text('app_split_pane.dart'), findsNothing);

    await tester.tap(find.text('packages'));
    await tester.pumpAndSettle();
    expect(find.text('app_split_pane.dart'), findsOneWidget);

    await tester.tap(find.text('app_split_pane.dart'));
    await tester.pumpAndSettle();
    expect(selected, 'leaf');
  });

  testWidgets('AppSegmentedBar renders legend and fires onSegmentTap', (
    tester,
  ) async {
    int? tappedIdx;
    await tester.pumpWidget(
      _wrap(
        SizedBox(
          width: 400,
          child: AppSegmentedBar(
            onSegmentTap: (i) => tappedIdx = i,
            segments: const [
              AppSegmentedBarSegment(label: 'Compute', value: 60),
              AppSegmentedBarSegment(label: 'Storage', value: 40),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Compute'), findsOneWidget);
    expect(find.text('60%'), findsOneWidget);
    expect(find.text('Storage'), findsOneWidget);
    expect(find.text('40%'), findsOneWidget);

    await tester.tap(find.text('Storage'));
    await tester.pump();
    expect(tappedIdx, 1);
  });

  testWidgets('AppFilterBar removes chips and triggers Clear all', (
    tester,
  ) async {
    var filters = const [
      AppFilterChipItem(id: 'env', label: 'Env', value: 'Prod'),
      AppFilterChipItem(id: 'tier', label: 'Tier', value: 'Edge'),
    ];
    String query = '';

    await tester.pumpWidget(
      _wrap(
        SizedBox(
          width: 600,
          child: StatefulBuilder(
            builder: (context, setState) => AppFilterBar(
              searchQuery: query,
              onSearchChanged: (q) => setState(() => query = q),
              activeFilters: filters,
              onRemoveFilter: (chip) => setState(
                () => filters = filters.where((c) => c.id != chip.id).toList(),
              ),
              onClearAll: () => setState(() => filters = const []),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Prod'), findsOneWidget);
    expect(find.text('Edge'), findsOneWidget);

    await tester.tap(find.text('Prod'));
    await tester.pump();
    expect(find.text('Prod'), findsNothing);
    expect(find.text('Edge'), findsOneWidget);

    await tester.tap(find.text('Clear all'));
    await tester.pump();
    expect(find.text('Edge'), findsNothing);
  });

  testWidgets('AppCopyChip copies value and morphs to Copied', (tester) async {
    String? copiedText;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            copiedText = (call.arguments as Map)['text'] as String?;
          }
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );

    await tester.pumpWidget(
      _wrap(
        const AppCopyChip(
          value: 'ws_01j9z8x4m2',
          displayLabel: 'ws_01j9…x4m2',
          copiedDuration: Duration(milliseconds: 200),
        ),
      ),
    );

    expect(find.text('ws_01j9…x4m2'), findsOneWidget);
    final widthBefore = tester.getSize(find.byType(AppCopyChip)).width;
    await tester.tap(find.text('ws_01j9…x4m2'));
    await tester.pump();

    expect(copiedText, 'ws_01j9z8x4m2');
    expect(find.text('Copied'), findsOneWidget);
    final widthAfter = tester.getSize(find.byType(AppCopyChip)).width;
    expect(widthAfter, closeTo(widthBefore, 0.5));

    await tester.pump(const Duration(milliseconds: 250));
    await tester.pumpAndSettle();
    expect(find.text('Copied'), findsNothing);
  });

  testWidgets('AppStatusPill renders all five tones cleanly', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const Wrap(
          spacing: 8,
          children: [
            AppStatusPill(tone: AppStatusTone.operational, pulse: false),
            AppStatusPill(tone: AppStatusTone.building, pulse: false),
            AppStatusPill(tone: AppStatusTone.degraded),
            AppStatusPill(tone: AppStatusTone.paused),
            AppStatusPill(tone: AppStatusTone.offline),
          ],
        ),
      ),
    );

    expect(find.text('Operational'), findsOneWidget);
    expect(find.text('Building'), findsOneWidget);
    expect(find.text('Degraded'), findsOneWidget);
    expect(find.text('Paused'), findsOneWidget);
    expect(find.text('Offline'), findsOneWidget);
  });
}
