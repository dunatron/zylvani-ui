import 'package:flutter/material.dart';
import 'package:zylvani_ui/telemetry.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

/// Interactive Operations, Analytics & Editable Dashboards (v0.16.0) showcase.
class OpsAnalyticsShowcaseCard extends StatefulWidget {
  const OpsAnalyticsShowcaseCard({super.key});

  @override
  State<OpsAnalyticsShowcaseCard> createState() =>
      _OpsAnalyticsShowcaseCardState();
}

class _OpsAnalyticsShowcaseCardState extends State<OpsAnalyticsShowcaseCard> {
  String? _selectedBucketId;
  String? _selectedShiftId;
  String? _selectedFunnelStepId;
  String? _retentionStatus;

  // Session replay transport state
  bool _replayPlaying = false;
  Duration _replayPosition = const Duration(seconds: 42);
  double _replaySpeed = 1.0;
  bool _replayMuted = false;
  bool _skipInactive = true;
  String? _lastMarkerNote;

  // Editable DashboardGrid state
  bool _isEditingGrid = false;
  int _addedCounter = 0;
  late List<_DemoTile> _tiles = [
    const _DemoTile(
      id: 'edge-rps',
      title: 'edge-gateway · Throughput',
      metric: '42.8k req/s',
      delta: '+6.2%',
      span: 4,
    ),
    const _DemoTile(
      id: 'checkout-p95',
      title: 'checkout-api · P95 Latency',
      metric: '118 ms',
      delta: '-9.4%',
      span: 4,
    ),
    const _DemoTile(
      id: 'media-queue',
      title: 'media-worker · Queue Depth',
      metric: '14 jobs',
      delta: 'Nominal',
      span: 4,
    ),
  ];

  late final List<ZylvaniStatusBucket> _uptimeBuckets = List.generate(90, (i) {
    final ts = DateTime(2026, 9, 22).add(Duration(days: i));
    if (i == 34) {
      return ZylvaniStatusBucket(
        id: 'day-$i',
        timestamp: ts,
        status: ZylvaniStatusLevel.outage,
        uptimePercent: 98.40,
        incidentCount: 1,
        note: 'Regional edge failover (12m)',
      );
    }
    if (i == 61 || i == 77) {
      return ZylvaniStatusBucket(
        id: 'day-$i',
        timestamp: ts,
        status: ZylvaniStatusLevel.degraded,
        uptimePercent: 99.65,
        incidentCount: 1,
        note: 'Elevated p95 on checkout-api',
      );
    }
    if (i == 48) {
      return ZylvaniStatusBucket(
        id: 'day-$i',
        timestamp: ts,
        status: ZylvaniStatusLevel.maintenance,
        uptimePercent: 100.0,
        note: 'Scheduled schema migration',
      );
    }
    return ZylvaniStatusBucket(
      id: 'day-$i',
      timestamp: ts,
      status: ZylvaniStatusLevel.operational,
      uptimePercent: 100.0,
    );
  });

  late final List<ZylvaniStatusBucket> _cronBuckets = List.generate(24, (i) {
    final ts = DateTime(2026, 12, 19, i);
    return ZylvaniStatusBucket(
      id: 'cron-$i',
      timestamp: ts,
      status: i == 17
          ? ZylvaniStatusLevel.degraded
          : ZylvaniStatusLevel.operational,
      uptimePercent: i == 17 ? 97.5 : 100.0,
      note: i == 17 ? 'Retry succeeded in 4.2s' : 'Completed in 1.1s',
    );
  });

  late final DateTime _schedStart = DateTime(2026, 12, 18, 0);
  late final DateTime _schedEnd = DateTime(2026, 12, 22, 0);
  late final DateTime _schedNow = DateTime(2026, 12, 20, 12);

