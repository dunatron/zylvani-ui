import 'package:flutter/material.dart';

import '../../foundation/compact_number.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../typography/app_text.dart';

class CostBreakdownRow {
  const CostBreakdownRow({
    required this.label,
    required this.amountCents,
    this.hint,
  });

  final String label;
  final int amountCents;
  final String? hint;
}

/// Labeled amount rows with an emphasized total.
class CostBreakdown extends StatelessWidget {
  const CostBreakdown({
    super.key,
    required this.rows,
    required this.totalCents,
    this.totalLabel = 'Estimated total',
    this.formatMoney = formatCompactUsdCents,
  });

  final List<CostBreakdownRow> rows;
  final int totalCents;
  final String totalLabel;
  final String Function(int cents) formatMoney;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final spacing = context.zylvaniSpacing;
    final typography = context.zylvaniTypography;

    return Container(
      padding: EdgeInsets.all(spacing.s4),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: radii.mdAll,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) SizedBox(height: spacing.s3),
            _Row(
              label: rows[i].label,
              value: formatMoney(rows[i].amountCents),
              hint: rows[i].hint,
              valueStyle: typography.body,
              labelColor: colors.fgMuted,
            ),
          ],
          Padding(
            padding: EdgeInsets.symmetric(vertical: spacing.s3),
            child: Divider(height: 1, color: colors.border),
          ),
          _Row(
            label: totalLabel,
            value: formatMoney(totalCents),
            valueStyle: typography.title,
            labelColor: colors.fg,
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.label,
    required this.value,
    required this.valueStyle,
    required this.labelColor,
    this.hint,
  });

  final String label;
  final String value;
  final TextStyle valueStyle;
  final Color labelColor;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final typography = context.zylvaniTypography;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: typography.body.copyWith(color: labelColor)),
              if (hint != null) AppText.labelSm(hint!, color: colors.fgSubtle),
            ],
          ),
        ),
        Text(value, style: valueStyle),
      ],
    );
  }
}
