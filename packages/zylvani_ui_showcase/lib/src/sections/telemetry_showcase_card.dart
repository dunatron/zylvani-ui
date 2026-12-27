import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:zylvani_ui/telemetry.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

/// Interactive Observability & Telemetry (v0.14.0) showcase section.
class TelemetryShowcaseCard extends StatefulWidget {
  const TelemetryShowcaseCard({super.key});

  @override
  State<TelemetryShowcaseCard> createState() => _TelemetryShowcaseCardState();
}

class _TelemetryShowcaseCardState extends State<TelemetryShowcaseCard> {
  late final DateTime _anchorEnd;
  late final DateTime _anchorStart;
  late final ZylvaniTimeDomainController _timeController;
  late final List<ZylvaniHistogramBucket> _buckets;
  late final List<ZylvaniTimeSeries> _series;
  late final List<ZylvaniTimeAnnotation> _annotations;
  late final List<ZylvaniThresholdLine> _thresholds;

  DateTimeRange? _range;
  bool _isLive = true;
  int _selectedIssueIndex = 0;
  String _triageStatus = 'Use j / k to move, Enter to inspect';

  List<ZylvaniQueryToken> _queryTokens = const [
    ZylvaniQueryToken(id: 'q1', key: 'service', value: 'edge-gateway'),
    ZylvaniQueryToken(id: 'q2', key: 'env', value: 'production'),
  ];

  final Map<String, Set<String>> _includedFacets = {
    'service': {'edge-gateway'},
  };
  final Map<String, Set<String>> _excludedFacets = {};

  final List<AppLogEntry> _liveLogs = [
    AppLogEntry(
      timestamp: DateTime(2026, 12, 20, 10, 12, 1),
      level: AppLogLevel.info,
      source: 'edge-gateway',
      message: 'TLS session resumed for checkout-api upstream pool',
    ),
    AppLogEntry(
      timestamp: DateTime(2026, 12, 20, 10, 12, 2),
      level: AppLogLevel.warn,
      source: 'checkout-api',
      message: 'Retry #1 on idempotent ledger write (142 ms)',
    ),
    AppLogEntry(
      timestamp: DateTime(2026, 12, 20, 10, 12, 4),
      level: AppLogLevel.error,
      source: 'media-worker',
      message: 'Frame encoder timed out waiting for GPU lease',
    ),
    AppLogEntry(
      timestamp: DateTime(2026, 12, 20, 10, 12, 5),
      level: AppLogLevel.info,
      source: 'edge-gateway',
      message: 'Circuit breaker half-open probe succeeded',
    ),
  ];

