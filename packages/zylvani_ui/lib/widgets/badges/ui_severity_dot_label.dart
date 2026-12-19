import 'package:flutter/material.dart';

import '../../foundation/ui_severity.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/severity_theme.dart';
import '../../theme/extensions/zylvani_typography.dart';

/// Severity as a coloured dot plus label (not a tinted badge).
///
/// Use on issue feeds and id lines; reserve [AppBadge] for status only.
class UiSeverityDotLabel extends StatelessWidget {
  const UiSeverityDotLabel({
    super.key,
    required this.severity,
    this.quiet = false,
  });

  final UiSeverity severity;
  final bool quiet;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final typography = context.zylvaniTypography;
    final mark = context.severityTheme.markOf(severity);
    final label = switch (severity) {
      UiSeverity.warning => 'Warn',
      // open-switch: non-warning severities copy standard severity label
      _ => severity.label,
    };
    final textColor = quiet ? colors.fgMuted : colors.fg;
    return Semantics(
      label: 'Severity $label',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: spacing.s2,
            height: spacing.s2,
            decoration: BoxDecoration(color: mark, shape: BoxShape.circle),
          ),
          SizedBox(width: spacing.s1),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: typography.caption.copyWith(
                color: textColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
