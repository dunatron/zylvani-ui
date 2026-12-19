import 'package:flutter/material.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../layout/zylvani_layout.dart';

/// Bone placeholder matching [MetricStat] card chrome.
class MetricStatSkeleton extends StatelessWidget {
  const MetricStatSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final radii = context.zylvaniRadii;
    final phone = context.zylvaniLayout.preferPhoneLayout;
    final pad = spacing.s3;

    return Skeletonizer.zone(
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(pad),
        decoration: BoxDecoration(
          color: colors.bgSurface,
          borderRadius: radii.mdAll,
          border: Border.all(color: colors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Bone(width: 88, height: 12, borderRadius: radii.smAll),
            SizedBox(height: spacing.s2),
            Bone(
              width: phone ? 72 : 96,
              height: phone ? 22 : 28,
              borderRadius: radii.smAll,
            ),
          ],
        ),
      ),
    );
  }
}
