import 'package:flutter/material.dart';

import '../../src/theme/zylvani_theme.dart';
import '../../theme/zylvani_tokens.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// Smooth Warm Obsidian pulsing loading placeholder supporting line, box, and
/// circle shapes while respecting `zylvaniReduceMotionOf`.
class AppSkeleton extends StatefulWidget {
  const AppSkeleton.line({
    super.key,
    this.width = double.infinity,
    this.height = 14,
  }) : _isCircle = false,
       borderRadius = null;

  const AppSkeleton.box({
    super.key,
    this.width = double.infinity,
    required this.height,
    this.borderRadius,
  }) : _isCircle = false;

  const AppSkeleton.circle({super.key, required double size})
    : width = size,
      height = size,
      _isCircle = true,
      borderRadius = null;

  final double width;
  final double height;
  final double? borderRadius;
  final bool _isCircle;

  @override
  State<AppSkeleton> createState() => _AppSkeletonState();
}

class _AppSkeletonState extends State<AppSkeleton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: ZylvaniMotion.standardMotion.shimmerPeriod,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final period = context.tMotion.shimmerPeriod;
    if (period == Duration.zero) {
      _controller.stop();
    } else {
      _controller.duration = period;
      if (!_controller.isAnimating) _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final isDark = theme.brightness == Brightness.dark;
    final reducedMotion = zylvaniReduceMotionOf(context);

    final base = Color.alphaBlend(
      colors.text.withValues(alpha: isDark ? 0.06 : 0.05),
      colors.surface,
    );
    final highlight = Color.alphaBlend(
      colors.text.withValues(alpha: isDark ? 0.13 : 0.10),
      colors.surface,
    );

    final radius = widget._isCircle
        ? null
        : BorderRadius.circular(widget.borderRadius ?? theme.radii.sm);

    if (reducedMotion) {
      return Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: base,
          shape: widget._isCircle ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: radius,
        ),
      );
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final color = Color.lerp(base, highlight, _controller.value)!;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: color,
            shape: widget._isCircle ? BoxShape.circle : BoxShape.rectangle,
            borderRadius: radius,
          ),
        );
      },
    );
  }
}
