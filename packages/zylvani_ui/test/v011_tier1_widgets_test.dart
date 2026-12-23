import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

Widget _wrap(
  Widget child, {
  Brightness brightness = Brightness.dark,
  double textScale = 1.0,
}) {
  final themeData = brightness == Brightness.dark
      ? ZylvaniThemeData.monoDark()
      : ZylvaniThemeData.monoLight();
  return ZylvaniTheme(
    data: themeData,
    child: MaterialApp(
      theme: themeData.toMaterialTheme(),
      builder: (context, widget) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: widget!,
      ),
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: child,
        ),
      ),
    ),
  );
}

void main() {
  group('v0.11.0 Tier 1 Flutter Primitives', () {
    testWidgets(
      'AppCombobox filters, selects multi chips, and closes on Escape',
      (tester) async {
        List<String> selected = ['alpha'];
        await tester.pumpWidget(
          StatefulBuilder(
            builder: (context, setState) => _wrap(
              AppCombobox<String>(
                semanticsIdentifier: 'test-combobox',
                multiSelect: true,
                selectedValues: selected,
                items: const [
                  AppComboboxItem(value: 'alpha', label: 'Alpha Node'),
                  AppComboboxItem(value: 'beta', label: 'Beta Node'),
                  AppComboboxItem(value: 'gamma', label: 'Gamma Node'),
                ],
                onMultiChanged: (v) => setState(() => selected = v),
              ),
            ),
          ),
        );

        expect(find.text('Alpha Node'), findsOneWidget);
        await tester.tap(
          find
                  .byKey(const ValueKey('test-combobox-trigger'))
                  .evaluate()
                  .isNotEmpty
              ? find.byKey(const ValueKey('test-combobox-trigger'))
              : find.text('Alpha Node'),
        );
        await tester.pumpAndSettle();

        // Search filters down to Beta Node
        await tester.enterText(find.byType(TextField), 'beta');
        await tester.pumpAndSettle();
        expect(find.text('Beta Node'), findsOneWidget);
        expect(find.text('Gamma Node'), findsNothing);

        // Enter selects highlighted item
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(selected, containsAll(['alpha', 'beta']));

        // Escape closes popover
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.byType(TextField), findsNothing);
      },
    );

    testWidgets(
      'AppContextMenu opens on right-click, supports keyboard & Escape',
      (tester) async {
        var triggered = '';
        await tester.pumpWidget(
          _wrap(
            AppContextMenu(
              items: [
                AppContextMenuItem(
                  label: 'Rename',
                  shortcutKeys: const ['⌘', 'R'],
                  onSelected: () => triggered = 'rename',
                ),
                const AppContextMenuDivider(),
                AppContextMenuItem(
                  label: 'Delete',
                  destructive: true,
                  onSelected: () => triggered = 'delete',
                ),
              ],
              child: const SizedBox(
                width: 240,
                height: 120,
                child: Center(child: Text('Context Target')),
              ),
            ),
          ),
        );

        // Right-click opens menu
        final target = tester.getCenter(find.text('Context Target'));
        await tester.tapAt(target, buttons: kSecondaryMouseButton);
        await tester.pumpAndSettle();
        expect(find.text('Rename'), findsOneWidget);
        expect(find.text('Delete'), findsOneWidget);

        // ArrowDown moves to Delete, Enter activates it
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(triggered, 'delete');

        // Re-open and dismiss with Escape
        await tester.tapAt(target, buttons: kSecondaryMouseButton);
        await tester.pumpAndSettle();
        expect(find.text('Rename'), findsOneWidget);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.text('Rename'), findsNothing);
      },
    );

    testWidgets(
      'AppInlineEdit validates, cancels on Escape, commits on Enter',
      (tester) async {
        String value = 'Initial Title';
        await tester.pumpWidget(
          StatefulBuilder(
            builder: (context, setState) => _wrap(
              AppInlineEdit(
                semanticsIdentifier: 'test-inline-edit',
                value: value,
                validator: (v) => v.length < 3 ? 'Too short' : null,
                onSave: (next) async {
                  setState(() => value = next);
                },
              ),
            ),
          ),
        );

        await tester.tap(find.text('Initial Title'));
        await tester.pumpAndSettle();
        expect(find.byType(TextField), findsOneWidget);

        // Validation blocks too-short input
        await tester.enterText(find.byType(TextField), 'ab');
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(find.text('Too short'), findsOneWidget);
        expect(value, 'Initial Title');

        // Escape cancels and restores
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.byType(TextField), findsNothing);
        expect(find.text('Initial Title'), findsOneWidget);

        // Valid edit commits on Enter
        await tester.tap(find.text('Initial Title'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'Updated Title');
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(value, 'Updated Title');
      },
    );

    testWidgets(
      'AppDateRangePicker applies presets, clears, and dismisses on Escape',
      (tester) async {
        DateTimeRange? range;
        await tester.pumpWidget(
          StatefulBuilder(
            builder: (context, setState) => _wrap(
              AppDateRangePicker(
                semanticsIdentifier: 'test-date-range',
                value: range,
                onChanged: (r) => setState(() => range = r),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Select date range'));
        await tester.pumpAndSettle();
        expect(find.text('Last 7 days'), findsOneWidget);

        await tester.tap(find.text('Last 7 days'));
        await tester.pumpAndSettle();
        expect(range, isNotNull);
        expect(range!.duration.inDays, 6);

        // Open again and dismiss with Escape
        await tester.tap(find.byIcon(Icons.calendar_today_outlined));
        await tester.pumpAndSettle();
        expect(find.text('PRESETS'), findsOneWidget);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.text('PRESETS'), findsNothing);
      },
    );

    testWidgets(
      'AppEmptyState & AppErrorState render framed with expandable details',
      (tester) async {
        var retried = false;
        await tester.pumpWidget(
          _wrap(
            Column(
              children: [
                AppEmptyState(
                  framed: true,
                  compact: true,
                  title: 'Nothing here',
                  body: 'Create your first item to get started.',
                  primaryLabel: 'Create',
                  onPrimary: () {},
                  secondaryLabel: 'Import',
                  onSecondary: () {},
                ),
                const SizedBox(height: 12),
                AppErrorState(
                  framed: true,
                  title: 'Sync failed',
                  body: 'Could not reach the build collector.',
                  technicalDetails: 'HTTP 503 Service Unavailable',
                  onRetry: () => retried = true,
                ),
              ],
            ),
          ),
        );

        expect(find.text('Create'), findsOneWidget);
        expect(find.text('Import'), findsOneWidget);
        expect(find.text('Technical details'), findsOneWidget);

        await tester.tap(find.text('Technical details'));
        await tester.pumpAndSettle();
        expect(find.text('HTTP 503 Service Unavailable'), findsOneWidget);

        await tester.tap(find.text('Try again'));
        await tester.pumpAndSettle();
        expect(retried, isTrue);
      },
    );

    testWidgets('AppBottomSheet opens and dismisses on Escape', (tester) async {
      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (context) => AppButton(
              label: 'Launch Sheet',
              onPressed: () => showAppBottomSheet<void>(
                context: context,
                title: 'Release Sheet',
                subtitle: 'Confirm deployment',
                footer: AppButton(
                  label: 'Done',
                  onPressed: () => Navigator.of(context).pop(),
                ),
                builder: (_) => const Text('Sheet body content'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Launch Sheet'));
      await tester.pumpAndSettle();
      expect(find.text('Release Sheet'), findsOneWidget);
      expect(find.text('Sheet body content'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Release Sheet'), findsNothing);
    });

    testWidgets(
      'ZylvaniDataTable v2 supports inline search, resize handles, and bulk bar',
      (tester) async {
        final selected = <int>{0};
        var cleared = false;
        await tester.pumpWidget(
          StatefulBuilder(
            builder: (context, setState) => _wrap(
              ZylvaniDataTable<String>(
                resizableColumns: true,
                searchable: true,
                filterHint: 'Filter nodes…',
                showWindowEnd: false,
                rows: const ['edge-01', 'worker-02', 'vault-03'],
                selected: selected,
                onSelect: (i, v) => setState(() {
                  if (v) {
                    selected.add(i);
                  } else {
                    selected.remove(i);
                  }
                }),
                onClearSelection: () => setState(() {
                  selected.clear();
                  cleared = true;
                }),
                bulkActions: [AppButton(label: 'Archive', onPressed: () {})],
                columns: [
                  ZylvaniColumn(
                    label: 'Node',
                    priority: ZylvaniColumnPriority.primary,
                    cell: (ctx, r) => Text(r),
                  ),
                  ZylvaniColumn(
                    label: 'State',
                    cell: (ctx, r) => const Text('Healthy'),
                  ),
                ],
              ),
            ),
          ),
        );

        expect(find.text('1 selected'), findsOneWidget);
        expect(find.text('Archive'), findsOneWidget);

        // Filter rows
        await tester.enterText(find.byType(TextField), 'vault');
        await tester.pumpAndSettle();
        expect(find.text('vault-03'), findsOneWidget);
        expect(find.text('edge-01'), findsNothing);

        // Clear selection from bulk bar
        await tester.tap(find.text('Clear'));
        await tester.pumpAndSettle();
        expect(cleared, isTrue);
        expect(find.text('1 selected'), findsNothing);
      },
    );

    testWidgets(
      'All v0.11.0 primitives render cleanly in Light & Dark at 2.0x text scale',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        for (final brightness in [Brightness.dark, Brightness.light]) {
          await tester.pumpWidget(
            _wrap(
              brightness: brightness,
              textScale: 2.0,
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppCombobox<String>(
                    multiSelect: true,
                    selectedValues: const ['a'],
                    items: const [AppComboboxItem(value: 'a', label: 'Alpha')],
                    onMultiChanged: (_) {},
                  ),
                  const SizedBox(height: 12),
                  AppInlineEdit(value: 'Inline Label', onSave: (_) {}),
                  const SizedBox(height: 12),
                  AppDateRangePicker(onChanged: (_) {}),
                  const SizedBox(height: 12),
                  const AppEmptyState(
                    framed: true,
                    title: 'Empty',
                    body: 'No items yet.',
                    primaryLabel: 'Add',
                  ),
                  const SizedBox(height: 12),
                  const AppErrorState(
                    framed: true,
                    title: 'Error',
                    body: 'Something failed.',
                    technicalDetails: 'ERR_TIMEOUT',
                  ),
                  const SizedBox(height: 12),
                  ZylvaniDataTable<String>(
                    searchable: true,
                    resizableColumns: true,
                    showWindowEnd: false,
                    rows: const ['row-1'],
                    selected: const {0},
                    onSelect: (_, _) {},
                    bulkActions: [AppButton(label: 'Run', onPressed: () {})],
                    columns: [
                      ZylvaniColumn(
                        label: 'Name',
                        priority: ZylvaniColumnPriority.primary,
                        cell: (_, r) => Text(r),
                      ),
                      ZylvaniColumn(
                        label: 'Kind',
                        cell: (_, r) => const Text('Core'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      },
    );
  });
}
