import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/zylvani_tokens.dart';
import '../buttons/zylvani_interactive_surface.dart';
import '../feedback/app_skeleton.dart';
import 'app_sparkline.dart';

/// Direction of a metric's delta relative to its baseline.
enum AppMetricTrend { up, down, neutral }

/// Whether an upward delta is desirable, undesirable, or purely informational.
enum AppMetricPolarity { higherIsBetter, lowerIsBetter, neutral }

/// Compact KPI metric tile with a formatted value, optional unit, semantic
/// delta pill, inline [AppSparkline], subtitle/freshness metadata, skeleton
/// loading state, and optional tap interaction.
class AppMetricTile extends StatelessWidget {
  const AppMetricTile({
    super.key,
    required this.label,
    required this.value,
    this.unit,
    this.delta,
    this.trend = AppMetricTrend.neutral,
    this.polarity = AppMetricPolarity.higherIsBetter,
    this.sparklineValues,
    this.sparklineHeight = 28,
    this.subtitle,
    this.freshness,
    this.icon,
    this.loading = false,
    this.onTap,
    this.semanticsIdentifier,
  });

  /// Short metric title (for example, "Error rate" or "Active sessions").
  final String label;

  /// Pre-formatted primary value (for example, "99.94" or "12.4k").
  final String value;

  /// Optional unit suffix rendered next to [value] (for example, "%", "ms").
  final String? unit;

  /// Optional formatted change string (for example, "+4.2%" or "18ms").
  final String? delta;

  /// Direction of [delta].
  final AppMetricTrend trend;

  /// Semantic polarity mapping [trend] to positive, negative, or neutral tint.
  final AppMetricPolarity polarity;

  /// Optional inline sparkline series (renders when at least two points exist).
  final List<double>? sparklineValues;

  /// Height of the inline [AppSparkline] when [sparklineValues] is provided.
  final double sparklineHeight;

  /// Secondary helper caption (for example, "vs previous 24h").
  final String? subtitle;

  /// Optional freshness pill in the header (for example, "Live", "2m ago").
  final String? freshness;

  /// Optional leading icon beside [label].
  final IconData? icon;

  /// Renders a pulsing skeleton matching the tile layout when true.
  final bool loading;

  /// Optional tap callback making the entire tile interactive.
  final VoidCallback? onTap;

  /// Optional accessibility/test identifier.
  final String? semanticsIdentifier;

