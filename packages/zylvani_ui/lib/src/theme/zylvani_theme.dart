import 'package:flutter/material.dart';

import '../../foundation/zylvani_reduce_motion.dart';
import 'zylvani_theme_data.dart';

/// Provides [ZylvaniThemeData] to a widget subtree and preserves it across
/// route boundaries (dialogs, drawers, sheets, popovers) via [InheritedTheme].
class ZylvaniTheme extends InheritedTheme {
  const ZylvaniTheme({super.key, required this.data, required super.child});

  final ZylvaniThemeData data;

  /// Returns the nearest [ZylvaniThemeData], falling back to the Material
  /// [ThemeData.extension] or default Mono theme matching current brightness.
  static ZylvaniThemeData of(BuildContext context) {
    final inherited = context
        .dependOnInheritedWidgetOfExactType<ZylvaniTheme>();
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
    final inherited = context
        .dependOnInheritedWidgetOfExactType<ZylvaniTheme>();
    if (inherited != null) return inherited.data;
    return Theme.of(context).extension<ZylvaniThemeData>();
  }

  @override
  bool updateShouldNotify(ZylvaniTheme oldWidget) => data != oldWidget.data;

  @override
  Widget wrap(BuildContext context, Widget child) =>
      ZylvaniTheme(data: data, child: child);
}

/// Interpolates between two [ZylvaniThemeData] instances via
/// [ZylvaniThemeData.lerp].
class ZylvaniThemeDataTween extends Tween<ZylvaniThemeData> {
  ZylvaniThemeDataTween({super.begin, super.end});

  @override
  ZylvaniThemeData lerp(double t) => begin!.lerp(end, t);
}

/// Implicitly animates changes to [ZylvaniThemeData] (Mono Dark <-> Light,
/// product presets, accent, density, radius scale) using
/// [ZylvaniThemeData.lerp], respecting reduced motion.
class AnimatedZylvaniTheme extends ImplicitlyAnimatedWidget {
  const AnimatedZylvaniTheme({
    super.key,
    required this.data,
    required this.child,
    super.curve = const Cubic(0.05, 0.7, 0.1, 1),
    super.duration = const Duration(milliseconds: 240),
    super.onEnd,
  });

  final ZylvaniThemeData data;
  final Widget child;

  @override
  AnimatedWidgetBaseState<AnimatedZylvaniTheme> createState() =>
      _AnimatedZylvaniThemeState();
}

class _AnimatedZylvaniThemeState
    extends AnimatedWidgetBaseState<AnimatedZylvaniTheme> {
  ZylvaniThemeDataTween? _data;

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _data =
        visitor(
              _data,
              widget.data,
              (dynamic value) =>
                  ZylvaniThemeDataTween(begin: value as ZylvaniThemeData),
            )
            as ZylvaniThemeDataTween?;
  }

  @override
  Widget build(BuildContext context) {
    final current = _data?.evaluate(animation) ?? widget.data;
    return Theme(
      data: current.toMaterialTheme(),
      child: ZylvaniTheme(data: current, child: widget.child),
    );
  }
}

/// Applies a local transformation to the ambient [ZylvaniThemeData] for one
/// subtree while keeping Material [Theme] extensions synchronized.
///
/// Smoothly animates theme transitions by default via [AnimatedZylvaniTheme]
/// and collapses to [Duration.zero] when reduced motion is active.
class ZylvaniThemeOverride extends StatelessWidget {
  const ZylvaniThemeOverride({
    super.key,
    required this.apply,
    required this.child,
    this.animate = true,
    this.duration,
    this.curve = const Cubic(0.05, 0.7, 0.1, 1),
  });

  final ZylvaniThemeData Function(ZylvaniThemeData current) apply;
  final Widget child;
  final bool animate;
  final Duration? duration;
  final Curve curve;

  @override
  Widget build(BuildContext context) {
    final next = apply(ZylvaniTheme.of(context));
    final reducedMotion = zylvaniReduceMotionOf(context);
    if (!animate || reducedMotion) {
      return Theme(
        data: next.toMaterialTheme(),
        child: ZylvaniTheme(data: next, child: child),
      );
    }
    return AnimatedZylvaniTheme(
      data: next,
      duration: duration ?? next.motion.moderate,
      curve: curve,
      child: child,
    );
  }
}

/// Convenience accessors for [ZylvaniTheme.of] and reduced-motion durations.
extension ZylvaniThemeContext on BuildContext {
  ZylvaniThemeData get zylvaniTheme => ZylvaniTheme.of(this);

  /// Returns [Duration.zero] when the platform requests reduced motion.
  Duration zylvaniDuration(Duration normal) =>
      zylvaniReduceMotionOf(this) ? Duration.zero : normal;
}
