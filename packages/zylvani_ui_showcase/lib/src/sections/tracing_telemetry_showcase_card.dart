import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:zylvani_ui/telemetry.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

/// Interactive Distributed Tracing & Deep Telemetry (v0.15.0) showcase card.
class TracingTelemetryShowcaseCard extends StatefulWidget {
  const TracingTelemetryShowcaseCard({super.key});

  @override
  State<TracingTelemetryShowcaseCard> createState() =>
      _TracingTelemetryShowcaseCardState();
}

class _TracingTelemetryShowcaseCardState
    extends State<TracingTelemetryShowcaseCard> {
  late final ZylvaniTraceViewportController _traceViewport;
  late final List<ZylvaniSpanNode> _spans;
  late final ZylvaniFlameNode _flameRoot;
  late final List<String> _timeLabels;
  late final List<String> _latencyLabels;
  late final List<ZylvaniHeatmapBucket> _heatmapBuckets;
  late final List<ZylvaniHeatmapPercentileSeries> _percentiles;
  late final List<ZylvaniDurationBucket> _durationBuckets;
  late final List<ZylvaniLogPattern> _patterns;
  late final ZylvaniCodeEditingController _sqlController;

  String? _selectedSpanId;
  String _flameQuery = '';
  String _heatmapStatus = 'Drag across cells to filter a latency window';
  String _patternStatus = 'Click a pattern row to inspect its sample log';
  String _queryResult = 'Press Cmd/Ctrl+Enter or Run to execute query';

  @override
  void initState() {
    super.initState();
    _traceViewport = ZylvaniTraceViewportController();
    _spans = const <ZylvaniSpanNode>[
      ZylvaniSpanNode(
        id: 'sp-root',
        service: 'edge-gateway',
        operation: 'POST /v2/checkout/confirm',
        kind: ZylvaniSpanKind.server,
        startOffset: Duration.zero,
        duration: Duration(milliseconds: 640),
        isCriticalPath: true,
      ),
      ZylvaniSpanNode(
        id: 'sp-auth',
        parentId: 'sp-root',
        service: 'edge-gateway',
        operation: 'verify_session_jwt',
        kind: ZylvaniSpanKind.internal,
        startOffset: Duration(milliseconds: 8),
        duration: Duration(milliseconds: 22),
        isCriticalPath: true,
      ),
      ZylvaniSpanNode(
        id: 'sp-checkout',
        parentId: 'sp-root',
        service: 'checkout-api',
        operation: 'ConfirmOrder',
        kind: ZylvaniSpanKind.server,
        startOffset: Duration(milliseconds: 34),
        duration: Duration(milliseconds: 580),
        isCriticalPath: true,
      ),
      ZylvaniSpanNode(
        id: 'sp-db-lock',
        parentId: 'sp-checkout',
        service: 'pg-primary',
        operation: 'SELECT * FROM orders FOR UPDATE',
        kind: ZylvaniSpanKind.db,
        startOffset: Duration(milliseconds: 48),
        duration: Duration(milliseconds: 112),
        isCriticalPath: true,
      ),
      ZylvaniSpanNode(
        id: 'sp-llm-risk',
        parentId: 'sp-checkout',
        service: 'llm-router',
        operation: 'fraud_score.v2.15.0',
        kind: ZylvaniSpanKind.llm,
        startOffset: Duration(milliseconds: 165),
        duration: Duration(milliseconds: 295),
        isCriticalPath: true,
      ),
      ZylvaniSpanNode(
        id: 'sp-billing',
        parentId: 'sp-checkout',
        service: 'billing-worker',
        operation: 'capture_payment_intent',
        kind: ZylvaniSpanKind.client,
        startOffset: Duration(milliseconds: 465),
        duration: Duration(milliseconds: 138),
        isError: true,
        isCriticalPath: true,
      ),
      ZylvaniSpanNode(
        id: 'sp-events',
        parentId: 'sp-checkout',
        service: 'event-bus',
        operation: 'publish order.confirmed',
        kind: ZylvaniSpanKind.producer,
        startOffset: Duration(milliseconds: 470),
        duration: Duration(milliseconds: 42),
      ),
    ];
    _selectedSpanId = 'sp-llm-risk';

    _flameRoot = const ZylvaniFlameNode(
      id: 'fn-root',
      label: 'edge-gateway:handleRequest',
      category: 'http',
      totalValue: 640,
      selfValue: 26,
      tone: ZylvaniTelemetryTone.accent,
      children: [
        ZylvaniFlameNode(
          id: 'fn-auth',
          label: 'jwt.verifySignature',
          category: 'crypto',
          totalValue: 48,
          selfValue: 48,
          tone: ZylvaniTelemetryTone.info,
        ),
        ZylvaniFlameNode(
          id: 'fn-checkout',
          label: 'checkout-api:confirmOrder',
          category: 'service',
          totalValue: 566,
          selfValue: 42,
          tone: ZylvaniTelemetryTone.accent,
          children: [
            ZylvaniFlameNode(
              id: 'fn-sql',
              label: 'pg-primary:queryRowLock',
              category: 'db',
              totalValue: 132,
              selfValue: 132,
              tone: ZylvaniTelemetryTone.warning,
            ),
            ZylvaniFlameNode(
              id: 'fn-llm',
              label: 'llm-router:scoreRisk',
              category: 'llm',
              totalValue: 280,
              selfValue: 90,
              tone: ZylvaniTelemetryTone.success,
              children: [
                ZylvaniFlameNode(
                  id: 'fn-tok',
                  label: 'tokenizer.encodePrompt',
                  category: 'llm',
                  totalValue: 74,
                  selfValue: 74,
                  tone: ZylvaniTelemetryTone.info,
                ),
                ZylvaniFlameNode(
                  id: 'fn-stream',
                  label: 'stream.decodeCompletion',
                  category: 'llm',
                  totalValue: 116,
                  selfValue: 116,
                  tone: ZylvaniTelemetryTone.success,
                ),
              ],
            ),
            ZylvaniFlameNode(
              id: 'fn-bill',
              label: 'billing-worker:captureIntent',
              category: 'payments',
              totalValue: 112,
              selfValue: 112,
              tone: ZylvaniTelemetryTone.danger,
            ),
          ],
        ),
      ],
    );

    _timeLabels = List<String>.generate(
      12,
      (i) => '10:${(i * 5).toString().padLeft(2, '0')}',
    );
    _latencyLabels = const ['20ms', '50ms', '100ms', '200ms', '400ms', '800ms'];
    _heatmapBuckets = <ZylvaniHeatmapBucket>[];
    for (var t = 0; t < _timeLabels.length; t++) {
      for (var v = 0; v < _latencyLabels.length; v++) {
        final peak = (t == 7 || t == 8) ? 3.6 : 1.8;
        final dist = (v - peak).abs();
        final count = math.max(
          0.0,
          95.0 * math.exp(-dist * dist * 0.65) + (t % 3) * 4,
        );
        _heatmapBuckets.add(
          ZylvaniHeatmapBucket(timeIndex: t, valueIndex: v, count: count),
        );
      }
    }
    _percentiles = const [
      ZylvaniHeatmapPercentileSeries(
        label: 'p50',
        tone: ZylvaniTelemetryTone.info,
        values: [
          0.30,
          0.32,
          0.31,
          0.34,
          0.33,
          0.35,
          0.42,
          0.56,
          0.54,
          0.38,
          0.34,
          0.32,
        ],
      ),
      ZylvaniHeatmapPercentileSeries(
        label: 'p95',
        tone: ZylvaniTelemetryTone.warning,
        values: [
          0.58,
          0.60,
          0.57,
          0.61,
          0.62,
          0.66,
          0.74,
          0.86,
          0.84,
          0.68,
          0.62,
          0.59,
        ],
      ),
      ZylvaniHeatmapPercentileSeries(
        label: 'p99',
        tone: ZylvaniTelemetryTone.danger,
        values: [
          0.76,
          0.78,
          0.74,
          0.79,
          0.80,
          0.84,
          0.90,
          0.96,
          0.94,
          0.85,
          0.79,
          0.76,
        ],
      ),
    ];

    _durationBuckets = const [
      ZylvaniDurationBucket(minMs: 0, maxMs: 50, count: 142, label: '0ms'),
      ZylvaniDurationBucket(minMs: 50, maxMs: 100, count: 318),
      ZylvaniDurationBucket(minMs: 100, maxMs: 200, count: 486),
      ZylvaniDurationBucket(minMs: 200, maxMs: 350, count: 294),
      ZylvaniDurationBucket(minMs: 350, maxMs: 500, count: 128),
      ZylvaniDurationBucket(minMs: 500, maxMs: 750, count: 54),
      ZylvaniDurationBucket(
        minMs: 750,
        maxMs: 1000,
        count: 19,
        label: '1000ms',
      ),
    ];

    _patterns = const [
      ZylvaniLogPattern(
        id: 'pat-1',
        service: 'billing-worker',
        template: 'Upstream timeout calling <*> after <num>ms (trace=<uuid>)',
        count: 1482,
        percentage: 42.6,
        severity: ZylvaniTelemetryTone.danger,
        sparkline: [12, 18, 15, 22, 48, 76, 84, 62],
        sampleMessage:
            'Upstream timeout calling payments-gateway after 3000ms (trace=9c4f1a8e-72b1-4b02-a11d-883e9f10c3a4)',
      ),
      ZylvaniLogPattern(
        id: 'pat-2',
        service: 'pg-primary',
        template:
            'Connection pool saturated at <num>/<num> active leases on <*>',
        count: 936,
        percentage: 26.9,
        severity: ZylvaniTelemetryTone.warning,
        sparkline: [20, 22, 24, 28, 30, 35, 32, 29],
        sampleMessage:
            'Connection pool saturated at 64/64 active leases on shard-eu-02',
      ),
      ZylvaniLogPattern(
        id: 'pat-3',
        service: 'llm-router',
        template: 'Prompt cache hit rate <num>% for model <*> release v2.15.0',
        count: 1061,
        percentage: 30.5,
        severity: ZylvaniTelemetryTone.success,
        sparkline: [44, 46, 48, 51, 52, 54, 53, 55],
        sampleMessage:
            'Prompt cache hit rate 87% for model fast-classifier release v2.15.0',
      ),
    ];

    _sqlController = ZylvaniCodeEditingController(
      language: ZylvaniCodeLanguage.sql,
      text:
          '-- Top slow spans in the last 15m\n'
          'SELECT service, operation, QUANTILE(0.95)(duration_ms) AS p95_ms\n'
          'FROM spans\n'
          "WHERE release = 'v2.15.0' AND status = 'error'\n"
          'GROUP BY service, operation\n'
          'ORDER BY p95_ms DESC\n'
          'LIMIT 25;',
    );
  }

  @override
  void dispose() {
    _traceViewport.dispose();
    _sqlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.card),
        border: Border.all(
          color: isDark ? Colors.transparent : colors.borderSubtle,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Distributed Tracing & Deep Telemetry (v0.15.0)',
            style: type.title.copyWith(color: colors.text),
          ),
          const SizedBox(height: 6),
          Text(
            'Virtualized span waterfalls, synced trace minimaps, icicle/flame graphs, latency heatmaps, log pattern clustering, and query code workbenches.',
            style: type.body.copyWith(color: colors.textMuted),
          ),
          const SizedBox(height: 20),
          AppTraceMinimap(spans: _spans, controller: _traceViewport),
          const SizedBox(height: 10),
          AppSpanWaterfall(
            title: 'Trace 9c4f1a8e · checkout-api',
            spans: _spans,
            controller: _traceViewport,
            selectedSpanId: _selectedSpanId,
            height: 224,
            onSelectSpan: (s) => setState(() => _selectedSpanId = s.id),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: InputDecoration(
                    isDense: true,
                    hintText:
                        'Highlight flame frames (e.g. llm, pg-primary)...',
                    prefixIcon: const Icon(Icons.search, size: 16),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(
                        ZylvaniPrimitiveRadius.sm,
                      ),
                    ),
                  ),
                  onChanged: (v) => setState(() => _flameQuery = v),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          AppFlameGraph(
            title: 'Execution Profile',
            root: _flameRoot,
            searchQuery: _flameQuery,
            height: 180,
          ),
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, constraints) {
              final heatmap = AppHeatmap(
                title: 'Request Latency Heatmap',
                timeLabels: _timeLabels,
                valueLabels: _latencyLabels,
                buckets: _heatmapBuckets,
                percentiles: _percentiles,
                onSelectRegion: (r) => setState(() {
                  _heatmapStatus =
                      'Selected window: ${_timeLabels[r.startTimeIndex]}–${_timeLabels[r.endTimeIndex]} · ${_latencyLabels[r.startValueIndex]}–${_latencyLabels[r.endValueIndex]}';
                }),
              );
              final dist = AppDurationHistogram(
                title: 'Latency Distribution',
                buckets: _durationBuckets,
                p50Ms: 145,
                p95Ms: 420,
                p99Ms: 790,
              );
              if (constraints.maxWidth >= 780) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 3, child: heatmap),
                    const SizedBox(width: 14),
                    Expanded(flex: 2, child: dist),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [heatmap, const SizedBox(height: 14), dist],
              );
            },
          ),
          const SizedBox(height: 6),
          Text(
            _heatmapStatus,
            style: type.caption.copyWith(color: colors.textSubtle),
          ),
          const SizedBox(height: 20),
          AppPatternList(
            title: 'Clustered Log Patterns',
            patterns: _patterns,
            onInclude: (p) => setState(
              () =>
                  _patternStatus = 'Included pattern ${p.id} (${p.count} hits)',
            ),
            onExclude: (p) =>
                setState(() => _patternStatus = 'Excluded pattern ${p.id}'),
          ),
          const SizedBox(height: 6),
          Text(
            _patternStatus,
            style: type.caption.copyWith(color: colors.textSubtle),
          ),
          const SizedBox(height: 20),
          AppCodeEditor(
            title: 'Telemetry SQL Workbench',
            controller: _sqlController,
            language: ZylvaniCodeLanguage.sql,
            onRun: (sql) => setState(
              () => _queryResult =
                  'Executed ${sql.trim().split('\n').length} lines (${sql.length} chars) · 0 errors',
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _queryResult,
            style: type.monoSm.copyWith(color: colors.success),
          ),
        ],
      ),
    );
  }
}
