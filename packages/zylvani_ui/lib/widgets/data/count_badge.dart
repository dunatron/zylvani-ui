import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_typography.dart';

class CountBadge extends StatelessWidget {
  const CountBadge(
    this.count, {
    super.key,
    this.label,
  });

  final int count;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final typography = context.zylvaniTypography;
    final text = label != null
        ? '$count ${_pluralize(label!, count)}'
        : _format(count);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: colors.bgMuted,
        borderRadius: radii.smAll,
        border: Border.all(color: colors.border),
      ),
      child: Text(
        text,
        style: typography.labelSm.copyWith(color: colors.fgMuted),
      ),
    );
  }

  static String _format(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}k';
    return '$n';
  }

  /// [label] is the plural form (e.g. `events`); singularize when count == 1.
  static String _pluralize(String label, int count) {
    if (count == 1 && label.endsWith('s') && !label.endsWith('ss')) {
      return label.substring(0, label.length - 1);
    }
    return label;
  }
}
