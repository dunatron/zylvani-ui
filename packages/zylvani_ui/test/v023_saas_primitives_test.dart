import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:url_launcher/link.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

Widget _wrap(Widget child, {bool dark = true}) {
  final themeData = dark ? ZylvaniThemeData.monoDark() : ZylvaniThemeData.monoLight();
  return MaterialApp(
    theme: themeData.toMaterialTheme(),
    home: ZylvaniTheme(
      data: themeData,
      child: Scaffold(body: child),
    ),
  );
}

void main() {
  group('ZylvaniBreakpoints canonical scale', () {
    test('enforces 720 / 1024 / 1280 / 1440 stops and helpers', () {
      expect(ZylvaniBreakpoints.compactMax, 720);
      expect(ZylvaniBreakpoints.splitMin, 1024);
      expect(ZylvaniBreakpoints.expandedMin, 1280);
      expect(ZylvaniBreakpoints.largeMin, 1440);

      expect(ZylvaniBreakpoints.isCompact(390), isTrue);
      expect(ZylvaniBreakpoints.isCompact(719), isTrue);
      expect(ZylvaniBreakpoints.isCompact(720), isFalse);

      expect(ZylvaniBreakpoints.isMedium(720), isTrue);
      expect(ZylvaniBreakpoints.isMedium(1024), isTrue);
      expect(ZylvaniBreakpoints.isMedium(1279), isTrue);
      expect(ZylvaniBreakpoints.isMedium(1280), isFalse);

      expect(ZylvaniBreakpoints.isSplit(1023), isFalse);
      expect(ZylvaniBreakpoints.isSplit(1024), isTrue);

      expect(ZylvaniBreakpoints.isExpanded(1279), isFalse);
      expect(ZylvaniBreakpoints.isExpanded(1280), isTrue);

      expect(ZylvaniBreakpoints.isLarge(1439), isFalse);
      expect(ZylvaniBreakpoints.isLarge(1440), isTrue);

      expect(ZylvaniLayoutSize.fromWidth(390), ZylvaniLayoutSize.compact);
      expect(ZylvaniLayoutSize.fromWidth(720), ZylvaniLayoutSize.medium);
      expect(ZylvaniLayoutSize.fromWidth(1024), ZylvaniLayoutSize.medium);
      expect(ZylvaniLayoutSize.fromWidth(1280), ZylvaniLayoutSize.expanded);
      expect(ZylvaniLayoutSize.fromWidth(1440), ZylvaniLayoutSize.large);
    });
  });

  group('AppLink', () {
    testWidgets('renders real url_launcher Link with href and invokes onFollow', (
      tester,
    ) async {
      var followed = 0;
      await tester.pumpWidget(
        _wrap(
          Center(
            child: AppLink(
              href: '/o/acme/issues',
              onFollow: () => followed++,
              child: const Text('Issues'),
            ),
          ),
        ),
      );

      final link = tester.widget<Link>(find.byType(Link));
      expect(link.uri, Uri.parse('/o/acme/issues'));
      expect(link.target, LinkTarget.defaultTarget);

      await tester.tap(find.text('Issues'));
      await tester.pump();
      expect(followed, 1);
    });

    testWidgets('supports onNavigate alias, blank target, and disabled state', (
      tester,
    ) async {
      var navigated = 0;
      await tester.pumpWidget(
        _wrap(
          Column(
            children: [
              AppLink(
                href: 'https://docs.zylvani.com',
                target: AppLinkTarget.blank,
                onNavigate: () => navigated++,
                child: const Text('Docs'),
              ),
              AppLink(
                href: '/o/acme/disabled',
                enabled: false,
                onFollow: () => navigated += 10,
                child: const Text('Disabled'),
              ),
            ],
          ),
        ),
      );

      final links = tester.widgetList<Link>(find.byType(Link)).toList();
      expect(links[0].uri, Uri.parse('https://docs.zylvani.com'));
      expect(links[0].target, LinkTarget.blank);
      expect(links[1].uri, isNull);

      await tester.tap(find.text('Docs'));
      await tester.tap(find.text('Disabled'));
      await tester.pump();
      expect(navigated, 1);
    });

    testWidgets('suppresses plain-click navigation when pointer drags (selection)', (
      tester,
    ) async {
      var followed = 0;
      await tester.pumpWidget(
        _wrap(
          Center(
            child: AppLink(
              href: '/o/acme/logs/123',
              onFollow: () => followed++,
              child: const Padding(
                padding: EdgeInsets.all(24),
                child: Text('Selectable log row'),
              ),
            ),
          ),
        ),
      );

      final center = tester.getCenter(find.text('Selectable log row'));
      final gesture = await tester.startGesture(center);
      await gesture.moveBy(const Offset(40, 0));
      await gesture.up();
      await tester.pump();
      expect(followed, 0);
    });

    testWidgets('supports custom builder', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        _wrap(
          AppLink(
            href: '/o/acme/traces',
            onFollow: () => tapped = true,
            builder: (context, follow) => TextButton(
              onPressed: follow,
              child: const Text('Open traces'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open traces'));
      await tester.pump();
      expect(tapped, isTrue);
    });
  });

  group('AppAsyncBody', () {
    testWidgets('delays skeleton until skeletonDelay elapses', (tester) async {
      await tester.pumpWidget(
        _wrap(
          AppAsyncBody<List<String>>(
            isLoading: true,
            skeletonDelay: const Duration(milliseconds: 150),
            skeletonBuilder: (_) => const Text('SKELETON'),
            builder: (_, data) => Text('DATA: ${data.length}'),
          ),
        ),
      );

      expect(find.text('SKELETON'), findsNothing);
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('SKELETON'), findsNothing);
      await tester.pump(const Duration(milliseconds: 60));
      expect(find.text('SKELETON'), findsOneWidget);
    });

    testWidgets('keeps stale data visible and shows TopProgressBar on reload', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          AppAsyncBody<List<String>>(
            data: const ['row-1', 'row-2'],
            isLoading: true,
            skipLoadingOnReload: true,
            skeletonBuilder: (_) => const Text('SKELETON'),
            builder: (_, data) => Text('COUNT:${data.length}'),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('COUNT:2'), findsOneWidget);
      expect(find.text('SKELETON'), findsNothing);
      expect(find.byType(TopProgressBar), findsOneWidget);
    });

    testWidgets('hides previous entity data when entityKey changes during load', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          AppAsyncBody<String>(
            entityKey: 'entity-1',
            data: 'Entity One Body',
            isLoading: false,
            skeletonDelay: const Duration(milliseconds: 150),
            skeletonBuilder: (_) => const Text('NEW_SKELETON'),
            builder: (_, data) => Text(data),
          ),
        ),
      );
      expect(find.text('Entity One Body'), findsOneWidget);

      await tester.pumpWidget(
        _wrap(
          AppAsyncBody<String>(
            entityKey: 'entity-2',
            data: 'Entity One Body',
            isLoading: true,
            skeletonDelay: const Duration(milliseconds: 150),
            skeletonBuilder: (_) => const Text('NEW_SKELETON'),
            builder: (_, data) => Text(data),
          ),
        ),
      );

      expect(find.text('Entity One Body'), findsNothing);
      await tester.pump(const Duration(milliseconds: 160));
      expect(find.text('NEW_SKELETON'), findsOneWidget);
    });

    testWidgets('renders empty, error with retry, refresh error, and partial data', (
      tester,
    ) async {
      var retried = 0;
      var emptied = 0;
      var partialTapped = 0;

      // Empty state via isEmptyCheck
      await tester.pumpWidget(
        _wrap(
          AppAsyncBody<List<String>>(
            data: const [],
            isEmptyCheck: (d) => d.isEmpty,
            emptyTitle: 'No events',
            emptyActionLabel: 'Clear filters',
            onEmptyAction: () => emptied++,
            builder: (_, d) => Text('${d.length}'),
          ),
        ),
      );
      expect(find.text('No events'), findsOneWidget);
      await tester.tap(find.text('Clear filters'));
      await tester.pump();
      expect(emptied, 1);

      // Full error state when no data
      await tester.pumpWidget(
        _wrap(
          AppAsyncBody<List<String>>(
            error: 'Network timeout',
            errorTitle: 'Load failed',
            onRetry: () => retried++,
            builder: (_, d) => Text('${d.length}'),
          ),
        ),
      );
      expect(find.text('Load failed'), findsOneWidget);
      await tester.tap(find.text('Try again'));
      await tester.pump();
      expect(retried, 1);

      // Background refresh error + partial data keeps existing data visible
      await tester.pumpWidget(
        _wrap(
          AppAsyncBody<List<String>>(
            data: const ['item-a'],
            error: 'Temporary outage',
            refreshErrorMessage: 'Could not refresh',
            onRetry: () => retried++,
            partialDataMessage: '2 regions unavailable',
            partialDataLinkLabel: 'Details',
            onPartialDataLink: () => partialTapped++,
            builder: (_, d) => Text('ITEM:${d.first}'),
          ),
        ),
      );
      expect(find.text('ITEM:item-a'), findsOneWidget);
      expect(find.text('Could not refresh'), findsOneWidget);
      expect(find.byType(PartialDataCaption), findsOneWidget);
      await tester.tap(find.text('Try again'));
      await tester.pump();
      expect(retried, 2);
      expect(partialTapped, 0);
    });
  });

  group('AppCommandPalette unified data source', () {
    testWidgets('shows recent items on empty query, filters, and supports keyboard', (
      tester,
    ) async {
      AppCommandItem? selected;
      var dismissed = false;

      await tester.pumpWidget(
        _wrap(
          Center(
            child: AppCommandPalette(
              recentItems: const [
                AppCommandItem(
                  id: 'recent-1',
                  label: 'Checkout service',
                  href: '/o/acme/services/checkout',
                ),
              ],
              items: const [
                AppCommandItem(
                  id: 'nav-issues',
                  label: 'Go to Issues',
                  group: 'Navigation',
                  href: '/o/acme/issues',
                ),
                AppCommandItem(
                  id: 'act-theme',
                  label: 'Toggle Theme',
                  group: 'Actions',
                  keywords: ['dark', 'light'],
                ),
              ],
              onSelected: (item) => selected = item,
              onDismiss: () => dismissed = true,
            ),
          ),
        ),
      );

      // Recent group shown when query is empty
      expect(find.text('RECENT'), findsOneWidget);
      expect(find.text('Checkout service'), findsOneWidget);
      expect(find.byType(Link), findsNWidgets(2));

      // Filter by keyword
      await tester.enterText(find.byType(TextField), 'dark');
      await tester.pump();
      expect(find.text('RECENT'), findsNothing);
      expect(find.text('Toggle Theme'), findsOneWidget);
      expect(find.text('Go to Issues'), findsNothing);

      // Enter selects active item
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(selected?.id, 'act-theme');

      // Escape dismisses
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(dismissed, isTrue);
    });

    testWidgets('supports async CallbackAppCommandDataSource with error retry', (
      tester,
    ) async {
      var attempts = 0;
      final completer = Completer<List<AppCommandGroup>>();

      final source = CallbackAppCommandDataSource((query) {
        attempts++;
        if (attempts == 1) return completer.future;
        return const [
          AppCommandGroup(
            title: 'Remote',
            items: [AppCommandItem(id: 'r1', label: 'Remote Result')],
          ),
        ];
      });

      await tester.pumpWidget(
        _wrap(Center(child: AppCommandPalette(dataSource: source))),
      );

      expect(find.byType(TopProgressBar), findsOneWidget);

      completer.completeError('Backend unavailable');
      await tester.pumpAndSettle();
      expect(find.text('Search failed'), findsOneWidget);

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Remote Result'), findsOneWidget);
    });
  });

  group('AppShortcutScope', () {
    testWidgets('fires shortcuts, ignores in text fields, handles 2-key sequence and ?', (
      tester,
    ) async {
      var refreshed = 0;
      var cmdK = 0;
      var goIssues = 0;

      await tester.pumpWidget(
        _wrap(
          AppShortcutScope(
            bindings: [
              AppShortcutBinding(
                id: 'refresh',
                label: 'Refresh view',
                group: 'View',
                keys: const ['r'],
                activator: const SingleActivator(LogicalKeyboardKey.keyR),
                onInvoke: () => refreshed++,
              ),
              AppShortcutBinding(
                id: 'palette',
                label: 'Command palette',
                group: 'Navigation',
                keys: const ['⌘', 'K'],
                activators: const [
                  SingleActivator(LogicalKeyboardKey.keyK, meta: true),
                  SingleActivator(LogicalKeyboardKey.keyK, control: true),
                ],
                allowInTextFields: true,
                onInvoke: () => cmdK++,
              ),
              AppShortcutBinding(
                id: 'go-issues',
                label: 'Go to Issues',
                group: 'Navigation',
                keys: const ['g', 'i'],
                sequence: const [
                  LogicalKeyboardKey.keyG,
                  LogicalKeyboardKey.keyI,
                ],
                onInvoke: () => goIssues++,
              ),
            ],
            child: const Column(
              children: [
                Text('Page body'),
                TextField(key: ValueKey('input')),
              ],
            ),
          ),
        ),
      );

      // Single key outside text field
      await tester.sendKeyEvent(LogicalKeyboardKey.keyR);
      await tester.pump();
      expect(refreshed, 1);

      // Two-key sequence g then i
      await tester.sendKeyEvent(LogicalKeyboardKey.keyG);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.sendKeyEvent(LogicalKeyboardKey.keyI);
      await tester.pump();
      expect(goIssues, 1);

      // Focus text field: 'r' must be ignored, Ctrl+K must still fire
      await tester.tap(find.byKey(const ValueKey('input')));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyR);
      await tester.pump();
      expect(refreshed, 1);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pump();
      expect(cmdK, 1);

      // Unfocus and press '?' to open AppShortcutCheatsheet
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.slash);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pumpAndSettle();
      expect(find.byType(AppShortcutCheatsheet), findsOneWidget);
      expect(find.text('Refresh view'), findsOneWidget);
      expect(find.text('Go to Issues'), findsOneWidget);
    });
  });

  group('AppShell responsive layouts', () {
    final sections = <AppShellNavSection>[
      const AppShellNavSection(
        heading: 'Workspace',
        items: [
          AppShellNavItem(
            id: 'home',
            label: 'Home',
            icon: AppIcons.dashboardOutlined,
            href: '/o/acme',
            selected: true,
          ),
          AppShellNavItem(
            id: 'issues',
            label: 'Issues',
            icon: AppIcons.errorOutline,
            href: '/o/acme/issues',
            count: 12,
          ),
          AppShellNavItem(
            id: 'logs',
            label: 'Logs',
            icon: AppIcons.descriptionOutlined,
            href: '/o/acme/logs',
          ),
          AppShellNavItem(
            id: 'traces',
            label: 'Traces',
            icon: AppIcons.insightsOutlined,
            href: '/o/acme/traces',
          ),
          AppShellNavItem(
            id: 'monitors',
            label: 'Monitors',
            icon: AppIcons.flashOnOutlined,
            href: '/o/acme/monitors',
          ),
        ],
      ),
    ];

    const footerItems = <AppShellNavItem>[
      AppShellNavItem(
        id: 'settings',
        label: 'Settings',
        icon: AppIcons.settingsOutlined,
        href: '/o/acme/settings',
      ),
    ];

    testWidgets('desktop (1440 px) renders labelled sidebar, collapses to rail, and wraps links', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      AppShellNavItem? selected;
      var cmdOpened = 0;

      await tester.pumpWidget(
        _wrap(
          AppShell(
            sections: sections,
            footerItems: footerItems,
            brandLabel: 'Acme Cloud',
            brandHref: '/o/acme',
            topBarLeading: const Text('Overview'),
            onSelectItem: (item) => selected = item,
            onCommandPaletteTap: () => cmdOpened++,
            child: const Center(child: Text('Body')),
          ),
        ),
      );

      expect(find.text('Acme Cloud'), findsOneWidget);
      expect(find.text('WORKSPACE'), findsOneWidget);
      expect(find.text('Issues'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
      expect(find.byType(Link), findsWidgets);

      await tester.tap(find.text('Issues'));
      await tester.pump();
      expect(selected?.id, 'issues');

      await tester.tap(find.text('Search or jump to…'));
      await tester.pump();
      expect(cmdOpened, 1);

      // Collapse sidebar to 56 px rail
      await tester.tap(find.bySemanticsLabel('Collapse sidebar').last);
      await tester.pumpAndSettle();
      expect(find.text('WORKSPACE'), findsNothing);
      expect(find.bySemanticsLabel('Expand sidebar').last, findsOneWidget);

      // Expand back
      await tester.tap(find.bySemanticsLabel('Expand sidebar').last);
      await tester.pumpAndSettle();
      expect(find.text('WORKSPACE'), findsOneWidget);
    });

    testWidgets('tablet (1024 px) renders icon rail without overflow', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _wrap(
          AppShell(
            sections: sections,
            footerItems: footerItems,
            topBarLeading: const Text('Tablet View'),
            onCommandPaletteTap: () {},
            child: const Center(child: Text('Tablet Body')),
          ),
          dark: false,
        ),
      );

      expect(find.text('WORKSPACE'), findsNothing);
      expect(find.text('Tablet Body'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('phone (390 px) renders bottom nav and More sheet without overflow', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      AppShellNavItem? selected;

      await tester.pumpWidget(
        _wrap(
          AppShell(
            sections: sections,
            footerItems: footerItems,
            phoneTitle: 'Home',
            onSelectItem: (item) => selected = item,
            child: const Center(child: Text('Phone Body')),
          ),
        ),
      );

      expect(find.text('More'), findsOneWidget);
      expect(find.text('Monitors'), findsNothing);

      // Open More sheet
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      expect(find.text('Monitors'), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);

      // Select item from More sheet closes it and fires callback
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(selected?.id, 'settings');
      expect(find.text('Monitors'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
