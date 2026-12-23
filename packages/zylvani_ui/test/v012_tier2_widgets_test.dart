import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

Widget _wrap(
  Widget child, {
  Brightness brightness = Brightness.dark,
  double textScale = 1.0,
}) {
  final themeData = brightness == Brightness.dark
      ? ZylvaniThemeData.monoDark()
      : ZylvaniThemeData.monoLight();
  return ZylvaniTheme(
    data: themeData,
    child: MaterialApp(
      theme: themeData.toMaterialTheme(),
      builder: (context, widget) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: widget!,
      ),
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: child,
        ),
      ),
    ),
  );
}

void main() {
  group('v0.12.0 Tier 2 Product Widgets', () {
    testWidgets('AppDiffViewer switches between Unified and Split modes', (
      tester,
    ) async {
      AppDiffViewMode? lastMode;
      await tester.pumpWidget(
        _wrap(
          AppDiffViewer.fromPatch(
            filePath: 'lib/compiler.dart',
            patch: '''@@ -1,3 +1,3 @@
 final a = 1;
-final b = 2;
+final b = 3;''',
            onModeChanged: (m) => lastMode = m,
          ),
        ),
      );

      expect(find.text('lib/compiler.dart'), findsOneWidget);
      expect(find.text('+1'), findsOneWidget);
      expect(find.text('-1'), findsOneWidget);

      await tester.tap(find.text('Split'));
      await tester.pumpAndSettle();
      expect(lastMode, AppDiffViewMode.split);

      await tester.tap(find.text('Unified'));
      await tester.pumpAndSettle();
      expect(lastMode, AppDiffViewMode.unified);
    });

    testWidgets('AppLogViewer filters by severity pill and search query', (
      tester,
    ) async {
      final entries = [
        AppLogEntry(
          timestamp: DateTime(2026, 12, 20, 10, 0, 1),
          level: AppLogLevel.info,
          source: 'boot',
          message: 'Server started cleanly',
        ),
        AppLogEntry(
          timestamp: DateTime(2026, 12, 20, 10, 0, 2),
          level: AppLogLevel.error,
          source: 'db',
          message: 'Connection timeout reached',
        ),
      ];

      await tester.pumpWidget(
        _wrap(AppLogViewer(entries: entries, height: 200)),
      );

      expect(find.text('2/2'), findsOneWidget);
      expect(find.text('Server started cleanly'), findsOneWidget);
      expect(find.text('Connection timeout reached'), findsOneWidget);

      // Toggle ERR pill off
      await tester.tap(find.text('ERR').first);
      await tester.pumpAndSettle();
      expect(find.text('1/2'), findsOneWidget);
      expect(find.text('Connection timeout reached'), findsNothing);

      // Search filters out remaining entry
      await tester.enterText(find.byType(TextField), 'nonexistent');
      await tester.pumpAndSettle();
      expect(find.text('No entries match current filters'), findsOneWidget);
    });

    testWidgets('AppJsonInspector expands and collapses nodes', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const AppJsonInspector(
            title: 'Config',
            initialExpandDepth: 1,
            data: {
              'service': 'desk',
              'nested': {'enabled': true, 'retries': 3},
            },
          ),
        ),
      );

      expect(find.text('"desk"'), findsOneWidget);
      expect(find.text('true'), findsNothing);

      await tester.tap(find.text('Expand All'));
      await tester.pumpAndSettle();
      expect(find.text('true'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);

      await tester.tap(find.text('Collapse All'));
      await tester.pumpAndSettle();
      expect(find.text('"desk"'), findsNothing);
    });

    testWidgets('AppKanbanBoard renders WIP warning and advances card', (
      tester,
    ) async {
      String? movedTo;
      await tester.pumpWidget(
        _wrap(
          AppKanbanBoard<String>(
            lanes: const [
              AppKanbanLane<String>(
                id: 'todo',
                title: 'To Do',
                wipLimit: 1,
                cards: [
                  AppKanbanCard<String>(
                    id: 'c1',
                    title: 'Task Alpha',
                    data: 'c1',
                  ),
                  AppKanbanCard<String>(
                    id: 'c2',
                    title: 'Task Beta',
                    data: 'c2',
                  ),
                ],
              ),
              AppKanbanLane<String>(id: 'done', title: 'Done', cards: []),
            ],
            onCardMoved: (card, from, to) => movedTo = '${card.id}:$from->$to',
          ),
        ),
      );

      expect(find.text('WIP limit exceeded'), findsOneWidget);
      expect(find.text('2/1'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_forward_rounded).first);
      await tester.pumpAndSettle();
      expect(movedTo, 'c1:todo->done');
    });

    testWidgets('Charts (Bar, Area, Donut) render and respond to interaction', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const Column(
            children: [
              AppBarChart(
                seriesLabels: ['A'],
                data: [
                  AppBarChartDatum(label: 'Mon', values: [12]),
                  AppBarChartDatum(label: 'Tue', values: [24]),
                ],
              ),
              SizedBox(height: 16),
              AppAreaChart(
                labels: ['00', '12', '24'],
                series: [
                  AppAreaSeries(name: 'Load', values: [10, 40, 25]),
                ],
              ),
              SizedBox(height: 16),
              AppDonutChart(
                centerLabel: 'Total',
                slices: [
                  AppDonutSlice(label: 'Build', value: 60),
                  AppDonutSlice(label: 'Vault', value: 40),
                ],
              ),
            ],
          ),
        ),
      );

      expect(find.text('100'), findsOneWidget);
      await tester.ensureVisible(find.text('Build'));
      await tester.tap(find.text('Build'));
      await tester.pumpAndSettle();
      expect(find.text('60'), findsOneWidget);
    });

    testWidgets(
      'AppMarkdownEditor switches Write/Preview/Split and inserts bold',
      (tester) async {
        final controller = TextEditingController(
          text: '# Title\n\nHello world',
        );
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          _wrap(
            AppMarkdownEditor(
              controller: controller,
              initialMode: AppMarkdownMode.write,
            ),
          ),
        );

        // Tap bold toolbar button
        await tester.tap(find.byIcon(Icons.format_bold_rounded));
        await tester.pumpAndSettle();
        expect(controller.text, contains('**bold**'));

        // Switch to Preview mode
        await tester.tap(find.text('Preview'));
        await tester.pumpAndSettle();
        expect(find.text('Title'), findsOneWidget);

        // Switch to Split mode
        await tester.tap(find.text('Split'));
        await tester.pumpAndSettle();
        expect(find.byType(TextField), findsOneWidget);
        expect(find.text('Title'), findsOneWidget);
      },
    );

    testWidgets(
      'AppSecretField toggles reveal, generates key, and scores strength',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            AppSecretField(
              label: 'API Key',
              initialValue: 'weak',
              showStrengthMeter: true,
              onGenerate: () => 'zv_live_SuperStrongKey987654321!@#',
            ),
          ),
        );

        expect(find.text('Weak'), findsOneWidget);
        expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);

        await tester.tap(find.byIcon(Icons.visibility_outlined));
        await tester.pumpAndSettle();
        expect(find.text('Hide'), findsOneWidget);

        await tester.tap(find.text('Generate'));
        await tester.pumpAndSettle();
        expect(find.text('Strong'), findsOneWidget);
      },
    );

    testWidgets('AppMediaTransport toggles play, cycles speed, and seeks', (
      tester,
    ) async {
      var playing = false;
      var speed = 1.0;
      var position = const Duration(seconds: 30);

      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) => _wrap(
            AppMediaTransport(
              title: 'Demo Track',
              duration: const Duration(minutes: 2),
              position: position,
              isPlaying: playing,
              playbackSpeed: speed,
              syncStatus: AppMediaSyncStatus.onDevice,
              onPlayPause: () => setState(() => playing = !playing),
              onSpeedChanged: (s) => setState(() => speed = s),
              onSeek: (p) => setState(() => position = p),
            ),
          ),
        ),
      );

      expect(find.text('On device'), findsOneWidget);
      expect(find.text('1x'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.play_arrow_rounded));
      await tester.pumpAndSettle();
      expect(playing, isTrue);

      await tester.tap(find.text('1x'));
      await tester.pumpAndSettle();
      expect(speed, 1.25);
      expect(find.text('1.25x'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('media-waveform-scrubber')));
      await tester.pumpAndSettle();
      expect(position, greaterThan(Duration.zero));
    });

    testWidgets(
      'Dual Light + Dark theme render and 2.0x text-scale overflow gate',
      (tester) async {
        tester.view.physicalSize = const Size(1200, 1800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        Widget buildAll() => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppDiffViewer.fromPatch(
              filePath: 'lib/a.dart',
              patch: '@@ -1,1 +1,1 @@\n-old\n+new',
            ),
            const SizedBox(height: 12),
            AppLogViewer(
              height: 120,
              entries: [
                AppLogEntry(
                  timestamp: DateTime(2026, 12, 20, 9, 0, 0),
                  level: AppLogLevel.info,
                  message: 'Ready',
                ),
              ],
            ),
            const SizedBox(height: 12),
            const AppJsonInspector(data: {'ok': true, 'count': 4}),
            const SizedBox(height: 12),
            const AppKanbanBoard<String>(
              lanes: [
                AppKanbanLane<String>(
                  id: 'l1',
                  title: 'Backlog',
                  cards: [
                    AppKanbanCard<String>(id: 'c1', title: 'Item', data: 'c1'),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            const AppBarChart(
              data: [
                AppBarChartDatum(label: 'Q1', values: [10, 20]),
              ],
            ),
            const SizedBox(height: 12),
            const AppAreaChart(
              labels: ['A', 'B'],
              series: [
                AppAreaSeries(name: 'S', values: [5, 15]),
              ],
            ),
            const SizedBox(height: 12),
            const AppDonutChart(
              slices: [AppDonutSlice(label: 'One', value: 10)],
            ),
            const SizedBox(height: 12),
            const AppMarkdownEditor(initialValue: '**Bold**'),
            const SizedBox(height: 12),
            const AppSecretField(
              label: 'Token',
              initialValue: 'secret_1234567890!',
              showStrengthMeter: true,
            ),
            const SizedBox(height: 12),
            const AppMediaTransport(
              title: 'Clip',
              duration: Duration(minutes: 1),
              position: Duration(seconds: 20),
              isPlaying: false,
            ),
          ],
        );

        for (final brightness in [Brightness.dark, Brightness.light]) {
          await tester.pumpWidget(
            _wrap(buildAll(), brightness: brightness, textScale: 2.0),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      },
    );
  });
}
