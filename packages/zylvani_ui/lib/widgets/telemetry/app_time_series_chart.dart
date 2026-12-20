import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/zylvani_interactive_surface.dart';
import '../dataviz/chart_hover_overlay.dart';
import 'lttb_downsample.dart';
import 'time_domain_controller.dart';
import '../dataviz/app_chart_state.dart';

/// Single metric series rendered inside [AppTimeSeriesChart].
@immutable
class ZylvaniTimeSeries {
  const ZylvaniTimeSeries({
    required this.id,
    required this.label,
    required this.points,
    this.tone = ZylvaniTelemetryTone.accent,
    this.color,
    this.unit,
    this.strokeWidth = 1.8,
    this.fillArea = false,
  });

  final String id;
  final String label;
  final List<ZylvaniTimePoint> points;
  final ZylvaniTelemetryTone tone;
  final Color? color;
  final String? unit;
  final double strokeWidth;
  final bool fillArea;
}

/// Multi-series telemetry line/area chart backed by a single [CustomPaint]
/// inside a [RepaintBoundary], automatic LTTB downsampling, null-gap line
/// breaks, horizontal [ZylvaniThresholdLine]s, vertical
/// [ZylvaniTimeAnnotation] markers, interactive legend toggles, and synced
/// crosshair + drag-to-zoom brush via [ZylvaniTimeDomainController].
class AppTimeSeriesChart extends StatefulWidget {
  const AppTimeSeriesChart({
    super.key,
    required this.series,
    this.controller,
    this.title,
    this.yAxisUnit,
    this.height = 200,
    this.thresholds = const <ZylvaniThresholdLine>[],
    this.annotations = const <ZylvaniTimeAnnotation>[],
    this.maxPointsPerSeries,
    this.zoomOnBrush = true,
    this.showLegend = true,
    this.semanticsIdentifier,
    this.loading = false,
    this.error,
    this.onRetry,
    this.emptyTitle,
    this.emptyBody,
  });

  final List<ZylvaniTimeSeries> series;
  final ZylvaniTimeDomainController? controller;
  final String? title;
  final String? yAxisUnit;
  final double height;
  final List<ZylvaniThresholdLine> thresholds;
  final List<ZylvaniTimeAnnotation> annotations;
  final int? maxPointsPerSeries;
  final bool zoomOnBrush;
  final bool showLegend;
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
  State<AppTimeSeriesChart> createState() => _AppTimeSeriesChartState();
}

class _AppTimeSeriesChartState extends State<AppTimeSeriesChart> {
  final Set<String> _hiddenSeriesIds = <String>{};
  ZylvaniTimeDomainController? _internalController;
  DateTime? _dragAnchor;

  ZylvaniTimeDomainController get _domain {
    if (widget.controller != null) return widget.controller!;
    return _internalController ??= ZylvaniTimeDomainController(
      domain: _inferredDomain,
    );
  }

  DateTimeRange get _inferredDomain {
    DateTime? minT;
    DateTime? maxT;
    for (final s in widget.series) {
      for (final p in s.points) {
        if (minT == null || p.timestamp.isBefore(minT)) minT = p.timestamp;
        if (maxT == null || p.timestamp.isAfter(maxT)) maxT = p.timestamp;
      }
    }
    if (minT == null || maxT == null || !maxT.isAfter(minT)) {
      final now = DateTime.now();
      return DateTimeRange(
        start: now.subtract(const Duration(hours: 1)),
        end: now,
      );
    }
    return DateTimeRange(start: minT, end: maxT);
  }

  @override
  void initState() {
    super.initState();
    _domain.addListener(_onDomainChanged);
  }

