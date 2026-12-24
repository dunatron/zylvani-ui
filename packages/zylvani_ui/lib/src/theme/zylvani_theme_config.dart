import 'package:flutter/material.dart';

import '../../theme/zylvani_tokens.dart' show ZylvaniDensity;
import 'zylvani_tokens.g.dart';

export '../../theme/zylvani_tokens.dart' show ZylvaniDensity;

/// Corner radius scale knob for [ZylvaniThemeConfig].
///
/// Button shape is a deliberate per-product preset choice, not an
/// inconsistency between products:
///
/// * [ZylvaniRadiusScale.sharp] gives buttons slightly rounded 8px corners
///   (ZylvaniPrimitiveRadius.sm). It is the preset for technical
///   control-plane surfaces such as Zylvani Build, where dense toolbars and
///   compact rows read better with squared-off controls.
/// * [ZylvaniRadiusScale.standard] and [ZylvaniRadiusScale.rounded] keep the
///   token default full-pill buttons (999px,
///   ZylvaniComponentTokens.buttonRadius). Pill buttons are the preset for
///   operational and marketing surfaces such as Zylvani Desk.
///
/// See [ZylvaniProductPresets] for the curated per-product values.
enum ZylvaniRadiusScale {
  sharp,
  standard,
  rounded;

  double get factor => switch (this) {
    ZylvaniRadiusScale.sharp => 0.5,
    ZylvaniRadiusScale.standard => 1.0,
    ZylvaniRadiusScale.rounded => 1.35,
  };
}

/// Approved accent slots that pass WCAG AA (>= 4.5:1) in both Obsidian Dark
/// and Precision Light modes.
enum ZylvaniAccent {
  /// Default Zylvani Monochrome Obsidian accent (stark white in dark mode,
  /// pure obsidian ink in light mode).
  monochrome,

  /// Cool brushed titanium silver-slate accent for analytical surfaces.
  titanium,

  /// Optional high-contrast cobalt accent for products needing a chromatic key.
  cobalt;

  ({Color accent, Color hover, Color ink}) resolve(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    return switch (this) {
      ZylvaniAccent.monochrome => dark
          ? (
              accent: ZylvaniSemanticColors.monoDark.accent,
              hover: ZylvaniSemanticColors.monoDark.accentHover,
              ink: ZylvaniSemanticColors.monoDark.accentInk,
            )
          : (
              accent: ZylvaniSemanticColors.monoLight.accent,
              hover: ZylvaniSemanticColors.monoLight.accentHover,
              ink: ZylvaniSemanticColors.monoLight.accentInk,
            ),
      ZylvaniAccent.titanium => dark
          ? (
              accent: ZylvaniPrimitiveColors.titanium300,
              hover: ZylvaniPrimitiveColors.titanium200,
              ink: ZylvaniPrimitiveColors.neutral1000,
            )
          : (
              accent: ZylvaniPrimitiveColors.titanium600,
              hover: ZylvaniPrimitiveColors.titanium700,
              ink: ZylvaniPrimitiveColors.neutral0,
            ),
      ZylvaniAccent.cobalt => dark
          ? (
              accent: ZylvaniPrimitiveColors.cobalt400,
              hover: ZylvaniPrimitiveColors.cobalt300,
              ink: ZylvaniPrimitiveColors.neutral1000,
            )
          : (
              accent: ZylvaniPrimitiveColors.cobalt600,
              hover: ZylvaniPrimitiveColors.cobalt700,
              ink: ZylvaniPrimitiveColors.neutral0,
            ),
    };
  }
}

/// Surface treatment within Obsidian neutrals.
enum ZylvaniSurfaceStyle {
  flat,
  elevated,
  bordered;
}

/// Page gutter width knob.
enum ZylvaniGutterScale {
  compact,
  standard,
  wide;

  double get value => switch (this) {
    ZylvaniGutterScale.compact => ZylvaniLayoutTokens.gutterCompact,
    ZylvaniGutterScale.standard => ZylvaniLayoutTokens.gutterStandard,
    ZylvaniGutterScale.wide => ZylvaniLayoutTokens.gutterWide,
  };
}

/// Zylvani products with curated [ZylvaniProductPresets].
enum ZylvaniProduct { desk, build, media, vault }

