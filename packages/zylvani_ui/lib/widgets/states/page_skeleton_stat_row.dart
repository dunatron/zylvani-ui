import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_spacing.dart';
import '../feedback/metric_stat_skeleton.dart';

/// Horizontal row of [MetricStatSkeleton] cards that keep real card height.
class PageSkeletonStatRow extends StatelessWidget {
  const PageSkeletonStatRow({
    super.key,
    this.count = 4,
  });

  /// Number of metric-stat placeholders. Defaults to four (KPI tile grid).
  final int count;

  @override
  Widget build(BuildContext context) {
    final spacing = context.zylvaniSpacing;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < count; i++) ...[
            if (i > 0) SizedBox(width: spacing.s4),
            const Expanded(child: MetricStatSkeleton()),
          ],
        ],
      ),
    );
  }
}
