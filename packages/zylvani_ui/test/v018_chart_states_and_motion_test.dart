import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/telemetry.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

Widget _wrap(
  Widget child, {
  bool disableAnimations = false,
  bool accessibleNavigation = false,
}) {
  final theme = ZylvaniThemeData.monoDark();
  return MediaQuery(
    data: MediaQueryData(
      size: const Size(1024, 900),
      disableAnimations: disableAnimations,
      accessibleNavigation: accessibleNavigation,
    ),
    child: MaterialApp(
      theme: theme.toMaterialTheme(),
      home: ZylvaniTheme(
        data: theme,
        child: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: child,
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('v0.18.0 chart loading, empty, and error states', () {
    testWidgets('AppBarChart shows empty, loading, and error placeholders', (
      tester,
    ) async {
      await tester.pumpWidget(_wrap(const AppBarChart(data: [], height: 160)));
      expect(find.text('No categories'), findsOneWidget);
      expect(find.byType(AppChartStateView), findsOneWidget);

      await tester.pumpWidget(
        _wrap(const AppBarChart(data: [], height: 160, loading: true)),
      );
      expect(find.byType(PageSkeletonChart), findsOneWidget);

      var retried = false;
      await tester.pumpWidget(
        _wrap(
          AppBarChart(
            data: const [],
            height: 180,
            error: 'Gateway timeout',
            onRetry: () => retried = true,
          ),
        ),
      );
      expect(find.text('Could not load chart'), findsOneWidget);
      expect(find.text('Gateway timeout'), findsOneWidget);
      await tester.tap(find.text('Try again'));
      expect(retried, isTrue);
    });

    testWidgets('telemetry charts share the same empty and error surfaces', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const Column(
            children: [
              AppTimeSeriesChart(series: [], height: 140),
              AppHistogram(buckets: [], series: [], height: 140),
              AppHeatmap(
                timeLabels: [],
                valueLabels: [],
                buckets: [],
                height: 140,
              ),
              AppFunnelChart(steps: []),
              AppRetentionGrid(cohorts: []),
            ],
          ),
        ),
      );
      expect(find.text('No samples'), findsOneWidget);
      expect(find.text('No events'), findsOneWidget);
      expect(find.text('No density'), findsOneWidget);
      expect(find.text('No steps'), findsOneWidget);
      expect(find.text('No cohorts'), findsOneWidget);
    });

    testWidgets('flame graph, waterfall, and sparkline honour error retry', (
      tester,
    ) async {
      var retries = 0;
      await tester.pumpWidget(
        _wrap(
          Column(
            children: [
              AppFlameGraph(
                root: const ZylvaniFlameNode(
                  id: 'root',
                  label: 'root',
                  totalValue: 0,
                ),
                error: 'Profile store unavailable',
                onRetry: () => retries++,
              ),
              AppSpanWaterfall(
                spans: const [],
                error: 'Trace fetch failed',
                onRetry: () => retries++,
              ),
              AppSparkline(
                values: const [],
                error: 'Sparkline unavailable',
                onRetry: () => retries++,
              ),
            ],
          ),
        ),
      );
      expect(find.text('Profile store unavailable'), findsOneWidget);
      expect(find.text('Trace fetch failed'), findsOneWidget);
      expect(find.textContaining('Sparkline unavailable'), findsOneWidget);
      await tester.tap(find.text('Try again').first);
      expect(retries, 1);
    });

    testWidgets('ready charts still paint when data is present', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const AppBarChart(
            data: [
              AppBarChartDatum(label: 'Mon', values: [12]),
              AppBarChartDatum(label: 'Tue', values: [18]),
            ],
          ),
        ),
      );
      expect(find.text('No categories'), findsNothing);
      expect(find.text('Mon'), findsOneWidget);
    });

    testWidgets('chart placeholders keep the plot height stable', (
      tester,
    ) async {
      await tester.pumpWidget(_wrap(const AppBarChart(data: [], height: 160)));
      final emptySize = tester.getSize(find.byType(AppChartStateView));
      expect(emptySize.height, 160);

      await tester.pumpWidget(
        _wrap(const AppBarChart(data: [], height: 160, loading: true)),
      );
      expect(tester.getSize(find.byType(AppChartStateView)).height, 160);

      await tester.pumpWidget(
        _wrap(
          const AppBarChart(data: [], height: 160, error: 'Gateway timeout'),
        ),
      );
      expect(tester.getSize(find.byType(AppChartStateView)).height, 160);
    });
  });

  group('v0.18.0 motion tokens and reduced motion', () {
    testWidgets('tMotion collapses when accessible navigation is on', (
      tester,
    ) async {
      late ZylvaniMotion motion;
      const probe = Key('motion-probe');
      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (context) {
              motion = context.tMotion;
              return const SizedBox(key: probe);
            },
          ),
          accessibleNavigation: true,
        ),
      );
      expect(motion.fast, Duration.zero);
      expect(motion.shimmerPeriod, Duration.zero);
      expect(zylvaniReduceMotionOf(tester.element(find.byKey(probe))), isTrue);
    });

    testWidgets('sidebar animation uses motion tokens and skips when reduced', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          SizedBox(
            height: 320,
            child: AppSidebar(
              collapsed: false,
              items: [
                AppSidebarItem(
                  id: 'home',
                  label: 'Home',
                  icon: Icons.home_outlined,
                  onTap: () {},
                ),
              ],
            ),
          ),
          disableAnimations: true,
        ),
      );
      final container = tester.widget<AnimatedContainer>(
        find.byType(AnimatedContainer).first,
      );
      // Reduced motion keeps a short base duration (100ms) and zeros
      // decorative fast/deliberate motion.
      expect(container.duration, const Duration(milliseconds: 100));
    });
  });

  group('v0.18.0 progress ring and connection banner', () {
    testWidgets('AppProgressRing exposes percent and freezes when reduced', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const AppProgressRing(
            value: 0.5,
            caption: 'Encode',
            semanticsIdentifier: 'encode-ring',
          ),
          disableAnimations: true,
        ),
      );
      expect(find.text('50%'), findsOneWidget);
      expect(find.text('Encode'), findsOneWidget);

      await tester.pumpWidget(
        _wrap(
          const AppProgressRing(semanticsIdentifier: 'spin-ring'),
          accessibleNavigation: true,
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(AppProgressRing), findsOneWidget);
    });

    testWidgets('AppConnectionBanner maps offline to retry', (tester) async {
      var retried = false;
      await tester.pumpWidget(
        _wrap(
          AppConnectionBanner(
            status: AppConnectionStatus.offline,
            detail: 'Socket closed.',
            onRetry: () => retried = true,
          ),
        ),
      );
      expect(find.text('Offline'), findsOneWidget);
      expect(find.text('Socket closed.'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      expect(retried, isTrue);
    });
  });
}
