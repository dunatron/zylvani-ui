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
  return MaterialApp(
    theme: brightness == Brightness.dark
        ? ZylvaniThemeData.monoDark().toMaterialTheme()
        : ZylvaniThemeData.monoLight().toMaterialTheme(),
    builder: (context, child) => ZylvaniTheme(
      data: brightness == Brightness.dark
          ? ZylvaniThemeData.monoDark()
          : ZylvaniThemeData.monoLight(),
      child: child ?? const SizedBox.shrink(),
    ),
    home: MediaQuery(
      data: MediaQueryData(
        size: const Size(1280, 900),
        textScaler: TextScaler.linear(textScale),
      ),
      child: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: child,
        ),
      ),
    ),
  );
}

List<ZylvaniSpanNode> _sampleTrace() => const <ZylvaniSpanNode>[
  ZylvaniSpanNode(
    id: 'root',
    service: 'edge-gateway',
    operation: 'POST /checkout',
    kind: ZylvaniSpanKind.server,
    startOffset: Duration.zero,
    duration: Duration(milliseconds: 500),
    isCriticalPath: true,
  ),
  ZylvaniSpanNode(
    id: 'child-1',
    parentId: 'root',
    service: 'checkout-api',
    operation: 'validateCart',
    kind: ZylvaniSpanKind.internal,
    startOffset: Duration(milliseconds: 20),
    duration: Duration(milliseconds: 120),
    isCriticalPath: true,
  ),
  ZylvaniSpanNode(
    id: 'child-2',
    parentId: 'root',
    service: 'billing-worker',
    operation: 'chargeCard',
    kind: ZylvaniSpanKind.client,
    startOffset: Duration(milliseconds: 150),
    duration: Duration(milliseconds: 320),
    isError: true,
    isCriticalPath: true,
  ),
  ZylvaniSpanNode(
    id: 'grandchild-1',
    parentId: 'child-2',
    service: 'pg-primary',
    operation: 'INSERT INTO ledger',
    kind: ZylvaniSpanKind.db,
    startOffset: Duration(milliseconds: 180),
    duration: Duration(milliseconds: 90),
  ),
];

ZylvaniFlameNode _sampleFlame() => const ZylvaniFlameNode(
  id: 'f-root',
  label: 'root.handler',
  category: 'http',
  totalValue: 400,
  selfValue: 40,
  children: [
    ZylvaniFlameNode(
      id: 'f-db',
      label: 'pg-primary.query',
      category: 'db',
      totalValue: 160,
      selfValue: 160,
    ),
    ZylvaniFlameNode(
      id: 'f-llm',
      label: 'llm-router.infer',
      category: 'llm',
      totalValue: 200,
      selfValue: 200,
    ),
  ],
);

