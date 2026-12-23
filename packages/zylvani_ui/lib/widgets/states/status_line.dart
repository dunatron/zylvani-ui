import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';

/// Green operational status line for the public status page.
///
/// Anatomy: [ZylvaniColors.successFg] indicator + label (defaults to
/// 'All systems operational').
class StatusLine extends StatelessWidget {
  const StatusLine({
    super.key,
    this.label = 'All systems operational',
  });

  static const double _iconSize = 16;

  /// Status copy; defaults to "All systems operational".
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final typography = context.zylvaniTypography;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          AppIcons.checkCircleOutline,
          size: _iconSize,
          color: colors.successFg,
        ),
        SizedBox(width: spacing.s2),
        Flexible(
          child: Text(
            label,
            style: typography.bodyStrong.copyWith(color: colors.successFg),
          ),
        ),
      ],
    );
  }
}
