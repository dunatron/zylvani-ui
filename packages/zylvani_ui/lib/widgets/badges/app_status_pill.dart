import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../theme/zylvani_tokens.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// Semantic operational state rendered by [AppStatusPill].
enum AppStatusTone { operational, building, degraded, paused, offline }

/// Live Warm Obsidian semantic status pill with a crisp status dot and
/// optional subtle breathing pulse animation (honoring reduced motion).
class AppStatusPill extends StatefulWidget {
  const AppStatusPill({
    super.key,
    required this.tone,
    this.label,
    this.pulse = false,
    this.semanticsIdentifier,
  });

  final AppStatusTone tone;

  /// Optional override label (defaults to the capitalized tone name).
  final String? label;

  /// Whether to render a subtle breathing pulse halo around the status dot.
  /// Defaults to true for [AppStatusTone.operational] and [AppStatusTone.building].
  final bool pulse;

  final String? semanticsIdentifier;

  @override
  State<AppStatusPill> createState() => _AppStatusPillState();
}

class _AppStatusPillState extends State<AppStatusPill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  bool get _shouldPulse => widget.pulse;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: ZylvaniMotion.standardMotion.shimmerPeriod,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncPulse();
  }

  @override
  void didUpdateWidget(covariant AppStatusPill oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncPulse();
  }

  void _syncPulse() {
    final reduceMotion = zylvaniReduceMotionOf(context);
    if (_shouldPulse && !reduceMotion) {
      if (!_pulseController.isAnimating) {
        _pulseController.repeat();
      }
    } else {
      _pulseController.stop();
      _pulseController.value = 0.0;
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  String _defaultLabel() {
    return switch (widget.tone) {
      AppStatusTone.operational => 'Operational',
      AppStatusTone.building => 'Building',
      AppStatusTone.degraded => 'Degraded',
      AppStatusTone.paused => 'Paused',
      AppStatusTone.offline => 'Offline',
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final reduceMotion = zylvaniReduceMotionOf(context);

    final (Color dotColor, Color bgColor) = switch (widget.tone) {
      AppStatusTone.operational => (colors.success, colors.successBg),
      AppStatusTone.building => (colors.info, colors.infoBg),
      AppStatusTone.degraded => (colors.warn, colors.warnBg),
      AppStatusTone.paused => (colors.textMuted, colors.surface),
      AppStatusTone.offline => (colors.error, colors.errorBg),
    };

    final text = widget.label ?? _defaultLabel();

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-status-pill',
      label: text,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.pill),
          border: Border.all(
            color: dotColor.withValues(
              alpha: widget.tone == AppStatusTone.paused ? 0.35 : 0.28,
            ),
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 10,
                height: 10,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (_shouldPulse && !reduceMotion)
                      AnimatedBuilder(
                        animation: _pulseController,
                        builder: (_, _) {
                          final t = _pulseController.value;
                          return Transform.scale(
                            scale: 1.0 + t * 1.15,
                            child: Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: dotColor.withValues(
                                  alpha: (1.0 - t) * 0.45,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: dotColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 7),
              Text(
                text,
                style: theme.typography.caption.copyWith(
                  color: widget.tone == AppStatusTone.paused
                      ? colors.textMuted
                      : dotColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
