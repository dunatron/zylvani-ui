import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

Widget _harness(Widget child, {Size size = const Size(1024, 720)}) {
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

const _primary = [
  ShellNavItem(id: 'home', label: 'Home', icon: Icons.home, selected: true),
];

const _bottom = [
  ShellNavItem(id: 'settings', label: 'Settings', icon: Icons.settings),
];

void main() {
  group('ShellRail brand slots', () {
    testWidgets('uses Zylvani defaults when omitted', (tester) async {
      await tester.pumpWidget(
        _harness(
          ShellRail(primary: _primary, bottom: _bottom, onHome: () {}),
        ),
      );

      expect(find.byType(ZylvaniMark), findsOneWidget);
      expect(find.byKey(const ValueKey('shell-rail-brand-mark')), findsOneWidget);
      expect(
        tester
            .widgetList<AppTooltip>(find.byType(AppTooltip))
            .map((t) => t.message),
        contains('Zylvani'),
      );
    });

    testWidgets('renders custom brandMark and brandLabel', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        _harness(
          ShellRail(
            primary: _primary,
            bottom: _bottom,
            onHome: () => tapped = true,
            brandMark: const Icon(Icons.bolt, key: ValueKey('custom-rail-mark')),
            brandLabel: 'Acme Cloud',
          ),
        ),
      );

      expect(find.byType(ZylvaniMark), findsNothing);
      expect(find.byKey(const ValueKey('shell-rail-brand-mark')), findsOneWidget);
      expect(find.byKey(const ValueKey('custom-rail-mark')), findsOneWidget);
      expect(
        tester
            .widgetList<AppTooltip>(find.byType(AppTooltip))
            .map((t) => t.message),
        contains('Acme Cloud'),
      );
      await tester.tap(find.byKey(const ValueKey('custom-rail-mark')));
      expect(tapped, isTrue);
    });
  });

  group('ShellTopBar assistant slots', () {
    testWidgets('uses Ask Zylvani default when omitted', (tester) async {
      await tester.pumpWidget(
        _harness(
          ShellTopBar(
            breadcrumbs: const [AppBreadcrumbItem(label: 'Workspace')],
            onAskTap: () {},
          ),
        ),
      );

      expect(find.text('Ask Zylvani'), findsOneWidget);
      expect(find.byType(AiMark), findsOneWidget);
    });

    testWidgets('renders custom askLabel and askIcon on wide and narrow widths', (
      tester,
    ) async {
      await tester.pumpWidget(
        _harness(
          ShellTopBar(
            breadcrumbs: const [AppBreadcrumbItem(label: 'Workspace')],
            onAskTap: () {},
            askLabel: 'Ask Assistant',
            askIcon: const Icon(
              Icons.auto_awesome,
              key: ValueKey('custom-ask-icon'),
            ),
          ),
          size: const Size(1024, 720),
        ),
      );

      expect(find.text('Ask Assistant'), findsOneWidget);
      expect(find.text('Ask Zylvani'), findsNothing);
      expect(find.byKey(const ValueKey('custom-ask-icon')), findsOneWidget);

      await tester.pumpWidget(
        _harness(
          Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 500,
              child: ShellTopBar(
                breadcrumbs: const [AppBreadcrumbItem(label: 'Workspace')],
                onAskTap: () {},
                askLabel: 'Ask Assistant',
                askIcon: const Icon(
                  Icons.auto_awesome,
                  key: ValueKey('custom-ask-icon-narrow'),
                ),
              ),
            ),
          ),
          size: const Size(500, 720),
        ),
      );

      expect(
        find.byKey(const ValueKey('custom-ask-icon-narrow')),
        findsOneWidget,
      );
      expect(
        tester
            .widgetList<AppTooltip>(find.byType(AppTooltip))
            .map((t) => t.message),
        contains('Ask Assistant'),
      );
    });
  });

  group('ShellPhoneTopBar brand and assistant slots', () {
    testWidgets('uses Zylvani defaults when omitted', (tester) async {
      await tester.pumpWidget(
        _harness(
          ShellPhoneTopBar(
            title: 'Overview',
            onHome: () {},
            onAskTap: () {},
          ),
          size: const Size(390, 800),
        ),
      );

      expect(find.byType(ZylvaniMark), findsOneWidget);
      expect(find.byType(AiMark), findsOneWidget);
      final tooltips = tester
          .widgetList<AppTooltip>(find.byType(AppTooltip))
          .map((t) => t.message)
          .toList();
      expect(tooltips, contains('Zylvani'));
      expect(tooltips, contains('Ask Zylvani'));
    });

    testWidgets('renders custom brandMark, brandLabel, askLabel, and askIcon', (
      tester,
    ) async {
      await tester.pumpWidget(
        _harness(
          ShellPhoneTopBar(
            title: 'Overview',
            onHome: () {},
            brandMark: const Icon(
              Icons.bolt,
              key: ValueKey('custom-phone-mark'),
            ),
            brandLabel: 'Acme Cloud',
            onAskTap: () {},
            askLabel: 'Ask Assistant',
            askIcon: const Icon(
              Icons.auto_awesome,
              key: ValueKey('custom-phone-ask'),
            ),
          ),
          size: const Size(390, 800),
        ),
      );

      expect(find.byType(ZylvaniMark), findsNothing);
      expect(find.byType(AiMark), findsNothing);
      expect(find.byKey(const ValueKey('shell-phone-top-bar-mark')), findsOneWidget);
      expect(find.byKey(const ValueKey('custom-phone-mark')), findsOneWidget);
      expect(find.byKey(const ValueKey('custom-phone-ask')), findsOneWidget);
      final tooltips = tester
          .widgetList<AppTooltip>(find.byType(AppTooltip))
          .map((t) => t.message)
          .toList();
      expect(tooltips, contains('Acme Cloud'));
      expect(tooltips, contains('Ask Assistant'));
    });
  });
}