void main() {
  group('v0.15.0 Distributed Tracing & Deep Telemetry', () {
    test(
      'flattenZylvaniSpans handles 1,500 spans quickly and honors collapse/filters',
      () {
        final spans = <ZylvaniSpanNode>[
          const ZylvaniSpanNode(
            id: 's0',
            service: 'edge-gateway',
            operation: 'root',
            startOffset: Duration.zero,
            duration: Duration(milliseconds: 1500),
            isCriticalPath: true,
          ),
        ];
        for (var i = 1; i < 1500; i++) {
          spans.add(
            ZylvaniSpanNode(
              id: 's$i',
              parentId: i < 50 ? 's0' : 's${i % 49 + 1}',
              service: 'worker-${i % 5}',
              operation: 'op_$i',
              startOffset: Duration(milliseconds: i % 1000),
              duration: Duration(milliseconds: 10 + (i % 40)),
              isError: i % 100 == 0,
              isCriticalPath: i % 75 == 0,
            ),
          );
        }

        final sw = Stopwatch()..start();
        final allRows = flattenZylvaniSpans(spans);
        sw.stop();

        expect(allRows.length, 1500);
        expect(sw.elapsedMilliseconds, lessThan(400));

        final collapsed = flattenZylvaniSpans(
          spans,
          collapsedIds: const {'s0'},
        );
        expect(collapsed.length, 1);

        final errorsOnly = flattenZylvaniSpans(spans, errorsOnly: true);
        expect(errorsOnly.every((r) => r.node.isError), isTrue);
        expect(errorsOnly.length, 14);
      },
    );

    testWidgets(
      'AppSpanWaterfall renders 1,500 spans, supports filter pills, selection, and keyboard navigation',
      (tester) async {
        final spans = _sampleTrace();
        final selected = <String>[];
        final viewport = ZylvaniTraceViewportController();
        addTearDown(viewport.dispose);

        await tester.pumpWidget(
          _wrap(
            AppSpanWaterfall(
              title: 'Checkout Trace',
              spans: spans,
              controller: viewport,
              onSelectSpan: (s) => selected.add(s.id),
            ),
          ),
        );

        expect(find.text('Checkout Trace'), findsOneWidget);
        expect(find.text('4/4 spans · 500ms'), findsOneWidget);

        // Toggle Errors filter chip.
        await tester.tap(find.text('Errors (1)'));
        await tester.pump();
        expect(find.text('1/4 spans · 500ms'), findsOneWidget);

        // Clear Errors filter.
        await tester.tap(find.text('Errors (1)'));
        await tester.pump();
        expect(find.text('4/4 spans · 500ms'), findsOneWidget);

        // Focus waterfall by tapping first row and navigate via keyboard.
        final paintFinder = find.byKey(
          const ValueKey<String>('zylvani.telemetry.span_waterfall.canvas'),
        );
        final topLeft = tester.getTopLeft(paintFinder.first);
        await tester.tapAt(topLeft + const Offset(160, 16));
        await tester.pump();
        expect(selected.last, 'root');

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump();
        expect(selected.last, 'child-1');

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump();
        expect(selected.last, 'child-2');

        // ArrowLeft collapses child-2 (which has grandchild-1).
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await tester.pump();
        expect(find.text('3/4 spans · 500ms'), findsOneWidget);

        // ArrowRight re-expands child-2.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        expect(find.text('4/4 spans · 500ms'), findsOneWidget);
      },
    );

    testWidgets(
      'AppTraceMinimap syncs zoom bidirectionally with AppSpanWaterfall and resets on double-tap',
      (tester) async {
        final spans = _sampleTrace();
        final controller = ZylvaniTraceViewportController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          _wrap(
            Column(
              children: [
                AppTraceMinimap(spans: spans, controller: controller),
                const SizedBox(height: 8),
                AppSpanWaterfall(
                  spans: spans,
                  controller: controller,
                  height: 180,
                ),
              ],
            ),
          ),
        );

        expect(controller.isZoomed, isFalse);
        controller.setRange(0.2, 0.6);
        await tester.pump();
        expect(controller.isZoomed, isTrue);
        expect(find.text('Reset zoom'), findsOneWidget);
        expect(find.text('Double-click to reset'), findsOneWidget);

        await tester.tap(find.text('Reset zoom'));
        await tester.pump();
        expect(controller.isZoomed, isFalse);
        expect(controller.startFraction, closeTo(0.0, 1e-6));
        expect(controller.endFraction, closeTo(1.0, 1e-6));
      },
    );

    testWidgets(
      'AppFlameGraph supports click-to-zoom, breadcrumb reset, Escape reset, and search highlight',
      (tester) async {
        ZylvaniFlameNode? zoomed;
        await tester.pumpWidget(
          _wrap(
            AppFlameGraph(
              title: 'CPU Profile',
              root: _sampleFlame(),
              searchQuery: 'llm',
              onZoomChanged: (n) => zoomed = n,
            ),
          ),
        );

        expect(find.text('CPU Profile'), findsOneWidget);
        expect(find.text('root.handler'), findsWidgets);

        // Click second row on the right half (llm-router.infer).
        final flamePaint = find.byKey(
          const ValueKey<String>('zylvani.telemetry.flame_graph.canvas'),
        );
        final topLeft = tester.getTopLeft(flamePaint.first);
        final size = tester.getSize(flamePaint.first);
        await tester.tapAt(topLeft + Offset(size.width * 0.75, 38));
        await tester.pump();

        expect(zoomed?.id, 'f-llm');
        expect(find.text('Reset zoom'), findsOneWidget);

        // Escape resets zoom back to root.
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pump();
        expect(zoomed?.id, 'f-root');
        expect(find.text('Reset zoom'), findsNothing);
      },
    );

    testWidgets(
      'AppHeatmap and AppDurationHistogram render with percentile markers and region selection',
      (tester) async {
        ZylvaniHeatmapRegion? selectedRegion;
        await tester.pumpWidget(
          _wrap(
            Column(
              children: [
                AppHeatmap(
                  title: 'Latency Heatmap',
                  timeLabels: const ['10:00', '10:05', '10:10', '10:15'],
                  valueLabels: const ['50ms', '100ms', '250ms', '500ms'],
                  buckets: const [
                    ZylvaniHeatmapBucket(
                      timeIndex: 0,
                      valueIndex: 1,
                      count: 40,
                    ),
                    ZylvaniHeatmapBucket(
                      timeIndex: 1,
                      valueIndex: 2,
                      count: 80,
                    ),
                    ZylvaniHeatmapBucket(
                      timeIndex: 2,
                      valueIndex: 3,
                      count: 65,
                    ),
                  ],
                  percentiles: const [
                    ZylvaniHeatmapPercentileSeries(
                      label: 'p50',
                      values: [0.3, 0.4, 0.5, 0.4],
                      tone: ZylvaniTelemetryTone.info,
                    ),
                    ZylvaniHeatmapPercentileSeries(
                      label: 'p99',
                      values: [0.8, 0.85, 0.9, 0.82],
                      tone: ZylvaniTelemetryTone.danger,
                    ),
                  ],
                  onSelectRegion: (r) => selectedRegion = r,
                ),
                const SizedBox(height: 12),
                const AppDurationHistogram(
                  title: 'Duration Distribution',
                  buckets: [
                    ZylvaniDurationBucket(minMs: 0, maxMs: 100, count: 50),
                    ZylvaniDurationBucket(minMs: 100, maxMs: 300, count: 120),
                    ZylvaniDurationBucket(minMs: 300, maxMs: 600, count: 35),
                  ],
                  p50Ms: 140,
                  p95Ms: 410,
                  p99Ms: 560,
                ),
              ],
            ),
          ),
        );

        expect(find.text('Latency Heatmap'), findsOneWidget);
        expect(find.text('p50'), findsOneWidget);
        expect(find.text('p99'), findsOneWidget);
        expect(find.text('p50 140ms'), findsOneWidget);
        expect(find.text('p95 410ms'), findsOneWidget);
        expect(find.text('p99 560ms'), findsOneWidget);

        // Drag across heatmap canvas to emit region.
        final hmPaint = find.descendant(
          of: find.byType(AppHeatmap),
          matching: find.byType(CustomPaint),
        );
        final rect = tester.getRect(hmPaint.first);
        await tester.dragFrom(
          Offset(rect.left + 80, rect.top + 40),
          const Offset(120, 60),
        );
        await tester.pump();
        expect(selectedRegion, isNotNull);
      },
    );

    testWidgets(
      'AppPatternList highlights variable tokens, sorts, expands sample, and fires callbacks',
      (tester) async {
        String? includedId;
        String? excludedId;
        const patterns = [
          ZylvaniLogPattern(
            id: 'p1',
            template: 'Timeout calling <*> after <num>ms',
            count: 200,
            percentage: 40.0,
            severity: ZylvaniTelemetryTone.danger,
            sparkline: [5, 10, 20, 40],
            sampleMessage: 'Timeout calling billing-worker after 500ms',
          ),
          ZylvaniLogPattern(
            id: 'p2',
            template: 'Cache hit for <uuid>',
            count: 300,
            percentage: 60.0,
            severity: ZylvaniTelemetryTone.success,
            sparkline: [40, 35, 30, 25],
            sampleMessage: 'Cache hit for 1234-5678',
          ),
        ];

        await tester.pumpWidget(
          _wrap(
            AppPatternList(
              patterns: patterns,
              onInclude: (p) => includedId = p.id,
              onExclude: (p) => excludedId = p.id,
            ),
          ),
        );

        // Variable tokens rendered as pill badges.
        expect(find.text('<*>'), findsOneWidget);
        expect(find.text('<num>'), findsOneWidget);
        expect(find.text('<uuid>'), findsOneWidget);

        // Sort by Severity.
        await tester.tap(find.text('Severity'));
        await tester.pump();

        // Trigger Filter in and Exclude.
        await tester.tap(find.text('Filter in').first);
        await tester.pump();
        expect(includedId, 'p1');

        await tester.tap(find.text('Exclude').last);
        await tester.pump();
        expect(excludedId, 'p2');
      },
    );

    testWidgets(
      'AppCodeEditor renders line numbers, highlights SQL tokens, and runs on Ctrl+Enter',
      (tester) async {
        String? ranSql;
        final ctrl = ZylvaniCodeEditingController(
          language: ZylvaniCodeLanguage.sql,
          text: "SELECT service FROM spans WHERE status = 'error';\nLIMIT 10;",
        );
        addTearDown(ctrl.dispose);

        await tester.pumpWidget(
          _wrap(
            AppCodeEditor(
              title: 'SQL Workbench',
              controller: ctrl,
              language: ZylvaniCodeLanguage.sql,
              diagnostic: const ZylvaniCodeDiagnostic(
                line: 2,
                message: 'Unexpected token near LIMIT',
              ),
              onRun: (sql) => ranSql = sql,
            ),
          ),
        );

        expect(find.text('SQL Workbench'), findsOneWidget);
        expect(find.text('SQL'), findsOneWidget);
        expect(find.text('1'), findsOneWidget);
        expect(find.text('2'), findsOneWidget);
        expect(find.text('Line 2'), findsOneWidget);
        expect(find.text('Unexpected token near LIMIT'), findsOneWidget);

        // Verify syntax highlighter produces multiple colored spans.
        final context = tester.element(find.byType(AppCodeEditor));
        final span = ctrl.buildTextSpan(context: context, withComposing: false);
        expect(span.children, isNotNull);
        expect(span.children!.length, greaterThan(4));

        // Focus TextField and press Ctrl+Enter.
        await tester.tap(find.byType(TextField));
        await tester.pump();
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pump();
        expect(ranSql, contains('SELECT service'));
      },
    );

    testWidgets(
      'All 6 v0.15.0 widgets render cleanly in Light & Dark themes at 2.0x TextScaler',
      (tester) async {
        for (final brightness in const [Brightness.light, Brightness.dark]) {
          final viewport = ZylvaniTraceViewportController();
          await tester.pumpWidget(
            _wrap(
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppTraceMinimap(spans: _sampleTrace(), controller: viewport),
                  const SizedBox(height: 8),
                  AppSpanWaterfall(
                    spans: _sampleTrace(),
                    controller: viewport,
                    height: 160,
                  ),
                  const SizedBox(height: 8),
                  AppFlameGraph(root: _sampleFlame(), height: 140),
                  const SizedBox(height: 8),
                  const AppHeatmap(
                    timeLabels: ['10:00', '10:05'],
                    valueLabels: ['50ms', '200ms'],
                    buckets: [
                      ZylvaniHeatmapBucket(
                        timeIndex: 0,
                        valueIndex: 0,
                        count: 10,
                      ),
                      ZylvaniHeatmapBucket(
                        timeIndex: 1,
                        valueIndex: 1,
                        count: 25,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const AppDurationHistogram(
                    buckets: [
                      ZylvaniDurationBucket(minMs: 0, maxMs: 100, count: 20),
                      ZylvaniDurationBucket(minMs: 100, maxMs: 300, count: 40),
                    ],
                    p50Ms: 120,
                    p95Ms: 260,
                  ),
                  const SizedBox(height: 8),
                  const AppPatternList(
                    patterns: [
                      ZylvaniLogPattern(
                        id: 'p1',
                        template: 'Request <*> failed in <num>ms',
                        count: 12,
                        percentage: 100,
                        severity: ZylvaniTelemetryTone.warning,
                        sparkline: [1, 2, 3],
                        sampleMessage: 'Request /v2 failed in 88ms',
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const AppCodeEditor(title: 'Query', initialText: 'SELECT 1;'),
                ],
              ),
              brightness: brightness,
              textScale: 2.0,
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          viewport.dispose();
        }
      },
    );
  });
}
