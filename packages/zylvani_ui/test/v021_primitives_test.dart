import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/telemetry.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

Widget _wrap(Widget child, {ZylvaniThemeData? theme}) {
  final t = theme ?? ZylvaniThemeData.monoDark();
  return ZylvaniTheme(
    data: t,
    child: MaterialApp(
      theme: t.toMaterialTheme(),
      home: Scaffold(
        body: Center(
          child: SizedBox(width: 640, child: child),
        ),
      ),
    ),
  );
}

const _sampleGeoJson = '''
{
  "type": "FeatureCollection",
  "features": [
    {
      "type": "Feature",
      "id": "US",
      "properties": {"iso": "US"},
      "geometry": {
        "type": "Polygon",
        "coordinates": [[[-120, 30], [-70, 30], [-70, 50], [-120, 50], [-120, 30]]]
      }
    },
    {
      "type": "Feature",
      "id": "NZ",
      "properties": {"iso": "NZ"},
      "geometry": {
        "type": "MultiPolygon",
        "coordinates": [
          [[[165, -47], [179, -47], [179, -34], [165, -34], [165, -47]]]
        ]
      }
    },
    {
      "type": "Feature",
      "id": "AQ",
      "properties": {"iso": "AQ"},
      "geometry": {
        "type": "Polygon",
        "coordinates": [[[-180, -85], [180, -85], [180, -70], [-180, -70], [-180, -85]]]
      }
    }
  ]
}
''';

