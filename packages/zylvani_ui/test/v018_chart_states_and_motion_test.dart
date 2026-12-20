import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/telemetry.dart';
import 'package:zylvani_ui/widgets/dataviz/chart_hover_overlay.dart';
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

Widget _sizeWrap(Widget child, {required double width, required bool dark}) {
  final theme = dark
      ? ZylvaniThemeData.monoDark()
      : ZylvaniThemeData.monoLight();
  return MediaQuery(
    data: MediaQueryData(size: Size(width, 1400)),
    child: MaterialApp(
      theme: theme.toMaterialTheme(),
      home: ZylvaniTheme(
        data: theme,
        child: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: width,
              child: KeyedSubtree(key: const ValueKey('chart'), child: child),
            ),
          ),
        ),
      ),
    ),
  );
}

class _ChartSizeCase {
  const _ChartSizeCase({
    required this.ready,
    required this.loading,
    required this.error,
    required this.empty,
  });

  final Widget Function() ready;
  final Widget Function() loading;
  final Widget Function() error;
  final Widget Function() empty;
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

    testWidgets('empty charts are distinct from loading charts', (
      tester,
    ) async {
      await tester.pumpWidget(_wrap(const AppBarChart(data: [], height: 160)));
      expect(find.text('No categories'), findsOneWidget);
      expect(find.byType(PageSkeletonChart), findsNothing);
      expect(find.text('Loading'), findsNothing);

      await tester.pumpWidget(
        _wrap(const AppBarChart(data: [], height: 160, loading: true)),
      );
      expect(find.byType(PageSkeletonChart), findsOneWidget);
      expect(find.text('No categories'), findsNothing);

      await tester.pumpWidget(
        _wrap(const AppTimeSeriesChart(series: [], height: 140)),
      );
      expect(find.text('No samples'), findsOneWidget);
      expect(find.byType(PageSkeletonChart), findsNothing);

      await tester.pumpWidget(
        _wrap(const AppTimeSeriesChart(series: [], height: 140, loading: true)),
      );
      expect(find.byType(PageSkeletonChart), findsOneWidget);
      expect(find.text('No samples'), findsNothing);
    });

