import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

Widget _wrap(Widget child, {Size size = const Size(1280, 800)}) {
  return MaterialApp(
    theme: ZylvaniThemeData.monoDark().toMaterialTheme(),
    home: ZylvaniTheme(
      data: ZylvaniThemeData.monoDark(),
      child: Scaffold(
        body: SizedBox(
          width: size.width,
          height: size.height,
          child: child,
        ),
      ),
    ),
  );
}

class _RowItem {
  const _RowItem(this.id, this.title, this.count, this.timestamp);
  final String id;
  final String title;
  final int count;
  final String timestamp;
}

void main() {
  group('AppMasterDetail', () {
    testWidgets('renders side-by-side split on wide width (>= 1024 px)', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const AppMasterDetail(
            master: Text('MASTER_LIST'),
            detail: Text('DETAIL_BODY'),
            detailTitle: 'Item Detail',
          ),
          size: const Size(1200, 700),
        ),
      );

      expect(find.text('MASTER_LIST'), findsOneWidget);
      expect(find.text('DETAIL_BODY'), findsOneWidget);
      expect(find.byType(SelectionArea), findsOneWidget);
    });

    testWidgets('renders slide-over drawer on medium width (720..1023 px)', (
      tester,
    ) async {
      var closed = false;
      await tester.pumpWidget(
        _wrap(
          AppMasterDetail(
            master: const Text('MASTER_LIST'),
            detail: const Text('DETAIL_DRAWER'),
            detailTitle: 'Drawer Title',
            onCloseDetail: () => closed = true,
          ),
          size: const Size(900, 700),
        ),
      );

      expect(find.text('MASTER_LIST'), findsOneWidget);
      expect(find.text('DETAIL_DRAWER'), findsOneWidget);
      expect(find.text('Drawer Title'), findsOneWidget);

      await tester.tap(find.byTooltip('Close (Esc)'));
      await tester.pump();
      expect(closed, isTrue);
    });

    testWidgets('swaps full-page with back bar on narrow width (< 720 px)', (
      tester,
    ) async {
      var closed = false;
      await tester.pumpWidget(
        _wrap(
          AppMasterDetail(
            master: const Text('MASTER_LIST'),
            detail: const Text('DETAIL_PAGE'),
            detailTitle: 'Mobile Detail',
            onCloseDetail: () => closed = true,
          ),
          size: const Size(480, 700),
        ),
      );

      expect(find.text('MASTER_LIST'), findsNothing);
      expect(find.text('DETAIL_PAGE'), findsOneWidget);
      expect(find.text('Back'), findsOneWidget);

      await tester.tap(find.text('Back'));
      await tester.pump();
      expect(closed, isTrue);
    });

    testWidgets('Escape key closes open detail pane', (tester) async {
      var closed = false;
      await tester.pumpWidget(
        _wrap(
          AppMasterDetail(
            master: const Text('MASTER_LIST'),
            detail: const Text('DETAIL_BODY'),
            onCloseDetail: () => closed = true,
          ),
          size: const Size(1200, 700),
        ),
      );

      await tester.sendKeyDownEvent(LogicalKeyboardKey.escape);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.escape);
      await tester.pump();

      expect(closed, isTrue);
    });
  });

  group('AppDataTable', () {
    final items = const [
      _RowItem('iss-1', 'Timeout on checkout', 42, '12:04:01'),
      _RowItem('iss-2', 'Null pointer in worker', 19, '12:05:10'),
      _RowItem('iss-3', 'Cache miss spike', 7, '12:06:22'),
    ];

    List<AppTableColumn<_RowItem>> buildColumns() => [
      AppTableColumn<_RowItem>(
        id: 'title',
        label: 'Title',
        sortable: true,
        flex: 3,
        cellBuilder: (_, r) => Text(r.title),
      ),
      AppTableColumn<_RowItem>(
        id: 'count',
        label: 'Events',
        sortable: true,
        numeric: true,
        width: 96,
        copyValue: (r) => '${r.count}',
        cellBuilder: (_, r) => Text('${r.count}'),
      ),
      AppTableColumn<_RowItem>(
        id: 'ts',
        label: 'Last seen',
        tabular: true,
        width: 110,
        cellBuilder: (_, r) => Text(r.timestamp),
      ),
    ];

    testWidgets('renders link-aware rows and triggers onRowFollow on tap', (
      tester,
    ) async {
      String? followedHref;
      _RowItem? followedRow;

      await tester.pumpWidget(
        _wrap(
          AppDataTable<_RowItem>(
            columns: buildColumns(),
            rows: items,
            rowHref: (r) => '/items/${r.id}',
            onRowFollow: (row, href) {
              followedRow = row;
              followedHref = href;
            },
          ),
        ),
      );

      expect(find.byType(AppLink), findsNWidgets(3));
      expect(find.text('Timeout on checkout'), findsOneWidget);

      await tester.tap(find.text('Null pointer in worker'));
      await tester.pump();

      expect(followedRow?.id, 'iss-2');
      expect(followedHref, '/items/iss-2');
    });

    testWidgets('supports j/k/Enter/x keyboard navigation and sorting', (
      tester,
    ) async {
      final followed = <String>[];
      AppTableSort? currentSort;
      var selected = <_RowItem>{};

      await tester.pumpWidget(
        _wrap(
          StatefulBuilder(
            builder: (context, setState) {
              return AppDataTable<_RowItem>(
                columns: buildColumns(),
                rows: items,
                rowHref: (r) => '/items/${r.id}',
                onRowFollow: (_, href) => followed.add(href),
                sort: currentSort,
                onSortChanged: (s) => setState(() => currentSort = s),
                selectedRows: selected,
                onSelectionChanged: (next) => setState(() => selected = next),
                showColumnControl: true,
              );
            },
          ),
        ),
      );

      // j -> index 0, j -> index 1, x -> select index 1, Enter -> follow index 1
      await tester.sendKeyEvent(LogicalKeyboardKey.keyJ);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyJ);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyX);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();

      expect(selected.map((e) => e.id).toList(), ['iss-2']);
      expect(followed, ['/items/iss-2']);

      // k -> index 0, Enter -> follow index 0
      await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(followed, ['/items/iss-2', '/items/iss-1']);

      // Click sortable header -> ascending then descending
      await tester.tap(find.text('Events'));
      await tester.pump();
      expect(
        currentSort,
        const AppTableSort(
          columnId: 'count',
          direction: AppTableSortDirection.ascending,
        ),
      );

      await tester.tap(find.text('Events'));
      await tester.pump();
      expect(
        currentSort,
        const AppTableSort(
          columnId: 'count',
          direction: AppTableSortDirection.descending,
        ),
      );
    });

    testWidgets('ignores j/k shortcuts while typing in a TextField', (
      tester,
    ) async {
      int? focused;
      await tester.pumpWidget(
        _wrap(
          Column(
            children: [
              const TextField(),
              Expanded(
                child: AppDataTable<_RowItem>(
                  columns: buildColumns(),
                  rows: items,
                  onFocusedIndexChanged: (i) => focused = i,
                ),
              ),
            ],
          ),
        ),
      );

      await tester.tap(find.byType(TextField));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyJ);
      await tester.pump();

      expect(focused, isNull);
    });
  });

  group('AppFilterBar & AppFilterState', () {
    test('AppFilterState round-trips JSON and URL query parameters', () {
      const state = AppFilterState(
        query: 'timeout',
        savedViewId: 'errors',
        filters: [
          AppFilterChipItem(
            id: 'level',
            label: 'level',
            operator: AppFilterOperator.equals,
            value: 'error',
          ),
          AppFilterChipItem(
            id: 'env',
            label: 'env',
            operator: AppFilterOperator.notEquals,
            value: 'staging',
          ),
        ],
      );

      final fromJson = AppFilterState.fromJson(state.toJson());
      expect(fromJson, state);

      final params = state.toQueryParameters();
      expect(params['q'], 'timeout');
      expect(params['view'], 'errors');
      expect(params['f.level'], '=:error');
      expect(params['f.env'], '!=:staging');

      final fromParams = AppFilterState.fromQueryParameters(params);
      expect(fromParams, state);
    });

    testWidgets('renders typed filter chips, saved views, and emits state', (
      tester,
    ) async {
      AppFilterState? lastState;
      AppSavedView? selectedView;

      const views = [
        AppSavedView(
          id: 'errors',
          label: 'Active errors',
          count: 14,
          state: AppFilterState(
            query: '500',
            filters: [
              AppFilterChipItem(
                id: 'status',
                label: 'status',
                operator: AppFilterOperator.equals,
                value: 'unresolved',
              ),
            ],
          ),
        ),
        AppSavedView(id: 'mine', label: 'Assigned to me', count: 3),
      ];

      await tester.pumpWidget(
        _wrap(
          AppFilterBar(
            searchQuery: '',
            savedViews: views,
            activeSavedViewId: 'errors',
            onSavedViewSelected: (v) => selectedView = v,
            onStateChanged: (s) => lastState = s,
            activeFilters: const [
              AppFilterChipItem(
                id: 'status',
                label: 'status',
                operator: AppFilterOperator.equals,
                value: 'unresolved',
              ),
            ],
          ),
        ),
      );

      expect(find.text('Active errors'), findsOneWidget);
      expect(find.text('='), findsOneWidget);
      expect(find.text('unresolved'), findsOneWidget);

      await tester.tap(find.text('Active errors'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Assigned to me'));
      await tester.pumpAndSettle();

      expect(selectedView?.id, 'mine');
      expect(lastState?.savedViewId, 'mine');

      await tester.tap(find.text('Clear all'));
      await tester.pump();
      expect(lastState?.filters, isEmpty);
      expect(lastState?.query, isEmpty);
    });
  });

  group('AppTimeRangePicker (0.24 extensions)', () {
    testWidgets('supports time zone selector and integrated histogram brush', (
      tester,
    ) async {
      final start = DateTime.utc(2026, 12, 26, 0, 0);
      final end = DateTime.utc(2026, 12, 26, 6, 0);
      final controller = ZylvaniTimeDomainController(
        domain: DateTimeRange(start: start, end: end),
      );
      addTearDown(controller.dispose);

      var activeTz = AppTimeZoneOption.utc;
      const plusTwo = AppTimeZoneOption(
        id: 'utc+2',
        label: 'UTC+02:00',
        shortLabel: 'UTC+2',
        offset: Duration(hours: 2),
      );

      await tester.pumpWidget(
        _wrap(
          StatefulBuilder(
            builder: (context, setState) {
              return AppTimeRangePicker(
                controller: controller,
                showTimeZone: true,
                timeZone: activeTz,
                timeZones: const [AppTimeZoneOption.utc, plusTwo],
                onTimeZoneChanged: (tz) => setState(() => activeTz = tz),
                showBrush: true,
                brushBucketValues: const [2, 5, 12, 8, 4, 15, 9, 3],
              );
            },
          ),
        ),
      );

      expect(find.byType(AppTimeRangeBrush), findsOneWidget);
      expect(find.text('UTC'), findsOneWidget);
      expect(find.textContaining('00:00 → 12/26 06:00 UTC'), findsOneWidget);

      await tester.tap(find.text('UTC'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('UTC+02:00'));
      await tester.pumpAndSettle();

      expect(activeTz.id, 'utc+2');
      expect(find.textContaining('02:00 → 12/26 08:00 UTC+2'), findsOneWidget);
    });
  });

  group('AppCodeViewer', () {
    testWidgets(
      'renders selectable monospace JSON with line numbers, wrap, copy, and search',
      (tester) async {
        var copied = false;
        String? clipboardText;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, (call) async {
              if (call.method == 'Clipboard.setData') {
                final args = call.arguments as Map<dynamic, dynamic>;
                clipboardText = args['text'] as String?;
              }
              return null;
            });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, null);
        });

        await tester.pumpWidget(
          _wrap(
            AppCodeViewer(
              code: '{"status":"error","code":503,"message":"error upstream"}',
              language: AppCodeLanguage.json,
              prettyPrintJson: true,
              onCopied: () => copied = true,
            ),
          ),
        );

        expect(find.text('JSON'), findsOneWidget);
        expect(find.byType(SelectableText), findsOneWidget);
        expect(find.text('1'), findsOneWidget);
        expect(find.text('2'), findsOneWidget);

        // Copy
        await tester.tap(find.text('Copy'));
        await tester.pump();
        expect(copied, isTrue);
        expect(find.text('Copied'), findsOneWidget);
        expect(clipboardText, contains('"status": "error"'));

        // Wrap toggle
        await tester.tap(find.text('Wrap'));
        await tester.pump();
        expect(find.byType(SelectableText), findsOneWidget);

        // Search within
        await tester.tap(find.text('Search'));
        await tester.pump();
        await tester.enterText(find.byType(TextField), 'error');
        await tester.pump();
        expect(find.text('1 / 2'), findsOneWidget);

        await tester.tap(find.byTooltip('Next match'));
        await tester.pump();
        expect(find.text('2 / 2'), findsOneWidget);
      },
    );
  });
}
