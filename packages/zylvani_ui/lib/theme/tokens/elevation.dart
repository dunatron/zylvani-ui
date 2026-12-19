import 'package:flutter/material.dart';

/// Prefer 1px borders; soft shadows only for floating surfaces.
abstract final class ZylvaniElevationTokens {
  static const List<BoxShadow> none = [];

  static const List<BoxShadow> menu = [
    BoxShadow(
      color: Color(0x40000000),
      blurRadius: 12,
      offset: Offset(0, 4),
    ),
  ];

  static const List<BoxShadow> menuLight = [
    BoxShadow(
      color: Color(0x1A000000),
      blurRadius: 12,
      offset: Offset(0, 4),
    ),
  ];

  static List<BoxShadow> forBrightness(Brightness brightness) =>
      brightness == Brightness.dark ? menu : menuLight;

  /// Modal / overlay scrim — equal perceived weight in light and dark.
  static Color scrim(Brightness brightness) => brightness == Brightness.dark
      ? const Color(0xCC000000)
      : const Color(0x4D0A0A0A);

  /// Inner-edge glide clip fade (`shadow/clip`) — never a fade to canvas.
  static Color clipShadow(Brightness brightness) => brightness == Brightness.dark
      ? const Color(0xE6000000)
      : const Color(0x240A0A0A);
}
