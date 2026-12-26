import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../buttons/zylvani_interactive_surface.dart';
import '../feedback/app_help_content.dart';
import '../feedback/app_help_tip.dart';
import '../layout/zylvani_layout.dart';
import '../../theme/zylvani_tokens.dart' as v22;

enum MetricDeltaTone { up, down, neutral }

/// v2.2 honest delta copy: "—" without a baseline, an absolute change when
/// the baseline is under [minBaseline], otherwise a rounded percentage.
String metricDeltaLabel(num current, num? previous, {num minBaseline = 20}) {
  if (previous == null || previous == 0) return '—';
  final change = current - previous;
  final arrow = change > 0 ? '↑' : (change < 0 ? '↓' : '');
  if (previous < minBaseline) {
    return '$arrow ${change.abs()} from $previous'.trim();
  }
  final pct = (change / previous * 100).abs().round();
  return '$arrow $pct% vs prior window'.trim();
}

@Deprecated('Use AppMetricTile instead; will be removed in v1.0.0.')
class MetricStat extends StatelessWidget {
  const MetricStat({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.hint,
    this.footnote,
    this.help,
    this.helpContent,
    this.deltaLabel,
    this.deltaTone = MetricDeltaTone.neutral,
    this.onTap,
    this.valueColor,
    this.hintTooltip,
    this.current,
    this.previous,
    this.polarity,
  });

  /// When [polarity] and [current] are set, the delta label and colour are
  /// derived (v2.2 `MetricPolarity`) and override [deltaLabel]/[deltaTone].
  final num? current;
  final num? previous;
  final v22.MetricPolarity? polarity;

  final String label;
  final String value;
  final IconData? icon;
  final String? hint;

  /// Replaces [hint] when the comparison line needs a link.
  final Widget? footnote;
  final String? help;
  final AppHelpContent? helpContent;
  final String? deltaLabel;
  final MetricDeltaTone deltaTone;
  final VoidCallback? onTap;
  final Color? valueColor;
  final String? hintTooltip;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final typography = context.zylvaniTypography;
    final spacing = context.zylvaniSpacing;
    final radii = context.zylvaniRadii;
    final phone = context.zylvaniLayout.preferPhoneLayout;
    final pad = spacing.s3;
    final valueStyle = (phone ? typography.metricSm : typography.metric)
        .copyWith(
          fontFeatures: const [FontFeature.tabularFigures()],
        );

    final derived = polarity != null && current != null;
    final hasPriorWindow = previous != null && previous != 0;
    String? deltaLabel = derived
        ? (hasPriorWindow ? metricDeltaLabel(current!, previous) : null)
        : this.deltaLabel;
    if (deltaLabel == '—') deltaLabel = null;
    final deltaColor = derived
        ? (previous == null || previous == 0
              ? colors.fgMuted
              : v22.deltaColor(
                  context.tColors,
                  change: current! - previous!,
                  polarity: polarity!,
                  baseline: previous,
                ))
        : switch (deltaTone) {
            MetricDeltaTone.up => colors.successFg,
            MetricDeltaTone.down => colors.dangerFg,
            MetricDeltaTone.neutral => colors.fgMuted,
          };

    final card = Container(
      width: double.infinity,
      padding: EdgeInsets.all(pad),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: radii.mdAll,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: colors.fgMuted),
                SizedBox(width: spacing.s1),
              ],
              Expanded(
                child: Text(
                  label,
                  style: typography.labelSm.copyWith(color: colors.fgMuted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (AppHelpContent.resolve(help: help, helpContent: helpContent)
                  case final tip?)
                AppHelpTip.fromContent(tip),
            ],
          ),
          SizedBox(height: spacing.s1),
          _valueZone(
            colors: colors,
            typography: typography,
            spacing: spacing,
            valueStyle: valueStyle,
            deltaColor: deltaColor,
            deltaLabel: deltaLabel,
          ),
          if (footnote != null) ...[
            SizedBox(height: spacing.s1),
            footnote!,
          ],
        ],
      ),
    );

    if (onTap == null) return card;
    return ZylvaniInteractiveSurface(
      onTap: onTap,
      borderRadius: radii.mdAll,
      borderWidth: 0,
      restingColor: Colors.transparent,
      hoverColor: colors.bgRaised,
      pressedColor: colors.bgRaised,
      semanticLabel: '$label: $value',
      semanticButton: true,
      child: card,
    );
  }

  Widget _valueZone({
    required ZylvaniColors colors,
    required ZylvaniTypography typography,
    required ZylvaniSpacing spacing,
    required TextStyle valueStyle,
    required Color deltaColor,
    required String? deltaLabel,
  }) {
    final valueAndHint = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: spacing.s2,
          runSpacing: spacing.s1,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            // Scale a long value ("2.5 MB / 10 GB") down to fit the tile
            // rather than ellipsising the part that matters.
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                value,
                style: valueColor == null
                    ? valueStyle
                    : valueStyle.copyWith(color: valueColor),
                maxLines: 1,
              ),
            ),
            if (deltaLabel != null)
              Text(
                deltaLabel,
                style: typography.labelSm.copyWith(color: deltaColor),
              ),
          ],
        ),
        if (footnote == null && hint != null) ...[
          SizedBox(height: spacing.s1),
          Text(
            hint!,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: typography.labelSm.copyWith(color: colors.fgSubtle),
          ),
        ],
      ],
    );
    final message = hintTooltip ?? hint;
    if (message == null) return valueAndHint;
    return Tooltip(message: message, child: valueAndHint);
  }
}
