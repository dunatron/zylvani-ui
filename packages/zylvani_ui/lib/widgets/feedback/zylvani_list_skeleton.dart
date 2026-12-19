import 'package:flutter/material.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../theme/zylvani_tokens.dart';
import 'skeleton_counts.dart';

/// Sliver list of Bone-based row placeholders for cold loads.
class ZylvaniListSkeleton extends StatelessWidget {
  const ZylvaniListSkeleton({
    super.key,
    required this.itemBuilder,
    this.itemCount = SkeletonCounts.list,
    this.separatorBuilder,
  });

  final Widget Function(BuildContext context, int index) itemBuilder;
  final int itemCount;
  final Widget Function(BuildContext context, int index)? separatorBuilder;

  @override
  Widget build(BuildContext context) {
    final Widget list = separatorBuilder == null
        ? SliverList.builder(
            itemCount: itemCount,
            itemBuilder: itemBuilder,
          )
        : SliverList.separated(
            itemCount: itemCount,
            separatorBuilder: separatorBuilder!,
            itemBuilder: itemBuilder,
          );

    final zone = SliverSkeletonizer.zone(child: list);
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
