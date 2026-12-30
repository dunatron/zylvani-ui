import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

// Regression coverage for 0.27.4: on narrow phones the project tab bar did not
// scroll the selected tab into view on first layout (deep links to a late tab)
// and Scrollable.ensureVisible could move outer vertical scroll views.

const _labels = [
  'Architecture Matrix',
  'Slices & Evidence',
  'Context Playground',
  'Governance',
  'Style Guide',
];

List<AppTab> _tabs({bool withChildren = false}) => [
  for (final l in _labels)
    AppTab(label: l, child: withChildren ? Text('body $l') : null),
];

Widget _wrap(Widget child, {double scale = 1.0, bool reduceMotion = false}) {
  final themeData = ZylvaniThemeData.monoLight();
  return MaterialApp(
    theme: themeData.toMaterialTheme(),
    builder: (context, c) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(scale),
        disableAnimations: reduceMotion,
      ),
      child: ZylvaniTheme(data: themeData, child: c!),
    ),
    home: Scaffold(body: child),
  );
}

ScrollPosition _horizontalPosition(WidgetTester tester) {
  final scrollable = find.descendant(
    of: find.byKey(const ValueKey('app-tab-bar-scroll')),
    matching: find.byType(Scrollable),
  );
  return tester.state<ScrollableState>(scrollable.first).position;
}

/// True when [label]'s tab is fully inside the horizontal tab viewport.
bool _tabFullyVisible(WidgetTester tester, String label) {
  final viewport = tester.getRect(
    find.byKey(const ValueKey('app-tab-bar-scroll')),
  );
  final tab = tester.getRect(find.text(label));
  return tab.left >= viewport.left - 0.5 && tab.right <= viewport.right + 0.5;
}

void main() {
  for (final scale in [1.0, 2.0]) {
    testWidgets(
      'late selected tab is visible on first layout at 390px (${scale}x)',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          _wrap(
            AppTabs(
              tabs: _tabs(withChildren: true),
              selectedIndex: 4,
              onChanged: (_) {},
            ),
            scale: scale,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(_horizontalPosition(tester).maxScrollExtent, greaterThan(0));
        expect(_horizontalPosition(tester).pixels, greaterThan(0));
        expect(_tabFullyVisible(tester, 'Style Guide'), isTrue);
      },
    );

    testWidgets(
      'AppTabBar reveals late selected tab on first layout at 390px (${scale}x)',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          _wrap(
            Align(
              alignment: Alignment.topCenter,
              child: AppTabBar(
                tabs: _tabs(),
                selectedIndex: 3,
                onChanged: (_) {},
              ),
            ),
            scale: scale,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(_tabFullyVisible(tester, 'Governance'), isTrue);
      },
    );

    testWidgets(
      'selection change scrolls the new tab into view at 390px (${scale}x)',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        var selected = 0;
        late StateSetter setOuter;
        await tester.pumpWidget(
          _wrap(
            StatefulBuilder(
              builder: (context, setState) {
                setOuter = setState;
                return AppTabs(
                  tabs: _tabs(withChildren: true),
                  selectedIndex: selected,
                  onChanged: (i) => setState(() => selected = i),
                );
              },
            ),
            scale: scale,
          ),
        );
        await tester.pumpAndSettle();
        setOuter(() => selected = 4);
        await tester.pumpAndSettle();
        expect(_tabFullyVisible(tester, 'Style Guide'), isTrue);

        setOuter(() => selected = 0);
        await tester.pumpAndSettle();
        final firstTab = tester.getRect(find.text('Architecture Matrix'));
        final bar = tester.getRect(
          find.byKey(const ValueKey('app-tab-bar-scroll')),
        );
        if (firstTab.width <= bar.width) {
          expect(_horizontalPosition(tester).pixels, 0);
          expect(_tabFullyVisible(tester, 'Architecture Matrix'), isTrue);
        } else {
          // Wider than the bar at large text: its start stays visible.
          expect(firstTab.left, greaterThanOrEqualTo(bar.left - 0.5));
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('does not scroll an outer vertical scroll view', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final outer = ScrollController();
    addTearDown(outer.dispose);
    var selected = 0;
    late StateSetter setOuter;
    await tester.pumpWidget(
      _wrap(
        SingleChildScrollView(
          controller: outer,
          child: Column(
            children: [
              const SizedBox(height: 600),
              StatefulBuilder(
                builder: (context, setState) {
                  setOuter = setState;
                  return SizedBox(
                    height: 300,
                    child: AppTabs(
                      tabs: _tabs(withChildren: true),
                      selectedIndex: selected,
                      onChanged: (i) => setState(() => selected = i),
                    ),
                  );
                },
              ),
              const SizedBox(height: 2000),
            ],
          ),
        ),
      ),
    );
    // Put the tab bar partly below the fold.
    outer.jumpTo(420);
    await tester.pumpAndSettle();
    final before = outer.offset;
    setOuter(() => selected = 4);
    await tester.pumpAndSettle();
    expect(outer.offset, before);
    expect(_tabFullyVisible(tester, 'Style Guide'), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('non-scrollable tab bar does nothing and throws nothing', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var selected = 0;
    late StateSetter setOuter;
    await tester.pumpWidget(
      _wrap(
        StatefulBuilder(
          builder: (context, setState) {
            setOuter = setState;
            return AppTabs(
              tabs: _tabs(withChildren: true),
              selectedIndex: selected,
              onChanged: (i) => setState(() => selected = i),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(_horizontalPosition(tester).maxScrollExtent, 0);
    setOuter(() => selected = 4);
    await tester.pumpAndSettle();
    expect(_horizontalPosition(tester).pixels, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion reveals the selected tab immediately', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var selected = 0;
    late StateSetter setOuter;
    await tester.pumpWidget(
      _wrap(
        StatefulBuilder(
          builder: (context, setState) {
            setOuter = setState;
            return AppTabs(
              tabs: _tabs(withChildren: true),
              selectedIndex: selected,
              onChanged: (i) => setState(() => selected = i),
            );
          },
        ),
        reduceMotion: true,
      ),
    );
    await tester.pumpAndSettle();
    setOuter(() => selected = 4);
    await tester.pump();
    await tester.pump();
    expect(_tabFullyVisible(tester, 'Style Guide'), isTrue);
    expect(tester.takeException(), isNull);
  });
}
