import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/zylvani_tokens.dart';
import '../../theme/tokens/measure.dart';

/// Chart cold-load: grid lines and axis ticks only — no series line.
///
/// Colours come from [ChartPalette.grid] / [ChartPalette.axis].
class PageSkeletonChart extends StatelessWidget {
  const PageSkeletonChart({
    super.key,
    this.height = ZylvaniMeasure.rail,
    this.horizontalLines = 5,
    this.tickCount = 5,
  });

  /// Plot height. Defaults to [ZylvaniMeasure.rail] (80), matching mock-23.
  final double height;

  /// Horizontal grid lines across the plot (including top and bottom).
  final int horizontalLines;

  /// Axis tick marks under the plot.
  final int tickCount;

  @override
  Widget build(BuildContext context) {
    final chart = context.chartPalette;
    final spacing = context.zylvaniSpacing;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: height,
          width: double.infinity,
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _ChartGridPainter(
                color: chart.grid,
                lineCount: horizontalLines,
              ),
            ),
          ),
        ),
        SizedBox(height: spacing.s1 + spacing.s0_5),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var i = 0; i < tickCount; i++)
              Container(
                width: spacing.s1,
                height: spacing.s2,
                color: chart.axis,
              ),
          ],
        ),
      ],
    );
  }
}

class _ChartGridPainter extends CustomPainter {
  _ChartGridPainter({required this.color, required this.lineCount});

  final Color color;
  final int lineCount;

  @override
  void paint(Canvas canvas, Size size) {
    if (lineCount <= 0 || size.height <= 0) return;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    final last = lineCount - 1;
    for (var i = 0; i < lineCount; i++) {
      final y = last == 0 ? 0.0 : size.height * (i / last);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ChartGridPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.lineCount != lineCount;
}