  late final List<ZylvaniScheduleLayer> _scheduleLayers = [
    ZylvaniScheduleLayer(
      id: 'primary',
      name: 'Primary',
      subtitle: 'Tier 1 SRE',
      shifts: [
        ZylvaniScheduleShift(
          id: 'p1',
          assignee: 'Alex Rivera',
          start: DateTime(2026, 12, 18, 0),
          end: DateTime(2026, 12, 20, 0),
          tone: ZylvaniScheduleTone.accent,
          note: 'APAC/US handoff complete',
        ),
        ZylvaniScheduleShift(
          id: 'p2',
          assignee: 'Samira Patel',
          start: DateTime(2026, 12, 20, 0),
          end: DateTime(2026, 12, 22, 0),
          tone: ZylvaniScheduleTone.info,
          note: 'Primary rotation',
        ),
      ],
    ),
    ZylvaniScheduleLayer(
      id: 'secondary',
      name: 'Secondary',
      subtitle: 'Escalation',
      shifts: [
        ZylvaniScheduleShift(
          id: 's1',
          assignee: 'Jordan Chen',
          start: DateTime(2026, 12, 18, 0),
          end: DateTime(2026, 12, 21, 0),
          tone: ZylvaniScheduleTone.success,
        ),
        ZylvaniScheduleShift(
          id: 's2',
          assignee: 'Maya Lin',
          start: DateTime(2026, 12, 21, 0),
          end: DateTime(2026, 12, 22, 0),
          tone: ZylvaniScheduleTone.neutral,
        ),
      ],
    ),
    ZylvaniScheduleLayer(
      id: 'override',
      name: 'Override',
      subtitle: 'Swap coverage',
      shifts: [
        ZylvaniScheduleShift(
          id: 'o1',
          assignee: 'Jordan Chen',
          start: DateTime(2026, 12, 20, 6),
          end: DateTime(2026, 12, 20, 18),
          isOverride: true,
          note: 'Covering afternoon release window',
        ),
      ],
    ),
  ];

  static const _funnelSteps = [
    ZylvaniFunnelStep(
      id: 'visit',
      label: 'Workspace Sign-up',
      subtitle: 'Landing & OAuth',
      count: 14820,
    ),
    ZylvaniFunnelStep(
      id: 'sdk',
      label: 'SDK Connected',
      subtitle: 'First event ingested',
      count: 9640,
      medianDuration: Duration(minutes: 4, seconds: 18),
    ),
    ZylvaniFunnelStep(
      id: 'alert',
      label: 'Alert Policy Created',
      subtitle: 'Routing verified',
      count: 6120,
      medianDuration: Duration(minutes: 11, seconds: 40),
    ),
    ZylvaniFunnelStep(
      id: 'paid',
      label: 'Team Plan Active',
      subtitle: 'Checkout completed',
      count: 3480,
      medianDuration: Duration(hours: 2, minutes: 15),
    ),
  ];

  static const _cohorts = [
    ZylvaniRetentionCohort(
      label: 'Nov 09',
      cohortSize: 1240,
      percentages: [100, 68, 54, 47, 43, 41],
    ),
    ZylvaniRetentionCohort(
      label: 'Nov 16',
      cohortSize: 1385,
      percentages: [100, 71, 58, 51, 46, null],
    ),
    ZylvaniRetentionCohort(
      label: 'Nov 23',
      cohortSize: 1510,
      percentages: [100, 73, 60, 53, null, null],
    ),
    ZylvaniRetentionCohort(
      label: 'Nov 30',
      cohortSize: 1620,
      percentages: [100, 74, 62, null, null, null],
    ),
    ZylvaniRetentionCohort(
      label: 'Dec 07',
      cohortSize: 1790,
      percentages: [100, 76, null, null, null, null],
    ),
    ZylvaniRetentionCohort(
      label: 'Dec 14',
      cohortSize: 1940,
      percentages: [100, null, null, null, null, null],
    ),
  ];

  static const _replayMarkers = [
    AppMediaMarker(
      position: Duration(seconds: 14),
      label: 'Navigated to /checkout',
      kind: AppMediaMarkerKind.navigation,
      detail: '200 OK · 82ms',
    ),
    AppMediaMarker(
      position: Duration(seconds: 38),
      label: 'Clicked Confirm Order',
      kind: AppMediaMarkerKind.click,
      detail: 'button#submit-order',
    ),
    AppMediaMarker(
      position: Duration(seconds: 56),
      label: 'POST /api/v1/charges',
      kind: AppMediaMarkerKind.network,
      detail: '504 Gateway Timeout',
    ),
    AppMediaMarker(
      position: Duration(seconds: 62),
      label: 'TypeError: paymentIntent is null',
      kind: AppMediaMarkerKind.error,
      detail: 'checkout_controller.dart:148',
    ),
  ];