  bool? get _isPositive {
    if (trend == AppMetricTrend.neutral ||
        polarity == AppMetricPolarity.neutral) {
      return null;
    }
    return polarity == AppMetricPolarity.higherIsBetter
        ? trend == AppMetricTrend.up
        : trend == AppMetricTrend.down;
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final spacing = theme.spacing;
    final radii = theme.radii;
    final typography = theme.typography;

    final padding = EdgeInsets.all(spacing.s4);
    final content = loading
        ? _buildSkeleton(spacing)
        : _buildContent(colors, spacing, radii, typography);

    if (onTap != null && !loading) {
      return ZylvaniInteractiveSurface(
        onTap: onTap,
        borderRadius: radii.mdAll,
        padding: padding,
        restingColor: colors.surface,
        hoverColor: colors.raised,
        restingBorderColor: colors.border,
        hoverBorderColor: colors.borderStrong,
        semanticsIdentifier: semanticsIdentifier,
        semanticLabel: _semanticLabel,
        child: content,
      );
    }

    return ZylvaniTestSemantics(
      container: true,
      explicitChildNodes: true,
      identifier: semanticsIdentifier,
      label: loading ? '$label loading' : _semanticLabel,
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: radii.mdAll,
          border: Border.all(color: colors.border),
        ),
        child: content,
      ),
    );
  }

  String get _semanticLabel {
    final parts = <String>[
      label,
      unit != null && unit!.isNotEmpty ? '$value $unit' : value,
      if (delta != null && delta!.isNotEmpty) delta!,
      if (subtitle != null && subtitle!.isNotEmpty) subtitle!,
      if (freshness != null && freshness!.isNotEmpty) freshness!,
    ];
    return parts.join(', ');
  }

  Widget _buildSkeleton(ZylvaniSpacing spacing) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Row(
          children: [
            Expanded(child: AppSkeleton.line(width: 96, height: 12)),
            SizedBox(width: 8),
            AppSkeleton.line(width: 40, height: 12),
          ],
        ),
        SizedBox(height: spacing.s3),
        const AppSkeleton.line(width: 120, height: 24),
        if (sparklineValues != null) ...[
          SizedBox(height: spacing.s3),
          AppSkeleton.box(height: sparklineHeight),
        ],
        SizedBox(height: spacing.s2),
        const AppSkeleton.line(width: 84, height: 11),
      ],
    );
  }

  Widget _buildContent(
    ZylvaniSemanticColors colors,
    ZylvaniSpacing spacing,
    ZylvaniRadii radii,
    ZylvaniTypography typography,
  ) {
    final positive = _isPositive;
    final Color deltaFg;
    final Color deltaBg;
    final AppSparklineTone sparkTone;
    if (positive == true) {
      deltaFg = colors.success;
      deltaBg = colors.successBg;
      sparkTone = AppSparklineTone.positive;
    } else if (positive == false) {
      deltaFg = colors.error;
      deltaBg = colors.errorBg;
      sparkTone = AppSparklineTone.negative;
    } else {
      deltaFg = colors.textMuted;
      deltaBg = colors.muted;
      sparkTone = AppSparklineTone.accent;
    }

    final trendGlyph = switch (trend) {
      AppMetricTrend.up => '↑',
      AppMetricTrend.down => '↓',
      AppMetricTrend.neutral => '',
    };

    final hasSparkline =
        sparklineValues != null && sparklineValues!.length >= 2;
    final hasFooter =
        (delta != null && delta!.isNotEmpty) ||
        (subtitle != null && subtitle!.isNotEmpty);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: colors.textMuted),
              SizedBox(width: spacing.s2),
            ],
            Expanded(
              child: Text(
                label,
                style: typography.labelSm.copyWith(color: colors.textMuted),
              ),
            ),
            if (freshness != null && freshness!.isNotEmpty) ...[
              SizedBox(width: spacing.s2),
              Flexible(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: colors.muted,
                      borderRadius: radii.smAll,
                      border: Border.all(color: colors.borderSubtle),
                    ),
                    child: Text(
                      freshness!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: typography.caption.copyWith(
                        color: colors.textMuted,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        SizedBox(height: spacing.s2),
        Builder(
          builder: (context) {
            final valueStyle = typography.metric.copyWith(
              color: colors.text,
              fontFeatures: const [FontFeature.tabularFigures()],
            );
            final unitText = unit != null && unit!.isNotEmpty
                ? Text(
                    unit!,
                    style: typography.labelSm.copyWith(color: colors.textMuted),
                  )
                : null;
            if (RegExp(r'[0-9]').hasMatch(value)) {
              // Keep numbers, especially money, together and fully visible.
              return FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart.resolve(
                  Directionality.of(context),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      value,
                      maxLines: 1,
                      softWrap: false,
                      style: valueStyle,
                    ),
                    if (unitText != null) ...[
                      const SizedBox(width: 4),
                      unitText,
                    ],
                  ],
                ),
              );
            }
            return Wrap(
              spacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(value, style: valueStyle),
                ?unitText,
              ],
            );
          },
        ),
        if (hasSparkline) ...[
          SizedBox(height: spacing.s3),
          AppSparkline(
            values: sparklineValues!,
            tone: sparkTone,
            height: sparklineHeight,
            interactive: false,
          ),
        ],
        if (hasFooter) ...[
          SizedBox(height: spacing.s3),
          Row(
            children: [
              if (delta != null && delta!.isNotEmpty) ...[
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: deltaBg,
                      borderRadius: radii.smAll,
                    ),
                    child: Text(
                      trendGlyph.isEmpty ? delta! : '$trendGlyph $delta',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: typography.captionStrong.copyWith(
                        color: deltaFg,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
                if (subtitle != null && subtitle!.isNotEmpty)
                  SizedBox(width: spacing.s2),
              ],
              if (subtitle != null && subtitle!.isNotEmpty)
                Expanded(
                  child: Text(
                    subtitle!,
                    style: typography.caption.copyWith(
                      color: colors.textSubtle,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
