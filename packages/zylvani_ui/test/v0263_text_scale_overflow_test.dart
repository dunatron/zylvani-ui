import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/zylvani_ui.dart';
import 'package:zylvani_ui/telemetry.dart';

// Regression coverage for 0.26.3: narrow viewports at 2x text scale must not
// report RenderFlex overflows in the filter, check-in, media timeline, and
// session replay widgets. The widgets are also pumped inside the horizontal
// insets the showcase cards use (16 px page gutter + 20 px card padding per
// side), which is where the media timeline and replay filter chips overflowed.

Widget _wrap(Widget child, double scale, {required bool dark}) {
  final themeData = dark
      ? ZylvaniThemeData.monoDark()
      : ZylvaniThemeData.monoLight();
  return MaterialApp(
    theme: themeData.toMaterialTheme(),
    builder: (context, c) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(scale)),
      child: ZylvaniTheme(data: themeData, child: c!),
    ),
    home: Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: child,
        ),
      ),
    ),
  );
}

final _cases = <String, Widget Function()>{
  'AppFilterBar saved views': () => AppFilterBar(
    searchQuery: '',
    onSearchChanged: (_) {},
    activeFilters: const [
      AppFilterChipItem(
        id: 'status',
        label: 'Status',
        operator: AppFilterOperator.equals,
        value: 'Degraded',
      ),
    ],
    onRemoveFilter: (_) {},
    onClearAll: () {},
    savedViews: const [
      AppSavedView(id: 'all', label: 'All services', count: 24),
      AppSavedView(id: 'degraded', label: 'Degraded', count: 3),
    ],
    activeSavedViewId: 'all',
    onSavedViewSelected: (_) {},
  ),
  'AppCollapsibleFilterBar': () => AppCollapsibleFilterBar(
    activeFilterCount: 1,
    onClearAll: () {},
    child: const Text('status:degraded'),
  ),
  'AppCheckInStrip': () => AppCheckInStrip(
    leadingLabel: '7 days ago',
    trailingLabel: 'Now',
    summaryLabel: 'Nightly export · 96% on time',
    cells: [
      for (var i = 0; i < 28; i++)
        AppCheckInCell(status: AppCheckInStatus.ok, label: 'Run ${i + 1}'),
    ],
  ),
  'AppMediaTimeline': () => AppMediaTimeline(
    duration: const Duration(minutes: 3, seconds: 20),
    position: const Duration(seconds: 30),
    buffered: const Duration(minutes: 2),
    markers: const [
      AppMediaTimelineMarker(
        timestamp: Duration(seconds: 25),
        kind: AppMediaTimelineMarkerKind.chapter,
        label: 'Intro',
      ),
    ],
    onSeek: (_) {},
  ),
  'AppSessionReplayPlayer': () => AppSessionReplayPlayer(
    duration: const Duration(minutes: 2, seconds: 10),
    title: 'Session 8f2c',
    subtitle: 'Checkout flow',
    events: const [
      AppReplayEvent(
        id: 'e1',
        offset: Duration(seconds: 4),
        kind: AppReplayEventKind.navigation,
        title: 'Opened /projects',
      ),
      AppReplayEvent(
        id: 'e2',
        offset: Duration(seconds: 18),
        kind: AppReplayEventKind.click,
        title: 'Clicked Deploy',
      ),
      AppReplayEvent(
        id: 'e3',
        offset: Duration(seconds: 46),
        kind: AppReplayEventKind.network,
        title: 'POST /v1/deployments',
        statusCode: 502,
      ),
    ],
    inactivityRanges: const [
      AppReplayInactivityRange(
        start: Duration(seconds: 60),
        end: Duration(seconds: 95),
      ),
    ],
    frameBuilder: (context, position) => const SizedBox(height: 100),
  ),
};

Future<List<String>> _pumpAndCollectOverflows(
  WidgetTester tester,
  Widget widget,
) async {
  final overflows = <String>[];
  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    final text = details.toString();
    if (text.contains('overflowed')) {
      overflows.add(
        text.split('\n').firstWhere((line) => line.contains('overflowed')),
      );
    } else {
      previous?.call(details);
    }
  };
  try {
    await tester.pumpWidget(widget);
    await tester.pump(const Duration(milliseconds: 400));
  } finally {
    FlutterError.onError = previous;
  }
  final exception = tester.takeException();
  if (exception != null) {
    overflows.add(exception.toString());
  }
  return overflows;
}

void main() {
  const viewports = <(Size, double)>[
    (Size(320, 780), 2.0),
    (Size(390, 844), 2.0),
    (Size(320, 780), 1.0),
    (Size(390, 844), 1.0),
    (Size(1440, 900), 1.0),
  ];

  for (final entry in _cases.entries) {
    for (final (size, scale) in viewports) {
      for (final dark in [true, false]) {
        final label =
            '${size.width.toInt()}x${size.height.toInt()} at ${scale}x text, '
            '${dark ? 'dark' : 'light'}';
        testWidgets('${entry.key} has no overflow at $label', (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);

          final direct = await _pumpAndCollectOverflows(
            tester,
            _wrap(entry.value(), scale, dark: dark),
          );
          expect(direct, isEmpty, reason: '${entry.key} overflowed at $label');

          // Showcase card inset: 20 px padding on each side.
          final inCard = await _pumpAndCollectOverflows(
            tester,
            _wrap(
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: entry.value(),
              ),
              scale,
              dark: dark,
            ),
          );
          expect(
            inCard,
            isEmpty,
            reason: '${entry.key} overflowed inside a card at $label',
          );
        });
      }
    }
  }

  testWidgets('AppMediaTimeline keeps inline timestamps on desktop', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _wrap(_cases['AppMediaTimeline']!(), 1.0, dark: true),
    );
    await tester.pump();
    final position = tester.getRect(find.text('00:30'));
    final duration = tester.getRect(find.text('03:20'));
    expect((position.center.dy - duration.center.dy).abs(), lessThan(1.0));
  });
}
