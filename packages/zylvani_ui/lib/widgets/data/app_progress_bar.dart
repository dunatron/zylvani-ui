import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../theme/zylvani_tokens.dart';
import '../../foundation/zylvani_reduce_motion.dart';

enum AppProgressBarTone { accent, success, warning, danger }

/// Smooth animated (`220ms` emphasized curve) determinate & indeterminate
/// linear progress bar with optional label and tabular percentage readout.
class AppProgressBar extends StatefulWidget {
  const AppProgressBar({
    super.key,
    this.value,
    this.label,
    this.showPercentage = true,
    this.tone = AppProgressBarTone.accent,
    this.height = 6,
    this.semanticsIdentifier,
  });

  /// Value in `0.0..1.0`. When null, renders an indeterminate animated bar.
  final double? value;
  final String? label;
  final bool showPercentage;
  final AppProgressBarTone tone;
  final double height;
  final String? semanticsIdentifier;

  @override
  State<AppProgressBar> createState() => _AppProgressBarState();
}

class _AppProgressBarState extends State<AppProgressBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _indeterminate;

  @override
  void initState() {
    super.initState();
    _indeterminate = AnimationController(
      vsync: this,
      duration: ZylvaniMotion.standardMotion.shimmerPeriod,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncIndeterminate();
  }

  @override
  void didUpdateWidget(covariant AppProgressBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncIndeterminate();
  }

  void _syncIndeterminate() {
    final period = context.tMotion.shimmerPeriod;
    if (widget.value == null && period != Duration.zero) {
      _indeterminate.duration = period;
      if (!_indeterminate.isAnimating) _indeterminate.repeat();
    } else if (_indeterminate.isAnimating) {
      _indeterminate.stop();
    }
  }

  @override
  void dispose() {
    _indeterminate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final reducedMotion = zylvaniReduceMotionOf(context);
    final clamped = widget.value?.clamp(0.0, 1.0);

    final fillColor = switch (widget.tone) {
      AppProgressBarTone.accent => colors.accent,
      AppProgressBarTone.success => colors.success,
      AppProgressBarTone.warning => colors.warn,
      AppProgressBarTone.danger => colors.error,
    };

    final pctText = clamped != null ? '${(clamped * 100).round()}%' : null;

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier,
      label: widget.label ?? 'Progress',
      value: pctText ?? 'Loading',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.label != null ||
              (widget.showPercentage && pctText != null)) ...[
            Row(
              children: [
                if (widget.label != null)
                  Expanded(
                    child: Text(
                      widget.label!,
                      style: type.labelSm.copyWith(
                        color: colors.textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                if (widget.showPercentage && pctText != null)
                  Text(
                    pctText,
                    style: type.caption.copyWith(
                      color: colors.text,
                      fontWeight: FontWeight.w500,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
          ],
          ClipRRect(
            borderRadius: BorderRadius.circular(theme.radii.full),
            child: SizedBox(
              height: widget.height,
              child: ColoredBox(
                color: colors.raised,
                child: clamped != null
                    ? LayoutBuilder(
                        builder: (context, constraints) {
                          return Align(
                            alignment: Alignment.centerLeft,
                            child: AnimatedContainer(
                              duration: reducedMotion
                                  ? Duration.zero
                                  : ZylvaniPrimitiveMotion.normal,
                              curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                              width: constraints.maxWidth * clamped,
                              height: widget.height,
                              decoration: BoxDecoration(
                                color: fillColor,
                                borderRadius: BorderRadius.circular(
                                  theme.radii.full,
                                ),
                              ),
                            ),
                          );
                        },
                      )
                    : reducedMotion
                    ? FractionallySizedBox(
                        widthFactor: 0.35,
                        alignment: Alignment.centerLeft,
                        child: ColoredBox(color: fillColor),
                      )
                    : AnimatedBuilder(
                        animation: _indeterminate,
                        builder: (context, _) {
                          return LayoutBuilder(
                            builder: (context, constraints) {
                              final w = constraints.maxWidth;
                              final barW = w * 0.32;
                              final left =
                                  (_indeterminate.value * (w + barW)) - barW;
                              return Stack(
                                children: [
                                  Positioned(
                                    left: left,
                                    width: barW,
                                    top: 0,
                                    bottom: 0,
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: fillColor,
                                        borderRadius: BorderRadius.circular(
                                          theme.radii.full,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          );
                        },
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
