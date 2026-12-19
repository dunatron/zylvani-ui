import 'package:flutter/material.dart';

import '../../theme/zylvani_tokens.dart';

/// 2px ring with a 2px gap, drawn only in keyboard (traditional) highlight
/// mode, never for pointer or touch focus (v2.2 states).
///
/// Pass [forced] to paint the ring in catalogues without a real Focus
/// highlight (for example StyleGuideButtons Focus column).
class KeyboardFocusRing extends StatefulWidget {
  const KeyboardFocusRing({
    super.key,
    required this.radius,
    required this.child,
    this.forced = false,
  });

  final BorderRadius radius;
  final Widget child;

  /// When true, paint the ring regardless of Focus / highlight mode.
  final bool forced;

  @override
  State<KeyboardFocusRing> createState() => _KeyboardFocusRingState();
}

class _KeyboardFocusRingState extends State<KeyboardFocusRing> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final keyboard =
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    final show = widget.forced || (_focused && keyboard);
    final color = context.zylvaniColors.focusRing;
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: (v) => setState(() => _focused = v),
      child: CustomPaint(
        foregroundPainter: show
            ? FocusRingPainter(widget.radius, color: color)
            : null,
        child: widget.child,
      ),
    );
  }
}

/// Outside stroke: 2px ring with a 2px gap. Never paints inside the box.
@visibleForTesting
class FocusRingPainter extends CustomPainter {
  FocusRingPainter(this.radius, {required this.color});

  final BorderRadius radius;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final corner = radius.topLeft;
    final rrect = RRect.fromRectAndRadius(
      (Offset.zero & size).inflate(3),
      Radius.circular(corner.x + 3),
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = color;
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant FocusRingPainter oldDelegate) =>
      oldDelegate.radius != radius || oldDelegate.color != color;
}
