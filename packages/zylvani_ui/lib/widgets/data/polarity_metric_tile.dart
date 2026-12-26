import 'package:flutter/material.dart';

import '../../theme/zylvani_tokens.dart';
import 'metric_stat.dart';

/// Stat tile whose delta colour follows [MetricPolarity].
///
/// An empty baseline renders an em dash. A baseline below 20 renders the
/// absolute change instead of a percentage.
@Deprecated('Use AppMetricTile instead; will be removed in v1.0.0.')
class PolarityMetricTile extends StatelessWidget {
  const PolarityMetricTile({
    super.key,
    required this.label,
    required this.value,
    this.change,
    this.baseline,
    this.polarity = MetricPolarity.neutral,
    this.comparison,
  });

  final String label;
  final String value;
  final num? change;
  final num? baseline;
  final MetricPolarity polarity;
  final String? comparison;

  @override
  Widget build(BuildContext context) {
    final delta = _deltaLabel();
    return MetricStat(
      label: label,
      value: value,
      hint: comparison,
      deltaLabel: delta.$1,
      deltaTone: delta.$2,
    );
  }

  (String?, MetricDeltaTone) _deltaLabel() {
    if (baseline == null || baseline == 0) {
      return ('—', MetricDeltaTone.neutral);
    }
    if (change == null || change == 0 || polarity == MetricPolarity.neutral) {
      return (
        baseline != null && baseline! < 20 && change != null
            ? '${change!.abs()} from $baseline'
            : change == null
            ? null
            : '0%',
        MetricDeltaTone.neutral,
      );
    }
    final good = polarity == MetricPolarity.higherIsBetter
        ? change! > 0
        : change! < 0;
    final tone = good ? MetricDeltaTone.up : MetricDeltaTone.down;
    if (baseline! < 20) {
      final arrow = change! > 0
          ? '↑'
          : change! < 0
          ? '↓'
          : '';
      return ('$arrow ${change!.abs()} from $baseline', tone);
    }
    final pct = (change! / baseline!) * 100;
    final arrow = pct > 0
        ? '↑'
        : pct < 0
        ? '↓'
        : '';
    return ('$arrow ${pct.abs().toStringAsFixed(1)}%', tone);
  }
}
