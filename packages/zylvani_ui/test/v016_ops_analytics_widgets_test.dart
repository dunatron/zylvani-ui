import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/telemetry.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

Widget _wrap({
  required Widget child,
  bool dark = true,
  double textScale = 1.0,
  double width = 960,
}) {
  final data = dark
      ? ZylvaniThemeData.monoDark()
      : ZylvaniThemeData.monoLight();
  return MaterialApp(
    theme: data.toMaterialTheme(),
    home: MediaQuery(
      data: MediaQueryData(
        size: Size(width, 900),
        textScaler: TextScaler.linear(textScale),
      ),
      child: ZylvaniTheme(
        data: data,
        child: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: SizedBox(width: width - 32, child: child),
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('v0.16.0 Operations, Analytics & Editable Dashboards', () {
    testWidgets(
      'AppStatusStrip renders buckets, scrubs with arrows, and selects',
      (tester) async {
        ZylvaniStatusBucket? selected;
        final buckets = [
          ZylvaniStatusBucket(
            id: 'b0',
            timestamp: DateTime(2026, 12, 18),
            status: ZylvaniStatusLevel.operational,
            uptimePercent: 100.0,
          ),
          ZylvaniStatusBucket(
            id: 'b1',
            timestamp: DateTime(2026, 12, 19),
            status: ZylvaniStatusLevel.degraded,
            uptimePercent: 99.2,
            incidentCount: 1,
            note: 'Elevated latency',
          ),
          ZylvaniStatusBucket(
            id: 'b2',
            timestamp: DateTime(2026, 12, 20),
            status: ZylvaniStatusLevel.outage,
            uptimePercent: 95.0,
            incidentCount: 2,
            note: 'Region failover',
          ),
        ];

        await tester.pumpWidget(
          _wrap(
            child: AppStatusStrip(
              title: 'edge-gateway',
              buckets: buckets,
              onSelectBucket: (b) => selected = b,
            ),
          ),
        );

        expect(find.text('edge-gateway'), findsOneWidget);
        expect(find.textContaining('uptime'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('status-strip-canvas')));
        await tester.pump();
        expect(selected, isNotNull);

        await tester.sendKeyEvent(LogicalKeyboardKey.home);
        await tester.pump();
        expect(selected?.id, 'b0');

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        expect(selected?.id, 'b1');
        expect(find.text('Elevated latency'), findsOneWidget);
      },
    );

    testWidgets(
      'AppScheduleGrid renders layers, override badge, and selects shift',
      (tester) async {
        ZylvaniScheduleShift? tapped;
        final layers = [
          ZylvaniScheduleLayer(
            id: 'primary',
            name: 'Primary',
            shifts: [
              ZylvaniScheduleShift(
                id: 's1',
                assignee: 'Alex Rivera',
                start: DateTime(2026, 12, 19, 0),
                end: DateTime(2026, 12, 21, 0),
              ),
            ],
          ),
          ZylvaniScheduleLayer(
            id: 'override',
            name: 'Override',
            shifts: [
              ZylvaniScheduleShift(
                id: 'o1',
                assignee: 'Samira Patel',
                start: DateTime(2026, 12, 20, 6),
                end: DateTime(2026, 12, 20, 18),
                isOverride: true,
                note: 'Release window swap',
              ),
            ],
          ),
        ];

        await tester.pumpWidget(
          _wrap(
            child: AppScheduleGrid(
              title: 'Core Rotation',
              layers: layers,
              rangeStart: DateTime(2026, 12, 19, 0),
              rangeEnd: DateTime(2026, 12, 21, 0),
              now: DateTime(2026, 12, 20, 12),
              onSelectShift: (s) => tapped = s,
            ),
          ),
        );

        expect(find.text('Core Rotation'), findsOneWidget);
        expect(find.text('NOW'), findsOneWidget);
        expect(find.textContaining('(Override)'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('schedule-shift-o1')));
        await tester.pump();
        expect(tapped?.id, 'o1');
        expect(tapped?.isOverride, isTrue);
      },
    );

    testWidgets(
      'AppFunnelChart computes conversion/drop-off and selects step',
      (tester) async {
        ZylvaniFunnelStep? selected;
        const steps = [
          ZylvaniFunnelStep(id: 'a', label: 'Visit', count: 1000),
          ZylvaniFunnelStep(
            id: 'b',
            label: 'Signup',
            count: 500,
            medianDuration: Duration(minutes: 2),
          ),
          ZylvaniFunnelStep(id: 'c', label: 'Paid', count: 250),
        ];

        await tester.pumpWidget(
          _wrap(
            child: AppFunnelChart(
              title: 'Activation Funnel',
              steps: steps,
              onSelectStep: (s) => selected = s,
            ),
          ),
        );

        expect(find.text('Overall 25.0%'), findsOneWidget);
        expect(find.text('50.0%'), findsNWidgets(2));
        expect(find.text('-50.0%'), findsNWidgets(2));

        await tester.tap(find.byKey(const ValueKey('funnel-step-b')));
        await tester.pump();
        expect(selected?.id, 'b');
      },
    );

    testWidgets(
      'AppRetentionGrid renders cohorts, nulls, averages, and selects cell',
      (tester) async {
        ZylvaniRetentionCellSelection? selection;
        const cohorts = [
          ZylvaniRetentionCohort(
            label: 'Dec 01',
            cohortSize: 200,
            percentages: [100, 50, 25],
          ),
          ZylvaniRetentionCohort(
            label: 'Dec 08',
            cohortSize: 100,
            percentages: [100, 70, null],
          ),
        ];

        await tester.pumpWidget(
          _wrap(
            child: AppRetentionGrid(
              title: 'Weekly Retention',
              cohorts: cohorts,
              onSelectCell: (s) => selection = s,
            ),
          ),
        );

        expect(find.text('Average'), findsOneWidget);
        expect(find.text('60.0%'), findsOneWidget);
        expect(find.text('—'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('retention-cell-0-1')));
        await tester.pump();
        expect(selection?.cohort.label, 'Dec 01');
        expect(selection?.retainedCount, 100);
      },
    );

    testWidgets(
      'AppMediaTransport renders replay markers, gaps, and Skip idle toggle',
      (tester) async {
        AppMediaMarker? selectedMarker;
        Duration? sought;
        bool skipIdle = false;

        await tester.pumpWidget(
          _wrap(
            child: StatefulBuilder(
              builder: (context, setState) => AppMediaTransport(
                title: 'Session Replay',
                duration: const Duration(seconds: 120),
                position: const Duration(seconds: 30),
                isPlaying: false,
                markers: const [
                  AppMediaMarker(
                    position: Duration(seconds: 45),
                    label: 'HTTP 500',
                    kind: AppMediaMarkerKind.error,
                  ),
                ],
                inactiveGaps: const [
                  AppMediaGap(
                    start: Duration(seconds: 60),
                    end: Duration(seconds: 90),
                  ),
                ],
                skipInactive: skipIdle,
                onSkipInactiveChanged: (v) => setState(() => skipIdle = v),
                onMarkerSelected: (m) => selectedMarker = m,
                onSeek: (d) => sought = d,
              ),
            ),
          ),
        );

        expect(find.text('Skip idle'), findsOneWidget);
        await tester.tap(find.text('Skip idle'));
        await tester.pump();
        expect(skipIdle, isTrue);

        await tester.tap(find.byKey(const ValueKey('media-marker-0')));
        await tester.pump();
        expect(selectedMarker?.label, 'HTTP 500');
        expect(sought, const Duration(seconds: 45));
      },
    );

    testWidgets(
      'DashboardGrid edit mode supports reorder, resize, remove, and add',
      (tester) async {
        (int, int)? reordered;
        (String, int)? resized;
        String? removed;
        var added = 0;

        await tester.pumpWidget(
          _wrap(
            child: DashboardGrid(
              isEditing: true,
              onReorder: (o, n) => reordered = (o, n),
              onResize: (id, span) => resized = (id, span),
              onRemove: (id) => removed = id,
              onAddWidget: () => added++,
              children: const [
                DashboardSpan(
                  id: 't1',
                  title: 'Tile One',
                  span: 4,
                  child: Text('Body 1'),
                ),
                DashboardSpan(
                  id: 't2',
                  title: 'Tile Two',
                  span: 6,
                  child: Text('Body 2'),
                ),
              ],
            ),
          ),
        );

        await tester.tap(find.byKey(const ValueKey('dashboard-move-next-t1')));
        await tester.pump();
        expect(reordered, (0, 1));

        await tester.tap(find.byKey(const ValueKey('dashboard-resize-t1')));
        await tester.pump();
        expect(resized, ('t1', 6));

        await tester.tap(find.byKey(const ValueKey('dashboard-remove-t2')));
        await tester.pump();
        expect(removed, 't2');

        await tester.tap(
          find.byKey(const ValueKey('dashboard-add-widget-slot')),
        );
        await tester.pump();
        expect(added, 1);
      },
    );

    testWidgets('Dual-theme (Light + Dark) and 2.0x TextScaler overflow gate', (
      tester,
    ) async {
      for (final dark in [false, true]) {
        await tester.pumpWidget(
          _wrap(
            dark: dark,
            textScale: 2.0,
            width: 780,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppStatusStrip(
                  title: 'edge-gateway',
                  subtitle: '90-day uptime',
                  buckets: [
                    ZylvaniStatusBucket(
                      id: 'd1',
                      timestamp: DateTime(2026, 12, 20),
                      status: ZylvaniStatusLevel.operational,
                      uptimePercent: 100,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                AppScheduleGrid(
                  title: 'Rotation',
                  layers: [
                    ZylvaniScheduleLayer(
                      id: 'l1',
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
                  now: DateTime(2026, 12, 20),
                ),
                const SizedBox(height: 12),
                const AppFunnelChart(
                  title: 'Funnel',
                  steps: [
                    ZylvaniFunnelStep(id: '1', label: 'Start', count: 500),
                    ZylvaniFunnelStep(id: '2', label: 'Finish', count: 200),
                  ],
                ),
                const SizedBox(height: 12),
                const AppRetentionGrid(
                  title: 'Retention',
                  cohorts: [
                    ZylvaniRetentionCohort(
                      label: 'W1',
                      cohortSize: 100,
                      percentages: [100, 60],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const AppMediaTransport(
                  title: 'Replay',
                  duration: Duration(seconds: 60),
                  position: Duration(seconds: 10),
                  isPlaying: false,
                  markers: [
                    AppMediaMarker(
                      position: Duration(seconds: 20),
                      label: 'Click',
                    ),
                  ],
                  inactiveGaps: [
                    AppMediaGap(
                      start: Duration(seconds: 30),
                      end: Duration(seconds: 40),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DashboardGrid(
                  isEditing: true,
                  onReorder: (_, _) {},
                  onResize: (_, _) {},
                  onRemove: (_) {},
                  onAddWidget: () {},
                  children: const [
                    DashboardSpan(
                      id: 'x',
                      title: 'Tile X',
                      span: 6,
                      child: Text('Metric'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });
  });
}
