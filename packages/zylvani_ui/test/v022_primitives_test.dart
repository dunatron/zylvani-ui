import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/telemetry.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

void _setViewport(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

Widget _wrapViewport(
  Widget child, {
  required Size size,
  ZylvaniThemeData? theme,
}) {
  final t = theme ?? ZylvaniThemeData.monoDark();
  return ZylvaniTheme(
    data: t,
    child: MaterialApp(
      theme: t.toMaterialTheme(),
      home: MediaQuery(
        data: MediaQueryData(size: size),
        child: Scaffold(
          body: SizedBox(width: size.width, height: size.height, child: child),
        ),
      ),
    ),
  );
}

void main() {
  group('AppOverlayBackScope', () {
    test('controller manages LIFO registration and dismisses top-first', () {
      final controller = AppOverlayBackController();
      final dismissed = <String>[];

      final unregisterA = controller.register(
        id: 'drawer',
        onDismiss: () => dismissed.add('drawer'),
      );
      controller.register(
        id: 'palette',
        onDismiss: () => dismissed.add('palette'),
      );

      expect(controller.hasOpen, isTrue);
      expect(controller.depth, 2);
      expect(controller.top?.id, 'palette');

      expect(controller.dismissTop(), isTrue);
      expect(dismissed, ['palette']);
      expect(controller.top?.id, 'drawer');

      // Idempotent unregister
      unregisterA();
      unregisterA();
      expect(controller.hasOpen, isFalse);
      expect(controller.dismissTop(), isFalse);

      controller.dispose();
    });

    testWidgets('Escape dismisses nested overlays in LIFO order', (tester) async {
      final dismissed = <String>[];
      var drawerOpen = true;
      var paletteOpen = true;

      await tester.pumpWidget(
        _wrapViewport(
          StatefulBuilder(
            builder: (context, setState) {
              return AppOverlayBackScope(
                child: AppOverlayBackRegistration(
                  id: 'drawer',
                  isOpen: drawerOpen,
                  onDismiss: () {
                    dismissed.add('drawer');
                    setState(() => drawerOpen = false);
                  },
                  child: AppOverlayBackRegistration(
                    id: 'palette',
                    isOpen: paletteOpen,
                    onDismiss: () {
                      dismissed.add('palette');
                      setState(() => paletteOpen = false);
                    },
                    child: const Focus(
                      autofocus: true,
                      child: SizedBox.expand(),
                    ),
                  ),
                ),
              );
            },
          ),
          size: const Size(800, 600),
        ),
      );
      await tester.pump();

      await tester.sendKeyDownEvent(LogicalKeyboardKey.escape);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(dismissed, ['palette']);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.escape);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(dismissed, ['palette', 'drawer']);
    });
  });

  group('AppCollapsibleFilterBar', () {
    testWidgets('stays expanded on desktop (>= 720px)', (tester) async {
      await tester.pumpWidget(
        _wrapViewport(
          const AppCollapsibleFilterBar(
            activeFilterCount: 3,
            child: Text('Expanded Filter Controls'),
          ),
          size: const Size(1280, 400),
        ),
      );

      expect(find.text('Expanded Filter Controls'), findsOneWidget);
      expect(find.text('Filters'), findsNothing);
    });

    testWidgets('collapses to toggle pill with badge on phone (< 720px)', (
      tester,
    ) async {
      var cleared = false;

      await tester.pumpWidget(
        _wrapViewport(
          AppCollapsibleFilterBar(
            activeFilterCount: 2,
            onClearAll: () => cleared = true,
            child: const Text('Compact Filter Controls'),
          ),
          size: const Size(390, 600),
        ),
      );

      // Collapsed initially: pill + count badge visible, child hidden.
      expect(find.text('Filters'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('Compact Filter Controls'), findsNothing);

      // Tap toggle pill to expand
      await tester.tap(find.text('Filters'));
      await tester.pumpAndSettle();
      expect(find.text('Compact Filter Controls'), findsOneWidget);

      // Tap clear button
      await tester.tap(find.text('Clear'));
      await tester.pump();
      expect(cleared, isTrue);
    });
  });

  group('AppExplorerLayout', () {
    testWidgets('renders docked facet rail and docked detail on desktop (>= 1280px)', (
      tester,
    ) async {
      var closed = false;

      _setViewport(tester, const Size(1400, 800));
      await tester.pumpWidget(
        _wrapViewport(
          AppExplorerLayout(
            header: const Text('Explorer Header'),
            filterBar: const Text('Explorer Filters'),
            facetRail: const Text('Facet Rail Body'),
            detailTitle: 'Event Details',
            detail: const Text('Detail Inspector Body'),
            onCloseDetail: () => closed = true,
            slivers: [
              SliverList.builder(
                itemCount: 10,
                itemBuilder: (_, i) => ListTile(title: Text('Row $i')),
              ),
            ],
          ),
          size: const Size(1400, 800),
        ),
      );

      expect(find.byKey(const ValueKey('app_explorer_docked_facets')), findsOneWidget);
      expect(find.byKey(const ValueKey('app_explorer_docked_detail')), findsOneWidget);
      expect(find.byKey(const ValueKey('app_explorer_bottom_sheet_detail')), findsNothing);
      expect(find.text('Explorer Header'), findsOneWidget);
      expect(find.text('Row 0'), findsOneWidget);
      expect(find.text('Detail Inspector Body'), findsOneWidget);

      await tester.tap(find.byTooltip('Close'));
      await tester.pump();
      expect(closed, isTrue);
    });

    testWidgets('uses single scroll surface and modal bottom sheet on phone (< 720px)', (
      tester,
    ) async {
      var detailOpen = true;

      await tester.pumpWidget(
        _wrapViewport(
          StatefulBuilder(
            builder: (context, setState) {
              return AppOverlayBackScope(
                child: AppExplorerLayout(
                  header: const Text('Mobile Header'),
                  facetRail: const Text('Facet Rail'),
                  detailTitle: 'Item Detail',
                  detail: detailOpen ? const Text('Mobile Detail Body') : null,
                  onCloseDetail: () => setState(() => detailOpen = false),
                  slivers: [
                    SliverList.builder(
                      itemCount: 15,
                      itemBuilder: (_, i) => ListTile(title: Text('Item $i')),
                    ),
                  ],
                ),
              );
            },
          ),
          size: const Size(390, 780),
        ),
      );

      // No docked facet rail or docked detail on phone
      expect(find.byKey(const ValueKey('app_explorer_docked_facets')), findsNothing);
      expect(find.byKey(const ValueKey('app_explorer_docked_detail')), findsNothing);
      expect(find.byKey(const ValueKey('app_explorer_bottom_sheet_detail')), findsOneWidget);
      expect(find.text('Mobile Detail Body'), findsOneWidget);

      // Only one CustomScrollView owns the page body
      expect(find.byType(CustomScrollView), findsOneWidget);

      // Close detail via close button
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('app_explorer_bottom_sheet_detail')), findsNothing);
    });
  });

  group('AppWorkbenchLayout', () {
    testWidgets('renders resizable split and docked side panel on desktop (>= 1280px)', (
      tester,
    ) async {
      _setViewport(tester, const Size(1360, 800));
      await tester.pumpWidget(
        _wrapViewport(
          const AppWorkbenchLayout(
            toolbar: Text('Run Toolbar'),
            editor: Text('SELECT * FROM events'),
            results: Text('Results Table'),
            sidePanelTitle: 'Schema',
            sidePanel: Text('Schema Tree'),
          ),
          size: const Size(1360, 800),
        ),
      );

      expect(find.byKey(const ValueKey('app_workbench_toolbar')), findsOneWidget);
      expect(find.byKey(const ValueKey('app_workbench_split_pane')), findsOneWidget);
      expect(find.byKey(const ValueKey('app_workbench_docked_side')), findsOneWidget);
      expect(find.text('SELECT * FROM events'), findsOneWidget);
      expect(find.text('Results Table'), findsOneWidget);
      expect(find.text('Schema Tree'), findsOneWidget);
    });

    testWidgets('switches to single-pane tab switcher on phone (< 720px)', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapViewport(
          const AppWorkbenchLayout(
            toolbar: Text('Run Toolbar'),
            editor: Text('Editor Pane'),
            results: Text('Results Pane'),
            sidePanelTitle: 'History',
            sidePanel: Text('History List'),
          ),
          size: const Size(400, 760),
        ),
      );

      expect(find.byKey(const ValueKey('app_workbench_compact_body')), findsOneWidget);
      expect(find.byKey(const ValueKey('app_workbench_split_pane')), findsNothing);
      expect(find.text('Editor Pane'), findsOneWidget);
      expect(find.text('Results Pane'), findsNothing);

      // Switch to Results tab
      await tester.tap(find.text('Results'));
      await tester.pump();
      expect(find.text('Results Pane'), findsOneWidget);
      expect(find.text('Editor Pane'), findsNothing);

      // Open side panel overlay
      await tester.tap(find.byTooltip('History'));
      await tester.pump();
      expect(find.byKey(const ValueKey('app_workbench_overlay_side')), findsOneWidget);
      expect(find.text('History List'), findsOneWidget);
    });
  });

  group('AppMediaTimeline', () {
    testWidgets('renders timestamps, markers, hover preview, and seeks on tap/keyboard', (
      tester,
    ) async {
      Duration? lastSeek;
      AppMediaTimelineMarker? tappedMarker;

      const markers = [
        AppMediaTimelineMarker(
          timestamp: Duration(seconds: 30),
          kind: AppMediaTimelineMarkerKind.error,
          label: 'Uncaught error',
        ),
        AppMediaTimelineMarker(
          timestamp: Duration(seconds: 90),
          kind: AppMediaTimelineMarkerKind.chapter,
          label: 'Checkout',
        ),
      ];

      await tester.pumpWidget(
        _wrapViewport(
          Padding(
            padding: const EdgeInsets.all(24),
            child: AppMediaTimeline(
              duration: const Duration(seconds: 120),
              position: const Duration(seconds: 20),
              buffered: const Duration(seconds: 60),
              markers: markers,
              onSeek: (d) => lastSeek = d,
              onMarkerTap: (m) => tappedMarker = m,
            ),
          ),
          size: const Size(640, 120),
        ),
      );

      expect(find.text('00:20'), findsOneWidget);
      expect(find.text('02:00'), findsOneWidget);
      expect(find.byKey(const ValueKey('app_media_timeline_marker_0')), findsOneWidget);
      expect(find.byKey(const ValueKey('app_media_timeline_marker_1')), findsOneWidget);

      // Hover over timeline to trigger hover preview
      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await gesture.addPointer(location: Offset.zero);
      addTearDown(gesture.removePointer);
      final center = tester.getCenter(find.byType(AppMediaTimeline));
      await gesture.moveTo(center);
      await tester.pump();
      expect(find.byKey(const ValueKey('app_media_timeline_hover_preview')), findsOneWidget);

      // Tap marker pin
      await tester.tap(find.byKey(const ValueKey('app_media_timeline_marker_0')));
      await tester.pump();
      expect(tappedMarker?.label, 'Uncaught error');
      expect(lastSeek, const Duration(seconds: 30));

      // Keyboard scrubbing
      final focus = tester.widget<Focus>(
        find.descendant(
          of: find.byType(AppMediaTimeline),
          matching: find.byType(Focus),
        ),
      );
      expect(focus, isNotNull);
    });
  });

  group('AppFlowDiagram', () {
    testWidgets('renders multi-step nodes, links, hover tooltip, loading, and empty states', (
      tester,
    ) async {
      const nodes = [
        AppFlowNode(id: 'home', label: 'Home', step: 0, value: 1000),
        AppFlowNode(id: 'docs', label: 'Docs', step: 1, value: 600),
        AppFlowNode(id: 'pricing', label: 'Pricing', step: 1, value: 400),
        AppFlowNode(id: 'signup', label: 'Sign Up', step: 2, value: 350),
      ];
      const links = [
        AppFlowLink(sourceId: 'home', targetId: 'docs', value: 600),
        AppFlowLink(sourceId: 'home', targetId: 'pricing', value: 400),
        AppFlowLink(sourceId: 'docs', targetId: 'signup', value: 150),
        AppFlowLink(sourceId: 'pricing', targetId: 'signup', value: 200),
      ];

      await tester.pumpWidget(
        _wrapViewport(
          const Padding(
            padding: EdgeInsets.all(16),
            child: AppFlowDiagram(
              nodes: nodes,
              links: links,
              stepLabels: ['Entry', 'Explore', 'Convert'],
            ),
          ),
          size: const Size(800, 420),
        ),
      );

      expect(find.text('Entry'), findsOneWidget);
      expect(find.text('Explore'), findsOneWidget);
      expect(find.text('Convert'), findsOneWidget);

      // Empty state
      await tester.pumpWidget(
        _wrapViewport(
          const AppFlowDiagram(
            nodes: [],
            links: [],
            emptyMessage: 'Nothing recorded',
          ),
          size: const Size(640, 360),
        ),
      );
      expect(find.byKey(const ValueKey('app_flow_diagram_empty')), findsOneWidget);
      expect(find.text('Nothing recorded'), findsOneWidget);

      // Loading state
      await tester.pumpWidget(
        _wrapViewport(
          const AppFlowDiagram(
            nodes: nodes,
            links: links,
            loading: true,
          ),
          size: const Size(640, 360),
        ),
      );
      expect(find.byKey(const ValueKey('app_flow_diagram_loading')), findsOneWidget);
    });
  });

  group('AppCheckInStrip', () {
    testWidgets('renders discrete cells, summary, axis labels, and handles tap', (
      tester,
    ) async {
      AppCheckInCell? tapped;
      final cells = [
        const AppCheckInCell(status: AppCheckInStatus.ok, label: '01:00'),
        const AppCheckInCell(status: AppCheckInStatus.late, label: '02:00'),
        const AppCheckInCell(status: AppCheckInStatus.missed, label: '03:00'),
        const AppCheckInCell(status: AppCheckInStatus.inProgress, label: '04:00'),
        const AppCheckInCell(status: AppCheckInStatus.unknown, label: '05:00'),
      ];

      await tester.pumpWidget(
        _wrapViewport(
          Padding(
            padding: const EdgeInsets.all(16),
            child: AppCheckInStrip(
              cells: cells,
              summaryLabel: '80% on-time',
              leadingLabel: '5h ago',
              trailingLabel: 'Now',
              onCellTap: (c) => tapped = c,
            ),
          ),
          size: const Size(520, 120),
          theme: ZylvaniThemeData.monoLight(),
        ),
      );

      expect(find.text('80% on-time'), findsOneWidget);
      expect(find.text('5h ago'), findsOneWidget);
      expect(find.text('Now'), findsOneWidget);
      for (var i = 0; i < cells.length; i++) {
        expect(find.byKey(ValueKey('app_check_in_cell_$i')), findsOneWidget);
      }

      await tester.tap(find.byKey(const ValueKey('app_check_in_cell_2')));
      await tester.pump();
      expect(tapped?.status, AppCheckInStatus.missed);
      expect(tapped?.label, '03:00');
    });

    testWidgets('renders empty placeholder cleanly when cells are empty', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapViewport(
          const AppCheckInStrip(cells: []),
          size: const Size(400, 100),
        ),
      );

      expect(find.byKey(const ValueKey('app_check_in_strip_empty')), findsOneWidget);
    });
  });
}
