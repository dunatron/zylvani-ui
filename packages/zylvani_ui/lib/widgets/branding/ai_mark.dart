import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';

/// Vector sparkle mark for AI surfaces — not MaterialIcons (avoids web
/// tree-shake / missing-glyph blanks in release builds).
class AiMark extends StatelessWidget {
  const AiMark({super.key, this.size, this.color});

  /// Defaults to [IconThemeData.size] when present, otherwise 18.
  final double? size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final iconTheme = IconTheme.of(context);
    final resolvedSize = size ?? iconTheme.size ?? 18;
    return SizedBox(
      width: resolvedSize,
      height: resolvedSize,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _AiMarkPainter(
            color: color ?? iconTheme.color ?? colors.accent,
          ),
        ),
      ),
    );
  }
}

class _AiMarkPainter extends CustomPainter {
  const _AiMarkPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final s = size.shortestSide;
    canvas.drawPath(_sparkPath(Offset(s * 0.42, s * 0.48), s * 0.38), paint);
    canvas.drawPath(_sparkPath(Offset(s * 0.78, s * 0.28), s * 0.16), paint);
    canvas.drawPath(_sparkPath(Offset(s * 0.22, s * 0.72), s * 0.11), paint);
  }

  Path _sparkPath(Offset center, double radius) {
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final angle = (i * 45 - 90) * math.pi / 180;
      final r = i.isEven ? radius : radius * 0.38;
      final point = Offset(
        center.dx + r * math.cos(angle),
        center.dy + r * math.sin(angle),
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    return path;
  }

  @override
  bool shouldRepaint(covariant _AiMarkPainter oldDelegate) =>
      oldDelegate.color != color;
}
