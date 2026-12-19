import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

void main() {
  group('ZylvaniThemeData & ZylvaniThemeConfig', () {
    test('monoDark and monoLight expose distinct Mono semantic tokens', () {
      final dark = ZylvaniThemeData.monoDark();
      final light = ZylvaniThemeData.monoLight();

      expect(dark.isDark, isTrue);
      expect(light.isDark, isFalse);
      expect(dark.colors.bg, const Color(0xFF0A0A0A));
      expect(dark.colors.surface, const Color(0xFF121212));
      expect(dark.colors.raised, const Color(0xFF181818));
      expect(light.colors.bg, const Color(0xFFFCFCFC));
      expect(light.colors.surface, const Color(0xFFFFFFFF));
    });

    test('all four product presets resolve cleanly in dark and light', () {
      for (final product in ZylvaniProduct.values) {
        for (final brightness in Brightness.values) {
          final theme = ZylvaniThemeData.preset(
            product,
            brightness: brightness,
          );
          expect(theme.brightness, brightness);
          expect(theme.config, ZylvaniProductPresets.forProduct(product));
          final material = theme.toMaterialTheme();
          expect(material.brightness, brightness);
          expect(material.extension<ZylvaniThemeData>(), same(theme));
        }
      }
    });

    test('all approved accents pass WCAG AA contrast in both modes', () {
      for (final accent in ZylvaniAccent.values) {
        for (final brightness in Brightness.values) {
          final theme = brightness == Brightness.dark
              ? ZylvaniThemeData.monoDark(
                  config: ZylvaniThemeConfig(accent: accent),
                )
              : ZylvaniThemeData.monoLight(
                  config: ZylvaniThemeConfig(accent: accent),
                );
          expect(
            contrastRatio(theme.colors.accentInk, theme.colors.accent),
            greaterThanOrEqualTo(4.5),
            reason: '$accent ($brightness) accentInk on accent',
          );
          expect(
            contrastRatio(theme.colors.accent, theme.colors.bg),
            greaterThanOrEqualTo(4.5),
            reason: '$accent ($brightness) accent on bg',
          );
        }
      }
    });

    test('config density and radiusScale propagate to component specs', () {
      final compact = ZylvaniThemeData.monoDark(
        config: const ZylvaniThemeConfig(
          density: ZylvaniDensity.compact,
          radiusScale: ZylvaniRadiusScale.sharp,
          surfaceStyle: ZylvaniSurfaceStyle.flat,
          gutterScale: ZylvaniGutterScale.compact,
        ),
      );
      final comfortable = ZylvaniThemeData.monoDark(
        config: const ZylvaniThemeConfig(
          density: ZylvaniDensity.comfortable,
          radiusScale: ZylvaniRadiusScale.rounded,
          surfaceStyle: ZylvaniSurfaceStyle.elevated,
          gutterScale: ZylvaniGutterScale.wide,
        ),
      );

      expect(compact.button.heightMd, lessThan(comfortable.button.heightMd));
      expect(compact.button.radius, lessThan(comfortable.button.radius));
      expect(compact.card.radius, lessThan(comfortable.card.radius));
      expect(compact.card.borderWidth, 0.0);
      expect(comfortable.card.elevation, greaterThan(0.0));
      expect(compact.table.rowHeight, lessThan(comfortable.table.rowHeight));
      expect(
        compact.sliver.headerHeight,
        lessThan(comfortable.sliver.headerHeight),
      );
    });

    test('copyWith and lerp work cleanly across modes', () {
      final dark = ZylvaniThemeData.monoDark();
      final light = ZylvaniThemeData.monoLight();

      final mid = dark.lerp(light, 0.5);
      expect(mid.colors.bg, Color.lerp(dark.colors.bg, light.colors.bg, 0.5));

      final tweaked = dark.copyWith(
        card: dark.card.copyWith(padding: 32.0),
      );
      expect(tweaked.card.padding, 32.0);
      expect(tweaked.button.radius, dark.button.radius);
    });

    test('button theme resolves WidgetState combinations', () {
      final theme = ZylvaniThemeData.monoDark();
      final idle = theme.button.resolve({});
      final hovered = theme.button.resolve({WidgetState.hovered});
      final disabled = theme.button.resolve({WidgetState.disabled});
      final focused = theme.button.resolve({WidgetState.focused});

      expect(idle.background, theme.colors.accent);
      expect(hovered.background, theme.colors.accentHover);
      expect(disabled.background, theme.colors.muted);
      expect(focused.border, theme.colors.focusRing);
    });

    testWidgets('ZylvaniTheme and ZylvaniThemeOverride sync with Theme.of', (
      tester,
    ) async {
      final rootTheme = ZylvaniThemeData.preset(ZylvaniProduct.desk);
      ZylvaniThemeData? outerRead;
      ZylvaniThemeData? innerRead;

      await tester.pumpWidget(
        MaterialApp(
          theme: rootTheme.toMaterialTheme(),
          builder: (context, child) =>
              ZylvaniTheme(data: rootTheme, child: child!),
          home: Builder(
            builder: (context) {
              outerRead = context.zylvaniTheme;
              return ZylvaniThemeOverride(
                apply: (t) => t.copyWith(
                  card: t.card.copyWith(padding: 40),
                ),
                child: Builder(
                  builder: (innerContext) {
                    innerRead = ZylvaniTheme.of(innerContext);
                    return const SizedBox.shrink();
                  },
                ),
              );
            },
          ),
        ),
      );

      expect(outerRead?.card.padding, rootTheme.card.padding);
      expect(innerRead?.card.padding, 40.0);
    });
  });
}
