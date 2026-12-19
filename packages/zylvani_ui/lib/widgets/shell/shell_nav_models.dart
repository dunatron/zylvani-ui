import 'package:flutter/widgets.dart';

/// Presentational nav destination for shell chrome (rail, submenu, phone).
class ShellNavItem {
  const ShellNavItem({
    required this.id,
    required this.label,
    required this.icon,
    this.selected = false,
    this.badgeDot = false,
    this.count,
    this.enabled = true,
    this.disabledReason,
    this.semanticsIdentifier,
  });

  final String id;
  final String label;
  final IconData icon;
  final bool selected;
  final bool badgeDot;

  /// Optional trailing count (Issues inbox tabs, etc.). Hidden when null or zero.
  final int? count;
  final bool enabled;
  final String? disabledReason;

  /// Walk id override. Shell chrome derives from [id] when null.
  final String? semanticsIdentifier;
}

/// Grouped nav destinations under a section heading (submenu, More sheet).
class ShellNavSection {
  const ShellNavSection({
    required this.heading,
    required this.items,
  });

  final String heading;
  final List<ShellNavItem> items;
}