  static const _replayGaps = [
    AppMediaGap(
      start: Duration(seconds: 75),
      end: Duration(seconds: 108),
      label: 'User idle (33s)',
    ),
    AppMediaGap(
      start: Duration(seconds: 132),
      end: Duration(seconds: 152),
      label: 'Background tab (20s)',
    ),
  ];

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
                    'Operations, Analytics & Editable Dashboards (v0.16.0)',
                    style: type.title.copyWith(color: colors.text),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Uptime strips, on-call rotations, conversion funnels, cohort retention, replay markers, and editable grids.',
                    style: type.caption.copyWith(color: colors.textMuted),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: colors.raised,
                  borderRadius: BorderRadius.circular(
                    ZylvaniPrimitiveRadius.pill,
                  ),
                  border: Border.all(color: colors.borderSubtle),
                ),
                child: Text(
                  'v0.16.0 · telemetry.dart',
                  style: type.monoSm.copyWith(color: colors.textMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // 1. AppStatusStrip (90-day uptime + 24h cron)
          AppStatusStrip(
            title: 'edge-gateway · Global Uptime',
            subtitle:
                '90-day rolling availability (use ArrowLeft/ArrowRight to scrub)',
            buckets: _uptimeBuckets,
            selectedBucketId: _selectedBucketId,
            startLabel: '90 days ago',
            endLabel: 'Today',
            onSelectBucket: (b) => setState(() => _selectedBucketId = b.id),
          ),
          const SizedBox(height: 12),
          AppStatusStrip(
            title: 'media-worker · Hourly Cron',
            subtitle: 'Last 24 scheduled runs',
            buckets: _cronBuckets,
            barHeight: 20,
            startLabel: '24h ago',
            endLabel: 'Latest run',
          ),
          const SizedBox(height: 20),

          // 2. AppScheduleGrid
          AppScheduleGrid(
            title: 'Production On-Call Rotation',
            layers: _scheduleLayers,
            rangeStart: _schedStart,
            rangeEnd: _schedEnd,
            now: _schedNow,
            selectedShiftId: _selectedShiftId,
            onSelectShift: (s) => setState(() => _selectedShiftId = s.id),
          ),
          const SizedBox(height: 20),

          // 3. AppFunnelChart
          AppFunnelChart(
            title: 'Workspace Activation Funnel',
            subtitle: 'Last 30 days · checkout-api & onboarding',
            steps: _funnelSteps,
            selectedStepId: _selectedFunnelStepId,
            onSelectStep: (step) =>
                setState(() => _selectedFunnelStepId = step.id),
          ),
          const SizedBox(height: 20),

          // 4. AppRetentionGrid
          AppRetentionGrid(
            title: 'Weekly Cohort Retention',
            subtitle: 'Active teams returning each week after activation',
            cohorts: _cohorts,
            periodLabels: const ['W0', 'W1', 'W2', 'W3', 'W4', 'W5'],
            onSelectCell: (sel) => setState(
              () => _retentionStatus =
                  '${sel.cohort.label} W${sel.periodIndex}: ${sel.retainedCount} of ${sel.cohort.cohortSize} (${sel.percentage.toStringAsFixed(0)}%)',
            ),
          ),
          if (_retentionStatus != null) ...[
            const SizedBox(height: 6),
            Text(
              'Selected cell: $_retentionStatus',
              style: type.caption.copyWith(color: colors.textMuted),
            ),
          ],
          const SizedBox(height: 20),

          // 5. Upgraded AppMediaTransport with replay markers & hatched gaps
          AppMediaTransport(
            title: 'Session Replay · checkout-api #8492',
            subtitle:
                'Click markers to jump · hatched intervals mark idle time',
            duration: const Duration(minutes: 3),
            position: _replayPosition,
            isPlaying: _replayPlaying,
            playbackSpeed: _replaySpeed,
            isMuted: _replayMuted,
            markers: _replayMarkers,
            inactiveGaps: _replayGaps,
            skipInactive: _skipInactive,
            onSkipInactiveChanged: (v) => setState(() => _skipInactive = v),
            onMarkerSelected: (m) => setState(
              () => _lastMarkerNote = '${m.label} (${m.detail ?? ''})',
            ),
            onPlayPause: () => setState(() => _replayPlaying = !_replayPlaying),
            onSeek: (pos) => setState(() => _replayPosition = pos),
            onSpeedChanged: (s) => setState(() => _replaySpeed = s),
            onMuteToggled: () => setState(() => _replayMuted = !_replayMuted),
          ),
          if (_lastMarkerNote != null) ...[
            const SizedBox(height: 6),
            Text(
              'Last marker: $_lastMarkerNote',
              style: type.caption.copyWith(color: colors.textMuted),
            ),
          ],
          const SizedBox(height: 20),

          // 6. Upgraded DashboardGrid with Edit Layout toggle
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Editable DashboardGrid',
                style: type.bodyStrong.copyWith(color: colors.text),
              ),
              ZylvaniInteractiveSurface(
                semanticsIdentifier: 'showcase-toggle-dashboard-edit',
                semanticLabel: _isEditingGrid
                    ? 'Done editing layout'
                    : 'Edit layout',
                semanticToggled: _isEditingGrid,
                onTap: () => setState(() => _isEditingGrid = !_isEditingGrid),
                borderRadius: BorderRadius.circular(
                  ZylvaniPrimitiveRadius.pill,
                ),
                restingColor: _isEditingGrid
                    ? colors.accent.withValues(alpha: 0.16)
                    : colors.raised,
                hoverColor: colors.hoverOverlay,
                restingBorderColor: _isEditingGrid
                    ? colors.accent
                    : colors.borderSubtle,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _isEditingGrid ? Icons.check_rounded : Icons.tune_rounded,
                      size: 15,
                      color: _isEditingGrid ? colors.accent : colors.text,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        _isEditingGrid ? 'Done Editing' : 'Edit Layout',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: type.captionStrong.copyWith(
                          color: _isEditingGrid ? colors.accent : colors.text,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          DashboardGrid(
            isEditing: _isEditingGrid,
            onReorder: (oldIndex, newIndex) {
              if (oldIndex == newIndex ||
                  oldIndex < 0 ||
                  newIndex < 0 ||
                  oldIndex >= _tiles.length ||
                  newIndex >= _tiles.length) {
                return;
              }
              setState(() {
                final item = _tiles.removeAt(oldIndex);
                _tiles.insert(newIndex, item);
              });
            },
            onResize: (id, newSpan) {
              setState(() {
                _tiles = [
                  for (final t in _tiles)
                    if (t.id == id) t.copyWith(span: newSpan) else t,
                ];
              });
            },
            onRemove: (id) {
              setState(() {
                _tiles = _tiles.where((t) => t.id != id).toList();
              });
            },
            onAddWidget: () {
              setState(() {
                _addedCounter++;
                _tiles = [
                  ..._tiles,
                  _DemoTile(
                    id: 'custom-$_addedCounter',
                    title: 'Custom Metric #$_addedCounter',
                    metric: '${99 - _addedCounter}.4%',
                    delta: 'Healthy',
                    span: 4,
                  ),
                ];
              });
            },
            children: [
              for (final tile in _tiles)
                DashboardSpan(
                  id: tile.id,
                  title: tile.title,
                  span: tile.span,
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: colors.raised,
                      borderRadius: BorderRadius.circular(
                        ZylvaniPrimitiveRadius.md,
                      ),
                      border: Border.all(color: colors.borderSubtle),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          tile.title,
                          style: type.captionStrong.copyWith(
                            color: colors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          tile.metric,
                          style: type.metricSm.copyWith(color: colors.text),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          tile.delta,
                          style: type.caption.copyWith(color: colors.success),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

@immutable
class _DemoTile {
  const _DemoTile({
    required this.id,
    required this.title,
    required this.metric,
    required this.delta,
    required this.span,
  });

  final String id;
  final String title;
  final String metric;
  final String delta;
  final int span;

  _DemoTile copyWith({int? span}) => _DemoTile(
    id: id,
    title: title,
    metric: metric,
    delta: delta,
    span: span ?? this.span,
  );
}
