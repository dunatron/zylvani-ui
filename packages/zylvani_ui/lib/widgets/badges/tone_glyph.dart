import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../theme/zylvani_tokens.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// Glyph that pairs with a badge label so meaning is not colour alone.
class ToneGlyph extends StatelessWidget {
  const ToneGlyph({
    super.key,
    required this.glyph,
    required this.color,
    this.size = 12,
    this.pulse = false,
  });

  final ZylvaniToneGlyph glyph;
  final Color color;
  final double size;
  final bool pulse;

  @override
  Widget build(BuildContext context) {
    final mark = switch (glyph) {
      ZylvaniToneGlyph.dot ||
      ZylvaniToneGlyph.info => _Dot(color: color, filled: true),
      ZylvaniToneGlyph.dotHollow => _Dot(color: color, filled: false),
      ZylvaniToneGlyph.dotHalf => _HalfDot(color: color),
      ZylvaniToneGlyph.diamond => _Diamond(color: color),
      ZylvaniToneGlyph.triangle => Icon(
        AppIcons.warningAmberOutlined,
        size: size,
        color: color,
      ),
      ZylvaniToneGlyph.circleX => Icon(
        AppIcons.errorOutline,
        size: size,
        color: color,
      ),
      ZylvaniToneGlyph.bolt => Icon(AppIcons.bolt, size: size, color: color),
      ZylvaniToneGlyph.circle => Icon(
        AppIcons.circleOutlined,
        size: size,
        color: color,
      ),
      ZylvaniToneGlyph.arrowUpCircle => Icon(
        AppIcons.autorenew,
        size: size,
        color: color,
      ),
      ZylvaniToneGlyph.checkCircle => Icon(
        AppIcons.checkCircleOutline,
        size: size,
        color: color,
      ),
      ZylvaniToneGlyph.slashCircle => Icon(
        AppIcons.blockOutlined,
        size: size,
        color: color,
      ),
      ZylvaniToneGlyph.spinner => SizedBox(
        width: size,
        height: size,
        child: CircularProgressIndicator(strokeWidth: 1.5, color: color),
      ),
    };
    if (!pulse) return mark;
    return _Pulse(child: mark);
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color, required this.filled});

  final Color color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(
        color: filled ? color : Colors.transparent,
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 1),
      ),
    );
  }
}

class _HalfDot extends StatelessWidget {
  const _HalfDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 1),
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [color, color, Colors.transparent, Colors.transparent],
          stops: const [0, 0.5, 0.5, 1],
        ),
      ),
    );
  }
}

class _Diamond extends StatelessWidget {
  const _Diamond({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: 0.785398,
      child: Container(
        width: 5,
        height: 5,
        decoration: BoxDecoration(border: Border.all(color: color, width: 1)),
      ),
    );
  }
}

class _Pulse extends StatefulWidget {
  const _Pulse({required this.child});

  final Widget child;

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: ZylvaniMotion.standardMotion.shimmerPeriod,
  );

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
    final reduced = zylvaniReduceMotionOf(context);
    if (reduced) return widget.child;
    return FadeTransition(
      opacity: Tween<double>(begin: 0.45, end: 1).animate(_controller),
      child: widget.child,
    );
  }
}
