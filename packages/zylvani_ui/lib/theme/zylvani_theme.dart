import 'package:flutter/material.dart';

import '../src/theme/zylvani_theme_config.dart';
import '../src/theme/zylvani_theme_data.dart';

export '../src/theme/zylvani_component_themes.dart';
export '../src/theme/zylvani_theme.dart';
export '../src/theme/zylvani_theme_config.dart';
export '../src/theme/zylvani_theme_data.dart';
export '../src/theme/zylvani_tokens.g.dart';

/// Convenience entry points for Mono Dark and Mono Light Material themes.
///
/// Prefer constructing [ZylvaniThemeData] (or [ZylvaniThemeData.preset]) and
/// wrapping your app with [ZylvaniTheme] + [ZylvaniThemeData.toMaterialTheme].
abstract final class ZylvaniMaterialTheme {
  static ThemeData dark({
    ZylvaniThemeConfig config = const ZylvaniThemeConfig(),
    bool useGoogleFonts = false,
  }) => ZylvaniThemeData.monoDark(
    config: config,
    useGoogleFonts: useGoogleFonts,
  ).toMaterialTheme();

  static ThemeData light({
    ZylvaniThemeConfig config = const ZylvaniThemeConfig(),
    bool useGoogleFonts = false,
  }) => ZylvaniThemeData.monoLight(
    config: config,
    useGoogleFonts: useGoogleFonts,
  ).toMaterialTheme();
}
