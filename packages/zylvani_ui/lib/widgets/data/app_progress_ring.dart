import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../foundation/zylvani_reduce_motion.dart';
import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../theme/zylvani_tokens.dart';

/// Semantic tone for [AppProgressRing].
enum AppProgressRingTone { accent, success, warning, danger }

/// Circular determinate or indeterminate progress for encode jobs, vault
/// capacity, and build pipelines. Indeterminate spin honours reduced motion
/// by freezing on a static arc.
class AppProgressRing extends StatefulWidget {
  const AppProgressRing({
    super.key,
    this.value,
    this.size = 56,
    this.strokeWidth = 5,
    this.tone = AppProgressRingTone.accent,
    this.label,
    this.caption,
    this.semanticsIdentifier,
  });

  /// `0..1` fill. Null paints an indeterminate spinner.
  final double? value;
  final double size;
  final double strokeWidth;
  final AppProgressRingTone tone;
  final String? label;
  final String? caption;
  final String? semanticsIdentifier;

  @override
  State<AppProgressRing> createState() => _AppProgressRingState();
}

class _AppProgressRingState extends State<AppProgressRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin;

  @override
  void initState() {
    super.initState();
    _spin = AnimationController(vsync: this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncSpin();
  }

  @override
  void didUpdateWidget(covariant AppProgressRing oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncSpin();
  }

  void _syncSpin() {
    final motion = context.tMotion;
    _spin.duration = motion.shimmerPeriod == Duration.zero
        ? ZylvaniMotion.standardMotion.shimmerPeriod
        : motion.shimmerPeriod;
    final reduce = zylvaniReduceMotionOf(context);
    if (widget.value == null && !reduce) {
      if (!_spin.isAnimating) _spin.repeat();
    } else {
      _spin.stop();
      _spin.value = 0;
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final clamped = widget.value?.clamp(0.0, 1.0);
    final color = switch (widget.tone) {
      AppProgressRingTone.accent => colors.accent,
      AppProgressRingTone.success => colors.success,
      AppProgressRingTone.warning => colors.warn,
      AppProgressRingTone.danger => colors.error,
    };
    final pct = clamped == null ? null : '${(clamped * 100).round()}%';
    final label = widget.label ?? pct ?? 'Loading';

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-progress-ring',
      label: widget.caption == null ? label : '$label, ${widget.caption}',
      value: pct,
      container: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: widget.size,
            height: widget.size,
            child: AnimatedBuilder(
              animation: _spin,
              builder: (context, _) {
                return CustomPaint(
                  painter: _RingPainter(
                    value: clamped,
                    turn: clamped == null ? _spin.value : 0,
                    color: color,
                    track: colors.raised,
                    strokeWidth: widget.strokeWidth,
                  ),
                  child: Center(
                    child: Text(
                      pct ?? '',
                      style: type.captionStrong.copyWith(
                        color: colors.text,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (widget.caption != null) ...[
            const SizedBox(height: 6),
            Text(
              widget.caption!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: type.caption.copyWith(color: colors.textMuted),
            ),
          ],
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.value,
    required this.turn,
    required this.color,
    required this.track,
    required this.strokeWidth,
  });

  final double? value;
  final double turn;
  final Color color;
  final Color track;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - strokeWidth) / 2;
    final trackPaint = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, trackPaint);
    final rect = Rect.fromCircle(center: center, radius: radius);
    if (value == null) {
      canvas.drawArc(
        rect,
        turn * math.pi * 2 - math.pi / 2,
        math.pi * 1.2,
        false,
        fillPaint,
      );
    } else if (value! > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        value! * math.pi * 2,
        false,
        fillPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.value != value ||
      oldDelegate.turn != turn ||
      oldDelegate.color != color ||
      oldDelegate.track != track ||
      oldDelegate.strokeWidth != strokeWidth;
}
