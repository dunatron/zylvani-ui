import 'package:flutter/material.dart';

import 'severity_colors.dart';

/// Issue status and health colour sets. Values match [StatusTones].
abstract final class ZylvaniStatusColorTokens {
  static const SeverityColorSet darkOpen = SeverityColorSet(
    bg: Color(0xFF0A1A33),
    fg: Color(0xFF4D9BFF),
    border: Color(0xFF0B3A7A),
  );
  static const SeverityColorSet darkRegressed = SeverityColorSet(
    bg: Color(0xFF2A0F11),
    fg: Color(0xFFFF7B7E),
    border: Color(0xFF5C1518),
  );
  static const SeverityColorSet darkResolved = SeverityColorSet(
    bg: Color(0xFF061F14),
    fg: Color(0xFF3DD68C),
    border: Color(0xFF0B3B25),
  );
  static const SeverityColorSet darkIgnored = SeverityColorSet(
    bg: Color(0xFF1C1C1C),
    fg: Color(0xFFA3A3A3),
    border: Color(0xFF262626),
  );
  static const SeverityColorSet darkHealthy = SeverityColorSet(
    bg: Color(0xFF061F14),
    fg: Color(0xFF3DD68C),
    border: Color(0xFF0B3B25),
  );
  static const SeverityColorSet darkDegraded = SeverityColorSet(
    bg: Color(0xFF241703),
    fg: Color(0xFFF7B541),
    border: Color(0xFF4A2C00),
  );
  static const SeverityColorSet darkDown = SeverityColorSet(
    bg: Color(0xFF2A0F11),
    fg: Color(0xFFFF7B7E),
    border: Color(0xFF5C1518),
  );
  static const SeverityColorSet darkUnknown = SeverityColorSet(
    bg: Color(0xFF1C1C1C),
    fg: Color(0xFFA3A3A3),
    border: Color(0xFF262626),
  );
  static const SeverityColorSet darkProcessing = SeverityColorSet(
    bg: Color(0xFF0A1A33),
    fg: Color(0xFF4D9BFF),
    border: Color(0xFF0B3A7A),
  );

  static const SeverityColorSet lightOpen = SeverityColorSet(
    bg: Color(0xFFEFF6FF),
    fg: Color(0xFF0062D6),
    border: Color(0xFFBCD7FF),
  );
  static const SeverityColorSet lightRegressed = SeverityColorSet(
    bg: Color(0xFFFFF2F2),
    fg: Color(0xFFC42B30),
    border: Color(0xFFFFC9CA),
  );
  static const SeverityColorSet lightResolved = SeverityColorSet(
    bg: Color(0xFFEDFCF4),
    fg: Color(0xFF157A4A),
    border: Color(0xFFA6ECC8),
  );
  static const SeverityColorSet lightIgnored = SeverityColorSet(
    bg: Color(0xFFF4F4F4),
    fg: Color(0xFF525252),
    border: Color(0xFFE5E5E5),
  );
  static const SeverityColorSet lightHealthy = SeverityColorSet(
    bg: Color(0xFFEDFCF4),
    fg: Color(0xFF157A4A),
    border: Color(0xFFA6ECC8),
  );
  static const SeverityColorSet lightDegraded = SeverityColorSet(
    bg: Color(0xFFFFF8EB),
    fg: Color(0xFF9A5B00),
    border: Color(0xFFFFDD99),
  );
  static const SeverityColorSet lightDown = SeverityColorSet(
    bg: Color(0xFFFFF2F2),
    fg: Color(0xFFC42B30),
    border: Color(0xFFFFC9CA),
  );
  static const SeverityColorSet lightUnknown = SeverityColorSet(
    bg: Color(0xFFF4F4F4),
    fg: Color(0xFF525252),
    border: Color(0xFFE5E5E5),
  );
  static const SeverityColorSet lightProcessing = SeverityColorSet(
    bg: Color(0xFFEFF6FF),
    fg: Color(0xFF0062D6),
    border: Color(0xFFBCD7FF),
  );
}
