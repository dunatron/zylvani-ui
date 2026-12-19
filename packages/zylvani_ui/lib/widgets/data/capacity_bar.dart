import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';

/// Used versus a limit, with a fill bar. Disk and similar capacities.
class CapacityBar extends StatelessWidget {
  const CapacityBar({
    super.key,
    required this.label,
    required this.used,
    this.limit,
    required this.format,
    this.caption,
  });

  final String label;
  final num used;
  final num? limit;
  final String Function(num value) format;
  final String? caption;

  @visibleForTesting
  static const warnRatio = 0.8;

  @visibleForTesting
  static const dangerRatio = 0.9;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final typography = context.zylvaniTypography;
    final limitValue = limit;
    final hasLimit = limitValue != null && limitValue > 0;
    final ratio = hasLimit ? (used / limitValue).clamp(0.0, 1.0) : null;
    final barColor = ratio == null
        ? colors.accent
        : ratio >= dangerRatio
        ? colors.danger
        : ratio >= warnRatio
        ? colors.warning
        : colors.accent;
    final value = hasLimit
        ? '${format(used)} of ${format(limitValue)}'
        : format(used);
    final percent = hasLimit ? (used / limitValue * 100).round() : null;
    final free = hasLimit ? limitValue - used : null;
    final hint = percent == null
        ? caption
        : free != null && free > 0
        ? '$percent% used · ${format(free)} free'
        : '$percent% used';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: typography.labelSm.copyWith(color: colors.fgMuted)),
        SizedBox(height: spacing.s1),
        Text(
          value,
          style: typography.title.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        if (hint != null && hint.isNotEmpty) ...[
          SizedBox(height: spacing.s1),
          Text(
            hint,
            style: typography.labelSm.copyWith(color: colors.fgSubtle),
          ),
        ],
        if (ratio != null) ...[
          SizedBox(height: spacing.s2),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              key: const Key('capacity-bar'),
              value: ratio,
              minHeight: 6,
              backgroundColor: colors.bgMuted,
              color: barColor,
            ),
          ),
        ],
      ],
    );
  }
}
