import 'package:flutter/material.dart';

import '../../foundation/zylvani_layout_size.dart';

/// Size class of the pane a data-dense widget is laid out in.
ZylvaniLayoutSize paneSize(BoxConstraints c) =>
    ZylvaniLayoutSize.fromWidth(c.hasBoundedWidth ? c.maxWidth : 1280);

/// Diagonal hatch used for drop-off, slow spans, gaps and missed check-ins,
/// so meaning never depends on colour alone.
class HatchPainter extends CustomPainter {
  const HatchPainter({required this.color, this.gap = 6, this.stroke = 1.5});

  final Color color;
  final double gap;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = stroke;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    for (var x = -size.height; x < size.width; x += gap) {
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height, 0),
        paint,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(HatchPainter old) =>
      old.color != color || old.gap != gap || old.stroke != stroke;
}