/// Constrained product-level theme configuration.
///
/// Text, border, and status colors stay locked to Monochrome Obsidian Dark and
/// Precision Light to protect brand cohesion across all Zylvani products.
@immutable
class ZylvaniThemeConfig {
  const ZylvaniThemeConfig({
    this.density = ZylvaniDensity.standard,
    this.radiusScale = ZylvaniRadiusScale.standard,
    this.accent = ZylvaniAccent.monochrome,
    this.surfaceStyle = ZylvaniSurfaceStyle.bordered,
    this.gutterScale = ZylvaniGutterScale.standard,
  });

  final ZylvaniDensity density;
  final ZylvaniRadiusScale radiusScale;
  final ZylvaniAccent accent;
  final ZylvaniSurfaceStyle surfaceStyle;
  final ZylvaniGutterScale gutterScale;

  ZylvaniThemeConfig copyWith({
    ZylvaniDensity? density,
    ZylvaniRadiusScale? radiusScale,
    ZylvaniAccent? accent,
    ZylvaniSurfaceStyle? surfaceStyle,
    ZylvaniGutterScale? gutterScale,
  }) => ZylvaniThemeConfig(
    density: density ?? this.density,
    radiusScale: radiusScale ?? this.radiusScale,
    accent: accent ?? this.accent,
    surfaceStyle: surfaceStyle ?? this.surfaceStyle,
    gutterScale: gutterScale ?? this.gutterScale,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ZylvaniThemeConfig &&
          density == other.density &&
          radiusScale == other.radiusScale &&
          accent == other.accent &&
          surfaceStyle == other.surfaceStyle &&
          gutterScale == other.gutterScale;

  @override
  int get hashCode =>
      Object.hash(density, radiusScale, accent, surfaceStyle, gutterScale);
}

/// Named product presets built on top of [ZylvaniThemeConfig].
///
/// Each preset intentionally picks its own button shape through
/// [ZylvaniThemeConfig.radiusScale]: [build] uses [ZylvaniRadiusScale.sharp]
/// (8px button corners) for its technical control-plane UI, while [desk],
/// [vault] and [media] keep pill buttons (999px), matching the Desk and
/// marketing surfaces. See [ZylvaniRadiusScale] for the rationale.
abstract final class ZylvaniProductPresets {
  /// Zylvani Desk: balanced operational workspace.
  static const ZylvaniThemeConfig desk = ZylvaniThemeConfig(
    density: ZylvaniDensity.standard,
    radiusScale: ZylvaniRadiusScale.standard,
    accent: ZylvaniAccent.monochrome,
    surfaceStyle: ZylvaniSurfaceStyle.bordered,
    gutterScale: ZylvaniGutterScale.standard,
  );

  /// Zylvani Build: dense aerospace-grade engineering control plane.
  static const ZylvaniThemeConfig build = ZylvaniThemeConfig(
    density: ZylvaniDensity.compact,
    radiusScale: ZylvaniRadiusScale.sharp,
    accent: ZylvaniAccent.monochrome,
    surfaceStyle: ZylvaniSurfaceStyle.flat,
    gutterScale: ZylvaniGutterScale.compact,
  );

  /// Zylvani Media: airy, tactile media workspace.
  static const ZylvaniThemeConfig media = ZylvaniThemeConfig(
    density: ZylvaniDensity.comfortable,
    radiusScale: ZylvaniRadiusScale.rounded,
    accent: ZylvaniAccent.monochrome,
    surfaceStyle: ZylvaniSurfaceStyle.elevated,
    gutterScale: ZylvaniGutterScale.wide,
  );

  /// Zylvani Vault: crisp, high-precision secrets manager.
  static const ZylvaniThemeConfig vault = ZylvaniThemeConfig(
    density: ZylvaniDensity.compact,
    radiusScale: ZylvaniRadiusScale.standard,
    accent: ZylvaniAccent.monochrome,
    surfaceStyle: ZylvaniSurfaceStyle.bordered,
    gutterScale: ZylvaniGutterScale.standard,
  );

  static ZylvaniThemeConfig forProduct(ZylvaniProduct product) =>
      switch (product) {
        ZylvaniProduct.desk => desk,
        ZylvaniProduct.build => build,
        ZylvaniProduct.media => media,
        ZylvaniProduct.vault => vault,
      };
}
