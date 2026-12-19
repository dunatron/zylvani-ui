import 'package:flutter/material.dart';

import '../../foundation/compact_number.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import 'metric_stat.dart';

/// KPI + progress bar for quota-style usage (events/replays vs included).
class UsageMeter extends StatelessWidget {
  const UsageMeter({
    super.key,
    required this.label,
    required this.used,
    required this.included,
    this.hint,
    this.overageCents,
    this.formatValue,
  });

  final String label;
  final int used;
  final int included;
  final String? hint;
  final int? overageCents;
  final String Function(int value)? formatValue;

  @visibleForTesting
  static const warnRatio = 0.8;

  @override
  Widget build(BuildContext context) {
    final spacing = context.zylvaniSpacing;
    final colors = context.zylvaniColors;
    final ratio = included <= 0 ? 0.0 : (used / included).clamp(0.0, 1.0);
    final over = included > 0 && used > included;
    final warn = !over && included > 0 && used / included >= warnRatio;
    final barColor = over
        ? colors.danger
        : warn
        ? colors.warning
        : colors.accent;

    final format = formatValue ?? formatCompactNumber;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MetricStat(
          label: label,
          value: '${format(used)} / ${format(included)}',
          hint: hint ?? _autoHint(format),
        ),
        SizedBox(height: spacing.s3),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            key: const Key('usage-meter-bar'),
            value: ratio,
            minHeight: 6,
            backgroundColor: colors.bgMuted,
            color: barColor,
          ),
        ),
      ],
    );
  }

  String? _autoHint(String Function(int value) format) {
    if (included <= 0) return null;
    if (used > included) {
      final overBy = format(used - included);
      if (overageCents != null && overageCents! > 0) {
        return '$overBy over included · ${formatCompactUsdCents(overageCents!)} overage';
      }
      return '$overBy over included';
    }
    return '${format(included - used)} remaining';
  }
}
