import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../theme/tokens/measure.dart';
import 'app_progress_bar.dart';

/// Delivery, fulfilment, completion, or quota progress metric.
///
/// Shows a [label] with a value readout (a percentage by default, or a custom
/// [valueLabel] such as `12 / 20 delivered`) above a rounded track and a
/// semantic fill, plus an optional [subtitle] and [trailingNote].
///
/// [value] is a fraction in `0.0..1.0`. Values outside that range are clamped,
/// and `NaN` or infinite values render as `0`.
///
/// The header row keeps the label and readout on one line with ellipsis, and
/// stacks them when large text scales leave too little room, so it never
/// overflows at 320 px / 390 px or 2x text.
class AppProgressMetricBar extends StatelessWidget {
  const AppProgressMetricBar({
    super.key,
    required this.label,
    required this.value,
    this.valueLabel,
    this.subtitle,
    this.trailingNote,
    this.tone = AppProgressBarTone.accent,
    this.barHeight,
    this.showPercentage = true,
    this.compact = false,
    this.semanticLabel,
    this.semanticsIdentifier,
  });

  /// Builds the bar from a [current] amount out of [total].
  ///
  /// A zero, negative, or non-finite [total] renders as `0`. When
  /// [valueLabel] is omitted the readout shows the percentage, unless
  /// [showPercentage] is false, in which case it shows `current / total`.
  AppProgressMetricBar.fraction({
    super.key,
    required this.label,
    required num current,
    required num total,
    String? valueLabel,
    this.subtitle,
    this.trailingNote,
    this.tone = AppProgressBarTone.accent,
    this.barHeight,
    this.showPercentage = true,
    this.compact = false,
    this.semanticLabel,
    this.semanticsIdentifier,
  }) : value = _fraction(current, total),
       valueLabel =
           valueLabel ??
           (showPercentage
               ? null
               : '${_formatAmount(current)} / ${_formatAmount(total)}');

  final String label;

  /// Fraction complete in `0.0..1.0`. Clamped; `NaN` and infinities become 0.
  final double value;

  /// Custom readout shown at the end of the header instead of the percentage.
  final String? valueLabel;

  /// Optional supporting text under the header.
  final String? subtitle;

  /// Optional note under the bar, for example `3 remaining`.
  final String? trailingNote;

  /// Semantic tone of the fill. Reuses [AppProgressBarTone].
  final AppProgressBarTone tone;

  /// Track height. Defaults to 8, or 6 when [compact].
  final double? barHeight;

  /// Whether to show the rounded percentage when [valueLabel] is null.
  final bool showPercentage;

  /// Tighter spacing and a thinner bar for dense lists and cards.
  final bool compact;

  /// Accessible name. Defaults to [label].
  final String? semanticLabel;

  /// Stable walk locator, e.g. `contract-fulfilment`.
  final String? semanticsIdentifier;

  /// Key of the filled portion, for tests.
  static const Key fillKey = Key('app-progress-metric-bar-fill');

  /// Returns [value] clamped to `0.0..1.0`, mapping non-finite input to 0.
  static double clampValue(double value) {
    if (!value.isFinite) return 0;
    return value.clamp(0.0, 1.0).toDouble();
  }

  static double _fraction(num current, num total) {
    final c = current.toDouble();
    final t = total.toDouble();
    if (!c.isFinite || !t.isFinite || t <= 0) return 0;
    return clampValue(c / t);
  }

  static String _formatAmount(num amount) {
    final d = amount.toDouble();
    if (!d.isFinite) return '0';
    if (d == d.roundToDouble()) return d.toInt().toString();
    return d.toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final clamped = clampValue(value);
    final percent = (clamped * 100).round();
    final percentText = '$percent%';
    final readout = valueLabel ?? (showPercentage ? percentText : null);

    final fillColor = switch (tone) {
      AppProgressBarTone.accent => colors.accent,
      AppProgressBarTone.success => colors.success,
      AppProgressBarTone.warning => colors.warn,
      AppProgressBarTone.danger => colors.error,
    };

    final labelStyle = (compact ? type.caption : type.labelSm).copyWith(
      color: colors.textMuted,
      fontWeight: FontWeight.w500,
    );
    final readoutStyle = (compact ? type.caption : type.labelSm).copyWith(
      color: colors.text,
      fontWeight: FontWeight.w600,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final noteStyle = type.caption.copyWith(color: colors.textSubtle);

    final labelText = Text(
      label,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
      style: labelStyle,
    );
    final readoutText = readout == null
        ? null
        : Text(
            readout,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: readoutStyle,
          );

    final gap = compact ? ZylvaniSpace.xxs : 6.0;
    final height = barHeight ?? (compact ? 6.0 : 8.0);
    final radius = BorderRadius.circular(theme.radii.full);

    final spokenValue = [
      ?valueLabel,
      percentText,
      ?subtitle,
      ?trailingNote,
    ].join(', ');

    return ZylvaniTestSemantics(
      identifier: semanticsIdentifier,
      label: semanticLabel ?? label,
      value: spokenValue,
      // The bar is not interactive, so merge the visible texts into one node
      // instead of announcing the label twice.
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                if (readoutText == null) return labelText;
                final scaler = MediaQuery.textScalerOf(context);
                final direction = Directionality.of(context);
                double measure(String text, TextStyle style) {
                  final painter = TextPainter(
                    text: TextSpan(text: text, style: style),
                    textDirection: direction,
                    textScaler: scaler,
                    maxLines: 1,
                  )..layout();
                  final width = painter.width;
                  painter.dispose();
                  return width;
                }

                final needed =
                    measure(label, labelStyle) +
                    measure(readout!, readoutStyle) +
                    ZylvaniSpace.xs;
                final stack =
                    constraints.hasBoundedWidth &&
                    needed > constraints.maxWidth &&
                    scaler.scale(14) > 18;
                if (stack) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      labelText,
                      const SizedBox(height: 2),
                      readoutText,
                    ],
                  );
                }
                // The label takes the leading space and the readout is a
                // non-flex child, so the readout always ends at the trailing
                // edge. The readout is capped at the full width so a very long
                // value ellipsizes instead of overflowing.
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(child: labelText),
                    const SizedBox(width: ZylvaniSpace.xs),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: constraints.hasBoundedWidth
                            ? (constraints.maxWidth - ZylvaniSpace.xs).clamp(
                                0.0,
                                double.infinity,
                              )
                            : double.infinity,
                      ),
                      child: readoutText,
                    ),
                  ],
                );
              },
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 2),
              Text(
                subtitle!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: noteStyle,
              ),
            ],
            SizedBox(height: gap),
            ClipRRect(
              borderRadius: radius,
              child: SizedBox(
                height: height,
                child: ColoredBox(
                  color: colors.raised,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final maxWidth = constraints.maxWidth;
                      final fillWidth = maxWidth.isFinite
                          ? maxWidth * clamped
                          : 0.0;
                      return Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: SizedBox(
                          key: fillKey,
                          width: fillWidth,
                          height: height,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: fillColor,
                              borderRadius: radius,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            if (trailingNote != null) ...[
              SizedBox(height: compact ? 2 : ZylvaniSpace.xxs),
              Text(
                trailingNote!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: noteStyle,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
