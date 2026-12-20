import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../dataviz/chart_hover_overlay.dart';
import 'lttb_downsample.dart';
import 'time_domain_controller.dart';
import '../dataviz/app_chart_state.dart';

/// Single 2D cell inside [AppHeatmap].
@immutable
class ZylvaniHeatmapBucket {
  const ZylvaniHeatmapBucket({
    required this.timeIndex,
    required this.valueIndex,
    required this.count,
    this.timestamp,
    this.minValue,
    this.maxValue,
  });

  final int timeIndex;
  final int valueIndex;
  final double count;
  final DateTime? timestamp;
  final double? minValue;
  final double? maxValue;
}

/// Rectangular selection emitted by [AppHeatmap.onSelectRegion].
@immutable
class ZylvaniHeatmapRegion {
  const ZylvaniHeatmapRegion({
    required this.startTimeIndex,
    required this.endTimeIndex,
    required this.startValueIndex,
    required this.endValueIndex,
  });

  final int startTimeIndex;
  final int endTimeIndex;
  final int startValueIndex;
  final int endValueIndex;
}

/// Optional percentile overlay polyline (p50, p95, p99) plotted over
/// [AppHeatmap]. Values are expressed in fractional Y-bin coordinates
/// (`0.0` at bottom bin .. `valueLabels.length` at top) or normalized
/// `0.0..1.0` when [normalized] is true.
@immutable
class ZylvaniHeatmapPercentileSeries {
  const ZylvaniHeatmapPercentileSeries({
    required this.label,
    required this.values,
    this.tone = ZylvaniTelemetryTone.accent,
    this.normalized = true,
  });

  final String label;
  final List<double?> values;
  final ZylvaniTelemetryTone tone;
  final bool normalized;
}

/// 2D latency/density heatmap rendered in a single [CustomPaint] inside a
/// [RepaintBoundary] using a Warm Obsidian sequential intensity ramp derived
/// from semantic theme tokens, with interactive hover crosshair, percentile
/// overlays (p50/p95/p99), drag-to-select region callback, and optional
/// [ZylvaniTimeDomainController] hover sync.
class AppHeatmap extends StatefulWidget {
  const AppHeatmap({
    super.key,
    required this.timeLabels,
    required this.valueLabels,
    required this.buckets,
    this.percentiles = const <ZylvaniHeatmapPercentileSeries>[],
    this.controller,
    this.onSelectRegion,
    this.height = 188,
    this.title,
    this.semanticsIdentifier,
    this.loading = false,
    this.error,
    this.onRetry,
    this.emptyTitle,
    this.emptyBody,
  });

  final List<String> timeLabels;
  final List<String> valueLabels;
  final List<ZylvaniHeatmapBucket> buckets;
  final List<ZylvaniHeatmapPercentileSeries> percentiles;
  final ZylvaniTimeDomainController? controller;
  final ValueChanged<ZylvaniHeatmapRegion>? onSelectRegion;
  final double height;
  final String? title;
  final String? semanticsIdentifier;

  /// Cold-load placeholder. When true, the plot is replaced by the shared
  /// chart skeleton and empty/error data is ignored.
  final bool loading;

  /// Recoverable failure copy. When non-null, the plot is replaced by the
  /// shared chart error state.
  final String? error;

  /// Retry for [error].
  final VoidCallback? onRetry;

  /// Overrides the default empty title.
  final String? emptyTitle;

  /// Overrides the default empty body.
  final String? emptyBody;

  @override
  State<AppHeatmap> createState() => _AppHeatmapState();
}

class _AppHeatmapState extends State<AppHeatmap> {
  static const double _yAxisWidth = 48.0;
  static const double _xAxisHeight = 22.0;
  static const double _topPad = 8.0;
  static const double _rightPad = 8.0;

  int? _hoverTimeIdx;
  int? _hoverValueIdx;
  Offset? _hoverPosition;
  (int, int)? _dragAnchorCell;
  (int, int)? _dragCurrentCell;

  late Map<(int, int), ZylvaniHeatmapBucket> _bucketMap;
  double _maxCount = 1.0;

  @override
  void initState() {
    super.initState();
    _indexBuckets();
  }