void main() {
  group('ZylvaniAccentOverride', () {
    const customAccent = ZylvaniAccentOverride(
      darkAccent: Color(0xFF14B8A6),
      darkHover: Color(0xFF2DD4BF),
      darkInk: Color(0xFF042F2E),
      lightAccent: Color(0xFF0F766E),
      lightHover: Color(0xFF115E59),
      lightInk: Color(0xFFFFFFFF),
    );

    test('resolves dark and light triples and preserves neutral surfaces', () {
      final baseDark = ZylvaniThemeData.monoDark();
      final brandedDark = ZylvaniThemeData.monoDark(
        accentOverride: customAccent,
      );
      expect(brandedDark.colors.accent, const Color(0xFF14B8A6));
      expect(brandedDark.colors.accentHover, const Color(0xFF2DD4BF));
      expect(brandedDark.colors.accentInk, const Color(0xFF042F2E));
      expect(brandedDark.colors.focusRing, const Color(0xFF14B8A6));
      expect(brandedDark.colors.bg, baseDark.colors.bg);
      expect(brandedDark.colors.surface, baseDark.colors.surface);
      expect(brandedDark.colors.border, baseDark.colors.border);
      expect(brandedDark.colors.text, baseDark.colors.text);
      expect(brandedDark.colors.success, baseDark.colors.success);
      expect(brandedDark.colors.error, baseDark.colors.error);

      final baseLight = ZylvaniThemeData.monoLight();
      final brandedLight = ZylvaniThemeData.monoLight(
        accentOverride: customAccent,
      );
      expect(brandedLight.colors.accent, const Color(0xFF0F766E));
      expect(brandedLight.colors.accentHover, const Color(0xFF115E59));
      expect(brandedLight.colors.accentInk, const Color(0xFFFFFFFF));
      expect(brandedLight.colors.bg, baseLight.colors.bg);
      expect(brandedLight.colors.surface, baseLight.colors.surface);
    });

    test('copyWith applies and clears accentOverride', () {
      final base = ZylvaniThemeData.preset(ZylvaniProduct.build);
      final overridden = base.copyWith(accentOverride: customAccent);
      expect(overridden.colors.accent, const Color(0xFF14B8A6));
      expect(overridden.config.accentOverride, customAccent);

      final cleared = overridden.copyWith(clearAccentOverride: true);
      expect(cleared.config.accentOverride, isNull);
      expect(cleared.colors.accent, base.colors.accent);
    });

    test('uniform constructor, copyWith, and value equality work', () {
      const a = ZylvaniAccentOverride.uniform(
        accent: Color(0xFF6366F1),
        hover: Color(0xFF818CF8),
        ink: Color(0xFFFFFFFF),
      );
      final b = a.copyWith(darkAccent: const Color(0xFF6366F1));
      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a.resolve(Brightness.dark).accent, const Color(0xFF6366F1));
      expect(a.resolve(Brightness.light).accent, const Color(0xFF6366F1));
    });

    test('ZylvaniProduct stays strictly limited to Zylvani products', () {
      expect(
        ZylvaniProduct.values,
        equals([
          ZylvaniProduct.desk,
          ZylvaniProduct.build,
          ZylvaniProduct.media,
          ZylvaniProduct.vault,
        ]),
      );
    });
  });

  group('AppGeoMap', () {
    test('AppGeoGeometry.fromGeoJson parses Polygon and MultiPolygon and excludes AQ', () {
      final geom = AppGeoGeometry.fromGeoJson(_sampleGeoJson);
      expect(geom.countries.map((c) => c.isoCode), containsAll(['US', 'NZ']));
      expect(geom.countries.map((c) => c.isoCode), isNot(contains('AQ')));
    });

    testWidgets('loads bundled world-110m.json asset', (tester) async {
      final geom = (await tester.runAsync(() => AppGeoGeometry.loadDefault()))!;
      expect(geom.countries.length, greaterThan(150));
      expect(geom.countries.any((c) => c.isoCode == 'NZ'), isTrue);
      expect(geom.countries.any((c) => c.isoCode == 'US'), isTrue);
    });

    testWidgets('renders map, legend, hover tooltip, and tap selection', (
      tester,
    ) async {
      final geom = AppGeoGeometry.fromGeoJson(_sampleGeoJson);
      String? selected;

      await tester.pumpWidget(
        _wrap(
          AppGeoMap(
            title: 'Traffic by country',
            unitLabel: 'sessions',
            geometry: geom,
            values: const {'us': 12400, 'nz': 3100},
            onSelectCountry: (iso) => selected = iso,
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Traffic by country'), findsOneWidget);
      expect(find.text('12k sessions'), findsOneWidget);
      expect(find.text('3.1k'), findsOneWidget);

      // Hover over the US polygon region (lon -95, lat 40).
      final paintFinder = find.byType(CustomPaint).last;
      final rect = tester.getRect(paintFinder);
      final fit = geom.fitRect(rect.size);
      final usCenterLocal = geom.project(const Offset(-95, 40), fit);
      final usCenterGlobal = rect.topLeft + usCenterLocal;

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      await tester.pump();
      await mouse.moveTo(usCenterGlobal);
      await tester.pump();

      expect(find.textContaining('United States: 12k sessions'), findsOneWidget);

      await tester.tapAt(usCenterGlobal);
      await tester.pump();
      expect(selected, 'US');

      await mouse.removePointer();
    });

    testWidgets('renders empty, loading, and geometryLoader error with retry', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          AppGeoMap(
            geometry: AppGeoGeometry.fromGeoJson(_sampleGeoJson),
            values: const {},
            emptyTitle: 'No regions yet',
          ),
        ),
      );
      await tester.pump();
      expect(find.text('No regions yet'), findsOneWidget);

      var attempts = 0;
      await tester.pumpWidget(
        _wrap(
          AppGeoMap(
            values: const {'US': 10},
            geometryLoader: () async {
              attempts++;
              if (attempts == 1) {
                throw StateError('boom');
              }
              return AppGeoGeometry.fromGeoJson(_sampleGeoJson);
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Failed to load world map geometry.'), findsOneWidget);
      expect(attempts, 1);

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(attempts, 2);
      expect(find.text('Failed to load world map geometry.'), findsNothing);
    });
  });

  group('AppTimeRangePicker & AppTimeRangeBrush', () {
    testWidgets('picker updates ZylvaniTimeDomainController on preset tap and reset', (
      tester,
    ) async {
      final end = DateTime.utc(2026, 12, 26, 12, 0);
      final full = DateTimeRange(
        start: end.subtract(const Duration(days: 7)),
        end: end,
      );
      final controller = ZylvaniTimeDomainController(domain: full);
      DateTimeRange? lastChanged;

      await tester.pumpWidget(
        _wrap(
          AppTimeRangePicker(
            controller: controller,
            onChanged: (r) => lastChanged = r,
          ),
        ),
      );
      await tester.pump();

      expect(find.text('15m'), findsOneWidget);
      expect(find.text('1h'), findsOneWidget);
      expect(find.text('6h'), findsOneWidget);
      expect(find.text('24h'), findsOneWidget);
      expect(find.text('7d'), findsOneWidget);
      expect(find.text('30d'), findsOneWidget);
      expect(find.text('Reset'), findsNothing);

      await tester.tap(find.text('1h'));
      await tester.pump();

      expect(controller.isZoomed, isTrue);
      expect(controller.visibleDomain.duration, const Duration(hours: 1));
      expect(lastChanged?.duration, const Duration(hours: 1));
      expect(find.text('Reset'), findsOneWidget);

      await tester.tap(find.text('Reset'));
      await tester.pump();

      expect(controller.isZoomed, isFalse);
      expect(controller.visibleDomain, full);

      controller.dispose();
    });

    testWidgets('picker triggers custom range callback in standalone mode', (
      tester,
    ) async {
      final end = DateTime.utc(2026, 12, 26, 12, 0);
      final picked = DateTimeRange(
        start: end.subtract(const Duration(hours: 3)),
        end: end,
      );
      DateTimeRange? selected;

      await tester.pumpWidget(
        _wrap(
          AppTimeRangePicker(
            value: DateTimeRange(
              start: end.subtract(const Duration(hours: 24)),
              end: end,
            ),
            onPickCustomRange: (context, current) async => picked,
            onChanged: (r) => selected = r,
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('Custom'));
      await tester.pumpAndSettle();

      expect(selected, picked);
    });

    testWidgets('brush drags to select and zoom controller, double-tap resets', (
      tester,
    ) async {
      final end = DateTime.utc(2026, 12, 26, 12, 0);
      final full = DateTimeRange(
        start: end.subtract(const Duration(hours: 24)),
        end: end,
      );
      final controller = ZylvaniTimeDomainController(domain: full);
      DateTimeRange? committed;

      await tester.pumpWidget(
        _wrap(
          AppTimeRangeBrush(
            controller: controller,
            bucketValues: const [2, 5, 10, 8, 4, 12, 6, 3],
            onSelectionEnd: (r) => committed = r,
          ),
        ),
      );
      await tester.pump();

      final brushBox = tester.getRect(find.byType(CustomPaint).last);
      final startPt = Offset(brushBox.left + brushBox.width * 0.25, brushBox.center.dy);
      final dragDelta = Offset(brushBox.width * 0.5, 0);

      await tester.dragFrom(startPt, dragDelta);
      await tester.pump();

      expect(controller.isZoomed, isTrue);
      expect(committed, isNotNull);
      expect(controller.visibleDomain.duration.inHours, closeTo(12, 2));

      await tester.tapAt(brushBox.center);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tapAt(brushBox.center);
      await tester.pumpAndSettle();

      expect(controller.isZoomed, isFalse);
      controller.dispose();
    });
  });

  group('AppMetricTile', () {
    testWidgets('renders value, unit, semantic delta, sparkline, freshness, and tap', (
      tester,
    ) async {
      var tapped = false;
      await tester.pumpWidget(
        _wrap(
          AppMetricTile(
            label: 'P95 Latency',
            value: '142',
            unit: 'ms',
            delta: '14%',
            trend: AppMetricTrend.down,
            polarity: AppMetricPolarity.lowerIsBetter,
            sparklineValues: const [180, 172, 165, 150, 142],
            subtitle: 'vs prev 24h',
            freshness: 'Live',
            icon: Icons.speed_outlined,
            onTap: () => tapped = true,
          ),
        ),
      );
      await tester.pump();

      expect(find.text('P95 Latency'), findsOneWidget);
      expect(find.text('142'), findsOneWidget);
      expect(find.text('ms'), findsOneWidget);
      expect(find.text('↓ 14%'), findsOneWidget);
      expect(find.text('vs prev 24h'), findsOneWidget);
      expect(find.text('Live'), findsOneWidget);
      expect(find.byType(AppSparkline), findsOneWidget);

      await tester.tap(find.byType(AppMetricTile));
      await tester.pump();
      expect(tapped, isTrue);
    });

    testWidgets('renders skeleton loading state and suppresses tap', (
      tester,
    ) async {
      var tapped = false;
      await tester.pumpWidget(
        _wrap(
          AppMetricTile(
            label: 'Error rate',
            value: '0.12',
            unit: '%',
            loading: true,
            sparklineValues: const [0.2, 0.15, 0.12],
            onTap: () => tapped = true,
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(AppSkeleton), findsWidgets);
      expect(find.text('0.12'), findsNothing);
      await tester.tap(find.byType(AppMetricTile));
      await tester.pump();
      expect(tapped, isFalse);
    });
  });
}
