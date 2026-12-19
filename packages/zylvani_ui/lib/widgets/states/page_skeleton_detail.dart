import 'package:flutter/material.dart';

import '../feedback/zylvani_detail_skeleton.dart';

/// Detail / settings page cold-load; thin wrapper over [ZylvaniDetailSkeleton].
class PageSkeletonDetail extends StatelessWidget {
  const PageSkeletonDetail({
    super.key,
    this.sectionCount = 3,
    this.showMeta = true,
    this.showHeading = true,
  });

  final int sectionCount;
  final bool showMeta;

  /// False when the real page header is already drawn above.
  final bool showHeading;

  @override
  Widget build(BuildContext context) {
    return ZylvaniDetailSkeleton(
      sectionCount: sectionCount,
      showMeta: showMeta,
      showHeading: showHeading,
    );
  }
}
