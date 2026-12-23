import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/telemetry.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

Widget _wrap(
  Widget child, {
  Brightness brightness = Brightness.dark,
  double textScale = 1.0,
}) {
  final theme = brightness == Brightness.dark
      ? ZylvaniThemeData.monoDark()
      : ZylvaniThemeData.monoLight();
  return MediaQuery(
    data: MediaQueryData(
      size: const Size(1024, 900),
      textScaler: TextScaler.linear(textScale),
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
  group('v0.14.0 Observability & Telemetry widgets', () {
    test(
      'lttbDownsample handles 50k points quickly and preserves spikes & null gaps',
      () {
        final base = DateTime(2026, 12, 20, 10, 0, 0);
        final raw = List<ZylvaniTimePoint>.generate(50000, (i) {
          final t = base.add(Duration(milliseconds: i * 100));
          if (i == 25000) {
            return ZylvaniTimePoint(timestamp: t, value: null);
          }
          final v = i == 12345 ? 9999.0 : (i % 100).toDouble();
          return ZylvaniTimePoint(timestamp: t, value: v);
        });

        final sw = Stopwatch()..start();
        final sampled = lttbDownsample(raw, 400);
        sw.stop();

        expect(sampled.length, lessThanOrEqualTo(405));
        expect(sampled.first.timestamp, raw.first.timestamp);
        expect(sampled.last.timestamp, raw.last.timestamp);
        // Must preserve the 9999.0 spike and the null gap sentinel
        expect(sampled.any((p) => p.value == 9999.0), isTrue);
        expect(sampled.any((p) => p.value == null), isTrue);
        // Fast execution gate (< 500ms even on busy CI/debug VM)
        expect(sw.elapsedMilliseconds, lessThan(500));
      },
    );

    testWidgets(
      'ZylvaniTimeDomainController syncs hover, brush zoom, and reset across AppHistogram and AppTimeSeriesChart',
      (tester) async {
        final start = DateTime(2026, 12, 20, 10, 0, 0);
        final end = start.add(const Duration(hours: 1));
        final controller = ZylvaniTimeDomainController(
          domain: DateTimeRange(start: start, end: end),
        );
        addTearDown(controller.dispose);

        final buckets = List<ZylvaniHistogramBucket>.generate(12, (i) {
          final bStart = start.add(Duration(minutes: i * 5));
          return ZylvaniHistogramBucket(
            start: bStart,
            end: bStart.add(const Duration(minutes: 5)),
            values: {'info': (i + 1) * 10.0, 'error': i == 6 ? 25.0 : 2.0},
          );
        });

        final points = List<ZylvaniTimePoint>.generate(60, (i) {
          return ZylvaniTimePoint(
            timestamp: start.add(Duration(minutes: i)),
            value: i == 30 ? null : 100.0 + i,
          );
        });

        await tester.pumpWidget(
          _wrap(
            Column(
              children: [
                AppHistogram(
                  title: 'Volume',
                  controller: controller,
                  buckets: buckets,
                  series: const [
                    ZylvaniHistogramSeries(id: 'info', label: 'Info'),
                    ZylvaniHistogramSeries(
                      id: 'error',
                      label: 'Error',
                      tone: ZylvaniTelemetryTone.danger,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                AppTimeSeriesChart(
                  title: 'Latency',
                  controller: controller,
                  thresholds: const [
                    ZylvaniThresholdLine(value: 140, label: 'SLO 140ms'),
                  ],
                  annotations: [
                    ZylvaniTimeAnnotation(
                      id: 'dep1',
                      timestamp: start.add(const Duration(minutes: 20)),
                      label: 'v2.14.0',
                    ),
                  ],
                  series: [
                    ZylvaniTimeSeries(
                      id: 'p95',
                      label: 'p95',
                      points: points,
                      fillArea: true,
                    ),
                  ],
                ),
              ],
            ),
          ),
        );

        expect(find.byType(RepaintBoundary), findsWidgets);
        expect(controller.isZoomed, isFalse);

        // Programmatic brush + commit syncs both charts and exposes Reset zoom
        final subRange = DateTimeRange(
          start: start.add(const Duration(minutes: 10)),
          end: start.add(const Duration(minutes: 30)),
        );
        controller.setBrushSelection(subRange);
        controller.commitBrushZoom();
        await tester.pumpAndSettle();

        expect(controller.isZoomed, isTrue);
        expect(controller.visibleDomain, subRange);
        expect(find.text('Reset zoom'), findsNWidgets(2));

        // Synced hover updates readout on both widgets
        controller.setHoverTime(start.add(const Duration(minutes: 20)));
        await tester.pump();
        expect(find.textContaining('10:20:00'), findsWidgets);

        // Tap Reset zoom
        await tester.tap(find.text('Reset zoom').first);
        await tester.pumpAndSettle();
        expect(controller.isZoomed, isFalse);
      },
    );

    testWidgets(
      'AppQueryBar renders tokens, navigates suggestions, and closes on Escape',
      (tester) async {
        List<ZylvaniQueryToken> tokens = const [
          ZylvaniQueryToken(id: 't1', key: 'env', value: 'production'),
        ];
        List<ZylvaniQueryToken>? submitted;

        await tester.pumpWidget(
          _wrap(
            StatefulBuilder(
              builder: (context, setState) {
                return AppQueryBar(
                  tokens: tokens,
                  onTokensChanged: (next) => setState(() => tokens = next),
                  onSubmit: (t) => submitted = t,
                  onSuggest: (input, _) => const [
                    ZylvaniQuerySuggestion(
                      label: 'service:edge-gateway',
                      insertText: 'service:edge-gateway',
                      category: 'service',
                    ),
                    ZylvaniQuerySuggestion(
                      label: 'level:error',
                      insertText: 'level:error',
                      category: 'level',
                    ),
                  ],
                );
              },
            ),
          ),
        );

        expect(find.text('env:production'), findsOneWidget);

        await tester.tap(find.byType(TextField));
        await tester.pumpAndSettle();
        expect(find.text('service:edge-gateway'), findsOneWidget);
        expect(find.text('level:error'), findsOneWidget);

        // ArrowDown selects level:error, Enter applies it as a pill
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();

        expect(tokens.length, 2);
        expect(tokens.last.displayLabel, 'level:error');

        // Escape closes suggestions popover
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.text('service:edge-gateway'), findsNothing);

        // Empty Enter triggers submit
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(submitted?.length, 2);
      },
    );

    testWidgets(
      'AppFacetRail filters via search, toggles include/exclude, and expands more',
      (tester) async {
        String? includedVal;
        String? excludedVal;

        await tester.pumpWidget(
          _wrap(
            AppFacetRail(
              groups: const [
                ZylvaniFacetGroup(
                  id: 'service',
                  label: 'service',
                  initialVisibleCount: 2,
                  values: [
                    ZylvaniFacetValue(value: 'edge-gateway', count: 500),
                    ZylvaniFacetValue(value: 'checkout-api', count: 300),
                    ZylvaniFacetValue(value: 'media-worker', count: 120),
                  ],
                ),
              ],
              onInclude: (g, v) => includedVal = '$g:$v',
              onExclude: (g, v) => excludedVal = '$g:$v',
            ),
          ),
        );

        expect(find.text('edge-gateway'), findsOneWidget);
        expect(find.text('media-worker'), findsNothing);
        expect(find.text('Show 1 more'), findsOneWidget);

        await tester.tap(find.text('Show 1 more'));
        await tester.pumpAndSettle();
        expect(find.text('media-worker'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.add_rounded).first);
        await tester.pump();
        expect(includedVal, 'service:edge-gateway');

        await tester.tap(find.byIcon(Icons.remove_rounded).first);
        await tester.pump();
        expect(excludedVal, 'service:edge-gateway');

        await tester.enterText(find.byType(TextField), 'media');
        await tester.pumpAndSettle();
        expect(find.text('media-worker'), findsOneWidget);
        expect(find.text('edge-gateway'), findsNothing);
      },
    );

    testWidgets(
      'AppStackTrace toggles In-App / All Frames and expands source context',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            const AppStackTrace(
              exceptionType: 'TimeoutException',
              exceptionMessage: 'Request exceeded 5000ms deadline',
              frames: [
                ZylvaniStackFrame(
                  file: 'lib/client.dart',
                  line: 42,
                  function: 'ApiClient.fetch',
                  inApp: true,
                  contextLines: {
                    41: 'final res = await send();',
                    42: 'throw TimeoutException();',
                    43: 'return res;',
                  },
                ),
                ZylvaniStackFrame(
                  file: 'package:http/src/io.dart',
                  line: 99,
                  function: 'IOClient.send',
                  inApp: false,
                ),
              ],
            ),
          ),
        );

        expect(find.text('TimeoutException'), findsOneWidget);
        expect(find.text('throw TimeoutException();'), findsOneWidget);
        expect(find.text('+1 vendor frame'), findsOneWidget);
        expect(find.text('IOClient.send'), findsNothing);

        await tester.tap(find.text('All Frames'));
        await tester.pumpAndSettle();
        expect(find.text('IOClient.send'), findsOneWidget);
      },
    );

    testWidgets(
      'AppTriageShortcuts handles j/k/Enter and ignores keys when TextField focused',
      (tester) async {
        var index = 0;
        var opened = false;
        final focusNode = FocusNode();
        addTearDown(focusNode.dispose);

        await tester.pumpWidget(
          _wrap(
            AppTriageShortcuts(
              focusNode: focusNode,
              autofocus: true,
              showHintBar: true,
              onNext: () => index++,
              onPrevious: () => index--,
              onOpen: () => opened = true,
              child: const Column(children: [Text('Triage Item'), TextField()]),
            ),
          ),
        );

        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.keyJ);
        await tester.pump();
        expect(index, 1);

        await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
        await tester.pump();
        expect(index, 0);

        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        expect(opened, isTrue);

        // Focus the TextField: j must NOT fire onNext
        await tester.tap(find.byType(TextField));
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.keyJ);
        await tester.pump();
        expect(index, 0);
      },
    );

    testWidgets('Upgraded existing widgets support v0.14.0 telemetry props', (
      tester,
    ) async {
      var live = false;
      String? jsonInc;
      String? jsonExc;
      int? selectedRow;

      await tester.pumpWidget(
        _wrap(
          StatefulBuilder(
            builder: (context, setState) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppDateRangePicker(
                    presets: AppDateRangePicker.relativeTelemetryPresets(),
                    timezoneLabel: 'UTC',
                    isLive: live,
                    onLiveChanged: (v) => setState(() => live = v),
                  ),
                  const SizedBox(height: 12),
                  AppLogViewer(
                    maxEntries: 2,
                    entries: List.generate(
                      5,
                      (i) => AppLogEntry(
                        timestamp: DateTime(2026, 12, 20, 10, 0, i),
                        level: AppLogLevel.info,
                        message: 'line-$i',
                      ),
                    ),
                    height: 120,
                  ),
                  const SizedBox(height: 12),
                  AppJsonInspector(
                    data: const {'service': 'edge-gateway'},
                    onFilterInclude: (p, v) => jsonInc = '$p=$v',
                    onFilterExclude: (p, v) => jsonExc = '$p!=$v',
                  ),
                  const SizedBox(height: 12),
                  const AppActivityTimeline(
                    breadcrumbMode: true,
                    entries: [
                      AppTimelineEntry(
                        id: 'bc1',
                        timestamp: '10:00:01',
                        actorName: 'http',
                        title: 'GET /healthz 200',
                        description: 'latency=4ms',
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ZylvaniDataTable<String>(
                    denseExplorer: true,
                    columnVisibilityMenu: true,
                    enableKeyboardNavigation: true,
                    selectedIndex: selectedRow,
                    onSelectedIndexChanged: (i) =>
                        setState(() => selectedRow = i),
                    showWindowEnd: false,
                    rows: const ['row-a', 'row-b'],
                    columns: [
                      ZylvaniColumn(
                        label: 'Name',
                        priority: ZylvaniColumnPriority.primary,
                        cell: (ctx, r) => Text(r),
                      ),
                      ZylvaniColumn(
                        label: 'Tag',
                        cell: (ctx, r) => const Text('prod'),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      );

      expect(find.text('UTC'), findsOneWidget);
      expect(find.text('Live'), findsOneWidget);
      await tester.tap(find.text('Live'));
      await tester.pump();
      expect(live, isTrue);

      // Ring buffer dropped 3 of 5 entries
      expect(find.text('3 dropped'), findsOneWidget);
      expect(find.text('line-4'), findsOneWidget);
      expect(find.text('line-0'), findsNothing);

      // JSON filter include/exclude
      await tester.tap(find.byIcon(Icons.add_rounded).first);
      await tester.pump();
      expect(jsonInc, r'$.service=edge-gateway');
      await tester.tap(find.byIcon(Icons.remove_rounded).first);
      await tester.pump();
      expect(jsonExc, r'$.service!=edge-gateway');

      // Breadcrumb expand
      expect(find.text('latency=4ms'), findsNothing);
      await tester.tap(find.text('GET /healthz 200'));
      await tester.pumpAndSettle();
      expect(find.text('latency=4ms'), findsOneWidget);

      // DataTable Columns toggle menu exists
      expect(find.text('Columns'), findsOneWidget);
    });

    for (final brightness in [Brightness.light, Brightness.dark]) {
      testWidgets(
        'Overflow safety at 2.0x TextScaler in ${brightness.name} mode',
        (tester) async {
          final start = DateTime(2026, 12, 20, 10, 0, 0);
          final end = start.add(const Duration(minutes: 30));
          final ctrl = ZylvaniTimeDomainController(
            domain: DateTimeRange(start: start, end: end),
          );
          addTearDown(ctrl.dispose);

          await tester.pumpWidget(
            _wrap(
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppQueryBar(
                    tokens: const [
                      ZylvaniQueryToken(
                        id: 'q1',
                        key: 'service',
                        value: 'edge-gateway',
                      ),
                    ],
                    onTokensChanged: (_) {},
                  ),
                  const SizedBox(height: 12),
                  AppHistogram(
                    title: 'Event Volume',
                    controller: ctrl,
                    buckets: [
                      ZylvaniHistogramBucket(
                        start: start,
                        end: end,
                        values: const {'info': 10},
                      ),
                    ],
                    series: const [
                      ZylvaniHistogramSeries(id: 'info', label: 'Info'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  AppTimeSeriesChart(
                    title: 'Latency',
                    controller: ctrl,
                    series: [
                      ZylvaniTimeSeries(
                        id: 'p95',
                        label: 'p95',
                        points: [
                          ZylvaniTimePoint(timestamp: start, value: 120),
                          ZylvaniTimePoint(timestamp: end, value: 140),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const AppFacetRail(
                    groups: [
                      ZylvaniFacetGroup(
                        id: 'svc',
                        label: 'service',
                        values: [
                          ZylvaniFacetValue(value: 'edge-gateway', count: 42),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const AppStackTrace(
                    exceptionType: 'StateError',
                    exceptionMessage: 'Bad state',
                    frames: [
                      ZylvaniStackFrame(
                        file: 'lib/app.dart',
                        line: 10,
                        function: 'run',
                      ),
                    ],
                  ),
                ],
              ),
              brightness: brightness,
              textScale: 2.0,
            ),
          );

          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
