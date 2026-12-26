import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

Widget _wrap(Widget child, {ZylvaniThemeData? theme}) {
  return MaterialApp(
    home: ZylvaniTheme(
      data: theme ?? ZylvaniThemeData.monoDark(),
      child: Scaffold(
        body: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: child,
          ),
        ),
      ),
    ),
  );
}

void _setSurface(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
}

List<AppReplayEvent> _sampleEvents() => const <AppReplayEvent>[
  AppReplayEvent(
    id: 'ev-click',
    offset: Duration(seconds: 4),
    kind: AppReplayEventKind.click,
    title: 'Clicked Checkout button',
    subtitle: 'button#submit-order',
  ),
  AppReplayEvent(
    id: 'ev-net',
    offset: Duration(seconds: 12),
    kind: AppReplayEventKind.network,
    title: 'POST /api/v1/orders',
    subtitle: '342 ms',
    statusCode: 500,
    metadata: <String, Object?>{'method': 'POST'},
  ),
  AppReplayEvent(
    id: 'ev-err',
    offset: Duration(seconds: 15),
    kind: AppReplayEventKind.error,
    title: 'TypeError: Cannot read properties of null',
    subtitle: 'checkout.ts:88',
  ),
  AppReplayEvent(
    id: 'ev-console',
    offset: Duration(seconds: 45),
    kind: AppReplayEventKind.console,
    title: 'Retrying payment intent',
    subtitle: 'console.warn',
  ),
];

