import 'package:flutter/material.dart';
import '../../foundation/app_icons.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../layout/zylvani_hit_area.dart';
import 'clipboard.dart';

/// Compact copy control for dense data rows and section headers.
class CopyIconButton extends StatelessWidget {
  const CopyIconButton({
    super.key,
    required this.text,
    this.tooltip = 'Copy',
    this.successMessage = 'Copied',
    this.enabled = true,
  });

  final String text;
  final String tooltip;
  final String successMessage;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final compact = ZylvaniHitArea.of(context);
    return IconButton(
      icon: Icon(AppIcons.copy, size: 14, color: colors.fgMuted),
      tooltip: tooltip,
      constraints: BoxConstraints(
        minWidth: compact ? kZylvaniCompactHitArea : 32,
        minHeight: compact ? kZylvaniCompactHitArea : 32,
      ),
      padding: EdgeInsets.zero,
      onPressed: !enabled || text.isEmpty
          ? null
          : () => copyToClipboard(
              context,
              text,
              successMessage: successMessage,
            ),
    );
  }
}
