import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Typography scale built from Inter + JetBrains Mono.
abstract final class ZylvaniTypeTokens {
  static TextStyle inter({
    required double size,
    FontWeight weight = FontWeight.w400,
    double? height,
    Color? color,
    double? letterSpacing,
  }) => GoogleFonts.inter(
    fontSize: size,
    fontWeight: weight,
    height: height,
    color: color,
    letterSpacing: letterSpacing,
  );

  static TextStyle mono({
    required double size,
    FontWeight weight = FontWeight.w400,
    double? height,
    Color? color,
  }) => GoogleFonts.jetBrainsMono(
    fontSize: size,
    fontWeight: weight,
    height: height,
    color: color,
  );

  // Scale
  static TextStyle labelSm([Color? color]) => inter(
    size: 12,
    weight: FontWeight.w500,
    height: 1.33,
    color: color,
    letterSpacing: 0.01,
  );

  static TextStyle body([Color? color]) => inter(
    size: 14,
    weight: FontWeight.w400,
    height: 1.43,
    color: color,
  );

  static TextStyle bodyStrong([Color? color]) => inter(
    size: 14,
    weight: FontWeight.w500,
    height: 1.43,
    color: color,
  );

  static TextStyle title([Color? color]) => inter(
    size: 16,
    weight: FontWeight.w600,
    height: 1.375,
    color: color,
  );

  static TextStyle heading([Color? color]) => inter(
    size: 20,
    weight: FontWeight.w600,
    height: 1.3,
    color: color,
  );

  static TextStyle display([Color? color]) => inter(
    size: 24,
    weight: FontWeight.w600,
    height: 1.25,
    color: color,
  );

  static TextStyle monoSm([Color? color]) => mono(
    size: 12,
    height: 1.5,
    color: color,
  );

  static TextStyle monoBody([Color? color]) => mono(
    size: 13,
    height: 1.5,
    color: color,
  );
}
