import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

Widget _harness(Widget child, {Size size = const Size(1200, 800)}) {
  final theme = ZylvaniThemeData.monoDark();
  return MaterialApp(
    theme: theme.toMaterialTheme(),
    builder: (context, c) => ZylvaniTheme(data: theme, child: c!),
    home: MediaQuery(
      data: MediaQueryData(size: size),
      child: Scaffold(body: child),
    ),
  );
}

List<ZylvaniColumn<String>> _columns() => [
  ZylvaniColumn(
    label: 'Name',
    priority: ZylvaniColumnPriority.primary,
    cell: (context, row) => Text(row),
  ),
  ZylvaniColumn(
    label: 'Region',
    cell: (context, row) => Text('region-$row'),
  ),
];

void main() {
  group('DenseListTile', () {
    testWidgets('renders leading, title, subtitle, and trailing', (
      tester,
    ) async {
      await tester.pumpWidget(
        _harness(
          const DenseListTile(
            leading: Icon(Icons.dns),
            title: Text('edge-01'),
            subtitle: Text('Healthy'),
            trailing: Text('12 ms'),
          ),
        ),
      );
      expect(find.byIcon(Icons.dns), findsOneWidget);
      expect(find.text('edge-01'), findsOneWidget);
      expect(find.text('Healthy'), findsOneWidget);
      expect(find.text('12 ms'), findsOneWidget);
    });

    testWidgets('tapping anywhere on the row fires onTap', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _harness(
          DenseListTile(
            title: const Text('worker-02'),
            trailing: const Text('open'),
            onTap: () => taps++,
          ),
        ),
      );
      await tester.tap(find.text('worker-02'));
      await tester.tap(find.text('open'));
      expect(taps, 2);
    });

    testWidgets('row without onTap is inert', (tester) async {
      await tester.pumpWidget(
        _harness(const DenseListTile(title: Text('static'))),
      );
      expect(tester.widget<InkWell>(find.byType(InkWell)).onTap, isNull);
      await tester.tap(find.text('static'));
      expect(tester.takeException(), isNull);
    });
  });

  group('PaginatedSliverList', () {
    testWidgets('builds items with separators and ends with the window line', (
      tester,
    ) async {
      final built = <int>[];
      await tester.pumpWidget(
        _harness(
          CustomScrollView(
            slivers: [
              PaginatedSliverList<String>(
                items: const ['a', 'b', 'c'],
                separatorBuilder: (_, _) => const Divider(key: ValueKey('sep')),
                itemBuilder: (context, item, index) {
                  built.add(index);
                  return Text('item-$item');
                },
              ),
            ],
          ),
        ),
      );
      expect(built, [0, 1, 2]);
      expect(find.text('item-b'), findsOneWidget);
      expect(find.byKey(const ValueKey('sep')), findsNWidgets(2));
      expect(find.text('End of this window'), findsOneWidget);
    });

    testWidgets('empty list shows no window end line', (tester) async {
      await tester.pumpWidget(
        _harness(
          CustomScrollView(
            slivers: [
              PaginatedSliverList<String>(
                items: const [],
                itemBuilder: (context, item, index) => Text(item),
              ),
            ],
          ),
        ),
      );
      expect(find.text('End of this window'), findsNothing);
    });

    testWidgets('showWindowEnd false hides the window end line', (
      tester,
    ) async {
      await tester.pumpWidget(
        _harness(
          CustomScrollView(
            slivers: [
              PaginatedSliverList<String>(
                items: const ['a'],
                showWindowEnd: false,
                itemBuilder: (context, item, index) => Text(item),
              ),
            ],
          ),
        ),
      );
      expect(find.text('a'), findsOneWidget);
      expect(find.text('End of this window'), findsNothing);
    });
  });

  group('ZylvaniDataTable', () {
    testWidgets('row taps report the tapped row', (tester) async {
      final tapped = <String>[];
      await tester.pumpWidget(
        _harness(
          ZylvaniDataTable<String>(
            columns: _columns(),
            rows: const ['alpha', 'beta'],
            showWindowEnd: false,
            onTap: tapped.add,
          ),
        ),
      );
      expect(find.text('region-beta'), findsOneWidget);
      await tester.tap(find.text('beta'));
      expect(tapped, ['beta']);
    });

    testWidgets('selection checkboxes report index and new value', (
      tester,
    ) async {
      final events = <(int, bool)>[];
      await tester.pumpWidget(
        _harness(
          StatefulBuilder(
            builder: (context, setState) => ZylvaniDataTable<String>(
              columns: _columns(),
              rows: const ['alpha', 'beta'],
              showWindowEnd: false,
              selected: const {1},
              onSelect: (i, v) => events.add((i, v)),
            ),
          ),
        ),
      );
      final boxes = find.byType(Checkbox);
      expect(boxes, findsNWidgets(2));
      expect(tester.widget<Checkbox>(boxes.at(1)).value, isTrue);
      await tester.tap(boxes.at(0));
      await tester.tap(boxes.at(1));
      expect(events, [(0, true), (1, false)]);
    });

    testWidgets('empty rows show the empty widget', (tester) async {
      await tester.pumpWidget(
        _harness(
          ZylvaniDataTable<String>(
            columns: _columns(),
            rows: const [],
            empty: const Text('No servers yet'),
          ),
        ),
      );
      expect(find.text('No servers yet'), findsOneWidget);
      expect(find.byType(Checkbox), findsNothing);
    });

    testWidgets('row error shows the message and wires retry', (tester) async {
      var retries = 0;
      await tester.pumpWidget(
        _harness(
          ZylvaniDataTable<String>(
            columns: _columns(),
            rows: const [],
            rowError: 'Could not load servers',
            onRetry: () => retries++,
          ),
        ),
      );
      expect(find.text('Could not load servers'), findsOneWidget);
      await tester.tap(find.text(ListCopy.tryAgain));
      expect(retries, 1);
    });
  });

  group('ZylvaniDataTableSliver', () {
    testWidgets('renders inside a CustomScrollView and reports row taps', (
      tester,
    ) async {
      final tapped = <String>[];
      await tester.pumpWidget(
        _harness(
          CustomScrollView(
            slivers: [
              ZylvaniDataTableSliver<String>(
                columns: _columns(),
                rows: const ['alpha', 'beta', 'gamma'],
                onTap: tapped.add,
              ),
            ],
          ),
        ),
      );
      expect(find.text('Name'), findsOneWidget);
      expect(find.text('gamma'), findsOneWidget);
      expect(find.text('End of this window'), findsOneWidget);
      await tester.tap(find.text('gamma'));
      expect(tapped, ['gamma']);
    });

    testWidgets('empty sliver table shows its empty widget', (tester) async {
      await tester.pumpWidget(
        _harness(
          CustomScrollView(
            slivers: [
              ZylvaniDataTableSliver<String>(
                columns: _columns(),
                rows: const [],
                empty: const Text('Nothing here'),
              ),
            ],
          ),
        ),
      );
      expect(find.text('Nothing here'), findsOneWidget);
    });
  });
}
