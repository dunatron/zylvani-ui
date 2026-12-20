import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';

import '../../theme/zylvani_tokens.dart';

/// Six-blade loader for AI surfaces. Static when motion is reduced.
class BladeLoader extends StatefulWidget {
  const BladeLoader({
    super.key,
    this.size = 28,
    this.semanticsLabel = 'Loading',
    this.semanticsIdentifier,
  });

  final double size;

  /// Spoken name, e.g. `Loading traces`.
  final String semanticsLabel;

  /// Container id flows wait on, e.g. `traces-loading`.
  final String? semanticsIdentifier;

  @override
  State<BladeLoader> createState() => _BladeLoaderState();
}

class _BladeLoaderState extends State<BladeLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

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
    final reduced = context.zylvaniMotion.shimmerPeriod == Duration.zero;
    if (reduced) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final motion = context.zylvaniMotion;
    final reduced = motion.shimmerPeriod == Duration.zero;
    final color = context.zylvaniColors.ai;
    return Semantics(
      container: true,
      role: SemanticsRole.loadingSpinner,
      identifier: widget.semanticsIdentifier,
      label: widget.semanticsLabel,
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return RepaintBoundary(
              child: CustomPaint(
                painter: _BladePainter(
                  color: color,
                  t: reduced ? 0 : _controller.value,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _BladePainter extends CustomPainter {
  _BladePainter({required this.color, required this.t});

  final Color color;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final length = size.shortestSide * 0.36;
    for (var i = 0; i < 6; i++) {
      final phase = (t + i / 6) % 1;
      final opacity = t == 0
          ? 1.0
          : 0.25 + 0.75 * (1 - (phase - 0.15).abs().clamp(0, 1));
      final paint = Paint()
        ..color = color.withValues(alpha: opacity.clamp(0.2, 1))
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(i * 3.14159265 / 3);
      canvas.drawLine(const Offset(0, 4), Offset(0, -length), paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _BladePainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.color != color;
}
