import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

Widget _wrap(Widget child, {ZylvaniThemeData? theme, Size? size}) {
  final t = theme ?? ZylvaniThemeData.monoDark();
  final app = MaterialApp(
    theme: t.toMaterialTheme(),
    builder: (context, c) => ZylvaniTheme(data: t, child: c!),
    home: Scaffold(body: child),
  );
  if (size == null) return app;
  return MediaQuery(
    data: MediaQueryData(size: size),
    child: app,
  );
}

void main() {
  group('Sliver primitives', () {
    testWidgets(
      'ZylvaniSliverPage renders header, filter bar, section, and footer',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            ZylvaniSliverPage(
              header: const ZylvaniSliverHeader(
                title: 'Projects',
                subtitle: 'Active Zylvani workspaces',
                breadcrumbs: [
                  AppBreadcrumbItem(label: 'Home'),
                  AppBreadcrumbItem(label: 'Projects'),
                ],
              ),
              filterBar: ZylvaniSliverFilterBar(
                onSearchChanged: (_) {},
                searchHint: 'Find project…',
              ),
              slivers: [
                ZylvaniSliverSection(
                  title: 'Core',
                  count: 2,
                  collapsible: true,
                  sliver: ZylvaniSliverList<String>(
                    items: const ['Desk', 'Build'],
                    itemBuilder: (_, item, _) => ListTile(title: Text(item)),
                  ),
                ),
              ],
              footer: const Text('Page Footer'),
            ),
          ),
        );

        expect(find.text('Projects'), findsWidgets);
        expect(find.text('Active Zylvani workspaces'), findsOneWidget);
        expect(find.text('Desk'), findsOneWidget);
        expect(find.text('Build'), findsOneWidget);
        expect(find.text('Page Footer'), findsOneWidget);

        // Collapse section
        await tester.tap(find.text('Core'));
        await tester.pumpAndSettle();
        expect(find.text('Desk'), findsNothing);

        // Expand section again
        await tester.tap(find.text('Core'));
        await tester.pumpAndSettle();
        expect(find.text('Desk'), findsOneWidget);
      },
    );

    testWidgets(
      'ZylvaniSliverFilterBar preserves search focus while scrolling',
      (tester) async {
        final controller = ScrollController();
        final focusNode = FocusNode();
        String lastQuery = '';
        addTearDown(controller.dispose);
        addTearDown(focusNode.dispose);

        await tester.pumpWidget(
          _wrap(
            ZylvaniSliverPage(
              controller: controller,
              filterBar: ZylvaniSliverFilterBar(
                searchFocusNode: focusNode,
                onSearchChanged: (v) => lastQuery = v,
              ),
              slivers: [
                ZylvaniSliverList<int>(
                  items: List.generate(40, (i) => i),
                  itemBuilder: (_, item, _) =>
                      SizedBox(height: 60, child: Text('Row $item')),
                ),
              ],
            ),
          ),
        );

        await tester.tap(find.byKey(ZylvaniSliverFilterBar.searchFieldKey));
        await tester.pump();
        expect(focusNode.hasFocus, isTrue);

        await tester.enterText(
          find.byKey(ZylvaniSliverFilterBar.searchFieldKey),
          'alpha',
        );
        await tester.pump();
        expect(lastQuery, 'alpha');

        controller.jumpTo(300);
        await tester.pump();
        expect(focusNode.hasFocus, isTrue);
      },
    );

    testWidgets(
      'ZylvaniSliverList handles loading, error+retry, empty, and pagination',
      (tester) async {
        bool retried = false;
        await tester.pumpWidget(
          _wrap(
            ZylvaniSliverPage(
              slivers: [
                ZylvaniSliverList<String>(
                  items: const [],
                  loading: true,
                  loadingLabel: 'Loading items…',
                  itemBuilder: (_, item, _) => Text(item),
                ),
              ],
            ),
          ),
        );
        expect(find.text('Loading items…'), findsOneWidget);

        await tester.pumpWidget(
          _wrap(
            ZylvaniSliverPage(
              slivers: [
                ZylvaniSliverList<String>(
                  items: const [],
                  error: 'Timeout',
                  errorTitle: 'Failed to load',
                  onRetry: () => retried = true,
                  itemBuilder: (_, item, _) => Text(item),
                ),
              ],
            ),
          ),
        );
        expect(find.text('Failed to load'), findsOneWidget);
        await tester.tap(find.text('Try again'));
        await tester.pump();
        expect(retried, isTrue);

        bool loadedMore = false;
        await tester.pumpWidget(
          _wrap(
            ZylvaniSliverPage(
              slivers: [
                ZylvaniSliverList<int>(
                  items: const [1, 2, 3],
                  hasMore: true,
                  onLoadMore: () => loadedMore = true,
                  itemBuilder: (_, item, _) => Text('Item $item'),
                ),
              ],
            ),
          ),
        );
        await tester.pump();
        expect(loadedMore, isTrue);
      },
    );

    testWidgets(
      'ZylvaniSliverCardGrid uses compactItemBuilder below 720px and grid on desktop',
      (tester) async {
        tester.view.physicalSize = const Size(500, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          _wrap(
            ZylvaniSliverPage(
              slivers: [
                ZylvaniSliverCardGrid<String>(
                  items: const ['A', 'B', 'C'],
                  itemBuilder: (_, item, _) => Text('Grid $item'),
                  compactItemBuilder: (_, item, _) => Text('Compact $item'),
                ),
              ],
            ),
          ),
        );
        expect(find.text('Compact A'), findsOneWidget);
        expect(find.text('Grid A'), findsNothing);

        tester.view.physicalSize = const Size(1280, 800);
        await tester.pumpWidget(
          _wrap(
            ZylvaniSliverPage(
              slivers: [
                ZylvaniSliverCardGrid<String>(
                  items: const ['A', 'B', 'C'],
                  itemBuilder: (_, item, _) => Text('Grid $item'),
                  compactItemBuilder: (_, item, _) => Text('Compact $item'),
                ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Grid A'), findsOneWidget);
        expect(find.text('Compact A'), findsNothing);
      },
    );

    testWidgets(
      'ZylvaniSliverState renders empty state without nested scrollables',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            ZylvaniSliverPage(
              slivers: [
                ZylvaniSliverState.empty(
                  title: 'No records',
                  body: 'Nothing matches your query.',
                ),
              ],
            ),
          ),
        );
        expect(find.text('No records'), findsOneWidget);
        expect(find.byType(SliverFillRemaining), findsOneWidget);
      },
    );
  });

  group('ZylvaniDrawer', () {
    testWidgets('showZylvaniDrawer opens and dismisses with Escape key', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (context) => Center(
              child: AppButton(
                label: 'Open Drawer',
                onPressed: () => showZylvaniDrawer<void>(
                  context: context,
                  title: 'Details Drawer',
                  subtitle: 'Inspector panel',
                  body: const Text('Drawer body content'),
                  footer: const Text('Drawer footer'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Drawer'));
      await tester.pumpAndSettle();

      expect(find.text('Details Drawer'), findsOneWidget);
      expect(find.text('Drawer body content'), findsOneWidget);
      expect(find.text('Drawer footer'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Details Drawer'), findsNothing);
    });
  });
}
