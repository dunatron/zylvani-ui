import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../overlays/app_tooltip.dart';

/// Quiet parent-list link above a detail [PageHeader] title.
class PageHeaderBack extends StatelessWidget {
  const PageHeaderBack({
    super.key,
    required this.label,
    required this.onPressed,
  });

  static const double minHitTarget = 48;

  static const Key hitTargetKey = Key('page-header-back-hit');

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final typography = context.zylvaniTypography;
    final spacing = context.zylvaniSpacing;
    final radii = context.zylvaniRadii;

    return AppTooltip(
      message: 'Back to $label',
      child: InkWell(
        onTap: onPressed,
        borderRadius: radii.smAll,
        child: ConstrainedBox(
          key: hitTargetKey,
          constraints: const BoxConstraints(
            minHeight: minHitTarget,
            minWidth: minHitTarget,
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: spacing.s1),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(AppIcons.chevronLeft, size: 16, color: colors.fgMuted),
                  SizedBox(width: spacing.s1),
                  Text(
                    label,
                    style: typography.labelSm.copyWith(color: colors.fgMuted),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
