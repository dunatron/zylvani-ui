import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

Widget _harness(Widget child, Size size) {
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

const _phone = [
  ShellNavItem(id: 'home', label: 'Home', icon: Icons.home, selected: true),
  ShellNavItem(id: 'issues', label: 'Issues', icon: Icons.bug_report),
  ShellNavItem(
    id: 'billing',
    label: 'Billing',
    icon: Icons.payments,
    enabled: false,
    disabledReason: 'Admins only',
  ),
  ShellNavItem(
    id: 'on-call',
    label: 'On-call',
    icon: Icons.campaign,
    badgeDot: true,
  ),
  ShellNavItem(id: 'more', label: 'More', icon: Icons.menu),
];

void main() {
  group('ShellBottomNav', () {
    testWidgets('selecting a destination reports its id', (tester) async {
      final selected = <String>[];
      await tester.pumpWidget(
        _harness(
          Align(
            alignment: Alignment.bottomCenter,
            child: ShellBottomNav(items: _phone, onSelect: selected.add),
          ),
          const Size(390, 800),
        ),
      );
      for (final item in _phone) {
        expect(find.text(item.label), findsOneWidget);
      }
      expect(
        find.byKey(const ValueKey('shell-bottom-nav-badge-dot-on-call')),
        findsOneWidget,
      );

      await tester.tap(find.text('Issues'));
      await tester.tap(find.text('More'));
      expect(selected, ['issues', 'more']);
    });

    testWidgets('disabled destination ignores taps and explains why', (
      tester,
    ) async {
      final selected = <String>[];
      await tester.pumpWidget(
        _harness(
          Align(
            alignment: Alignment.bottomCenter,
            child: ShellBottomNav(items: _phone, onSelect: selected.add),
          ),
          const Size(390, 800),
        ),
      );
      await tester.tap(find.text('Billing'));
      expect(selected, isEmpty);
      expect(
        tester
            .widgetList<AppTooltip>(find.byType(AppTooltip))
            .map((t) => t.message),
        contains('Admins only'),
      );
    });

    testWidgets('exposes selected and disabled semantics', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _harness(
          Align(
            alignment: Alignment.bottomCenter,
            child: ShellBottomNav(items: _phone, onSelect: (_) {}),
          ),
          const Size(390, 800),
        ),
      );
      expect(
        tester.getSemantics(
          find.byKey(const ValueKey('shell-bottom-nav-item-home')),
        ),
        matchesSemantics(
          label: 'Home',
          isButton: true,
          isSelected: true,
          hasSelectedState: true,
          isEnabled: true,
          hasEnabledState: true,
          hasTapAction: true,
        ),
      );
      expect(
        tester.getSemantics(
          find.byKey(const ValueKey('shell-bottom-nav-item-billing')),
        ),
        matchesSemantics(
          label: 'Billing',
          isButton: true,
          hasSelectedState: true,
          isEnabled: false,
          hasEnabledState: true,
        ),
      );
      handle.dispose();
    });
  });

  group('ShellRail', () {
    const primary = [
      ShellNavItem(id: 'home', label: 'Home', icon: Icons.home, selected: true),
      ShellNavItem(id: 'issues', label: 'Issues', icon: Icons.bug_report),
      ShellNavItem(
        id: 'locked',
        label: 'Locked',
        icon: Icons.lock,
        enabled: false,
      ),
    ];
    const bottom = [
      ShellNavItem(id: 'settings', label: 'Settings', icon: Icons.settings),
    ];

    testWidgets('reports primary and bottom destinations and home taps', (
      tester,
    ) async {
      final selected = <String>[];
      var home = 0;
      await tester.pumpWidget(
        _harness(
          Align(
            alignment: Alignment.centerLeft,
            child: ShellRail(
              primary: primary,
              bottom: bottom,
              onSelect: selected.add,
              onHome: () => home++,
            ),
          ),
          const Size(1200, 800),
        ),
      );
      expect(tester.getSize(find.byType(ShellRail)).width, ShellRail.width);

      await tester.tap(find.byIcon(Icons.bug_report));
      await tester.tap(find.byIcon(Icons.settings));
      await tester.tap(find.byIcon(Icons.lock));
      expect(selected, ['issues', 'settings']);

      await tester.tap(find.byKey(const ValueKey('shell-rail-brand-mark')));
      expect(home, 1);
    });

    testWidgets('without onSelect every destination is inert', (tester) async {
      await tester.pumpWidget(
        _harness(
          const Align(
            alignment: Alignment.centerLeft,
            child: ShellRail(primary: primary, bottom: bottom),
          ),
          const Size(1200, 800),
        ),
      );
      await tester.tap(find.byIcon(Icons.bug_report), warnIfMissed: false);
      await tester.tap(
        find.byKey(const ValueKey('shell-rail-brand-mark')),
        warnIfMissed: false,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('ShellFrame', () {
    testWidgets('desktop frame shows the rail and content, wiring callbacks', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final rail = <String>[];
      var jumps = 0;
      await tester.pumpWidget(
        _harness(
          ShellFrame(
            railPrimary: const [
              ShellNavItem(
                id: 'home',
                label: 'Home',
                icon: Icons.home,
                selected: true,
              ),
              ShellNavItem(
                id: 'issues',
                label: 'Issues',
                icon: Icons.bug_report,
              ),
            ],
            content: const Text('Dashboard body'),
            onRailSelect: rail.add,
            onJumpTap: () => jumps++,
          ),
          const Size(1280, 800),
        ),
      );
      expect(find.byType(ShellRail), findsOneWidget);
      expect(find.byType(ShellBottomNav), findsNothing);
      expect(find.text('Dashboard body'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.bug_report).first);
      expect(rail, ['issues']);
    });

    testWidgets('phone frame shows bottom nav and reports phone selection', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final phone = <String>[];
      await tester.pumpWidget(
        _harness(
          ShellFrame(
            phoneTitle: 'Overview',
            content: const Text('Phone body'),
            onPhoneSelect: phone.add,
          ),
          const Size(390, 800),
        ),
      );
      expect(find.byType(ShellBottomNav), findsOneWidget);
      expect(find.byType(ShellRail), findsNothing);
      expect(find.text('Phone body'), findsOneWidget);

      await tester.tap(find.text('Issues'));
      expect(phone, ['issues']);
    });

    testWidgets('phone More sheet lists destinations and reports selection', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final more = <String>[];
      await tester.pumpWidget(
        _harness(
          ShellFrame(showMoreSheet: true, onMoreSelect: more.add),
          const Size(390, 800),
        ),
      );
      expect(find.byType(ShellMoreSheet), findsOneWidget);
      expect(find.text('Monitors'), findsOneWidget);
      await tester.tap(find.text('Monitors'));
      expect(more, ['monitors']);
    });

    testWidgets('phone without the More sheet does not render it', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        _harness(const ShellFrame(), const Size(390, 800)),
      );
      expect(find.byType(ShellMoreSheet), findsNothing);
    });
  });
}