  static const List<
    ({String id, String service, String title, String p95, int events})
  >
  _explorerIssues = [
    (
      id: 'OBS-412',
      service: 'edge-gateway',
      title: 'Upstream pool saturation on ap-southeast',
      p95: '418 ms',
      events: 1240,
    ),
    (
      id: 'OBS-413',
      service: 'checkout-api',
      title: 'Idempotency lock contention during burst',
      p95: '286 ms',
      events: 642,
    ),
    (
      id: 'OBS-414',
      service: 'media-worker',
      title: 'Transcode worker lease timeout on 4K profile',
      p95: '912 ms',
      events: 194,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _anchorEnd = DateTime(2026, 12, 20, 11, 0, 0);
    _anchorStart = _anchorEnd.subtract(const Duration(hours: 1));
    _range = DateTimeRange(start: _anchorStart, end: _anchorEnd);
    _timeController = ZylvaniTimeDomainController(domain: _range!);

    _buckets = List<ZylvaniHistogramBucket>.generate(30, (i) {
      final start = _anchorStart.add(Duration(minutes: i * 2));
      final end = start.add(const Duration(minutes: 2));
      final spike = i >= 16 && i <= 19 ? 2.4 : 1.0;
      return ZylvaniHistogramBucket(
        start: start,
        end: end,
        values: {
          'info': (38 + (i % 7) * 6).toDouble(),
          'warn': (8 + (i % 5) * 4) * spike,
          'error': (i >= 16 && i <= 19 ? 18 + (i - 16) * 5 : 2 + (i % 3))
              .toDouble(),
        },
      );
    });

    final p95Points = <ZylvaniTimePoint>[];
    final p50Points = <ZylvaniTimePoint>[];
    for (var i = 0; i < 120; i++) {
      final t = _anchorStart.add(Duration(seconds: i * 30));
      if (i >= 52 && i <= 56) {
        // Explicit telemetry ingestion gap
        p95Points.add(ZylvaniTimePoint(timestamp: t, value: null));
        p50Points.add(ZylvaniTimePoint(timestamp: t, value: null));
        continue;
      }
      final wave = math.sin(i * 0.18) * 28;
      final spike = (i >= 64 && i <= 76) ? 165.0 : 0.0;
      p95Points.add(ZylvaniTimePoint(timestamp: t, value: 185 + wave + spike));
      p50Points.add(
        ZylvaniTimePoint(timestamp: t, value: 78 + wave * 0.4 + spike * 0.25),
      );
    }

    _series = [
      ZylvaniTimeSeries(
        id: 'p95',
        label: 'p95 latency',
        unit: 'ms',
        tone: ZylvaniTelemetryTone.danger,
        fillArea: true,
        points: p95Points,
      ),
      ZylvaniTimeSeries(
        id: 'p50',
        label: 'p50 latency',
        unit: 'ms',
        tone: ZylvaniTelemetryTone.info,
        points: p50Points,
      ),
    ];

    _annotations = [
      ZylvaniTimeAnnotation(
        id: 'deploy-214',
        timestamp: _anchorStart.add(const Duration(minutes: 31)),
        label: 'deploy v2.14.0',
        tone: ZylvaniTelemetryTone.info,
      ),
    ];

    _thresholds = const [
      ZylvaniThresholdLine(
        value: 300,
        label: 'SLO 300 ms',
        tone: ZylvaniTelemetryTone.warning,
      ),
    ];
  }

  @override
  void dispose() {
    _timeController.dispose();
    super.dispose();
  }

  List<ZylvaniQuerySuggestion> _suggest(
    String input,
    List<ZylvaniQueryToken> tokens,
  ) {
    const all = [
      ZylvaniQuerySuggestion(
        label: 'service:checkout-api',
        insertText: 'service:checkout-api',
        description: 'Filter to checkout service',
        category: 'service',
      ),
      ZylvaniQuerySuggestion(
        label: 'service:media-worker',
        insertText: 'service:media-worker',
        description: 'Filter to media pipeline',
        category: 'service',
      ),
      ZylvaniQuerySuggestion(
        label: 'level:error',
        insertText: 'level:error',
        description: 'Only error events',
        category: 'level',
      ),
      ZylvaniQuerySuggestion(
        label: 'release:v2.14.0',
        insertText: 'release:v2.14.0',
        description: 'Events from release v2.14.0',
        category: 'release',
      ),
    ];
    final q = input.trim().toLowerCase();
    if (q.isEmpty) return all;
    return all
        .where((s) => s.label.toLowerCase().contains(q))
        .toList(growable: false);
  }

  void _toggleFacet(
    Map<String, Set<String>> target,
    Map<String, Set<String>> opposite,
    String groupId,
    String value,
  ) {
    setState(() {
      opposite[groupId]?.remove(value);
      final set = target.putIfAbsent(groupId, () => <String>{});
      if (!set.add(value)) {
        set.remove(value);
      }
    });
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
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Observability & Telemetry (v0.14.0)',
                    style: type.title.copyWith(color: colors.text),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Dedicated package:zylvani_ui/telemetry.dart barrel: synced brush/zoom charts, LTTB downsampling, grammar-agnostic query bar, facet rail, stack traces, and dense triage tables.',
                    style: type.body.copyWith(color: colors.textMuted),
                  ),
                ],
              ),
              AppDateRangePicker(
                value: _range,
                presets: AppDateRangePicker.relativeTelemetryPresets(),
                timezoneLabel: 'UTC',
                isLive: _isLive,
                onLiveChanged: (v) => setState(() => _isLive = v),
                onChanged: (r) => setState(() => _range = r),
                semanticsIdentifier: 'showcase-telemetry-range',
              ),
            ],
          ),
          const SizedBox(height: 16),
          AppQueryBar(
            tokens: _queryTokens,
            onTokensChanged: (next) => setState(() => _queryTokens = next),
            onSuggest: _suggest,
            onSubmit: (tokens) => setState(
              () => _triageStatus =
                  'Executed query with ${tokens.length} filters',
            ),
            semanticsIdentifier: 'showcase-telemetry-query',
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 780;
              final rail = AppFacetRail(
                groups: const [
                  ZylvaniFacetGroup(
                    id: 'service',
                    label: 'service',
                    values: [
                      ZylvaniFacetValue(
                        value: 'edge-gateway',
                        count: 1240,
                        tone: ZylvaniTelemetryTone.info,
                      ),
                      ZylvaniFacetValue(
                        value: 'checkout-api',
                        count: 642,
                        tone: ZylvaniTelemetryTone.accent,
                      ),
                      ZylvaniFacetValue(
                        value: 'media-worker',
                        count: 194,
                        tone: ZylvaniTelemetryTone.warning,
                      ),
                    ],
                  ),
                  ZylvaniFacetGroup(
                    id: 'level',
                    label: 'level',
                    values: [
                      ZylvaniFacetValue(
                        value: 'error',
                        count: 148,
                        tone: ZylvaniTelemetryTone.danger,
                      ),
                      ZylvaniFacetValue(
                        value: 'warn',
                        count: 412,
                        tone: ZylvaniTelemetryTone.warning,
                      ),
                      ZylvaniFacetValue(
                        value: 'info',
                        count: 1516,
                        tone: ZylvaniTelemetryTone.success,
                      ),
                    ],
                  ),
                ],
                included: _includedFacets,
                excluded: _excludedFacets,
                onInclude: (g, v) =>
                    _toggleFacet(_includedFacets, _excludedFacets, g, v),
                onExclude: (g, v) =>
                    _toggleFacet(_excludedFacets, _includedFacets, g, v),
              );

              final charts = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppHistogram(
                    title: 'Event Volume (drag to zoom, double-click to reset)',
                    controller: _timeController,
                    buckets: _buckets,
                    annotations: _annotations,
                    series: const [
                      ZylvaniHistogramSeries(
                        id: 'info',
                        label: 'Info',
                        tone: ZylvaniTelemetryTone.info,
                      ),
                      ZylvaniHistogramSeries(
                        id: 'warn',
                        label: 'Warn',
                        tone: ZylvaniTelemetryTone.warning,
                      ),
                      ZylvaniHistogramSeries(
                        id: 'error',
                        label: 'Error',
                        tone: ZylvaniTelemetryTone.danger,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  AppTimeSeriesChart(
                    title: 'Latency Percentiles (synced crosshair + null gap)',
                    controller: _timeController,
                    series: _series,
                    thresholds: _thresholds,
                    annotations: _annotations,
                    yAxisUnit: 'ms',
                  ),
                ],
              );

              if (wide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 240, child: rail),
                    const SizedBox(width: 16),
                    Expanded(child: charts),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [charts, const SizedBox(height: 12), rail],
              );
            },
          ),
          const SizedBox(height: 16),
          AppTriageShortcuts(
            showHintBar: true,
            onNext: () => setState(
              () => _selectedIssueIndex =
                  (_selectedIssueIndex + 1) % _explorerIssues.length,
            ),
            onPrevious: () => setState(
              () => _selectedIssueIndex =
                  (_selectedIssueIndex - 1 + _explorerIssues.length) %
                  _explorerIssues.length,
            ),
            onOpen: () => setState(
              () => _triageStatus =
                  'Opened ${_explorerIssues[_selectedIssueIndex].id}',
            ),
            extraBindings: [
              ZylvaniTriageBinding(
                logicalKey: LogicalKeyboardKey.keyR,
                keyLabel: 'r',
                description: 'Resolve',
                onTrigger: () => setState(
                  () => _triageStatus =
                      'Resolved ${_explorerIssues[_selectedIssueIndex].id}',
                ),
              ),
            ],
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _triageStatus,
                  style: type.caption.copyWith(color: colors.textMuted),
                ),
                const SizedBox(height: 8),
                AppDataTable<
                  ({
                    String id,
                    String service,
                    String title,
                    String p95,
                    int events,
                  })
                >(
                  dense: true,
                  shrinkWrap: true,
                  showColumnControl: true,
                  enableKeyboardNavigation: true,
                  focusedIndex: _selectedIssueIndex,
                  onFocusedIndexChanged: (i) {
                    if (i != null) setState(() => _selectedIssueIndex = i);
                  },
                  rows: _explorerIssues,
                  onRowTap: (row) => setState(
                    () =>
                        _triageStatus = 'Inspected ${row.id} (${row.service})',
                  ),
                  columns: [
                    AppTableColumn(
                      id: 'issue',
                      label: 'Issue',
                      flex: 3,
                      cellBuilder: (ctx, r) => Text('${r.id} · ${r.title}'),
                    ),
                    AppTableColumn(
                      id: 'service',
                      label: 'Service',
                      cellBuilder: (ctx, r) => Text(r.service),
                    ),
                    AppTableColumn(
                      id: 'p95',
                      label: 'p95',
                      numeric: true,
                      width: 84,
                      cellBuilder: (ctx, r) => Text(r.p95),
                    ),
                    AppTableColumn(
                      id: 'events',
                      label: 'Events',
                      numeric: true,
                      width: 80,
                      sortable: true,
                      cellBuilder: (ctx, r) => Text('${r.events}'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppStackTrace(
            exceptionType: 'PoolExhaustedException',
            exceptionMessage:
                'Upstream connection pool exhausted after 5000ms on edge-gateway',
            frames: const [
              ZylvaniStackFrame(
                file: 'lib/gateway/upstream_pool.dart',
                line: 142,
                column: 18,
                function: 'UpstreamPool.acquire',
                inApp: true,
                contextLines: {
                  140: '  final lease = await _semaphore.tryAcquire(timeout);',
                  141: '  if (lease == null) {',
                  142: '    throw PoolExhaustedException(poolName, timeout);',
                  143: '  }',
                  144: '  return lease;',
                },
              ),
              ZylvaniStackFrame(
                file: 'package:http_pool/src/client.dart',
                line: 88,
                function: 'PoolClient.send',
                inApp: false,
              ),
              ZylvaniStackFrame(
                file: 'package:http_pool/src/transport.dart',
                line: 311,
                function: 'TransportSocket.dispatch',
                inApp: false,
              ),
              ZylvaniStackFrame(
                file: 'lib/handlers/checkout_proxy.dart',
                line: 64,
                function: 'CheckoutProxy.forward',
                inApp: true,
                contextLines: {
                  62: 'Future<Response> forward(Request req) async {',
                  63: '  final conn = await _pool.acquire();',
                  64: '  return conn.send(req);',
                  65: '}',
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          AppActivityTimeline(
            breadcrumbMode: true,
            entries: const [
              AppTimelineEntry(
                id: 'b1',
                timestamp: '10:12:01.104',
                actorName: 'http',
                title: 'POST /v2/checkout/commit -> 200 (84 ms)',
                tone: AppTimelineTone.info,
                metadataTags: ['region=ap-southeast', 'release=v2.14.0'],
              ),
              AppTimelineEntry(
                id: 'b2',
                timestamp: '10:12:02.418',
                actorName: 'db',
                title: 'SELECT ledger_locks FOR UPDATE waited 142 ms',
                tone: AppTimelineTone.warning,
                description: 'Contended row key: acct_9821_balance',
              ),
              AppTimelineEntry(
                id: 'b3',
                timestamp: '10:12:04.009',
                actorName: 'error',
                title: 'PoolExhaustedException raised in UpstreamPool.acquire',
                tone: AppTimelineTone.danger,
              ),
            ],
          ),
          const SizedBox(height: 16),
          AppLogViewer(
            title: 'Live Tail Buffer (maxEntries: 50)',
            entries: _liveLogs,
            maxEntries: 50,
            droppedEntriesCount: 12,
            height: 160,
          ),
        ],
      ),
    );
  }
}
