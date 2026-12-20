import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/telemetry.dart';
import 'package:zylvani_ui/widgets/dataviz/chart_hover_overlay.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

Widget _wrap(Widget child, {double width = 420, bool dark = true}) {
  final theme = dark
      ? ZylvaniThemeData.monoDark()
      : ZylvaniThemeData.monoLight();
  return MediaQuery(
    data: MediaQueryData(size: Size(width, 1200)),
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

void main() {
  final nodes = const [
    ZylvaniServiceNode(id: 'edge', label: 'edge', requestsPerMinute: 10),
    ZylvaniServiceNode(id: 'api', label: 'api', requestsPerMinute: 8),
  ];
  final tasks = [
    AppGanttTask(
      id: 'a',
      label: 'Design',
      start: DateTime(2026, 12, 18),
      end: DateTime(2026, 12, 19),
      progress: 0.5,
    ),
  ];
  final stages = const [
    AppPipelineStage(
      id: 'lint',
      label: 'Lint',
      status: AppPipelineStatus.passed,
    ),
  ];
  final samples = List<double>.generate(24, (i) => 0.2 + (i % 5) * 0.1);

  testWidgets('empty states stay distinct from loading states', (tester) async {
    await tester.pumpWidget(_wrap(const AppServiceMap(nodes: [])));
    expect(find.text('No services'), findsOneWidget);
    expect(find.byType(PageSkeletonChart), findsNothing);

    await tester.pumpWidget(
      _wrap(const AppServiceMap(nodes: [], loading: true)),
    );
    expect(find.byType(PageSkeletonChart), findsOneWidget);
    expect(find.text('No services'), findsNothing);

    await tester.pumpWidget(_wrap(const AppGanttChart(tasks: [])));
    expect(find.text('No tasks'), findsOneWidget);

    await tester.pumpWidget(_wrap(const AppPipelineGraph(stages: [])));
    expect(find.text('No stages'), findsOneWidget);

    await tester.pumpWidget(_wrap(const AppAudioWaveform(samples: [])));
    expect(find.textContaining('No audio'), findsOneWidget);

    await tester.pumpWidget(
      _wrap(
        AppInfiniteList(
          itemCount: 0,
          itemBuilder: (_, _) => const SizedBox.shrink(),
        ),
      ),
    );
    expect(find.text('No items'), findsOneWidget);
  });

  testWidgets('error retry is wired on the new surfaces', (tester) async {
    var retries = 0;
    await tester.pumpWidget(
      _wrap(
        AppGanttChart(
          tasks: tasks,
          error: 'Schedule store failed',
          onRetry: () => retries++,
        ),
      ),
    );
    expect(find.text('Schedule store failed'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    expect(retries, 1);
  });

  testWidgets('ready charts keep a floating hover overlay', (tester) async {
    await tester.pumpWidget(
      _wrap(
        AppServiceMap(
          nodes: nodes,
          edges: const [ZylvaniServiceEdge(from: 'edge', to: 'api')],
        ),
      ),
    );
    expect(find.byType(ChartHoverOverlay), findsOneWidget);
    final before = tester.getSize(find.byType(AppServiceMap));
    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: Offset.zero);
    addTearDown(gesture.removePointer);
    await gesture.moveTo(tester.getCenter(find.byType(AppServiceMap)));
    await tester.pump();
    expect(tester.getSize(find.byType(AppServiceMap)), before);
  });

  testWidgets('keyboard moves service map, gantt, pipeline, and waveform', (
    tester,
  ) async {
    var selected = '';
    await tester.pumpWidget(
      _wrap(
        AppServiceMap(nodes: nodes, onSelectNode: (node) => selected = node.id),
      ),
    );
    tester
        .widget<Focus>(
          find.descendant(
            of: find.byType(AppServiceMap),
            matching: find.byType(Focus),
          ),
        )
        .focusNode!
        .requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(selected, 'api');

    var taskId = '';
    await tester.pumpWidget(
      _wrap(
        AppGanttChart(tasks: tasks, onSelectTask: (task) => taskId = task.id),
      ),
    );
    tester
        .widget<Focus>(
          find.descendant(
            of: find.byType(AppGanttChart),
            matching: find.byType(Focus),
          ),
        )
        .focusNode!
        .requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(taskId, 'a');

    var stageId = '';
    await tester.pumpWidget(
      _wrap(
        AppPipelineGraph(
          stages: stages,
          onSelectStage: (stage) => stageId = stage.id,
        ),
      ),
    );
    tester
        .widget<Focus>(
          find.descendant(
            of: find.byType(AppPipelineGraph),
            matching: find.byType(Focus),
          ),
        )
        .focusNode!
        .requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(stageId, 'lint');

    var seek = -1.0;
    await tester.pumpWidget(
      _wrap(
        AppAudioWaveform(
          samples: samples,
          progress: 0.2,
          onSeek: (value) => seek = value,
        ),
      ),
    );
    tester
        .widget<Focus>(
          find.descendant(
            of: find.byType(AppAudioWaveform),
            matching: find.byType(Focus),
          ),
        )
        .focusNode!
        .requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(seek, closeTo(0.25, 0.001));
  });

  testWidgets('month calendar selects a day and changes month', (tester) async {
    DateTime? picked;
    DateTime? month;
    await tester.pumpWidget(
      _wrap(
        AppMonthCalendar(
          month: DateTime(2026, 12),
          selected: DateTime(2026, 12, 20),
          eventCounts: const {20: 2},
          onSelectDay: (day) => picked = day,
          onMonthChanged: (value) => month = value,
        ),
      ),
    );
    expect(find.text('December 2026'), findsOneWidget);
    expect(find.text('2 events this month'), findsOneWidget);
    await tester.tap(find.text('4'));
    await tester.pump();
    expect(picked, DateTime(2026, 12, 4));
    await tester.tap(find.byTooltip('Next month'));
    await tester.pump();
    expect(month, DateTime(2027, 1));
  });

  testWidgets('infinite list virtualizes, loads more, and shows the end', (
    tester,
  ) async {
    var built = 0;
    var loads = 0;
    await tester.pumpWidget(
      _wrap(
        AppInfiniteList(
          height: 220,
          itemExtent: 40,
          itemCount: 80,
          hasMore: true,
          onLoadMore: () => loads++,
          itemBuilder: (context, index) {
            built++;
            return Text('Row $index');
          },
        ),
      ),
    );
    await tester.pump();
    expect(built, lessThan(80));
    expect(find.text('Row 0'), findsOneWidget);
    expect(find.text('Row 79'), findsNothing);

    await tester.drag(find.byType(ListView), const Offset(0, -4000));
    await tester.pump();
    await tester.pump();
    expect(loads, greaterThan(0));

    await tester.pumpWidget(
      _wrap(
        AppInfiniteList(
          height: 220,
          itemExtent: 40,
          itemCount: 3,
          itemBuilder: (context, index) => Text('Done $index'),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('End of list'), findsOneWidget);
  });

  testWidgets('async states keep the ready outer size', (tester) async {
    final cases =
        <String, ({Widget ready, Widget loading, Widget error, Widget empty})>{
          'service map': (
            ready: AppServiceMap(title: 'Services', nodes: nodes),
            loading: AppServiceMap(
              title: 'Services',
              nodes: nodes,
              loading: true,
            ),
            error: AppServiceMap(
              title: 'Services',
              nodes: nodes,
              error: 'Map failed',
            ),
            empty: const AppServiceMap(title: 'Services', nodes: []),
          ),
          'gantt': (
            ready: AppGanttChart(title: 'Plan', tasks: tasks),
            loading: AppGanttChart(title: 'Plan', tasks: tasks, loading: true),
            error: AppGanttChart(
              title: 'Plan',
              tasks: tasks,
              error: 'Plan failed',
            ),
            empty: const AppGanttChart(title: 'Plan', tasks: []),
          ),
          'pipeline': (
            ready: AppPipelineGraph(title: 'Build', stages: stages),
            loading: AppPipelineGraph(
              title: 'Build',
              stages: stages,
              loading: true,
            ),
            error: AppPipelineGraph(
              title: 'Build',
              stages: stages,
              error: 'Build failed',
            ),
            empty: const AppPipelineGraph(title: 'Build', stages: []),
          ),
          'waveform': (
            ready: AppAudioWaveform(title: 'Take', samples: samples),
            loading: AppAudioWaveform(
              title: 'Take',
              samples: samples,
              loading: true,
            ),
            error: AppAudioWaveform(
              title: 'Take',
              samples: samples,
              error: 'Audio failed',
            ),
            empty: const AppAudioWaveform(title: 'Take', samples: []),
          ),
          'calendar': (
            ready: AppMonthCalendar(
              month: DateTime(2026, 12),
              eventCounts: const {20: 1},
            ),
            loading: AppMonthCalendar(month: DateTime(2026, 12), loading: true),
            error: AppMonthCalendar(
              month: DateTime(2026, 12),
              error: 'Calendar failed',
            ),
            empty: AppMonthCalendar(month: DateTime(2026, 12)),
          ),
          'infinite list': (
            ready: AppInfiniteList(
              itemCount: 6,
              itemExtent: 40,
              itemBuilder: (_, index) => Text('Row $index'),
            ),
            loading: AppInfiniteList(
              loading: true,
              itemCount: 6,
              itemBuilder: (_, index) => Text('Row $index'),
            ),
            error: AppInfiniteList(
              error: 'List failed',
              itemCount: 6,
              itemBuilder: (_, index) => Text('Row $index'),
            ),
            empty: AppInfiniteList(
              itemCount: 0,
              itemBuilder: (_, index) => Text('Row $index'),
            ),
          ),
        };

    for (final width in [320.0, 420.0, 960.0]) {
      for (final dark in [true, false]) {
        for (final entry in cases.entries) {
          await tester.pumpWidget(
            _wrap(entry.value.ready, width: width, dark: dark),
          );
          await tester.pump();
          final ready = tester.getSize(find.byKey(const ValueKey('chart')));

          for (final state in [
            ('loading', entry.value.loading),
            ('error', entry.value.error),
            ('empty', entry.value.empty),
          ]) {
            await tester.pumpWidget(_wrap(state.$2, width: width, dark: dark));
            await tester.pump();
            expect(
              tester.getSize(find.byKey(const ValueKey('chart'))),
              ready,
              reason: '${entry.key} ${state.$1} at $width dark=$dark',
            );
          }
        }
      }
    }
  });
}
