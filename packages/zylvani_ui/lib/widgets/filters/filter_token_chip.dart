import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_typography.dart';

/// Active filter shown as key and value, with a remove control.
class FilterTokenChip extends StatelessWidget {
  const FilterTokenChip({
    super.key,
    required this.labelKey,
    required this.value,
    this.operatorLabel,
    this.leading,
    this.onRemoved,
    this.active = false,
  });

  final String labelKey;
  final String value;

  /// Optional operator between the key and the value, such as "is".
  final String? operatorLabel;

  /// Optional mark before the key, such as an environment dot.
  final Widget? leading;
  final VoidCallback? onRemoved;

  /// Selected surface fill, for the facet that is currently driving the list.
  final bool active;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final type = context.zylvaniTypography;
    final radii = context.zylvaniRadii;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: active ? colors.stateSelected : colors.bgSurface,
        borderRadius: radii.smAll,
        border: Border.all(
          color: active ? colors.border : colors.borderStrong,
        ),
      ),
      child: SizedBox(
        height: 28,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(width: 8),
            if (leading != null) ...[
              leading!,
              const SizedBox(width: 6),
            ],
            Text(
              labelKey,
              style: type.caption.copyWith(
                color: active ? colors.fg : colors.fgMuted,
              ),
            ),
            if (operatorLabel != null) ...[
              const SizedBox(width: 4),
              Text(
                operatorLabel!,
                style: type.caption.copyWith(color: colors.fgSubtle),
              ),
            ],
            const SizedBox(width: 4),
            Text(
              value,
              style: type.captionStrong.copyWith(
                color: active ? colors.fgMuted : colors.fg,
              ),
            ),
            if (onRemoved != null)
              Tooltip(
                message: 'Remove $labelKey',
                child: InkWell(
                  onTap: onRemoved,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border(
                        left: BorderSide(color: colors.border),
                      ),
                    ),
                    child: SizedBox(
                      width: 26,
                      height: 28,
                      child: Icon(
                        AppIcons.close,
                        size: 14,
                        color: colors.fgSubtle,
                      ),
                    ),
                  ),
                ),
              )
            else
              const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }
}

/// Dashed "+ Filter" control that opens the facet menu.
class AddFilterChip extends StatelessWidget {
  const AddFilterChip({super.key, this.onPressed, this.label = 'Filter'});

  final VoidCallback? onPressed;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final type = context.zylvaniTypography;
    final chip = RepaintBoundary(child: CustomPaint(
      painter: _DashedRRectPainter(color: colors.borderStrong),
      child: SizedBox(
        height: 28,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(AppIcons.add, size: 14, color: colors.fgMuted),
              const SizedBox(width: 4),
              Text(
                label,
                style: type.caption.copyWith(color: colors.fgMuted),
              ),
            ],
          ),
        ),
      ),
    ));
    if (onPressed == null) return chip;
    return InkWell(
      onTap: onPressed,
      borderRadius: context.zylvaniRadii.smAll,
      child: chip,
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  const _DashedRRectPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          const Radius.circular(6),
        ),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = (distance + 4).clamp(0, metric.length).toDouble();
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance = end + 3;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter oldDelegate) =>
      oldDelegate.color != color;
}