  @override
  void didUpdateWidget(covariant AppHeatmap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.buckets, widget.buckets)) {
      _indexBuckets();
    }
  }

  void _indexBuckets() {
    final map = <(int, int), ZylvaniHeatmapBucket>{};
    var maxC = 1.0;
    for (final b in widget.buckets) {
      map[(b.timeIndex, b.valueIndex)] = b;
      if (b.count > maxC) maxC = b.count;
    }
    _bucketMap = map;
    _maxCount = maxC;
  }

  (int, int)? _cellAt(Offset localPos, Size size) {
    final cols = widget.timeLabels.length;
    final rows = widget.valueLabels.length;
    if (cols == 0 || rows == 0) return null;
    final plotW = math.max(1.0, size.width - _yAxisWidth - _rightPad);
    final plotH = math.max(1.0, size.height - _topPad - _xAxisHeight);
    final rx = localPos.dx - _yAxisWidth;
    final ry = localPos.dy - _topPad;
    if (rx < 0 || rx > plotW || ry < 0 || ry > plotH) return null;
    final col = ((rx / plotW) * cols).floor().clamp(0, cols - 1);
    final rowFromTop = ((ry / plotH) * rows).floor().clamp(0, rows - 1);
    final valueIdx = (rows - 1) - rowFromTop;
    return (col, valueIdx);
  }

  void _syncControllerHover(int? col) {
    final ctrl = widget.controller;
    if (ctrl == null) return;
    if (col == null || widget.timeLabels.isEmpty) {
      ctrl.setHoverTime(null);
      return;
    }
    final frac = (col + 0.5) / widget.timeLabels.length;
    ctrl.setHoverTime(ctrl.timeForFraction(frac));
  }

  @override
  Widget build(BuildContext context) {
    final placeholder = AppChartStateView.maybe(
      loading: widget.loading,
      error: widget.error,
      empty:
          widget.buckets.isEmpty ||
          widget.timeLabels.isEmpty ||
          widget.valueLabels.isEmpty,
      height: widget.height,
      emptyTitle: widget.emptyTitle ?? 'No density',
      emptyBody: widget.emptyBody ?? 'No heatmap cells in this window.',
      onRetry: widget.onRetry,
      semanticsIdentifier: widget.semanticsIdentifier,
    );
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;

    final hoveredBucket = (_hoverTimeIdx != null && _hoverValueIdx != null)
        ? _bucketMap[(_hoverTimeIdx!, _hoverValueIdx!)]
        : null;

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'zylvani.telemetry.heatmap',
      label: widget.title ?? 'Latency heatmap',
      child: Container(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.md),
          border: Border.all(color: colors.borderSubtle),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.title != null || widget.percentiles.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (widget.title != null)
                      Text(
                        widget.title!,
                        style: type.label.copyWith(color: colors.text),
                      ),
                    Wrap(
                      spacing: 10,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        for (final p in widget.percentiles)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 10,
                                height: 2.5,
                                color: _resolveTone(p.tone, colors),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                p.label,
                                style: type.monoSm.copyWith(
                                  color: colors.textMuted,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            SizedBox(
              height: widget.height,
              child:
                  placeholder ??
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final size = Size(constraints.maxWidth, widget.height);
                      final listenable = widget.controller;
                      Widget buildCanvas() {
                        int? syncedCol;
                        if (listenable?.hoverTime != null &&
                            widget.timeLabels.isNotEmpty) {
                          final f = listenable!.fractionForTime(
                            listenable.hoverTime!,
                          );
                          syncedCol = (f * widget.timeLabels.length)
                              .floor()
                              .clamp(0, widget.timeLabels.length - 1);
                        }
                        return MouseRegion(
                          onHover: (e) {
                            final cell = _cellAt(e.localPosition, size);
                            _hoverPosition = e.localPosition;
                            if (cell?.$1 != _hoverTimeIdx ||
                                cell?.$2 != _hoverValueIdx) {
                              setState(() {
                                _hoverTimeIdx = cell?.$1;
                                _hoverValueIdx = cell?.$2;
                              });
                              _syncControllerHover(cell?.$1);
                            }
                          },
                          onExit: (_) {
                            setState(() {
                              _hoverTimeIdx = null;
                              _hoverValueIdx = null;
                            });
                            _syncControllerHover(null);
                          },
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onPanStart: widget.onSelectRegion == null
                                ? null
                                : (d) {
                                    final c = _cellAt(d.localPosition, size);
                                    if (c != null) {
                                      setState(() {
                                        _dragAnchorCell = c;
                                        _dragCurrentCell = c;
                                      });
                                    }
                                  },
                            onPanUpdate: widget.onSelectRegion == null
                                ? null
                                : (d) {
                                    final c = _cellAt(d.localPosition, size);
                                    if (c != null && _dragAnchorCell != null) {
                                      setState(() => _dragCurrentCell = c);
                                    }
                                  },
                            onPanEnd: widget.onSelectRegion == null
                                ? null
                                : (_) {
                                    final a = _dragAnchorCell;
                                    final b = _dragCurrentCell;
                                    if (a != null && b != null) {
                                      widget.onSelectRegion!(
                                        ZylvaniHeatmapRegion(
                                          startTimeIndex: math.min(a.$1, b.$1),
                                          endTimeIndex: math.max(a.$1, b.$1),
                                          startValueIndex: math.min(a.$2, b.$2),
                                          endValueIndex: math.max(a.$2, b.$2),
                                        ),
                                      );
                                    }
                                    setState(() {
                                      _dragAnchorCell = null;
                                      _dragCurrentCell = null;
                                    });
                                  },
                            child: ChartHoverOverlay(
                              anchor:
                                  _hoverTimeIdx != null &&
                                      _hoverValueIdx != null &&
                                      _hoverTimeIdx! <
                                          widget.timeLabels.length &&
                                      _hoverValueIdx! <
                                          widget.valueLabels.length
                                  ? _hoverPosition
                                  : null,
                              tooltip:
                                  _hoverTimeIdx != null &&
                                      _hoverValueIdx != null &&
                                      _hoverTimeIdx! <
                                          widget.timeLabels.length &&
                                      _hoverValueIdx! <
                                          widget.valueLabels.length
                                  ? ChartTooltipBubble(
                                      title: widget.timeLabels[_hoverTimeIdx!],
                                      rows: [
                                        ChartTooltipRow(
                                          label:
                                              'bin ${widget.valueLabels[_hoverValueIdx!]}',
                                          value: (hoveredBucket?.count ?? 0)
                                              .toStringAsFixed(0),
                                          valueColor: null,
                                        ),
                                      ],
                                    )
                                  : null,
                              child: RepaintBoundary(
                                child: CustomPaint(
                                  size: size,
                                  painter: _HeatmapPainter(
                                    timeLabels: widget.timeLabels,
                                    valueLabels: widget.valueLabels,
                                    bucketMap: _bucketMap,
                                    maxCount: _maxCount,
                                    percentiles: widget.percentiles,
                                    hoverTimeIdx: _hoverTimeIdx ?? syncedCol,
                                    hoverValueIdx: _hoverValueIdx,
                                    dragAnchor: _dragAnchorCell,
                                    dragCurrent: _dragCurrentCell,
                                    colors: colors,
                                    typography: type,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }

                      if (listenable != null) {
                        return AnimatedBuilder(
                          animation: listenable,
                          builder: (_, _) => buildCanvas(),
                        );
                      }
                      return buildCanvas();
                    },
                  ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: colors.raised,
                border: Border(top: BorderSide(color: colors.borderSubtle)),
              ),
              // Hint stays mounted so the footer height never changes;
              // the hovered bucket readout floats in an overlay.
              child: Text(
                widget.onSelectRegion != null
                    ? 'Hover to inspect bucket density · Drag to filter a latency window'
                    : 'Hover to inspect bucket density',
                style: type.caption.copyWith(color: colors.textSubtle),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Color _resolveTone(ZylvaniTelemetryTone tone, ZylvaniSemanticColors colors) =>
    switch (tone) {
      ZylvaniTelemetryTone.neutral => colors.textMuted,
      ZylvaniTelemetryTone.info => colors.info,
      ZylvaniTelemetryTone.success => colors.success,
      ZylvaniTelemetryTone.warning => colors.warn,
      ZylvaniTelemetryTone.danger => colors.error,
      ZylvaniTelemetryTone.accent => colors.accent,
    };

Color _heatmapColor(double t, ZylvaniSemanticColors colors) {
  final clamped = t.clamp(0.0, 1.0);
  if (clamped <= 0.001) return colors.raised;
  if (clamped < 0.35) {
    return Color.lerp(colors.infoBg, colors.info, clamped / 0.35) ??
        colors.info;
  }
  if (clamped < 0.72) {
    return Color.lerp(colors.info, colors.accent, (clamped - 0.35) / 0.37) ??
        colors.accent;
  }
  return Color.lerp(colors.accent, colors.warn, (clamped - 0.72) / 0.28) ??
      colors.warn;
}

class _HeatmapPainter extends CustomPainter {
  _HeatmapPainter({
    required this.timeLabels,
    required this.valueLabels,
    required this.bucketMap,
    required this.maxCount,
    required this.percentiles,
    required this.hoverTimeIdx,
    required this.hoverValueIdx,
    required this.dragAnchor,
    required this.dragCurrent,
    required this.colors,
    required this.typography,
  });

  final List<String> timeLabels;
  final List<String> valueLabels;
  final Map<(int, int), ZylvaniHeatmapBucket> bucketMap;
  final double maxCount;
  final List<ZylvaniHeatmapPercentileSeries> percentiles;
  final int? hoverTimeIdx;
  final int? hoverValueIdx;
  final (int, int)? dragAnchor;
  final (int, int)? dragCurrent;
  final ZylvaniSemanticColors colors;
  final ZylvaniTypography typography;

  @override
  void paint(Canvas canvas, Size size) {
    const yAxisW = 48.0;
    const xAxisH = 22.0;
    const topPad = 8.0;
    const rightPad = 8.0;
    final cols = timeLabels.length;
    final rows = valueLabels.length;
    if (cols == 0 || rows == 0) return;

    final plotW = math.max(1.0, size.width - yAxisW - rightPad);
    final plotH = math.max(1.0, size.height - topPad - xAxisH);
    final cellW = plotW / cols;
    final cellH = plotH / rows;

    // Paint heatmap cells.
    for (var c = 0; c < cols; c++) {
      for (var r = 0; r < rows; r++) {
        final b = bucketMap[(c, r)];
        final intensity = b == null
            ? 0.0
            : (b.count / maxCount).clamp(0.0, 1.0);
        final x = yAxisW + c * cellW;
        final y = topPad + (rows - 1 - r) * cellH;
        final rect = Rect.fromLTWH(
          x + 0.5,
          y + 0.5,
          math.max(1.0, cellW - 1.0),
          math.max(1.0, cellH - 1.0),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(2)),
          Paint()..color = _heatmapColor(intensity, colors),
        );
      }
    }

    // Paint percentile overlay polylines.
    for (final series in percentiles) {
      if (series.values.isEmpty) continue;
      final path = Path();
      var started = false;
      final count = math.min(cols, series.values.length);
      for (var i = 0; i < count; i++) {
        final v = series.values[i];
        if (v == null) {
          started = false;
          continue;
        }
        final norm = series.normalized
            ? v.clamp(0.0, 1.0)
            : (v / rows).clamp(0.0, 1.0);
        final px = yAxisW + (i + 0.5) * cellW;
        final py = topPad + plotH * (1.0 - norm);
        if (!started) {
          path.moveTo(px, py);
          started = true;
        } else {
          path.lineTo(px, py);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = _resolveTone(series.tone, colors)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    // Drag region highlight.
    if (dragAnchor != null && dragCurrent != null) {
      final c0 = math.min(dragAnchor!.$1, dragCurrent!.$1);
      final c1 = math.max(dragAnchor!.$1, dragCurrent!.$1);
      final r0 = math.min(dragAnchor!.$2, dragCurrent!.$2);
      final r1 = math.max(dragAnchor!.$2, dragCurrent!.$2);
      final selRect = Rect.fromLTRB(
        yAxisW + c0 * cellW,
        topPad + (rows - 1 - r1) * cellH,
        yAxisW + (c1 + 1) * cellW,
        topPad + (rows - r0) * cellH,
      );
      canvas.drawRect(
        selRect,
        Paint()..color = colors.accent.withValues(alpha: 0.18),
      );
      canvas.drawRect(
        selRect,
        Paint()
          ..color = colors.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }

    // Hover crosshair.
    if (hoverTimeIdx != null && hoverTimeIdx! < cols) {
      final hx = yAxisW + (hoverTimeIdx! + 0.5) * cellW;
      canvas.drawLine(
        Offset(hx, topPad),
        Offset(hx, topPad + plotH),
        Paint()
          ..color = colors.text.withValues(alpha: 0.55)
          ..strokeWidth = 1,
      );
      if (hoverValueIdx != null && hoverValueIdx! < rows) {
        final hy = topPad + (rows - 1 - hoverValueIdx! + 0.5) * cellH;
        canvas.drawLine(
          Offset(yAxisW, hy),
          Offset(yAxisW + plotW, hy),
          Paint()
            ..color = colors.text.withValues(alpha: 0.35)
            ..strokeWidth = 1,
        );
      }
    }

    // Y-axis labels (bottom, mid, top).
    final yIndices = <int>{0, rows ~/ 2, rows - 1};
    for (final r in yIndices) {
      final tp = TextPainter(
        text: TextSpan(
          text: valueLabels[r],
          style: typography.monoSm.copyWith(
            fontSize: 10,
            color: colors.textSubtle,
          ),
        ),
        maxLines: 1,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: yAxisW - 6);
      final y = topPad + (rows - 1 - r) * cellH + (cellH - tp.height) / 2;
      tp.paint(canvas, Offset(yAxisW - tp.width - 6, y));
    }

    // X-axis labels (sparse).
    // Space labels by their actual rendered width (which grows with text
    // scale) so neighbouring labels keep a gap instead of colliding.
    var labelW = 0.0;
    for (final label in timeLabels) {
      final m = TextPainter(
        text: TextSpan(
          text: label,
          style: typography.monoSm.copyWith(
            fontSize: 10,
            color: colors.textSubtle,
          ),
        ),
        maxLines: 1,
        textDirection: TextDirection.ltr,
      )..layout();
      labelW = math.max(labelW, m.width);
    }
    final byWidth = cellW <= 0 ? 1 : ((labelW + 12) / cellW).ceil();
    final step = math.max(math.max(1, (cols / 4).ceil()), byWidth);
    for (var c = 0; c < cols; c += step) {
      final tp = TextPainter(
        text: TextSpan(
          text: timeLabels[c],
          style: typography.monoSm.copyWith(
            fontSize: 10,
            color: colors.textSubtle,
          ),
        ),
        maxLines: 1,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: cellW * step);
      tp.paint(canvas, Offset(yAxisW + c * cellW, topPad + plotH + 4));
    }
  }

  @override
  bool shouldRepaint(covariant _HeatmapPainter oldDelegate) {
    return !identical(oldDelegate.bucketMap, bucketMap) ||
        oldDelegate.hoverTimeIdx != hoverTimeIdx ||
        oldDelegate.hoverValueIdx != hoverValueIdx ||
        oldDelegate.dragAnchor != dragAnchor ||
        oldDelegate.dragCurrent != dragCurrent ||
        oldDelegate.colors != colors;
  }
}

/// Single latency bucket rendered inside [AppDurationHistogram].
@immutable
class ZylvaniDurationBucket {
  const ZylvaniDurationBucket({
    required this.minMs,
    required this.maxMs,
    required this.count,
    this.label,
  });

  final double minMs;
  final double maxMs;
  final double count;
  final String? label;
}

/// Companion latency distribution histogram with vertical p50 / p95 / p99
/// percentile markers painted in a single [CustomPaint] inside a
/// [RepaintBoundary].
class AppDurationHistogram extends StatelessWidget {
  const AppDurationHistogram({
    super.key,
    required this.buckets,
    this.p50Ms,
    this.p95Ms,
    this.p99Ms,
    this.height = 132,
    this.title,
    this.semanticsIdentifier,
    this.loading = false,
    this.error,
    this.onRetry,
    this.emptyTitle,
    this.emptyBody,
  });

  final List<ZylvaniDurationBucket> buckets;
  final double? p50Ms;
  final double? p95Ms;
  final double? p99Ms;
  final double height;
  final String? title;
  final String? semanticsIdentifier;

  /// Cold-load placeholder. When true, the plot is replaced by the shared
  /// chart skeleton and empty/error data is ignored.
  final bool loading;

  /// Recoverable failure copy. When non-null, the plot is replaced by the
  /// shared chart error state.
  final String? error;

  /// Retry for [error].
  final VoidCallback? onRetry;

  /// Overrides the default empty title.
  final String? emptyTitle;

  /// Overrides the default empty body.
  final String? emptyBody;

  @override
  Widget build(BuildContext context) {
    final placeholder = AppChartStateView.maybe(
      loading: loading,
      error: error,
      empty: buckets.isEmpty,
      height: height,
      emptyTitle: emptyTitle ?? 'No durations',
      emptyBody: emptyBody ?? 'No duration samples in this window.',
      onRetry: onRetry,
      semanticsIdentifier: semanticsIdentifier,
    );
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;

    return ZylvaniTestSemantics(
      identifier: semanticsIdentifier ?? 'zylvani.telemetry.duration_histogram',
      label: title ?? 'Duration distribution histogram',
      child: Container(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.md),
          border: Border.all(color: colors.borderSubtle),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null ||
                p50Ms != null ||
                p95Ms != null ||
                p99Ms != null)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (title != null)
                      Text(
                        title!,
                        style: type.label.copyWith(color: colors.text),
                      ),
                    Wrap(
                      spacing: 10,
                      runSpacing: 4,
                      children: [
                        if (p50Ms != null)
                          Text(
                            'p50 ${p50Ms!.toStringAsFixed(0)}ms',
                            style: type.monoSm.copyWith(color: colors.info),
                          ),
                        if (p95Ms != null)
                          Text(
                            'p95 ${p95Ms!.toStringAsFixed(0)}ms',
                            style: type.monoSm.copyWith(color: colors.warn),
                          ),
                        if (p99Ms != null)
                          Text(
                            'p99 ${p99Ms!.toStringAsFixed(0)}ms',
                            style: type.monoSm.copyWith(color: colors.error),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            SizedBox(
              height: height,
              child:
                  placeholder ??
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
                    child: RepaintBoundary(
                      child: CustomPaint(
                        size: Size(double.infinity, height),
                        painter: _DurationHistogramPainter(
                          buckets: buckets,
                          p50Ms: p50Ms,
                          p95Ms: p95Ms,
                          p99Ms: p99Ms,
                          colors: colors,
                          typography: type,
                        ),
                      ),
                    ),
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DurationHistogramPainter extends CustomPainter {
  _DurationHistogramPainter({
    required this.buckets,
    required this.p50Ms,
    required this.p95Ms,
    required this.p99Ms,
    required this.colors,
    required this.typography,
  });

  final List<ZylvaniDurationBucket> buckets;
  final double? p50Ms;
  final double? p95Ms;
  final double? p99Ms;
  final ZylvaniSemanticColors colors;
  final ZylvaniTypography typography;

  @override
  void paint(Canvas canvas, Size size) {
    if (buckets.isEmpty) return;
    const axisH = 18.0;
    const topPad = 16.0;
    final plotH = math.max(1.0, size.height - axisH - topPad);
    final maxCount = buckets.fold<double>(1.0, (m, b) => math.max(m, b.count));
    final minMs = buckets.first.minMs;
    final maxMs = math.max(minMs + 1.0, buckets.last.maxMs);
    final barW = size.width / buckets.length;

    for (var i = 0; i < buckets.length; i++) {
      final b = buckets[i];
      final h = (b.count / maxCount) * plotH;
      final rect = Rect.fromLTWH(
        i * barW + 1.5,
        topPad + (plotH - h),
        math.max(2.0, barW - 3.0),
        h,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(3)),
        Paint()..color = colors.accent.withValues(alpha: 0.78),
      );
    }

    void drawMarker(double? ms, String label, Color color) {
      if (ms == null) return;
      final frac = ((ms - minMs) / (maxMs - minMs)).clamp(0.0, 1.0);
      final x = frac * size.width;
      final paint = Paint()
        ..color = color
        ..strokeWidth = 1.5;
      for (double y = topPad; y < topPad + plotH; y += 6) {
        canvas.drawLine(
          Offset(x, y),
          Offset(x, math.min(y + 3.5, topPad + plotH)),
          paint,
        );
      }
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: typography.monoSm.copyWith(
            fontSize: 10,
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final lx = (x - tp.width / 2)
          .clamp(0.0, math.max(0.0, size.width - tp.width))
          .toDouble();
      tp.paint(canvas, Offset(lx, 0));
    }

    drawMarker(p50Ms, 'p50', colors.info);
    drawMarker(p95Ms, 'p95', colors.warn);
    drawMarker(p99Ms, 'p99', colors.error);

    // Axis endpoints.
    final startTp = TextPainter(
      text: TextSpan(
        text: buckets.first.label ?? '${minMs.toStringAsFixed(0)}ms',
        style: typography.monoSm.copyWith(
          fontSize: 10,
          color: colors.textSubtle,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    startTp.paint(canvas, Offset(0, topPad + plotH + 4));

    final endTp = TextPainter(
      text: TextSpan(
        text: buckets.last.label ?? '${maxMs.toStringAsFixed(0)}ms',
        style: typography.monoSm.copyWith(
          fontSize: 10,
          color: colors.textSubtle,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    endTp.paint(canvas, Offset(size.width - endTp.width, topPad + plotH + 4));
  }

  @override
  bool shouldRepaint(covariant _DurationHistogramPainter oldDelegate) {
    return !identical(oldDelegate.buckets, buckets) ||
        oldDelegate.p50Ms != p50Ms ||
        oldDelegate.p95Ms != p95Ms ||
        oldDelegate.p99Ms != p99Ms ||
        oldDelegate.colors != colors;
  }
}
