import 'package:flutter/material.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../layout/zylvani_layout.dart';

/// Generic detail / settings page shell for cold loads.
class ZylvaniDetailSkeleton extends StatelessWidget {
  const ZylvaniDetailSkeleton({
    super.key,
    this.sectionCount = 3,
    this.showMeta = true,
    this.showHeading = true,
    this.scrollWhenConstrained = false,
  });

  final int sectionCount;
  final bool showMeta;

  /// False when the real page header is already drawn above (local
  /// skeleton under a live header, no page-wide placeholder).
  final bool showHeading;

  /// When true, wraps the placeholder in a [SingleChildScrollView] if the
  /// parent supplies a finite max height (e.g. [Center] in a short panel).
  final bool scrollWhenConstrained;

  @override
  Widget build(BuildContext context) {
    final spacing = context.zylvaniSpacing;
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final phone = context.zylvaniLayout.preferPhoneLayout;

    Widget metaRow() {
      if (phone) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Bone(width: 64, height: 20, borderRadius: radii.smAll),
            SizedBox(height: spacing.s2),
            Bone(width: 80, height: 20, borderRadius: radii.smAll),
            SizedBox(height: spacing.s2),
            const Bone.text(words: 2),
          ],
        );
      }
      return Row(
        children: [
          Bone(width: 72, height: 20, borderRadius: radii.smAll),
          SizedBox(width: spacing.s2),
          Bone(width: 96, height: 20, borderRadius: radii.smAll),
          SizedBox(width: spacing.s2),
          const Flexible(child: Bone.text(words: 2)),
        ],
      );
    }

    final content = Padding(
      padding: EdgeInsets.symmetric(vertical: spacing.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showHeading)
            Bone.text(
              words: 3,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          if (showHeading && showMeta) ...[
            SizedBox(height: spacing.s2),
            metaRow(),
          ],
          if (showHeading) SizedBox(height: spacing.s6),
          for (var i = 0; i < sectionCount; i++) ...[
            if (i > 0) SizedBox(height: spacing.s4),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(spacing.s4),
              decoration: BoxDecoration(
                color: colors.bgSurface,
                borderRadius: radii.mdAll,
                border: Border.all(color: colors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Bone.text(
                    words: 2,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  SizedBox(height: spacing.s3),
                  const Bone.multiText(lines: 3, fontSize: 14),
                  SizedBox(height: spacing.s3),
                  Bone(width: 140, height: 36, borderRadius: radii.mdAll),
                ],
              ),
            ),
          ],
        ],
      ),
    );

    if (!scrollWhenConstrained) {
      return Skeletonizer.zone(child: content);
    }

    return Skeletonizer.zone(
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.hasBoundedHeight) {
            return SingleChildScrollView(child: content);
          }
          return content;
        },
      ),
    );
  }
}
