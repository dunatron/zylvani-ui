import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/tokens/measure.dart';
import '../layout/zylvani_hit_area.dart';
import '../layout/zylvani_layout.dart';

/// Removable chip summarizing an active filter facet.
class ActiveFilterChip extends StatelessWidget {
  const ActiveFilterChip({
    super.key,
    required this.label,
    this.onRemoved,
  });

  final String label;
  final VoidCallback? onRemoved;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final spacing = context.zylvaniSpacing;
    final typography = context.zylvaniTypography;
    final phone = context.zylvaniWindowLayout.isCompact;
    final removeSize = phone ? ZylvaniMeasure.hitTarget : 32.0;

    return Material(
      color: colors.accentSoft,
      borderRadius: radii.smAll,
      child: InkWell(
        borderRadius: radii.smAll,
        onTap: onRemoved,
        child: ZylvaniHitArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: phone ? ZylvaniMeasure.hitTarget : 36,
            ),
            child: Padding(
              padding: EdgeInsets.only(
                left: spacing.s3,
                right: onRemoved != null ? spacing.s1 : spacing.s3,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: typography.labelSm.copyWith(
                      color: colors.accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (onRemoved != null)
                    SizedBox(
                      width: removeSize,
                      height: removeSize,
                      child: IconButton(
                        tooltip: 'Remove $label',
                        onPressed: onRemoved,
                        padding: EdgeInsets.zero,
                        iconSize: 16,
                        visualDensity: VisualDensity.compact,
                        icon: Icon(AppIcons.close, color: colors.accent),
                      ),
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
