import 'package:flutter/material.dart';

/// Per-severity colour triple: background, foreground, border.
class SeverityColorSet {
  const SeverityColorSet({
    required this.bg,
    required this.fg,
    required this.border,
  });

  final Color bg;
  final Color fg;
  final Color border;

  static SeverityColorSet lerp(
    SeverityColorSet a,
    SeverityColorSet b,
    double t,
  ) {
    return SeverityColorSet(
      bg: Color.lerp(a.bg, b.bg, t)!,
      fg: Color.lerp(a.fg, b.fg, t)!,
      border: Color.lerp(a.border, b.border, t)!,
    );
  }
}

/// UI severity palette. Values match [SeverityTones].
abstract final class ZylvaniSeverityColorTokens {
  static const SeverityColorSet darkTrace = SeverityColorSet(
    bg: Color(0xFF111111),
    fg: Color(0xFF8A8A8A),
    border: Color(0xFF262626),
  );
  static const SeverityColorSet darkDebug = SeverityColorSet(
    bg: Color(0xFF1C1C1C),
    fg: Color(0xFFA3A3A3),
    border: Color(0xFF404040),
  );
  static const SeverityColorSet darkInfo = SeverityColorSet(
    bg: Color(0xFF0A1A33),
    fg: Color(0xFF4D9BFF),
    border: Color(0xFF0B3A7A),
  );
  static const SeverityColorSet darkWarning = SeverityColorSet(
    bg: Color(0xFF241703),
    fg: Color(0xFFF7B541),
    border: Color(0xFF4A2C00),
  );
  static const SeverityColorSet darkError = SeverityColorSet(
    bg: Color(0xFF2A0F11),
    fg: Color(0xFFFF7B7E),
    border: Color(0xFF5C1518),
  );
  static const SeverityColorSet darkFatal = SeverityColorSet(
    bg: Color(0xFFC0267A),
    fg: Color(0xFFFFFFFF),
    border: Color(0xFFDB3E95),
  );

  static const SeverityColorSet lightTrace = SeverityColorSet(
    bg: Color(0xFFF4F4F4),
    fg: Color(0xFF6B6B6B),
    border: Color(0xFFE5E5E5),
  );
  static const SeverityColorSet lightDebug = SeverityColorSet(
    bg: Color(0xFFEDEDED),
    fg: Color(0xFF525252),
    border: Color(0xFFD4D4D4),
  );
  static const SeverityColorSet lightInfo = SeverityColorSet(
    bg: Color(0xFFEFF6FF),
    fg: Color(0xFF0062D6),
    border: Color(0xFFBCD7FF),
  );
  static const SeverityColorSet lightWarning = SeverityColorSet(
    bg: Color(0xFFFFF8EB),
    fg: Color(0xFF9A5B00),
    border: Color(0xFFFFDD99),
  );
  static const SeverityColorSet lightError = SeverityColorSet(
    bg: Color(0xFFFFF2F2),
    fg: Color(0xFFC42B30),
    border: Color(0xFFFFC9CA),
  );
  static const SeverityColorSet lightFatal = SeverityColorSet(
    bg: Color(0xFFC0267A),
    fg: Color(0xFFFFFFFF),
    border: Color(0xFFC0267A),
  );
}
