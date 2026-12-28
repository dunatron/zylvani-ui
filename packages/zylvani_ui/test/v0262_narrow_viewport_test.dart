import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

Widget _wrap(Widget child) {
  final themeData = ZylvaniThemeData.monoDark();
  return MaterialApp(
    theme: themeData.toMaterialTheme(),
    home: ZylvaniTheme(
      data: themeData,
      child: Scaffold(body: child),
    ),
  );
}

Future<void> _setSize(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _loadInter() async {
  final loader = FontLoader('Inter');
  for (final file in [
    'Inter-Regular.ttf',
    'Inter-Medium.ttf',
    'Inter-SemiBold.ttf',
  ]) {
    loader.addFont(rootBundle.load('assets/fonts/$file'));
  }
  await loader.load();
  final mono = FontLoader('JetBrains Mono')
    ..addFont(rootBundle.load('assets/fonts/JetBrainsMono-Regular.ttf'));
  await mono.load();
}

const _sizes = <Size>[Size(360, 780), Size(390, 844), Size(1440, 900)];

const _items = <AppCommandItem>[
  AppCommandItem(id: 'a', label: 'Go to Issues', group: 'Navigation'),
  AppCommandItem(id: 'b', label: 'Toggle Theme', group: 'Actions'),
  AppCommandItem(id: 'c', label: 'Open settings', group: 'Actions'),
];

void main() {
  setUpAll(_loadInter);

  for (final size in _sizes) {
    final label = '${size.width.toInt()}x${size.height.toInt()}';

    testWidgets('AppCommandPalette footer fits at $label', (tester) async {
      await _setSize(tester, size);
      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  showAppCommandPalette(context: context, items: _items),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Navigate'), findsOneWidget);
      expect(find.text('Select'), findsOneWidget);
      expect(find.text('3 results'), findsOneWidget);

      final palette = tester.getRect(find.byType(AppCommandPalette));
      for (final text in ['Navigate', 'Select', '3 results']) {
        final rect = tester.getRect(find.text(text));
        expect(rect.left, greaterThanOrEqualTo(palette.left - 0.5));
        expect(rect.right, lessThanOrEqualTo(palette.right + 0.5));
      }
    });

    testWidgets(
      'AppCommandPalette footer fits a narrow embedded width at $label',
      (tester) async {
        await _setSize(tester, size);
        await tester.pumpWidget(
          _wrap(
            const Center(
              child: SizedBox(
                width: 240,
                child: AppCommandPalette(items: _items),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final palette = tester.getRect(find.byType(AppCommandPalette));
        final results = tester.getRect(find.text('3 results'));
        expect(results.right, lessThanOrEqualTo(palette.right + 0.5));
      },
    );

    testWidgets('AppPopoverMenu stays inside the viewport at $label', (
      tester,
    ) async {
      await _setSize(tester, size);
      await tester.pumpWidget(
        _wrap(
          Align(
            alignment: Alignment.topRight,
            child: AppPopoverMenu(
              width: 280,
              entries: const [
                AppMenuItem(
                  label: 'Duplicate this workspace view',
                  shortcutKeys: ['⌘', 'D'],
                  subtitle: 'Creates a copy beside the original',
                ),
                AppMenuItem(
                  label: 'Export evidence bundle',
                  shortcutKeys: ['⌘', 'E'],
                ),
                AppMenuDivider(),
                AppMenuItem(label: 'Delete workspace view', destructive: true),
              ],
              builder: (context, toggle, open) =>
                  AppButton(label: 'Menu', onPressed: toggle),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Menu'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final menu = tester.getRect(find.text('Export evidence bundle'));
      expect(menu.left, greaterThanOrEqualTo(0));
      expect(menu.right, lessThanOrEqualTo(size.width));
      final delete = tester.getRect(find.text('Delete workspace view'));
      expect(delete.right, lessThanOrEqualTo(size.width));
    });

    testWidgets('AppMetricTile fits a narrow tile at $label', (tester) async {
      await _setSize(tester, size);
      await tester.pumpWidget(
        _wrap(
          const Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              children: [
                AppMetricTile(
                  label: 'Verification pass rate',
                  value: '99.94',
                  unit: '%',
                  delta: '+4.2%',
                  trend: AppMetricTrend.up,
                  freshness: '2m ago',
                  subtitle: 'vs previous 24 hours',
                  icon: Icons.speed,
                  sparklineValues: [1, 3, 2, 5, 4, 6, 5, 7],
                ),
                SizedBox(height: 12),
                SizedBox(
                  width: 160,
                  child: AppMetricTile(
                    label: 'Open gates awaiting review',
                    value: '128',
                    delta: '-12',
                    trend: AppMetricTrend.down,
                    freshness: 'Updated 14 minutes ago',
                    subtitle: 'Across all repositories',
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final tile = tester.getRect(find.byType(AppMetricTile).last);
      final freshness = tester.getRect(find.text('Updated 14 minutes ago'));
      expect(freshness.right, lessThanOrEqualTo(tile.right + 0.5));
    });

    testWidgets('overlays and navigation fit at $label', (tester) async {
      await _setSize(tester, size);
      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (context) => Column(
              children: [
                TextButton(
                  onPressed: () => showAppModalDialog<void>(
                    context: context,
                    title: 'Edit workspace notification preferences',
                    subtitle:
                        'Choose how updates reach your team across channels',
                    icon: Icons.settings_outlined,
                    body: const Text('Body content that describes the dialog.'),
                    actions: [
                      AppButton(
                        label: 'Cancel',
                        variant: AppButtonVariant.secondary,
                        onPressed: () {},
                      ),
                      AppButton(label: 'Save changes', onPressed: () {}),
                    ],
                  ),
                  child: const Text('modal'),
                ),
                TextButton(
                  onPressed: () => showAppConfirmDialog(
                    context: context,
                    title: 'Delete this project permanently?',
                    message:
                        'This removes every slice, gate, and evidence record. This cannot be undone.',
                    confirmLabel: 'Delete project',
                    cancelLabel: 'Keep project',
                    destructive: true,
                  ),
                  child: const Text('confirm'),
                ),
                TextButton(
                  onPressed: () => showAppBottomSheet<void>(
                    context: context,
                    title: 'Filter and sort workspace activity',
                    subtitle: 'Narrow the feed to the events you care about',
                    footer: Row(
                      children: [
                        AppButton(
                          label: 'Reset filters',
                          variant: AppButtonVariant.secondary,
                          onPressed: () {},
                        ),
                        const Spacer(),
                        AppButton(label: 'Apply filters', onPressed: () {}),
                      ],
                    ),
                    builder: (_) => const Text('Sheet body'),
                  ),
                  child: const Text('sheet'),
                ),
                TextButton(
                  onPressed: () => showAppSideDrawer<void>(
                    context: context,
                    title: 'Slice evidence and review history',
                    subtitle: 'Latest verification run for this slice',
                    footer: Row(
                      children: [
                        AppButton(
                          label: 'Dismiss',
                          variant: AppButtonVariant.secondary,
                          onPressed: () {},
                        ),
                        const Spacer(),
                        AppButton(label: 'Approve slice', onPressed: () {}),
                      ],
                    ),
                    body: const Text('Drawer body'),
                  ),
                  child: const Text('drawer'),
                ),
              ],
            ),
          ),
        ),
      );

      for (final opener in ['modal', 'confirm', 'sheet', 'drawer']) {
        await tester.tap(find.text(opener));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$opener at $label');
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        // Sheets and drawers may ignore Escape; dismiss via barrier if still open.
        if (find.text(opener).evaluate().isEmpty ||
            find.byType(AppModalDialog).evaluate().isNotEmpty ||
            find.byType(AppBottomSheet).evaluate().isNotEmpty ||
            find.byType(AppSideDrawer).evaluate().isNotEmpty) {
          await tester.tapAt(const Offset(4, 4));
          await tester.pumpAndSettle();
        }
        expect(
          tester.takeException(),
          isNull,
          reason: 'dismiss $opener at $label',
        );
      }
    });
  }

  testWidgets('AppSideDrawer opens below 304px without a clamp error', (
    tester,
  ) async {
    await _setSize(tester, const Size(300, 780));
    await tester.pumpWidget(
      _wrap(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showAppSideDrawer<void>(
              context: context,
              title: 'Details',
              body: const Text('Body'),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final drawer = tester.getRect(find.byType(AppSideDrawer));
    expect(drawer.left, greaterThanOrEqualTo(-0.5));
    expect(drawer.right, lessThanOrEqualTo(300.5));
    expect(drawer.width, lessThanOrEqualTo(300.5));
  });

  testWidgets('AppSideDrawer uses the full width on compact phones', (
    tester,
  ) async {
    await _setSize(tester, const Size(360, 780));
    await tester.pumpWidget(
      _wrap(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showAppSideDrawer<void>(
              context: context,
              title: 'Details',
              body: const Text('Body'),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final drawer = tester.getRect(find.byType(AppSideDrawer));
    expect(drawer.width, closeTo(360, 0.5));
  });
}
