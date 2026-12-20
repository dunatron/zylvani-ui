import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/telemetry.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

// Regression coverage for the chart hover layout-shift bug: hovering a chart
// used to insert (or swap) a readout inside the chart's own layout, which
// changed the chart's height and pushed everything below it. Hover readouts
// now float in an overlay, so the chart size and the position of following
// content must be identical before, during and after hover.

Widget _wrap(Widget child, double width, double textScale, bool dark) {
  final data = dark
      ? ZylvaniThemeData.monoDark()
      : ZylvaniThemeData.monoLight();
  return MaterialApp(
    theme: data.toMaterialTheme(),
    home: MediaQuery(
      data: MediaQueryData(
        size: Size(width, 3000),
        textScaler: TextScaler.linear(textScale),
      ),
      child: ZylvaniTheme(
        data: data,
        child: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: width - 32,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  KeyedSubtree(key: const ValueKey('chart'), child: child),
                  const SizedBox(key: ValueKey('sibling'), height: 10),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

final _start = DateTime(2026, 12, 20, 10);
final _buckets = List<ZylvaniHistogramBucket>.generate(12, (i) {
  final b = _start.add(Duration(minutes: i * 5));
  return ZylvaniHistogramBucket(
    start: b,
    end: b.add(const Duration(minutes: 5)),
    values: {'info': (i + 1) * 10.0},
  );
});
final _points = List<ZylvaniTimePoint>.generate(
  30,
  (i) => ZylvaniTimePoint(
    timestamp: _start.add(Duration(minutes: i * 2)),
    value: 100.0 + i,
  ),
);

final _cases = <String, Widget Function()>{
  'AppBarChart': () => const AppBarChart(
    seriesLabels: ['A'],
    data: [
      AppBarChartDatum(label: 'Mon', values: [12]),
      AppBarChartDatum(label: 'Tue', values: [24]),
      AppBarChartDatum(label: 'Wed', values: [18]),
    ],
  ),
  'AppBarChart (no legend)': () => const AppBarChart(
    data: [
      AppBarChartDatum(label: 'Mon', values: [12]),
      AppBarChartDatum(label: 'Tue', values: [24]),
    ],
  ),
  'AppAreaChart': () => const AppAreaChart(
    labels: ['00', '06', '12', '18', '24'],
    series: [
      AppAreaSeries(name: 'Load', values: [10, 40, 25, 30, 12]),
    ],
  ),
  'AppDonutChart': () => const AppDonutChart(
    slices: [
      AppDonutSlice(label: 'Build', value: 60),
      AppDonutSlice(label: 'Vault', value: 40),
    ],
  ),
  'AppMetricCard': () => const AppMetricCard(
    label: 'Requests',
    value: '1,204',
    caption: 'last hour',
    sparklineValues: [1, 5, 3, 8, 4, 9],
  ),
  'AppSparkline': () => const AppSparkline(values: [1, 5, 3, 8, 4, 9]),
  'AppSegmentedBar': () => const AppSegmentedBar(
    segments: [
      AppSegmentedBarSegment(label: 'A', value: 5),
      AppSegmentedBarSegment(label: 'B', value: 3),
    ],
  ),
  'AppHistogram': () => AppHistogram(
    title: 'Volume',
    buckets: _buckets,
    series: const [ZylvaniHistogramSeries(id: 'info', label: 'Info')],
  ),
  'AppTimeSeriesChart': () => AppTimeSeriesChart(
    title: 'Latency',
    series: [ZylvaniTimeSeries(id: 'p95', label: 'p95', points: _points)],
  ),
  'AppHeatmap': () => const AppHeatmap(
    title: 'Latency Heatmap',
    timeLabels: ['10:00', '10:05', '10:10', '10:15'],
    valueLabels: ['50ms', '100ms', '250ms', '500ms'],
    buckets: [
      ZylvaniHeatmapBucket(timeIndex: 0, valueIndex: 1, count: 40),
      ZylvaniHeatmapBucket(timeIndex: 1, valueIndex: 2, count: 80),
    ],
  ),
  'AppDurationHistogram': () => const AppDurationHistogram(
    buckets: [
      ZylvaniDurationBucket(minMs: 0, maxMs: 10, count: 4),
      ZylvaniDurationBucket(minMs: 10, maxMs: 20, count: 8),
    ],
    p50Ms: 8,
    p95Ms: 15,
  ),
  'AppRetentionGrid': () => const AppRetentionGrid(
    title: 'Weekly Retention',
    cohorts: [
      ZylvaniRetentionCohort(
        label: 'Dec 01',
        cohortSize: 100,
        percentages: [100, 70, 50],
      ),
      ZylvaniRetentionCohort(
        label: 'Dec 08',
        cohortSize: 120,
        percentages: [100, 60, null],
      ),
    ],
  ),
  'AppStatusStrip': () => AppStatusStrip(
    title: 'edge-gateway',
    buckets: List.generate(
      20,
      (i) => ZylvaniStatusBucket(
        id: 'b$i',
        timestamp: _start.add(Duration(hours: i)),
        status: ZylvaniStatusLevel.operational,
        uptimePercent: 100,
      ),
    ),
  ),
  'AppScheduleGrid': () => AppScheduleGrid(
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
  'AppSpanWaterfall': () => const AppSpanWaterfall(
    title: 'Checkout Trace',
    spans: [
      ZylvaniSpanNode(
        id: 'root',
        service: 'edge-gateway',
        operation: 'POST /checkout',
        kind: ZylvaniSpanKind.server,
        startOffset: Duration.zero,
        duration: Duration(milliseconds: 500),
      ),
      ZylvaniSpanNode(
        id: 'c1',
        parentId: 'root',
        service: 'checkout-api',
        operation: 'validateCart',
        kind: ZylvaniSpanKind.internal,
        startOffset: Duration(milliseconds: 20),
        duration: Duration(milliseconds: 120),
      ),
    ],
  ),
  'AppTraceMinimap': () => AppTraceMinimap(
    spans: const [
      ZylvaniSpanNode(
        id: 'root',
        service: 'edge',
        operation: 'GET',
        kind: ZylvaniSpanKind.server,
        startOffset: Duration.zero,
        duration: Duration(milliseconds: 500),
      ),
    ],
    controller: ZylvaniTraceViewportController(),
  ),
  'AppFlameGraph': () => const AppFlameGraph(
    root: ZylvaniFlameNode(
      id: 'r',
      label: 'root',
      totalValue: 100,
      selfValue: 10,
      children: [
        ZylvaniFlameNode(
          id: 'a',
          label: 'alpha_handler_with_a_very_long_function_name_that_goes_on',
          totalValue: 60,
          selfValue: 60,
        ),
        ZylvaniFlameNode(id: 'b', label: 'beta', totalValue: 30, selfValue: 30),
      ],
    ),
  ),
  'AppFunnelChart': () => const AppFunnelChart(
    steps: [
      ZylvaniFunnelStep(id: 'a', label: 'Visit', count: 100),
      ZylvaniFunnelStep(id: 'b', label: 'Signup', count: 60),
      ZylvaniFunnelStep(id: 'c', label: 'Paid', count: 20),
    ],
  ),
  'AppFunnelChart (vertical)': () => const AppFunnelChart(
    orientation: ZylvaniFunnelOrientation.vertical,
    steps: [
      ZylvaniFunnelStep(id: 'a', label: 'Visit', count: 100),
      ZylvaniFunnelStep(id: 'b', label: 'Signup', count: 60),
    ],
  ),
  'AppMediaTransport': () => const AppMediaTransport(
    title: 'Session Replay',
    duration: Duration(seconds: 120),
    position: Duration(seconds: 30),
    isPlaying: false,
    markers: [
      AppMediaMarker(
        position: Duration(seconds: 45),
        label: 'HTTP 500',
        kind: AppMediaMarkerKind.error,
      ),
    ],
  ),
};

String _texts() => find
    .byType(Text)
    .evaluate()
    .map((e) => (e.widget as Text).data ?? '')
    .join('/');

void main() {
  for (final entry in _cases.entries) {
    for (final width in [960.0, 420.0, 320.0]) {
      for (final scale in [1.0, 2.0]) {
        for (final dark in [true, false]) {
          testWidgets(
            '${entry.key} keeps its layout while hovered '
            '(${width.toInt()}px, ${scale}x text, ${dark ? "dark" : "light"})',
            (tester) async {
              tester.view.physicalSize = const Size(1400, 3000);
              tester.view.devicePixelRatio = 1.0;
              addTearDown(tester.view.reset);
              await tester.pumpWidget(_wrap(entry.value(), width, scale, dark));
              await tester.pumpAndSettle();
              // Overflow stripes at 2.0x text on narrow widths are a separate
              // polish item; only exceptions raised while hovering count here.
              final overflowBeforeHover = tester.takeException();

              final chart = find.byKey(const ValueKey('chart'));
              final sibling = find.byKey(const ValueKey('sibling'));
              final sizeBefore = tester.getSize(chart);
              final siblingBefore = tester.getTopLeft(sibling);
              final textsBefore = _texts();
              final rect = tester.getRect(chart);

              final mouse = await tester.createGesture(
                kind: PointerDeviceKind.mouse,
              );
              await mouse.addPointer(location: Offset.zero);
              addTearDown(mouse.removePointer);

              var hoverObserved = false;
              // Sweep a grid so bars, cells, rows, markers and rings are hit
              // regardless of the chart's internal layout.
              for (var yi = 0; yi < 14; yi++) {
                for (var xi = 0; xi < 12; xi++) {
                  final p = Offset(
                    rect.left + rect.width * (xi + 0.5) / 12,
                    rect.top + rect.height * (yi + 0.5) / 14,
                  );
                  await mouse.moveTo(p);
                  await tester.pumpAndSettle();
                  if (_texts() != textsBefore) hoverObserved = true;
                  expect(
                    tester.getSize(chart),
                    sizeBefore,
                    reason: '${entry.key} changed size while hovered at $p',
                  );
                  expect(
                    tester.getTopLeft(sibling),
                    siblingBefore,
                    reason:
                        '${entry.key} moved the content below it while '
                        'hovered at $p',
                  );
                }
              }

              await mouse.moveTo(Offset.zero);
              await tester.pumpAndSettle();
              expect(tester.getSize(chart), sizeBefore);
              expect(tester.getTopLeft(sibling), siblingBefore);
              final hoverException = tester.takeException();
              if (overflowBeforeHover == null) {
                expect(hoverException, isNull);
              }

              // Charts whose hover changes visible text must actually have
              // been hovered, so the sweep cannot pass vacuously.
              if (_textReactive.contains(entry.key) && scale == 1.0) {
                expect(
                  hoverObserved,
                  isTrue,
                  reason: '${entry.key} never showed a hover readout',
                );
              }
            },
          );
        }
      }
    }
  }
}

const _textReactive = {
  'AppBarChart',
  'AppBarChart (no legend)',
  'AppAreaChart',
  'AppDonutChart',
  'AppMetricCard',
  'AppHistogram',
  'AppTimeSeriesChart',
  'AppHeatmap',
  'AppRetentionGrid',
  'AppStatusStrip',
  'AppScheduleGrid',
  'AppSpanWaterfall',
  'AppFlameGraph',
};
