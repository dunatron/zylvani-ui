import 'package:flutter/material.dart';
import '../../foundation/app_icons.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../layout/v_gap.dart';
import '../typography/app_text.dart';

/// Centered lock state for capability / auth denials.
class PermissionDeniedState extends StatelessWidget {
  const PermissionDeniedState({
    super.key,
    this.title = 'No access.',
    this.description = 'You do not have access to this project.',
    this.action,
  });

  final String title;
  final String? description;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;

    return Center(
      child: Padding(
        padding: EdgeInsets.all(spacing.s6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(AppIcons.lockOutline, size: 40, color: colors.fgSubtle),
            VGap.lg(),
            AppText.title(title, textAlign: TextAlign.center),
            if (description != null) ...[
              VGap.sm(),
              AppText.body(
                description!,
                color: colors.fgMuted,
                textAlign: TextAlign.center,
              ),
            ],
            if (action != null) ...[
              VGap.lg(),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