  @override
  void didUpdateWidget(covariant AppTimeSeriesChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? _internalController)?.removeListener(
        _onDomainChanged,
      );
      _domain.addListener(_onDomainChanged);
    }
  }

  @override
  void dispose() {
    (widget.controller ?? _internalController)?.removeListener(
      _onDomainChanged,
    );
    _internalController?.dispose();
    super.dispose();
  }

  void _onDomainChanged() {
    if (mounted) setState(() {});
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

  List<ZylvaniTimePoint> _prepareSeriesPoints(
    ZylvaniTimeSeries s,
    double width,
  ) {
    final visible = _domain.visibleDomain;
    final inRange = s.points
        .where(
          (p) =>
              !p.timestamp.isBefore(visible.start) &&
              !p.timestamp.isAfter(visible.end),
        )
        .toList(growable: false);
    final budget =
        widget.maxPointsPerSeries ?? math.max(60, (width * 2).round());
    return lttbDownsample(inRange, budget);
  }

  double? _nearestValue(List<ZylvaniTimePoint> pts, DateTime? time) {
    if (time == null || pts.isEmpty) return null;
    ZylvaniTimePoint? best;
    int? bestDiff;
    for (final p in pts) {
      final d =
          (p.timestamp.microsecondsSinceEpoch - time.microsecondsSinceEpoch)
              .abs();
      if (bestDiff == null || d < bestDiff) {
        bestDiff = d;
        best = p;
      }
    }
    return best?.value;
  }

  String _formatClock(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    final s = dt.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  String _formatVal(double v, String? unit) {
    final formatted = v.abs() >= 100
        ? v.toStringAsFixed(0)
        : v.toStringAsFixed(1);
    return unit == null || unit.isEmpty ? formatted : '$formatted $unit';
  }

  void _toggleSeries(String id) {
    setState(() {
      if (_hiddenSeriesIds.contains(id)) {
        _hiddenSeriesIds.remove(id);
      } else {
        _hiddenSeriesIds.add(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final placeholder = AppChartStateView.maybe(
      loading: widget.loading,
      error: widget.error,
      empty:
          widget.series.isEmpty || widget.series.every((s) => s.points.isEmpty),
      height: widget.height,
      emptyTitle: widget.emptyTitle ?? 'No samples',
      emptyBody: widget.emptyBody ?? 'No points in this time window.',
      onRetry: widget.onRetry,
      semanticsIdentifier: widget.semanticsIdentifier,
    );
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final activeSeries = widget.series
        .where((s) => !_hiddenSeriesIds.contains(s.id))
        .toList(growable: false);

    final hoverTime = _domain.hoverTime;

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-time-series-chart',
      label: widget.title ?? 'Time series chart',
      container: true,
      explicitChildNodes: true,
      child: Container(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.md),
          border: Border.all(color: colors.border),
        ),
        padding: const EdgeInsets.all(ZylvaniPrimitiveSpace.s3),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: ZylvaniPrimitiveSpace.s2,
              runSpacing: ZylvaniPrimitiveSpace.s1,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (widget.title != null)
                  Text(
                    widget.title!,
                    style: type.label.copyWith(color: colors.text),
                  ),
                Wrap(
                  spacing: ZylvaniPrimitiveSpace.s2,
                  runSpacing: ZylvaniPrimitiveSpace.s1,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (_domain.isZoomed)
                      ZylvaniInteractiveSurface(
                        onTap: _domain.resetZoom,
                        borderRadius: BorderRadius.circular(
                          ZylvaniPrimitiveRadius.xs,
                        ),
                        semanticLabel: 'Reset zoom',
                        semanticsIdentifier: 'timeseries-reset-zoom',
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: ZylvaniPrimitiveSpace.s2,
                            vertical: ZylvaniPrimitiveSpace.s05,
                          ),
                          decoration: BoxDecoration(
                            color: colors.raised,
                            borderRadius: BorderRadius.circular(
                              ZylvaniPrimitiveRadius.xs,
                            ),
                            border: Border.all(color: colors.borderStrong),
                          ),
                          child: Text(
                            'Reset zoom',
                            style: type.caption.copyWith(
                              color: colors.text,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
            if (widget.showLegend) ...[
              const SizedBox(height: ZylvaniPrimitiveSpace.s2),
              if (widget.series.isEmpty)
                ExcludeSemantics(
                  child: Opacity(
                    opacity: 0,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: ZylvaniInteractiveSurface(
                        borderRadius: BorderRadius.circular(
                          ZylvaniPrimitiveRadius.xs,
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: ZylvaniPrimitiveSpace.s2,
                            vertical: ZylvaniPrimitiveSpace.s05,
                          ),
                          decoration: BoxDecoration(
                            color: colors.raised,
                            borderRadius: BorderRadius.circular(
                              ZylvaniPrimitiveRadius.xs,
                            ),
                            border: Border.all(color: colors.border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: colors.textMuted,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text('Series', style: type.caption),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                )
              else
                Wrap(
                  spacing: ZylvaniPrimitiveSpace.s2,
                  runSpacing: ZylvaniPrimitiveSpace.s1,
                  children: [
                    for (final s in widget.series)
                      Builder(
                        builder: (context) {
                          final hidden = _hiddenSeriesIds.contains(s.id);
                          final swatch =
                              s.color ?? _resolveTone(s.tone, colors);
                          return ZylvaniInteractiveSurface(
                            onTap: () => _toggleSeries(s.id),
                            borderRadius: BorderRadius.circular(
                              ZylvaniPrimitiveRadius.xs,
                            ),
                            semanticLabel:
                                '${hidden ? "Show" : "Hide"} ${s.label}',
                            semanticsIdentifier: 'timeseries-legend-${s.id}',
                            child: Opacity(
                              opacity: hidden ? 0.42 : 1.0,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: ZylvaniPrimitiveSpace.s2,
                                  vertical: ZylvaniPrimitiveSpace.s05,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.raised,
                                  borderRadius: BorderRadius.circular(
                                    ZylvaniPrimitiveRadius.xs,
                                  ),
                                  border: Border.all(color: colors.border),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        color: swatch,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        s.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: type.caption.copyWith(
                                          color: colors.text,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
            ],
            const SizedBox(height: ZylvaniPrimitiveSpace.s2),
            SizedBox(
              height: widget.height,
              child:
                  placeholder ??
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final chartWidth = constraints.maxWidth;
                      final downsampled =
                          <ZylvaniTimeSeries, List<ZylvaniTimePoint>>{
                            for (final s in activeSeries)
                              s: _prepareSeriesPoints(s, chartWidth),
                          };

                      return MouseRegion(
                        cursor: SystemMouseCursors.precise,
                        onHover: (e) {
                          if (chartWidth <= 0) return;
                          final frac = (e.localPosition.dx / chartWidth).clamp(
                            0.0,
                            1.0,
                          );
                          _domain.setHoverTime(_domain.timeForFraction(frac));
                        },
                        onExit: (_) => _domain.setHoverTime(null),
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onDoubleTap: _domain.resetZoom,
                          onHorizontalDragStart: (d) {
                            if (chartWidth <= 0) return;
                            final t = _domain.timeForFraction(
                              (d.localPosition.dx / chartWidth).clamp(0.0, 1.0),
                            );
                            _dragAnchor = t;
                            _domain.setBrushSelection(
                              DateTimeRange(start: t, end: t),
                            );
                          },
                          onHorizontalDragUpdate: (d) {
                            if (chartWidth <= 0 || _dragAnchor == null) return;
                            final t = _domain.timeForFraction(
                              (d.localPosition.dx / chartWidth).clamp(0.0, 1.0),
                            );
                            final start = t.isBefore(_dragAnchor!)
                                ? t
                                : _dragAnchor!;
                            final end = t.isBefore(_dragAnchor!)
                                ? _dragAnchor!
                                : t;
                            _domain.setBrushSelection(
                              DateTimeRange(start: start, end: end),
                            );
                            _domain.setHoverTime(t);
                          },
                          onHorizontalDragEnd: (_) {
                            _dragAnchor = null;
                            if (widget.zoomOnBrush) {
                              _domain.commitBrushZoom();
                            }
                          },
                          child: ChartHoverOverlay(
                            anchor: hoverTime == null
                                ? null
                                : Offset(
                                    _domain.fractionForTime(hoverTime) *
                                        chartWidth,
                                    0,
                                  ),
                            tooltip: hoverTime == null
                                ? null
                                : ChartTooltipBubble(
                                    title: _formatClock(hoverTime),
                                    rows: [
                                      for (final s in widget.series)
                                        if (!_hiddenSeriesIds.contains(s.id))
                                          ChartTooltipRow(
                                            label: s.label,
                                            value: () {
                                              final v = _nearestValue(
                                                s.points,
                                                hoverTime,
                                              );
                                              return v == null
                                                  ? '—'
                                                  : _formatVal(
                                                      v,
                                                      s.unit ??
                                                          widget.yAxisUnit,
                                                    );
                                            }(),
                                            color:
                                                s.color ??
                                                _resolveTone(s.tone, colors),
                                          ),
                                    ],
                                  ),
                            child: RepaintBoundary(
                              child: CustomPaint(
                                size: Size(chartWidth, widget.height),
                                painter: _AppTimeSeriesPainter(
                                  seriesPoints: downsampled,
                                  visibleDomain: _domain.visibleDomain,
                                  hoverTime: hoverTime,
                                  brushSelection: _domain.brushSelection,
                                  thresholds: widget.thresholds,
                                  annotations: widget.annotations,
                                  colors: colors,
                                  textStyle: type.mono.copyWith(
                                    fontSize: 10,
                                    color: colors.textSubtle,
                                  ),
                                  resolveTone: _resolveTone,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
            ),
            const SizedBox(height: ZylvaniPrimitiveSpace.s1),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    _formatClock(_domain.visibleDomain.start),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: type.mono.copyWith(
                      fontSize: 10,
                      color: colors.textSubtle,
                    ),
                  ),
                ),
                Flexible(
                  child: Text(
                    _formatClock(_domain.visibleDomain.end),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: type.mono.copyWith(
                      fontSize: 10,
                      color: colors.textSubtle,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AppTimeSeriesPainter extends CustomPainter {
  const _AppTimeSeriesPainter({
    required this.seriesPoints,
    required this.visibleDomain,
    required this.hoverTime,
    required this.brushSelection,
    required this.thresholds,
    required this.annotations,
    required this.colors,
    required this.textStyle,
    required this.resolveTone,
  });

  final Map<ZylvaniTimeSeries, List<ZylvaniTimePoint>> seriesPoints;
  final DateTimeRange visibleDomain;
  final DateTime? hoverTime;
  final DateTimeRange? brushSelection;
  final List<ZylvaniThresholdLine> thresholds;
  final List<ZylvaniTimeAnnotation> annotations;
  final ZylvaniSemanticColors colors;
  final TextStyle textStyle;
  final Color Function(ZylvaniTelemetryTone, ZylvaniSemanticColors) resolveTone;

  @override
  void paint(Canvas canvas, Size size) {
    final startUs = visibleDomain.start.microsecondsSinceEpoch;
    final spanUs = visibleDomain.end.microsecondsSinceEpoch - startUs;
    if (spanUs <= 0 || size.width <= 0 || size.height <= 0) return;

    double minY = double.infinity;
    double maxY = double.negativeInfinity;

    for (final pts in seriesPoints.values) {
      for (final p in pts) {
        final v = p.value;
        if (v == null) continue;
        if (v < minY) minY = v;
        if (v > maxY) maxY = v;
      }
    }
    for (final t in thresholds) {
      if (t.value < minY) minY = t.value;
      if (t.value > maxY) maxY = t.value;
    }

    if (!minY.isFinite || !maxY.isFinite) {
      minY = 0;
      maxY = 100;
    } else if ((maxY - minY).abs() < 1e-6) {
      minY -= 1;
      maxY += 1;
    } else {
      final pad = (maxY - minY) * 0.1;
      minY = math.max(0, minY - pad);
      maxY += pad;
    }

    final topPad = 14.0;
    final bottomPad = 6.0;
    final plotH = math.max(1.0, size.height - topPad - bottomPad);

    double xFor(DateTime t) =>
        ((t.microsecondsSinceEpoch - startUs) / spanUs) * size.width;
    double yFor(double v) =>
        topPad + (1.0 - ((v - minY) / (maxY - minY))) * plotH;

    // Gridlines
    final gridPaint = Paint()
      ..color = colors.borderSubtle
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = topPad + plotH * (i / 3);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Threshold lines
    for (final threshold in thresholds) {
      final y = yFor(threshold.value);
      final tColor = resolveTone(threshold.tone, colors);
      final paint = Paint()
        ..color = tColor.withValues(alpha: 0.75)
        ..strokeWidth = 1.25;
      if (threshold.dashed) {
        const dashW = 5.0;
        const gapW = 4.0;
        double x = 0;
        while (x < size.width) {
          canvas.drawLine(
            Offset(x, y),
            Offset(math.min(x + dashW, size.width), y),
            paint,
          );
          x += dashW + gapW;
        }
      } else {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
      }

      final tp = TextPainter(
        text: TextSpan(
          text: threshold.label,
          style: textStyle.copyWith(color: tColor),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: size.width * 0.5);
      tp.paint(canvas, Offset(4, math.max(0, y - tp.height - 2)));
    }

    // Series paths with null-gap breaks
    for (final entry in seriesPoints.entries) {
      final s = entry.key;
      final pts = entry.value;
      if (pts.isEmpty) continue;
      final lineColor = s.color ?? _resolveFallbackColor(s, colors);
      final strokePaint = Paint()
        ..color = lineColor
        ..strokeWidth = s.strokeWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      Path? segment;
      double? segStartX;
      double? segLastX;

      void flushSegment() {
        if (segment == null) return;
        if (s.fillArea && segStartX != null && segLastX != null) {
          final fillPath = Path.from(segment!)
            ..lineTo(segLastX!, size.height - bottomPad)
            ..lineTo(segStartX!, size.height - bottomPad)
            ..close();
          canvas.drawPath(
            fillPath,
            Paint()
              ..color = lineColor.withValues(alpha: 0.12)
              ..style = PaintingStyle.fill,
          );
        }
        canvas.drawPath(segment!, strokePaint);
        segment = null;
        segStartX = null;
        segLastX = null;
      }

      for (final p in pts) {
        if (p.value == null) {
          flushSegment();
          continue;
        }
        final x = xFor(p.timestamp);
        final y = yFor(p.value!);
        if (segment == null) {
          segment = Path()..moveTo(x, y);
          segStartX = x;
          segLastX = x;
        } else {
          segment!.lineTo(x, y);
          segLastX = x;
        }
      }
      flushSegment();
    }

    // Vertical annotations
    for (final ann in annotations) {
      if (ann.timestamp.isBefore(visibleDomain.start) ||
          ann.timestamp.isAfter(visibleDomain.end)) {
        continue;
      }
      final ax = xFor(ann.timestamp);
      final annColor = resolveTone(ann.tone, colors);
      canvas.drawLine(
        Offset(ax, 0),
        Offset(ax, size.height),
        Paint()
          ..color = annColor.withValues(alpha: 0.75)
          ..strokeWidth = 1.25,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: ann.label,
          style: textStyle.copyWith(
            color: annColor,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: size.width * 0.4);
      final dx = (ax + 4 + tp.width > size.width) ? ax - tp.width - 4 : ax + 4;
      tp.paint(canvas, Offset(math.max(0, dx), 2));
    }

    // Brush selection
    if (brushSelection != null) {
      final bx0 = xFor(brushSelection!.start).clamp(0.0, size.width);
      final bx1 = xFor(brushSelection!.end).clamp(0.0, size.width);
      final rect = Rect.fromLTRB(
        math.min(bx0, bx1),
        0,
        math.max(bx0, bx1),
        size.height,
      );
      canvas.drawRect(
        rect,
        Paint()..color = colors.accent.withValues(alpha: 0.14),
      );
    }

    // Synced hover crosshair
    if (hoverTime != null &&
        !hoverTime!.isBefore(visibleDomain.start) &&
        !hoverTime!.isAfter(visibleDomain.end)) {
      final hx = xFor(hoverTime!);
      canvas.drawLine(
        Offset(hx, 0),
        Offset(hx, size.height),
        Paint()
          ..color = colors.text.withValues(alpha: 0.45)
          ..strokeWidth = 1,
      );
    }
  }

  Color _resolveFallbackColor(
    ZylvaniTimeSeries s,
    ZylvaniSemanticColors colors,
  ) => resolveTone(s.tone, colors);

  @override
  bool shouldRepaint(covariant _AppTimeSeriesPainter old) =>
      old.seriesPoints != seriesPoints ||
      old.visibleDomain != visibleDomain ||
      old.hoverTime != hoverTime ||
      old.brushSelection != brushSelection ||
      old.thresholds != thresholds ||
      old.annotations != annotations ||
      old.colors != colors;
}
