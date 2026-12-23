import 'package:flutter/material.dart';

/// Semantic tone used for telemetry overlays (thresholds, annotations, facets).
enum ZylvaniTelemetryTone { neutral, info, success, warning, danger, accent }

/// Single timestamped numeric sample for time-series visualizations.
///
/// A `null` [value] represents an explicit data gap so charts break lines
/// instead of misleadingly interpolating across missing intervals.
@immutable
class ZylvaniTimePoint {
  const ZylvaniTimePoint({required this.timestamp, required this.value});

  final DateTime timestamp;
  final double? value;
}

/// Horizontal threshold line (SLO, warning, or critical bound) rendered across
/// time-series charts.
@immutable
class ZylvaniThresholdLine {
  const ZylvaniThresholdLine({
    required this.value,
    required this.label,
    this.tone = ZylvaniTelemetryTone.warning,
    this.dashed = true,
  });

  final double value;
  final String label;
  final ZylvaniTelemetryTone tone;
  final bool dashed;
}

/// Vertical event marker (deploy, release, incident, or config change)
/// rendered across time-series charts and histograms.
@immutable
class ZylvaniTimeAnnotation {
  const ZylvaniTimeAnnotation({
    required this.id,
    required this.timestamp,
    required this.label,
    this.subtitle,
    this.tone = ZylvaniTelemetryTone.info,
  });

  final String id;
  final DateTime timestamp;
  final String label;
  final String? subtitle;
  final ZylvaniTelemetryTone tone;
}

/// Downsamples [points] to at most [targetCount] points using the
/// Largest-Triangle-Three-Buckets (LTTB) algorithm while preserving null-gap
/// boundaries so charts never interpolate across missing intervals.
///
/// Runs in O(n) time with minimal allocations and preserves sharp spikes and
/// local extrema on 50k+ point series.
List<ZylvaniTimePoint> lttbDownsample(
  List<ZylvaniTimePoint> points,
  int targetCount,
) {
  if (targetCount < 3 || points.length <= targetCount) {
    return List<ZylvaniTimePoint>.unmodifiable(points);
  }

  // Split into contiguous non-null runs, recording gap sentinels between runs.
  final runs = <List<ZylvaniTimePoint>>[];
  final gapSentinels = <ZylvaniTimePoint>[];
  var current = <ZylvaniTimePoint>[];
  ZylvaniTimePoint? pendingGap;

  for (var i = 0; i < points.length; i++) {
    final p = points[i];
    if (p.value == null) {
      if (current.isNotEmpty) {
        runs.add(current);
        current = <ZylvaniTimePoint>[];
        pendingGap = p;
      }
    } else {
      if (pendingGap != null) {
        gapSentinels.add(pendingGap);
        pendingGap = null;
      }
      current.add(p);
    }
  }
  if (current.isNotEmpty) {
    runs.add(current);
  }

  if (runs.isEmpty) {
    return List<ZylvaniTimePoint>.unmodifiable(points.take(targetCount));
  }

  if (runs.length == 1) {
    return _lttbContiguous(runs.first, targetCount);
  }

  final totalNonNull = runs.fold<int>(0, (sum, r) => sum + r.length);
  final availableBudget = (targetCount - gapSentinels.length).clamp(
    runs.length * 2,
    totalNonNull,
  );
  final result = <ZylvaniTimePoint>[];

  for (var rIndex = 0; rIndex < runs.length; rIndex++) {
    if (rIndex > 0 && rIndex - 1 < gapSentinels.length) {
      result.add(gapSentinels[rIndex - 1]);
    }
    final run = runs[rIndex];
    final proportional = ((run.length / totalNonNull) * availableBudget)
        .round();
    final runTarget = proportional.clamp(2, run.length);
    result.addAll(_lttbContiguous(run, runTarget));
  }

  return List<ZylvaniTimePoint>.unmodifiable(result);
}

List<ZylvaniTimePoint> _lttbContiguous(
  List<ZylvaniTimePoint> data,
  int threshold,
) {
  final n = data.length;
  if (threshold >= n || threshold <= 2) {
    if (n <= 2) return data;
    if (threshold <= 2) return <ZylvaniTimePoint>[data.first, data.last];
    return data;
  }

  final sampled = List<ZylvaniTimePoint>.filled(threshold, data.first);
  final bucketSize = (n - 2) / (threshold - 2);

  var a = 0; // Index of previously selected point.
  sampled[0] = data[0];

  for (var i = 0; i < threshold - 2; i++) {
    // Next bucket bounds for average point C.
    final nextStart = ((i + 1) * bucketSize).floor() + 1;
    var nextEnd = ((i + 2) * bucketSize).floor() + 1;
    if (nextEnd > n) nextEnd = n;

    double avgX = 0;
    double avgY = 0;
    final nextLen = nextEnd - nextStart;
    if (nextLen > 0) {
      for (var j = nextStart; j < nextEnd; j++) {
        avgX += data[j].timestamp.microsecondsSinceEpoch.toDouble();
        avgY += data[j].value!;
      }
      avgX /= nextLen;
      avgY /= nextLen;
    } else {
      avgX = data[n - 1].timestamp.microsecondsSinceEpoch.toDouble();
      avgY = data[n - 1].value!;
    }

    // Current bucket bounds.
    final rangeOffs = (i * bucketSize).floor() + 1;
    var rangeTo = ((i + 1) * bucketSize).floor() + 1;
    if (rangeTo > n - 1) rangeTo = n - 1;

    final pointAX = data[a].timestamp.microsecondsSinceEpoch.toDouble();
    final pointAY = data[a].value!;

    double maxArea = -1.0;
    var maxAreaIndex = rangeOffs;

    for (var j = rangeOffs; j < rangeTo; j++) {
      final bx = data[j].timestamp.microsecondsSinceEpoch.toDouble();
      final by = data[j].value!;
      final area =
          ((pointAX - avgX) * (by - pointAY) -
                  (pointAX - bx) * (avgY - pointAY))
              .abs();
      if (area > maxArea) {
        maxArea = area;
        maxAreaIndex = j;
      }
    }

    sampled[i + 1] = data[maxAreaIndex];
    a = maxAreaIndex;
  }

  sampled[threshold - 1] = data[n - 1];
  return sampled;
}