    testWidgets('ready charts keep the floating hover overlay', (tester) async {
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
      expect(find.byType(ChartHoverOverlay), findsOneWidget);
      final before = tester.getSize(find.byType(AppBarChart));
      final center = tester.getCenter(find.byType(AppBarChart));
      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await gesture.addPointer(location: Offset.zero);
      addTearDown(gesture.removePointer);
      await gesture.moveTo(center);
      await tester.pump();
      expect(tester.getSize(find.byType(AppBarChart)), before);
      expect(find.byType(ChartHoverOverlay), findsOneWidget);

      final start = DateTime(2026, 12, 20, 10);
      await tester.pumpWidget(
        _wrap(
          AppTimeSeriesChart(
            title: 'Latency',
            height: 160,
            series: [
              ZylvaniTimeSeries(
                id: 'p95',
                label: 'p95',
                points: [
                  ZylvaniTimePoint(timestamp: start, value: 12),
                  ZylvaniTimePoint(
                    timestamp: start.add(const Duration(minutes: 2)),
                    value: 18,
                  ),
                ],
              ),
            ],
          ),
        ),
      );
      expect(find.byType(ChartHoverOverlay), findsOneWidget);
      final seriesBefore = tester.getSize(find.byType(AppTimeSeriesChart));
      final seriesCenter = tester.getCenter(find.byType(AppTimeSeriesChart));
      await gesture.moveTo(seriesCenter);
      await tester.pump();
      expect(tester.getSize(find.byType(AppTimeSeriesChart)), seriesBefore);
      expect(find.byType(ChartHoverOverlay), findsOneWidget);
    });
  });

  group('v0.18.0 chart async states keep the ready outer size', () {
    final start = DateTime(2026, 12, 20, 10);
    final buckets = List<ZylvaniHistogramBucket>.generate(8, (i) {
      final b = start.add(Duration(minutes: i * 5));
      return ZylvaniHistogramBucket(
        start: b,
        end: b.add(const Duration(minutes: 5)),
        values: {'info': (i + 1) * 10.0},
      );
    });
    final points = List<ZylvaniTimePoint>.generate(
      12,
      (i) => ZylvaniTimePoint(
        timestamp: start.add(Duration(minutes: i * 2)),
        value: 100.0 + i,
      ),
    );

    final cases = <String, _ChartSizeCase>{
      'AppBarChart': _ChartSizeCase(
        ready: () => const AppBarChart(
          height: 180,
          seriesLabels: ['A'],
          data: [
            AppBarChartDatum(label: 'Mon', values: [12]),
            AppBarChartDatum(label: 'Tue', values: [24]),
          ],
        ),
        loading: () => const AppBarChart(
          height: 180,
          seriesLabels: ['A'],
          loading: true,
          data: [
            AppBarChartDatum(label: 'Mon', values: [12]),
            AppBarChartDatum(label: 'Tue', values: [24]),
          ],
        ),
        error: () => const AppBarChart(
          height: 180,
          seriesLabels: ['A'],
          error: 'Gateway timeout',
          data: [
            AppBarChartDatum(label: 'Mon', values: [12]),
            AppBarChartDatum(label: 'Tue', values: [24]),
          ],
        ),
        empty: () =>
            const AppBarChart(height: 180, seriesLabels: ['A'], data: []),
      ),
      'AppAreaChart': _ChartSizeCase(
        ready: () => const AppAreaChart(
          height: 180,
          labels: ['00', '06', '12'],
          series: [
            AppAreaSeries(name: 'Load', values: [10, 40, 25]),
          ],
        ),
        loading: () => const AppAreaChart(
          height: 180,
          loading: true,
          labels: ['00', '06', '12'],
          series: [
            AppAreaSeries(name: 'Load', values: [10, 40, 25]),
          ],
        ),
        error: () => const AppAreaChart(
          height: 180,
          error: 'Series unavailable',
          labels: ['00', '06', '12'],
          series: [
            AppAreaSeries(name: 'Load', values: [10, 40, 25]),
          ],
        ),
        empty: () => const AppAreaChart(height: 180, labels: [], series: []),
      ),
      'AppDonutChart': _ChartSizeCase(
        ready: () => const AppDonutChart(
          slices: [AppDonutSlice(label: 'Build', value: 60)],
        ),
        loading: () => const AppDonutChart(
          loading: true,
          slices: [AppDonutSlice(label: 'Build', value: 60)],
        ),
        error: () => const AppDonutChart(
          error: 'Slice query failed',
          slices: [AppDonutSlice(label: 'Build', value: 60)],
        ),
        empty: () => const AppDonutChart(slices: []),
      ),
      'AppSparkline': _ChartSizeCase(
        ready: () => const AppSparkline(values: [1, 5, 3, 8]),
        loading: () => const AppSparkline(values: [1, 5, 3, 8], loading: true),
        error: () =>
            const AppSparkline(values: [1, 5, 3, 8], error: 'No trend store'),
        empty: () => const AppSparkline(values: []),
      ),
      'AppSegmentedBar': _ChartSizeCase(
        ready: () => const AppSegmentedBar(
          segments: [
            AppSegmentedBarSegment(label: 'A', value: 5),
            AppSegmentedBarSegment(label: 'B', value: 3),
          ],
        ),
        loading: () => const AppSegmentedBar(
          loading: true,
          segments: [
            AppSegmentedBarSegment(label: 'A', value: 5),
            AppSegmentedBarSegment(label: 'B', value: 3),
          ],
        ),
        error: () => const AppSegmentedBar(
          error: 'Mix unavailable',
          segments: [
            AppSegmentedBarSegment(label: 'A', value: 5),
            AppSegmentedBarSegment(label: 'B', value: 3),
          ],
        ),
        empty: () => const AppSegmentedBar(segments: []),
      ),
      'AppActivityTimeline': _ChartSizeCase(
        ready: () => const AppActivityTimeline(
          entries: [
            AppTimelineEntry(id: '1', title: 'Deploy', timestamp: '10:00'),
          ],
        ),
        loading: () => const AppActivityTimeline(
          loading: true,
          entries: [
            AppTimelineEntry(id: '1', title: 'Deploy', timestamp: '10:00'),
          ],
        ),
        error: () => const AppActivityTimeline(
          error: 'Feed unavailable',
          entries: [
            AppTimelineEntry(id: '1', title: 'Deploy', timestamp: '10:00'),
          ],
        ),
        empty: () => const AppActivityTimeline(entries: []),
      ),
      'AppTimeSeriesChart': _ChartSizeCase(
        ready: () => AppTimeSeriesChart(
          title: 'Latency',
          height: 160,
          series: [ZylvaniTimeSeries(id: 'p95', label: 'p95', points: points)],
        ),
        loading: () => AppTimeSeriesChart(
          title: 'Latency',
          height: 160,
          loading: true,
          series: [ZylvaniTimeSeries(id: 'p95', label: 'p95', points: points)],
        ),
        error: () => AppTimeSeriesChart(
          title: 'Latency',
          height: 160,
          error: 'Query timed out',
          series: [ZylvaniTimeSeries(id: 'p95', label: 'p95', points: points)],
        ),
        empty: () =>
            const AppTimeSeriesChart(title: 'Latency', height: 160, series: []),
      ),
      'AppHistogram': _ChartSizeCase(
        ready: () => AppHistogram(
          title: 'Volume',
          height: 140,
          buckets: buckets,
          series: const [ZylvaniHistogramSeries(id: 'info', label: 'Info')],
        ),
        loading: () => AppHistogram(
          title: 'Volume',
          height: 140,
          loading: true,
          buckets: buckets,
          series: const [ZylvaniHistogramSeries(id: 'info', label: 'Info')],
        ),
        error: () => AppHistogram(
          title: 'Volume',
          height: 140,
          error: 'Histogram failed',
          buckets: buckets,
          series: const [ZylvaniHistogramSeries(id: 'info', label: 'Info')],
        ),
        empty: () => const AppHistogram(
          title: 'Volume',
          height: 140,
          buckets: [],
          series: [],
        ),
      ),
      'AppHeatmap': _ChartSizeCase(
        ready: () => const AppHeatmap(
          title: 'Latency Heatmap',
          height: 140,
          timeLabels: ['10:00', '10:05'],
          valueLabels: ['50ms', '100ms'],
          buckets: [
            ZylvaniHeatmapBucket(timeIndex: 0, valueIndex: 1, count: 4),
          ],
        ),
        loading: () => const AppHeatmap(
          title: 'Latency Heatmap',
          height: 140,
          loading: true,
          timeLabels: ['10:00', '10:05'],
          valueLabels: ['50ms', '100ms'],
          buckets: [
            ZylvaniHeatmapBucket(timeIndex: 0, valueIndex: 1, count: 4),
          ],
        ),
        error: () => const AppHeatmap(
          title: 'Latency Heatmap',
          height: 140,
          error: 'Heatmap failed',
          timeLabels: ['10:00', '10:05'],
          valueLabels: ['50ms', '100ms'],
          buckets: [
            ZylvaniHeatmapBucket(timeIndex: 0, valueIndex: 1, count: 4),
          ],
        ),
        empty: () => const AppHeatmap(
          title: 'Latency Heatmap',
          height: 140,
          timeLabels: [],
          valueLabels: [],
          buckets: [],
        ),
      ),
      'AppDurationHistogram': _ChartSizeCase(
        ready: () => const AppDurationHistogram(
          title: 'Duration',
          buckets: [
            ZylvaniDurationBucket(minMs: 0, maxMs: 10, count: 4),
            ZylvaniDurationBucket(minMs: 10, maxMs: 20, count: 8),
          ],
          p50Ms: 8,
          p95Ms: 15,
        ),
        loading: () => const AppDurationHistogram(
          title: 'Duration',
          loading: true,
          buckets: [
            ZylvaniDurationBucket(minMs: 0, maxMs: 10, count: 4),
            ZylvaniDurationBucket(minMs: 10, maxMs: 20, count: 8),
          ],
          p50Ms: 8,
          p95Ms: 15,
        ),
        error: () => const AppDurationHistogram(
          title: 'Duration',
          error: 'Duration query failed',
          buckets: [
            ZylvaniDurationBucket(minMs: 0, maxMs: 10, count: 4),
            ZylvaniDurationBucket(minMs: 10, maxMs: 20, count: 8),
          ],
          p50Ms: 8,
          p95Ms: 15,
        ),
        empty: () => const AppDurationHistogram(
          title: 'Duration',
          buckets: [],
          p50Ms: 8,
          p95Ms: 15,
        ),
      ),
      'AppFlameGraph': _ChartSizeCase(
        ready: () => const AppFlameGraph(
          title: 'CPU',
          root: ZylvaniFlameNode(
            id: 'r',
            label: 'root',
            totalValue: 100,
            children: [
              ZylvaniFlameNode(id: 'a', label: 'alpha', totalValue: 60),
            ],
          ),
        ),
        loading: () => const AppFlameGraph(
          title: 'CPU',
          loading: true,
          root: ZylvaniFlameNode(
            id: 'r',
            label: 'root',
            totalValue: 100,
            children: [
              ZylvaniFlameNode(id: 'a', label: 'alpha', totalValue: 60),
            ],
          ),
        ),
        error: () => const AppFlameGraph(
          title: 'CPU',
          error: 'Profile unavailable',
          root: ZylvaniFlameNode(
            id: 'r',
            label: 'root',
            totalValue: 100,
            children: [
              ZylvaniFlameNode(id: 'a', label: 'alpha', totalValue: 60),
            ],
          ),
        ),
        empty: () => const AppFlameGraph(
          title: 'CPU',
          root: ZylvaniFlameNode(id: 'r', label: 'root', totalValue: 0),
        ),
      ),
      'AppSpanWaterfall': _ChartSizeCase(
        ready: () => const AppSpanWaterfall(
          title: 'Checkout',
          height: 180,
          spans: [
            ZylvaniSpanNode(
              id: 'root',
              service: 'edge',
              operation: 'POST',
              startOffset: Duration.zero,
              duration: Duration(milliseconds: 40),
            ),
          ],
        ),
        loading: () => const AppSpanWaterfall(
          title: 'Checkout',
          height: 180,
          loading: true,
          spans: [
            ZylvaniSpanNode(
              id: 'root',
              service: 'edge',
              operation: 'POST',
              startOffset: Duration.zero,
              duration: Duration(milliseconds: 40),
            ),
          ],
        ),
        error: () => const AppSpanWaterfall(
          title: 'Checkout',
          height: 180,
          error: 'Trace fetch failed',
          spans: [
            ZylvaniSpanNode(
              id: 'root',
              service: 'edge',
              operation: 'POST',
              startOffset: Duration.zero,
              duration: Duration(milliseconds: 40),
            ),
          ],
        ),
        empty: () =>
            const AppSpanWaterfall(title: 'Checkout', height: 180, spans: []),
      ),
      'AppTraceMinimap': _ChartSizeCase(
        ready: () => AppTraceMinimap(
          controller: ZylvaniTraceViewportController(),
          spans: const [
            ZylvaniSpanNode(
              id: 'root',
              service: 'edge',
              operation: 'GET',
              startOffset: Duration.zero,
              duration: Duration(milliseconds: 40),
            ),
          ],
        ),
        loading: () => AppTraceMinimap(
          loading: true,
          controller: ZylvaniTraceViewportController(),
          spans: const [
            ZylvaniSpanNode(
              id: 'root',
              service: 'edge',
              operation: 'GET',
              startOffset: Duration.zero,
              duration: Duration(milliseconds: 40),
            ),
          ],
        ),
        error: () => AppTraceMinimap(
          error: 'Minimap unavailable',
          controller: ZylvaniTraceViewportController(),
          spans: const [
            ZylvaniSpanNode(
              id: 'root',
              service: 'edge',
              operation: 'GET',
              startOffset: Duration.zero,
              duration: Duration(milliseconds: 40),
            ),
          ],
        ),
        empty: () => AppTraceMinimap(
          controller: ZylvaniTraceViewportController(),
          spans: const [],
        ),
      ),
      'AppFunnelChart': _ChartSizeCase(
        ready: () => const AppFunnelChart(
          title: 'Signup',
          steps: [ZylvaniFunnelStep(id: 'a', label: 'Visit', count: 100)],
        ),
        loading: () => const AppFunnelChart(
          title: 'Signup',
          loading: true,
          steps: [ZylvaniFunnelStep(id: 'a', label: 'Visit', count: 100)],
        ),
        error: () => const AppFunnelChart(
          title: 'Signup',
          error: 'Funnel unavailable',
          steps: [ZylvaniFunnelStep(id: 'a', label: 'Visit', count: 100)],
        ),
        empty: () => const AppFunnelChart(title: 'Signup', steps: []),
      ),
      'AppRetentionGrid': _ChartSizeCase(
        ready: () => const AppRetentionGrid(
          title: 'Weekly Retention',
          cohorts: [
            ZylvaniRetentionCohort(
              label: 'Dec 01',
              cohortSize: 100,
              percentages: [100, 70],
            ),
          ],
        ),
        loading: () => const AppRetentionGrid(
          title: 'Weekly Retention',
          loading: true,
          cohorts: [
            ZylvaniRetentionCohort(
              label: 'Dec 01',
              cohortSize: 100,
              percentages: [100, 70],
            ),
          ],
        ),
        error: () => const AppRetentionGrid(
          title: 'Weekly Retention',
          error: 'Retention unavailable',
          cohorts: [
            ZylvaniRetentionCohort(
              label: 'Dec 01',
              cohortSize: 100,
              percentages: [100, 70],
            ),
          ],
        ),
        empty: () =>
            const AppRetentionGrid(title: 'Weekly Retention', cohorts: []),
      ),
      'AppStatusStrip': _ChartSizeCase(
        ready: () => AppStatusStrip(
          title: 'edge-gateway',
          buckets: [
            ZylvaniStatusBucket(
              id: 'b0',
              timestamp: start,
              status: ZylvaniStatusLevel.operational,
              uptimePercent: 100,
            ),
          ],
        ),
        loading: () => AppStatusStrip(
          title: 'edge-gateway',
          loading: true,
          buckets: [
            ZylvaniStatusBucket(
              id: 'b0',
              timestamp: start,
              status: ZylvaniStatusLevel.operational,
              uptimePercent: 100,
            ),
          ],
        ),
        error: () => AppStatusStrip(
          title: 'edge-gateway',
          error: 'Status unavailable',
          buckets: [
            ZylvaniStatusBucket(
              id: 'b0',
              timestamp: start,
              status: ZylvaniStatusLevel.operational,
              uptimePercent: 100,
            ),
          ],
        ),
        empty: () => const AppStatusStrip(title: 'edge-gateway', buckets: []),
      ),
      'AppScheduleGrid': _ChartSizeCase(
        ready: () => AppScheduleGrid(
          title: 'Core Rotation',
          layers: [
            ZylvaniScheduleLayer(
              id: 'primary',
              name: 'Primary',
              shifts: [
                ZylvaniScheduleShift(
                  id: 's1',
                  assignee: 'Alex Rivera',
                  start: DateTime(2026, 12, 19),
                  end: DateTime(2026, 12, 21),
                ),
              ],
            ),
          ],
          rangeStart: DateTime(2026, 12, 19),
          rangeEnd: DateTime(2026, 12, 21),
          now: DateTime(2026, 12, 20, 12),
        ),
        loading: () => AppScheduleGrid(
          title: 'Core Rotation',
          loading: true,
          layers: [
            ZylvaniScheduleLayer(
              id: 'primary',
              name: 'Primary',
              shifts: [
                ZylvaniScheduleShift(
                  id: 's1',
                  assignee: 'Alex Rivera',
                  start: DateTime(2026, 12, 19),
                  end: DateTime(2026, 12, 21),
                ),
              ],
            ),
          ],
          rangeStart: DateTime(2026, 12, 19),
          rangeEnd: DateTime(2026, 12, 21),
          now: DateTime(2026, 12, 20, 12),
        ),
        error: () => AppScheduleGrid(
          title: 'Core Rotation',
          error: 'Schedule unavailable',
          layers: [
            ZylvaniScheduleLayer(
              id: 'primary',
              name: 'Primary',
              shifts: [
                ZylvaniScheduleShift(
                  id: 's1',
                  assignee: 'Alex Rivera',
                  start: DateTime(2026, 12, 19),
                  end: DateTime(2026, 12, 21),
                ),
              ],
            ),
          ],
          rangeStart: DateTime(2026, 12, 19),
          rangeEnd: DateTime(2026, 12, 21),
          now: DateTime(2026, 12, 20, 12),
        ),
        empty: () => AppScheduleGrid(
          title: 'Core Rotation',
          layers: const [],
          rangeStart: DateTime(2026, 12, 19),
          rangeEnd: DateTime(2026, 12, 21),
          now: DateTime(2026, 12, 20, 12),
        ),
      ),
      'AppPatternList': _ChartSizeCase(
        ready: () => const AppPatternList(
          title: 'Patterns',
          patterns: [
            ZylvaniLogPattern(
              id: 'p1',
              template: 'ok',
              count: 1,
              percentage: 1,
              severity: ZylvaniTelemetryTone.neutral,
              sparkline: [0, 0],
              sampleMessage: '',
            ),
          ],
        ),
        loading: () => const AppPatternList(
          title: 'Patterns',
          loading: true,
          patterns: [
            ZylvaniLogPattern(
              id: 'p1',
              template: 'ok',
              count: 1,
              percentage: 1,
              severity: ZylvaniTelemetryTone.neutral,
              sparkline: [0, 0],
              sampleMessage: '',
            ),
          ],
        ),
        error: () => const AppPatternList(
          title: 'Patterns',
          error: 'Patterns unavailable',
          patterns: [
            ZylvaniLogPattern(
              id: 'p1',
              template: 'ok',
              count: 1,
              percentage: 1,
              severity: ZylvaniTelemetryTone.neutral,
              sparkline: [0, 0],
              sampleMessage: '',
            ),
          ],
        ),
        empty: () => const AppPatternList(title: 'Patterns', patterns: []),
      ),
    };

    for (final width in [320.0, 420.0, 960.0]) {
      for (final dark in [true, false]) {
        for (final entry in cases.entries) {
          testWidgets(
            '${entry.key} async states match ready size ($width, ${dark ? 'dark' : 'light'})',
            (tester) async {
              Future<Size> pump(Widget chart) async {
                await tester.pumpWidget(
                  _sizeWrap(chart, width: width, dark: dark),
                );
                await tester.pump();
                return tester.getSize(find.byKey(const ValueKey('chart')));
              }

              final ready = await pump(entry.value.ready());
              final loading = await pump(entry.value.loading());
              final error = await pump(entry.value.error());
              final empty = await pump(entry.value.empty());
              expect(loading, ready, reason: '${entry.key} loading size');
              expect(error, ready, reason: '${entry.key} error size');
              expect(empty, ready, reason: '${entry.key} empty size');
            },
          );
        }
      }
    }

    testWidgets('cold loading and error keep the ready outer size', (
      tester,
    ) async {
      Future<Size> pump(Widget chart) async {
        await tester.pumpWidget(_sizeWrap(chart, width: 320, dark: true));
        await tester.pump();
        return tester.getSize(find.byKey(const ValueKey('chart')));
      }

      final barReady = await pump(
        const AppBarChart(
          height: 180,
          seriesLabels: ['A'],
          data: [
            AppBarChartDatum(label: 'Mon', values: [12]),
          ],
        ),
      );
      expect(
        await pump(
          const AppBarChart(
            height: 180,
            seriesLabels: ['A'],
            loading: true,
            data: [],
          ),
        ),
        barReady,
      );
      expect(
        await pump(
          const AppBarChart(
            height: 180,
            seriesLabels: ['A'],
            error: 'Gateway timeout',
            data: [],
          ),
        ),
        barReady,
      );

      final timelineReady = await pump(
        const AppActivityTimeline(
          entries: [
            AppTimelineEntry(id: '1', title: 'Deploy', timestamp: '10:00'),
          ],
        ),
      );
      expect(
        await pump(const AppActivityTimeline(entries: [], loading: true)),
        timelineReady,
      );
      expect(
        await pump(
          const AppActivityTimeline(entries: [], error: 'Feed unavailable'),
        ),
        timelineReady,
      );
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
