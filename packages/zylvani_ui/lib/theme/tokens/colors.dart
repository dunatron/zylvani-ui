import 'package:flutter/material.dart';

/// Brand constants that predate the v2 semantic theme.
///
/// Widgets read [ZylvaniColors]. These values stay for the custom-seed default
/// and tests. Semantic danger, warning, and success live on [ZylvaniColors].
abstract final class ZylvaniColorTokens {
  static const Color accent = Color(0xFF0070F3);
  static const Color successDark = Color(0xFF3DD68C);
  static const Color warningDark = Color(0xFFF5A623);
}
