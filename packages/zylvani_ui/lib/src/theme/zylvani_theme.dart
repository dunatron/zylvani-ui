import 'package:flutter/material.dart';

import 'zylvani_theme_data.dart';

/// Provides [ZylvaniThemeData] to a widget subtree and preserves it across
/// route boundaries (dialogs, drawers, sheets, popovers) via [InheritedTheme].
class ZylvaniTheme extends InheritedTheme {
  const ZylvaniTheme({
    super.key,
    required this.data,
    required super.child,
  });

  final ZylvaniThemeData data;

  /// Returns the nearest [ZylvaniThemeData], falling back to the Material
  /// [ThemeData.extension] or default Mono theme matching current brightness.
  static ZylvaniThemeData of(BuildContext context) {
    final inherited =
        context.dependOnInheritedWidgetOfExactType<ZylvaniTheme>();
    if (inherited != null) return inherited.data;

    final theme = Theme.of(context);
    final ext = theme.extension<ZylvaniThemeData>();
    if (ext != null) return ext;

    return theme.brightness == Brightness.dark
        ? ZylvaniThemeData.monoDark()
        : ZylvaniThemeData.monoLight();
  }

  /// Returns the nearest [ZylvaniThemeData] if one is mounted, or null.
  static ZylvaniThemeData? maybeOf(BuildContext context) {
    final inherited =
        context.dependOnInheritedWidgetOfExactType<ZylvaniTheme>();
    if (inherited != null) return inherited.data;
    return Theme.of(context).extension<ZylvaniThemeData>();
  }

  @override
  bool updateShouldNotify(ZylvaniTheme oldWidget) => data != oldWidget.data;

  @override
  Widget wrap(BuildContext context, Widget child) =>
      ZylvaniTheme(data: data, child: child);
}

/// Applies a local transformation to the ambient [ZylvaniThemeData] for one
/// subtree while keeping Material [Theme] extensions synchronized.
class ZylvaniThemeOverride extends StatelessWidget {
  const ZylvaniThemeOverride({
    super.key,
    required this.apply,
    required this.child,
  });

  final ZylvaniThemeData Function(ZylvaniThemeData current) apply;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final next = apply(ZylvaniTheme.of(context));
    return Theme(
      data: next.toMaterialTheme(),
      child: ZylvaniTheme(data: next, child: child),
    );
  }
}

/// Convenience accessor for [ZylvaniTheme.of].
extension ZylvaniThemeContext on BuildContext {
  ZylvaniThemeData get zylvaniTheme => ZylvaniTheme.of(this);
}