void main() {
  group('AppSessionReplayController', () {
    test('supports play, pause, speed changes, and step seeking', () {
      final controller = AppSessionReplayController(
        duration: const Duration(seconds: 60),
      );
      addTearDown(controller.dispose);

      expect(controller.position, Duration.zero);
      expect(controller.isPlaying, isFalse);
      expect(controller.playbackSpeed, 1.0);

      controller.setSpeed(4.0);
      expect(controller.playbackSpeed, 4.0);

      controller.advanceBy(const Duration(seconds: 2));
      expect(controller.position, const Duration(seconds: 8));

      controller.stepForward(const Duration(seconds: 5));
      expect(controller.position, const Duration(seconds: 13));

      controller.stepBackward(const Duration(seconds: 5));
      expect(controller.position, const Duration(seconds: 8));

      controller.seek(const Duration(seconds: 120));
      expect(controller.position, const Duration(seconds: 60));
    });

    test('skips inactivity ranges when skipInactivity is enabled', () {
      final controller = AppSessionReplayController(
        duration: const Duration(seconds: 60),
        skipInactivity: true,
        inactivityRanges: const <AppReplayInactivityRange>[
          AppReplayInactivityRange(
            start: Duration(seconds: 10),
            end: Duration(seconds: 35),
          ),
        ],
      );
      addTearDown(controller.dispose);

      controller.seek(const Duration(seconds: 9));
      controller.advanceBy(const Duration(seconds: 2));
      expect(controller.position, const Duration(seconds: 35));

      controller.setSkipInactivity(false);
      controller.seek(const Duration(seconds: 9));
      controller.advanceBy(const Duration(seconds: 2));
      expect(controller.position, const Duration(seconds: 11));
    });

    test('models support equality and copyWith', () {
      const ev = AppReplayEvent(
        id: 'e1',
        offset: Duration(seconds: 5),
        kind: AppReplayEventKind.network,
        title: 'GET /health',
        statusCode: 200,
        metadata: <String, Object?>{'ok': true},
      );
      expect(ev.copyWith(statusCode: 201).statusCode, 201);
      expect(
        ev,
        equals(
          const AppReplayEvent(
            id: 'e1',
            offset: Duration(seconds: 5),
            kind: AppReplayEventKind.network,
            title: 'GET /health',
            statusCode: 200,
            metadata: <String, Object?>{'ok': true},
          ),
        ),
      );
      const idle = AppReplayInactivityRange(
        start: Duration(seconds: 10),
        end: Duration(seconds: 25),
      );
      expect(idle.duration, const Duration(seconds: 15));
      expect(idle.contains(const Duration(seconds: 10)), isTrue);
      expect(idle.contains(const Duration(seconds: 25)), isFalse);
    });
  });

  group('AppSessionReplayPlayer widget', () {
    testWidgets(
      'renders without overflow at desktop and mobile widths in dark and light themes',
      (tester) async {
        addTearDown(tester.view.reset);
        for (final size in const <Size>[Size(1280, 900), Size(360, 800)]) {
          for (final theme in <ZylvaniThemeData>[
            ZylvaniThemeData.monoDark(),
            ZylvaniThemeData.monoLight(),
          ]) {
            _setSurface(tester, size);
            await tester.pumpWidget(
              _wrap(
                AppSessionReplayPlayer(
                  title: 'Session #8421 · Checkout Flow',
                  subtitle: 'Chrome 134 · macOS · 1440x900',
                  duration: const Duration(minutes: 2, seconds: 45),
                  events: _sampleEvents(),
                  inactivityRanges: const <AppReplayInactivityRange>[
                    AppReplayInactivityRange(
                      start: Duration(seconds: 20),
                      end: Duration(seconds: 40),
                    ),
                  ],
                ),
                theme: theme,
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            expect(find.text('Session #8421 · Checkout Flow'), findsOneWidget);
            expect(find.text('00:00 / 02:45'), findsWidgets);
          }
        }
      },
    );

    testWidgets(
      'toggles play/pause, updates speed, and skips inactivity during playback',
      (tester) async {
        addTearDown(tester.view.reset);
        _setSurface(tester, const Size(1280, 900));

        final controller = AppSessionReplayController(
          duration: const Duration(seconds: 60),
          skipInactivity: true,
          inactivityRanges: const <AppReplayInactivityRange>[
            AppReplayInactivityRange(
              start: Duration(seconds: 10),
              end: Duration(seconds: 30),
            ),
          ],
        );
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          _wrap(
            AppSessionReplayPlayer(
              controller: controller,
              events: _sampleEvents(),
              frameBuilder: (_, pos) => Center(
                child: Text('Frame @ ${pos.inSeconds}s'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Frame @ 0s'), findsOneWidget);

        // Select 4x speed.
        await tester.tap(find.byKey(const ValueKey<String>('replay-speed-4x')));
        await tester.pump();
        expect(controller.playbackSpeed, 4.0);

        // Start playback from 8s so it crosses the 10s..30s idle gap.
        controller.seek(const Duration(seconds: 8));
        await tester.pump();

        await tester.tap(find.byKey(const ValueKey<String>('replay-play-pause')));
        await tester.pump();
        expect(controller.isPlaying, isTrue);

        // Advance 1s wall clock at 4x -> crosses 10s and jumps past 30s.
        await tester.pump(const Duration(seconds: 1));
        expect(controller.position, greaterThanOrEqualTo(const Duration(seconds: 30)));

        // Pause playback.
        await tester.tap(find.byKey(const ValueKey<String>('replay-play-pause')));
        await tester.pump();
        expect(controller.isPlaying, isFalse);

        // Toggle skip inactivity off via chip.
        await tester.tap(
          find.byKey(const ValueKey<String>('replay-skip-inactivity')),
        );
        await tester.pump();
        expect(controller.skipInactivity, isFalse);
      },
    );

    testWidgets('scrubs timeline on tap and drag', (tester) async {
      addTearDown(tester.view.reset);
      _setSurface(tester, const Size(1280, 900));

      final controller = AppSessionReplayController(
        duration: const Duration(seconds: 100),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrap(
          AppSessionReplayPlayer(
            controller: controller,
            events: _sampleEvents(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final scrubber = find.byKey(
        const ValueKey<String>('replay-timeline-scrubber'),
      );
      final rect = tester.getRect(scrubber);
      // Tap near 50% of the scrubber track (lower half to avoid markers).
      await tester.tapAt(Offset(rect.left + rect.width * 0.5, rect.bottom - 6));
      await tester.pump();
      expect(controller.position.inSeconds, inInclusiveRange(48, 52));

      // Drag to ~80%.
      await tester.dragFrom(
        Offset(rect.left + rect.width * 0.5, rect.bottom - 6),
        Offset(rect.width * 0.3, 0),
      );
      await tester.pump();
      expect(controller.position.inSeconds, inInclusiveRange(76, 84));
    });

    testWidgets(
      'clicking timeline event markers and rail rows seeks and notifies onEventSelected',
      (tester) async {
        addTearDown(tester.view.reset);
        _setSurface(tester, const Size(1280, 900));

        final controller = AppSessionReplayController(
          duration: const Duration(seconds: 60),
        );
        addTearDown(controller.dispose);
        final selected = <AppReplayEvent>[];

        await tester.pumpWidget(
          _wrap(
            AppSessionReplayPlayer(
              controller: controller,
              events: _sampleEvents(),
              onEventSelected: selected.add,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Click error marker on timeline.
        await tester.tap(
          find.byKey(const ValueKey<String>('replay-marker-ev-err')),
        );
        await tester.pump();
        expect(controller.position, const Duration(seconds: 15));
        expect(selected.last.id, 'ev-err');

        // Click network event in event stream rail.
        await tester.tap(
          find.byKey(const ValueKey<String>('replay-event-ev-net')),
        );
        await tester.pump();
        expect(controller.position, const Duration(seconds: 12));
        expect(selected.last.id, 'ev-net');
      },
    );

    testWidgets('filters events by kind across rail and timeline markers', (
      tester,
    ) async {
      addTearDown(tester.view.reset);
      _setSurface(tester, const Size(1280, 900));

      await tester.pumpWidget(
        _wrap(
          AppSessionReplayPlayer(
            duration: const Duration(seconds: 60),
            events: _sampleEvents(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('replay-event-ev-err')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('replay-event-ev-net')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('replay-filter-errors')),
      );
      await tester.pump();

      expect(
        find.byKey(const ValueKey<String>('replay-event-ev-err')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('replay-marker-ev-err')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('replay-event-ev-net')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('replay-marker-ev-net')),
        findsNothing,
      );

      // Back to All.
      await tester.tap(find.byKey(const ValueKey<String>('replay-filter-all')));
      await tester.pump();
      expect(
        find.byKey(const ValueKey<String>('replay-event-ev-net')),
        findsOneWidget,
      );
    });

    testWidgets('handles Space, ArrowLeft, and ArrowRight keyboard shortcuts', (
      tester,
    ) async {
      addTearDown(tester.view.reset);
      _setSurface(tester, const Size(1280, 900));

      final controller = AppSessionReplayController(
        duration: const Duration(seconds: 60),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrap(
          AppSessionReplayPlayer(
            controller: controller,
            title: 'Keyboard Replay',
            events: _sampleEvents(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Focus the player by tapping its title.
      await tester.tap(find.text('Keyboard Replay'));
      await tester.pump();

      // Space starts playback.
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(controller.isPlaying, isTrue);

      // Space pauses playback.
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(controller.isPlaying, isFalse);

      // ArrowRight seeks +5s.
      controller.seek(const Duration(seconds: 10));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(controller.position, const Duration(seconds: 15));

      // ArrowLeft seeks -5s.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      expect(controller.position, const Duration(seconds: 10));
    });
  });
}
