import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

/// Top-level showcase sections inside [ZylvaniDesignSystemPage].
enum ZylvaniShowcaseSection {
  overview('overview', 'Overview & Brand'),
  slivers('slivers', 'Sliver System'),
  layouts('layouts', 'Layouts & Overlays'),
  controls('controls', 'Controls & Data'),
  widgets('widgets', 'Widgets'),
  statesMotion('states-motion', 'States & Motion');

  const ZylvaniShowcaseSection(this.slug, this.label);

  final String slug;
  final String label;

  static ZylvaniShowcaseSection fromSlug(String? slug) {
    for (final s in values) {
      if (s.slug == slug) return s;
    }
    return ZylvaniShowcaseSection.overview;
  }
}

/// Live contrast check result for a foreground/background semantic pair.
@immutable
class ZylvaniContrastCheck {
  const ZylvaniContrastCheck({
    required this.label,
    required this.foreground,
    required this.background,
    required this.ratio,
    this.minimumAa = 4.5,
  });

  final String label;
  final Color foreground;
  final Color background;
  final double ratio;
  final double minimumAa;

  bool get passesAa => ratio >= minimumAa;
  bool get passesAaa => ratio >= 7.0;
}

/// WCAG 2.1 relative luminance and contrast ratio calculator.
abstract final class ZylvaniContrastCalculator {
  static double _linearize(double channel) {
    return channel <= 0.03928
        ? channel / 12.92
        : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
  }

  static double relativeLuminance(Color c) {
    final r = _linearize(c.r);
    final g = _linearize(c.g);
    final b = _linearize(c.b);
    return 0.2126 * r + 0.7152 * g + 0.0722 * b;
  }

  static double contrastRatio(Color a, Color b) {
    final l1 = relativeLuminance(a);
    final l2 = relativeLuminance(b);
    final lighter = math.max(l1, l2);
    final darker = math.min(l1, l2);
    return (lighter + 0.05) / (darker + 0.05);
  }

  static String hex(Color c) {
    final r = (c.r * 255).round().toRadixString(16).padLeft(2, '0');
    final g = (c.g * 255).round().toRadixString(16).padLeft(2, '0');
    final b = (c.b * 255).round().toRadixString(16).padLeft(2, '0');
    return '#${r.toUpperCase()}${g.toUpperCase()}${b.toUpperCase()}';
  }

  static List<ZylvaniContrastCheck> inspectTheme(ZylvaniThemeData theme) {
    final c = theme.colors;
    final pairs = <(String, Color, Color, double)>[
      ('text / bg', c.text, c.bg, 4.5),
      ('text / surface', c.text, c.surface, 4.5),
      ('textMuted / bg', c.textMuted, c.bg, 4.5),
      ('accentInk / accent', c.accentInk, c.accent, 4.5),
      ('accent / bg', c.accent, c.bg, 3.0),
      ('success / bg', c.success, c.bg, 3.0),
      ('warn / bg', c.warn, c.bg, 3.0),
      ('error / bg', c.error, c.bg, 3.0),
    ];

    return [
      for (final (label, fg, bg, minAa) in pairs)
        ZylvaniContrastCheck(
          label: label,
          foreground: fg,
          background: bg,
          ratio: contrastRatio(fg, bg),
          minimumAa: minAa,
        ),
    ];
  }
}

/// State controller for the live Zylvani Design System configurator.
class ZylvaniShowcaseController extends ChangeNotifier {
  ZylvaniShowcaseController({
    Brightness initialBrightness = Brightness.dark,
    ZylvaniThemeConfig initialConfig = const ZylvaniThemeConfig(),
    ZylvaniProduct? initialPreset = ZylvaniProduct.desk,
  }) : _brightness = initialBrightness,
       _config = initialPreset != null
           ? ZylvaniProductPresets.forProduct(initialPreset)
           : initialConfig,
       _activePreset = initialPreset;

  Brightness _brightness;
  ZylvaniThemeConfig _config;
  ZylvaniProduct? _activePreset;

  Brightness get brightness => _brightness;
  ZylvaniThemeConfig get config => _config;
  ZylvaniProduct? get activePreset => _activePreset;

  ZylvaniThemeData get themeData => _brightness == Brightness.dark
      ? ZylvaniThemeData.monoDark(config: _config)
      : ZylvaniThemeData.monoLight(config: _config);

  void setBrightness(Brightness next) {
    if (_brightness == next) return;
    _brightness = next;
    notifyListeners();
  }

  void toggleBrightness() {
    setBrightness(
      _brightness == Brightness.dark ? Brightness.light : Brightness.dark,
    );
  }

  void applyPreset(ZylvaniProduct product) {
    _activePreset = product;
    _config = ZylvaniProductPresets.forProduct(product);
    notifyListeners();
  }

  void updateConfig(ZylvaniThemeConfig next) {
    if (_config == next) return;
    _config = next;
    _activePreset = null;
    for (final p in ZylvaniProduct.values) {
      if (ZylvaniProductPresets.forProduct(p) == next) {
        _activePreset = p;
        break;
      }
    }
    notifyListeners();
  }

  void setDensity(ZylvaniDensity density) =>
      updateConfig(_config.copyWith(density: density));

  void setRadiusScale(ZylvaniRadiusScale radiusScale) =>
      updateConfig(_config.copyWith(radiusScale: radiusScale));

  void setAccent(ZylvaniAccent accent) =>
      updateConfig(_config.copyWith(accent: accent));

  void setSurfaceStyle(ZylvaniSurfaceStyle surfaceStyle) =>
      updateConfig(_config.copyWith(surfaceStyle: surfaceStyle));

  void setGutterScale(ZylvaniGutterScale gutterScale) =>
      updateConfig(_config.copyWith(gutterScale: gutterScale));

  String exportDartSnippet() {
    final mode = _brightness == Brightness.dark ? 'monoDark' : 'monoLight';
    return '''final theme = ZylvaniThemeData.$mode(
  config: const ZylvaniThemeConfig(
    density: ZylvaniDensity.${_config.density.name},
    radiusScale: ZylvaniRadiusScale.${_config.radiusScale.name},
    accent: ZylvaniAccent.${_config.accent.name},
    surfaceStyle: ZylvaniSurfaceStyle.${_config.surfaceStyle.name},
    gutterScale: ZylvaniGutterScale.${_config.gutterScale.name},
  ),
);''';
  }

  String exportJsonSnippet() {
    final map = <String, Object?>{
      'brightness': _brightness.name,
      if (_activePreset != null) 'preset': _activePreset!.name,
      'config': {
        'density': _config.density.name,
        'radiusScale': _config.radiusScale.name,
        'accent': _config.accent.name,
        'surfaceStyle': _config.surfaceStyle.name,
        'gutterScale': _config.gutterScale.name,
      },
    };
    return const JsonEncoder.withIndent('  ').convert(map);
  }
}
