import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_typography.dart';

/// One row in the agent activity list.
class AiActivityRow extends StatelessWidget {
  const AiActivityRow({
    super.key,
    required this.icon,
    required this.title,
    required this.detail,
    this.trailing,
    this.ai = false,
  });

  final IconData icon;
  final Widget title;
  final String detail;
  final Widget? trailing;

  /// AI actions use the soft AI well. Account actions use the muted well.
  final bool ai;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: ai ? colors.aiSoft : colors.bgMuted,
            borderRadius: radii.mdAll,
            border: Border.all(color: ai ? colors.aiBorder : colors.border),
          ),
          child: SizedBox(
            width: 28,
            height: 28,
            child: Icon(
              icon,
              size: 14,
              color: ai ? colors.aiFg : colors.fgMuted,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              title,
              Text(
                detail,
                style: context.zylvaniTypography.caption.copyWith(
                  color: colors.fgSubtle,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 8),
          trailing!,
        ],
      ],
    );
  }
}
