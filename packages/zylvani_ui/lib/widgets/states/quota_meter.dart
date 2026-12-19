import 'package:flutter/material.dart';

import '../../foundation/compact_number.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import 'feedback_models.dart';

/// Used-of-included progress meter for billing / quota surfaces.
///
/// Bar colour: [ZylvaniColors.accent] under 80%, [ZylvaniColors.warningFg] at
/// or above [warnRatio], [ZylvaniColors.dangerFg] when [QuotaMeterModel.used]
/// exceeds included. Optional forecast and overage captions sit under the bar.
class QuotaMeter extends StatelessWidget {
  const QuotaMeter({
    super.key,
    required this.model,
    this.formatValue,
  });

  final QuotaMeterModel model;
  final String Function(int value)? formatValue;

  @visibleForTesting
  static const warnRatio = 0.8;

  @override
  Widget build(BuildContext context) {
    final spacing = context.zylvaniSpacing;
    final colors = context.zylvaniColors;
    final typography = context.zylvaniTypography;
    final used = model.used;
    final included = model.included;
    final ratio = included <= 0 ? 0.0 : (used / included).clamp(0.0, 1.0);
    final over = included > 0 && used > included;
    final warn = !over && included > 0 && used / included >= warnRatio;
    final barColor = over
        ? colors.dangerFg
        : warn
        ? colors.warningFg
        : colors.accent;

    final format = formatValue ?? formatCompactNumber;
    final valueLabel = '${format(used)} of ${format(included)}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                model.label,
                style: typography.labelSm.copyWith(color: colors.fgMuted),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            SizedBox(width: spacing.s2),
            Text(
              valueLabel,
              style: typography.labelSm.copyWith(
                color: colors.fg,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        SizedBox(height: spacing.s2),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            key: const Key('quota-meter-bar'),
            value: ratio,
            minHeight: 6,
            backgroundColor: colors.bgMuted,
            color: barColor,
          ),
        ),
        if (model.forecastCaption != null || model.overageCaption != null) ...[
          SizedBox(height: spacing.s2),
          if (model.forecastCaption != null)
            Text(
              model.forecastCaption!,
              style: typography.caption.copyWith(color: colors.fgSubtle),
            ),
          if (model.overageCaption != null) ...[
            if (model.forecastCaption != null) SizedBox(height: spacing.s1),
            Text(
              model.overageCaption!,
              style: typography.caption.copyWith(
                color: over ? colors.dangerFg : colors.fgSubtle,
              ),
            ),
          ],
        ],
      ],
    );
  }
}
