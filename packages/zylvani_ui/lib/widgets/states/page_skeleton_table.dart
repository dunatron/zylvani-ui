import 'package:flutter/material.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/zylvani_tokens.dart';
import '../feedback/skeleton_counts.dart';

/// Table cold-load: [SkeletonCounts.list] Bone rows at 36 / 56 px heights.
///
/// Uses [Skeletonizer.zone]. When [ZylvaniMotion.shimmerPeriod] is zero
/// (reduced motion), paints a solid [ZylvaniColors.skeletonBase] fill.
class PageSkeletonTable extends StatelessWidget {
  const PageSkeletonTable({
    super.key,
    this.rowCount = SkeletonCounts.list,
  });

  /// Number of Bone rows. Defaults to [SkeletonCounts.list] (8).
  final int rowCount;

  static const double _compactRow = 36;
  static const double _twoLineRow = 56;

  @override
  Widget build(BuildContext context) {
    final radii = context.zylvaniRadii;
    final spacing = context.zylvaniSpacing;

    final zone = Skeletonizer.zone(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < rowCount; i++) ...[
            if (i > 0) SizedBox(height: spacing.s1),
            Bone(
              width: double.infinity,
              height: i.isEven ? _compactRow : _twoLineRow,
              borderRadius: radii.xsAll,
            ),
          ],
        ],
      ),
    );

    if (context.zylvaniMotion.shimmerPeriod == Duration.zero) {
      return SkeletonizerConfig(
        data: SkeletonizerConfigData(
          effect: SoldColorEffect(color: context.zylvaniColors.skeletonBase),
        ),
        child: zone,
      );
    }
    return zone;
  }
}
