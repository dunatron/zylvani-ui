import 'package:flutter/material.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../theme/extensions/zylvani_radii.dart';

/// Bone-backed rectangular placeholder.
///
/// Prefer domain row skeletons or [ZylvaniListSkeleton] / [ZylvaniDetailSkeleton]
/// for page loading. Use this for ad-hoc chrome gaps.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.width,
    this.height = 16,
    this.borderRadius,
  });

  final double? width;
  final double height;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final radii = context.zylvaniRadii;
    return Skeletonizer.zone(
      child: Bone(
        width: width ?? double.infinity,
        height: height,
        borderRadius: borderRadius ?? radii.smAll,
      ),
    );
  }
}
