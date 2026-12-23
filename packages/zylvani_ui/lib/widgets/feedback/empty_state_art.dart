import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';

/// Halo, tilted cards, and a glyph badge for an empty list or a missing page.
class EmptyStateArt extends StatelessWidget {
  const EmptyStateArt({super.key, this.replay = false});

  /// Faint blades behind the cards, for an empty replay library.
  final bool replay;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    return SizedBox(
      width: 120,
      height: 96,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _EmptyArtPainter(
            surface: colors.bgSurface,
            border: colors.borderStrong,
            accent: colors.accent,
            muted: colors.bgMuted,
            replay: replay,
          ),
        ),
      ),
    );
  }
}

class _EmptyArtPainter extends CustomPainter {
  _EmptyArtPainter({
    required this.surface,
    required this.border,
    required this.accent,
    required this.muted,
    required this.replay,
  });

  final Color surface;
  final Color border;
  final Color accent;
  final Color muted;
  final bool replay;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 + 4);
    canvas.drawCircle(
      center,
      34,
      Paint()..color = accent.withValues(alpha: 0.12),
    );
    if (replay) {
      final blade = Paint()
        ..color = accent.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 5; i++) {
        canvas.drawLine(
          center,
          center + Offset(18 + i * 4.0, -22 + i * 6.0),
          blade,
        );
      }
    }
    _card(canvas, center, -0.18, const Offset(-8, 2));
    _card(canvas, center, 0.14, const Offset(10, -2));
    final badge = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center.translate(0, 8), width: 28, height: 16),
      const Radius.circular(4),
    );
    canvas.drawRRect(badge, Paint()..color = accent);
  }

  void _card(Canvas canvas, Offset center, double angle, Offset shift) {
    canvas.save();
    canvas.translate(center.dx + shift.dx, center.dy + shift.dy);
    canvas.rotate(angle);
    final rect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-22, -16, 44, 32),
      const Radius.circular(6),
    );
    canvas.drawRRect(rect, Paint()..color = surface);
    canvas.drawRRect(
      rect,
      Paint()
        ..color = border
        ..style = PaintingStyle.stroke,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-14, -6, 28, 4),
        const Radius.circular(2),
      ),
      Paint()..color = muted,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_EmptyArtPainter oldDelegate) =>
      oldDelegate.surface != surface ||
      oldDelegate.accent != accent ||
      oldDelegate.replay != replay;
}
