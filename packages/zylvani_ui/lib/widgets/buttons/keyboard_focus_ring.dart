import 'package:flutter/material.dart';

import '../../foundation/zylvani_focus_visibility.dart';
import '../../theme/zylvani_tokens.dart';

/// 2px ring with a 2px gap, drawn only when focused via keyboard navigation
/// (`:focus-visible` semantics via [ZylvaniFocusVisibility]), never after
/// pointer or touch clicks.
///
/// Pass [forced] to paint the ring deterministically in catalogues or tests
/// without real keyboard focus. Pass [focused] when an ancestor
/// [FocusableActionDetector] already tracks focus state.
class KeyboardFocusRing extends StatefulWidget {
  const KeyboardFocusRing({
    super.key,
    required this.radius,
    required this.child,
    this.forced = false,
    this.focused,
  });

  final BorderRadius radius;
  final Widget child;

  /// When true, paint the ring regardless of Focus / highlight mode.
  final bool forced;

  /// Optional external focus flag (for widgets using [FocusableActionDetector]).
  /// Still gated by [ZylvaniFocusVisibility.showFocusRing] so pointer clicks
  /// never paint a focus outline.
  final bool? focused;

  @override
  State<KeyboardFocusRing> createState() => _KeyboardFocusRingState();
}

class _KeyboardFocusRingState extends State<KeyboardFocusRing> {
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    ZylvaniFocusVisibility.ensureInitialized();
  }

  @override
  Widget build(BuildContext context) {
    final color = context.zylvaniColors.focusRing;
    return ValueListenableBuilder<bool>(
      valueListenable: ZylvaniFocusVisibility.showFocusRing,
      builder: (context, keyboardNav, _) {
        final isFocused = widget.focused ?? _focused;
        final show = widget.forced || (isFocused && keyboardNav);
        return Focus(
          canRequestFocus: false,
          skipTraversal: true,
          onFocusChange: (v) {
            if (_focused != v) setState(() => _focused = v);
          },
          child: CustomPaint(
            foregroundPainter: show
                ? FocusRingPainter(widget.radius, color: color)
                : null,
            child: widget.child,
          ),
        );
      },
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
