import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/zylvani_interactive_surface.dart';
import '../dataviz/chart_hover_overlay.dart';
import 'lttb_downsample.dart';
import 'time_domain_controller.dart';
import '../dataviz/app_chart_state.dart';

/// Series definition for [AppHistogram] stacked or grouped buckets.
@immutable
class ZylvaniHistogramSeries {
  const ZylvaniHistogramSeries({
    required this.id,
    required this.label,
    this.tone = ZylvaniTelemetryTone.accent,
    this.color,
  });

  final String id;
  final String label;
  final ZylvaniTelemetryTone tone;
  final Color? color;
}

/// Single time bucket in an [AppHistogram].
@immutable
class ZylvaniHistogramBucket {
  const ZylvaniHistogramBucket({
    required this.start,
    required this.end,
    required this.values,
  });

  final DateTime start;
  final DateTime end;

  /// Map of `seriesId -> count/value`.
  final Map<String, double> values;

  DateTime get midpoint => DateTime.fromMicrosecondsSinceEpoch(
    (start.microsecondsSinceEpoch + end.microsecondsSinceEpoch) ~/ 2,
    isUtc: start.isUtc,
  );

  double get total =>
      values.values.fold<double>(0.0, (a, b) => a + math.max(0.0, b));
}

/// Reusable brush-range selection descriptor emitted by [AppBrushRange] and
/// [AppHistogram].
@immutable
class AppBrushRange {
  const AppBrushRange({required this.start, required this.end});

  final DateTime start;
  final DateTime end;

  DateTimeRange toDateTimeRange() => end.isBefore(start)
      ? DateTimeRange(start: end, end: start)
      : DateTimeRange(start: start, end: end);
}

/// High-density stacked or grouped telemetry histogram with single-pass
/// [CustomPaint] inside a [RepaintBoundary], drag-to-brush time-range selection
/// with handles, double-tap zoom reset, keyboard arrow scrubbing, and synced
/// crosshair support via [ZylvaniTimeDomainController].
class AppHistogram extends StatefulWidget {
  const AppHistogram({
    super.key,
    required this.buckets,
    required this.series,
    this.controller,
    this.height = 148,
    this.stacked = true,
    this.title,
    this.annotations = const <ZylvaniTimeAnnotation>[],
    this.onBrushChanged,
    this.onBrushCommitted,
    this.zoomOnBrush = true,
    this.semanticsIdentifier,
    this.loading = false,
    this.error,
    this.onRetry,
    this.emptyTitle,
    this.emptyBody,
  });

  final List<ZylvaniHistogramBucket> buckets;
  final List<ZylvaniHistogramSeries> series;
  final ZylvaniTimeDomainController? controller;
  final double height;
  final bool stacked;
  final String? title;
  final List<ZylvaniTimeAnnotation> annotations;
  final ValueChanged<AppBrushRange?>? onBrushChanged;
  final ValueChanged<AppBrushRange>? onBrushCommitted;
  final bool zoomOnBrush;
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
  State<AppHistogram> createState() => _AppHistogramState();
}

class _AppHistogramState extends State<AppHistogram> {
  final FocusNode _focusNode = FocusNode(debugLabel: 'AppHistogram');
  ZylvaniTimeDomainController? _internalController;
  DateTime? _dragAnchor;
  int? _keyboardBucketIndex;
  bool _hasFocus = false;

  ZylvaniTimeDomainController get _domain {
    if (widget.controller != null) return widget.controller!;
    return _internalController ??= ZylvaniTimeDomainController(
      domain: _inferredDomain,
    );
  }

  DateTimeRange get _inferredDomain {
    if (widget.buckets.isEmpty) {
      final now = DateTime.now();
      return DateTimeRange(
        start: now.subtract(const Duration(hours: 1)),
        end: now,
      );
    }
    var minStart = widget.buckets.first.start;
    var maxEnd = widget.buckets.first.end;
    for (final b in widget.buckets) {
      if (b.start.isBefore(minStart)) minStart = b.start;
      if (b.end.isAfter(maxEnd)) maxEnd = b.end;
    }
    if (!maxEnd.isAfter(minStart)) {
      maxEnd = minStart.add(const Duration(minutes: 1));
    }
    return DateTimeRange(start: minStart, end: maxEnd);
  }

  @override
  void initState() {
    super.initState();
    _domain.addListener(_onDomainChanged);
  }

  @override
  void didUpdateWidget(covariant AppHistogram oldWidget) {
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
    _focusNode.dispose();
    super.dispose();
  }

  void _onDomainChanged() {
    if (mounted) setState(() {});
  }

  List<ZylvaniHistogramBucket> get _visibleBuckets {
    final visible = _domain.visibleDomain;
    return widget.buckets
        .where(
          (b) =>
              !b.end.isBefore(visible.start) && !b.start.isAfter(visible.end),
        )
        .toList(growable: false);
  }

  ZylvaniHistogramBucket? _bucketAtTime(DateTime? time) {
    if (time == null) return null;
    final visible = _visibleBuckets;
    if (visible.isEmpty) return null;
    for (final b in visible) {
      if (!time.isBefore(b.start) && !time.isAfter(b.end)) return b;
    }
    // Nearest bucket fallback.
    ZylvaniHistogramBucket best = visible.first;
    var bestDiff =
        (best.midpoint.microsecondsSinceEpoch - time.microsecondsSinceEpoch)
            .abs();
    for (final b in visible.skip(1)) {
      final d =
          (b.midpoint.microsecondsSinceEpoch - time.microsecondsSinceEpoch)
              .abs();
      if (d < bestDiff) {
        bestDiff = d;
        best = b;
      }
    }
    return best;
  }

  void _handleHover(Offset localPos, double width) {
    if (width <= 0) return;
    final frac = (localPos.dx / width).clamp(0.0, 1.0);
    _domain.setHoverTime(_domain.timeForFraction(frac));
  }

  void _handleDragStart(DragStartDetails details, double width) {
    if (width <= 0) return;
    final frac = (details.localPosition.dx / width).clamp(0.0, 1.0);
    final t = _domain.timeForFraction(frac);
    _dragAnchor = t;
    _domain.setBrushSelection(DateTimeRange(start: t, end: t));
    widget.onBrushChanged?.call(AppBrushRange(start: t, end: t));
  }

  void _handleDragUpdate(DragUpdateDetails details, double width) {
    if (width <= 0 || _dragAnchor == null) return;
    final frac = (details.localPosition.dx / width).clamp(0.0, 1.0);
    final t = _domain.timeForFraction(frac);
    final start = t.isBefore(_dragAnchor!) ? t : _dragAnchor!;
    final end = t.isBefore(_dragAnchor!) ? _dragAnchor! : t;
    final range = DateTimeRange(start: start, end: end);
    _domain.setBrushSelection(range);
    _domain.setHoverTime(t);
    widget.onBrushChanged?.call(AppBrushRange(start: start, end: end));
  }

  void _handleDragEnd(DragEndDetails details) {
    _dragAnchor = null;
    final brush = _domain.brushSelection;
    if (brush == null) return;
    if (brush.duration > Duration.zero) {
      final appRange = AppBrushRange(start: brush.start, end: brush.end);
      widget.onBrushCommitted?.call(appRange);
      if (widget.zoomOnBrush) {
        _domain.commitBrushZoom();
      }
    } else {
      _domain.setBrushSelection(null);
      widget.onBrushChanged?.call(null);
    }
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final visible = _visibleBuckets;
    if (visible.isEmpty) return KeyEventResult.ignored;

    if (event.logicalKey == LogicalKeyboardKey.arrowRight ||
        event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      final delta = event.logicalKey == LogicalKeyboardKey.arrowRight ? 1 : -1;
      final next = ((_keyboardBucketIndex ?? -1) + delta).clamp(
        0,
        visible.length - 1,
      );
      _keyboardBucketIndex = next;
      final bucket = visible[next];
      _domain.setHoverTime(bucket.midpoint);
      if (HardwareKeyboard.instance.isShiftPressed) {
        final anchor = _domain.brushSelection?.start ?? bucket.start;
        final start = bucket.start.isBefore(anchor) ? bucket.start : anchor;
        final end = bucket.end.isAfter(anchor) ? bucket.end : anchor;
        _domain.setBrushSelection(DateTimeRange(start: start, end: end));
        widget.onBrushChanged?.call(AppBrushRange(start: start, end: end));
      }
      return KeyEventResult.handled;
    }

    if (event.logicalKey == LogicalKeyboardKey.enter &&
        _domain.brushSelection != null) {
      final brush = _domain.brushSelection!;
      widget.onBrushCommitted?.call(
        AppBrushRange(start: brush.start, end: brush.end),
      );
      if (widget.zoomOnBrush) {
        _domain.commitBrushZoom();
      }
      return KeyEventResult.handled;
    }

    if (event.logicalKey == LogicalKeyboardKey.escape) {
      if (_domain.brushSelection != null) {
        _domain.setBrushSelection(null);
        widget.onBrushChanged?.call(null);
        return KeyEventResult.handled;
      }
      if (_domain.isZoomed) {
        _domain.resetZoom();
        return KeyEventResult.handled;
      }
    }

    return KeyEventResult.ignored;
  }

  String _formatClock(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    final s = dt.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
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

  @override
  Widget build(BuildContext context) {
    final placeholder = AppChartStateView.maybe(
      loading: widget.loading,
      error: widget.error,
      empty: widget.buckets.isEmpty,
      height: widget.height,
      emptyTitle: widget.emptyTitle ?? 'No events',
      emptyBody: widget.emptyBody ?? 'No histogram buckets in this window.',
      onRetry: widget.onRetry,
      semanticsIdentifier: widget.semanticsIdentifier,
    );
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final visible = _visibleBuckets;
    final hovered = _bucketAtTime(_domain.hoverTime);

    final seriesColors = <String, Color>{
      for (final s in widget.series)
        s.id: s.color ?? _resolveTone(s.tone, colors),
    };

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-histogram',
      label: widget.title ?? 'Event histogram',
      container: true,
      explicitChildNodes: true,
      child: Focus(
        focusNode: _focusNode,
        onFocusChange: (focused) => setState(() => _hasFocus = focused),
        onKeyEvent: _handleKeyEvent,
        child: Container(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.md),
            border: Border.all(
              color: _hasFocus ? colors.focusRing : colors.border,
              width: _hasFocus ? 1.5 : 1,
            ),
          ),
          padding: const EdgeInsets.all(ZylvaniPrimitiveSpace.s3),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header + readout + zoom reset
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
                      // Hint stays mounted so the header height never
                      // changes; the hover readout floats in an overlay.
                      Text(
                        'Drag to zoom · Double-click to reset',
                        style: type.caption.copyWith(color: colors.textSubtle),
                      ),
                      if (_domain.isZoomed)
                        ZylvaniInteractiveSurface(
                          onTap: _domain.resetZoom,
                          borderRadius: BorderRadius.circular(
                            ZylvaniPrimitiveRadius.xs,
                          ),
                          semanticLabel: 'Reset zoom',
                          semanticsIdentifier: 'histogram-reset-zoom',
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
              const SizedBox(height: ZylvaniPrimitiveSpace.s2),
              SizedBox(
                height: widget.height,
                child:
                    placeholder ??
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final chartWidth = constraints.maxWidth;
                        return MouseRegion(
                          cursor: SystemMouseCursors.precise,
                          onHover: (e) =>
                              _handleHover(e.localPosition, chartWidth),
                          onExit: (_) => _domain.setHoverTime(null),
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => _focusNode.requestFocus(),
                            onDoubleTap: _domain.resetZoom,
                            onHorizontalDragStart: (d) =>
                                _handleDragStart(d, chartWidth),
                            onHorizontalDragUpdate: (d) =>
                                _handleDragUpdate(d, chartWidth),
                            onHorizontalDragEnd: _handleDragEnd,
                            child: ChartHoverOverlay(
                              anchor: hovered == null
                                  ? null
                                  : Offset(
                                      _domain.fractionForTime(
                                            hovered.midpoint,
                                          ) *
                                          chartWidth,
                                      0,
                                    ),
                              tooltip: hovered == null
                                  ? null
                                  : ChartTooltipBubble(
                                      title: _formatClock(hovered.start),
                                      rows: [
                                        for (final s in widget.series)
                                          ChartTooltipRow(
                                            label: s.label,
                                            value: (hovered.values[s.id] ?? 0)
                                                .round()
                                                .toString(),
                                            color: seriesColors[s.id],
                                          ),
                                        if (widget.series.length > 1)
                                          ChartTooltipRow(
                                            label: 'Total',
                                            value: hovered.total
                                                .round()
                                                .toString(),
                                          ),
                                      ],
                                    ),
                              child: RepaintBoundary(
                                child: CustomPaint(
                                  size: Size(chartWidth, widget.height),
                                  painter: _AppHistogramPainter(
                                    buckets: visible,
                                    series: widget.series,
                                    seriesColors: seriesColors,
                                    visibleDomain: _domain.visibleDomain,
                                    hoverTime: _domain.hoverTime,
                                    brushSelection: _domain.brushSelection,
                                    annotations: widget.annotations,
                                    stacked: widget.stacked,
                                    colors: colors,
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
      ),
    );
  }
}

class _AppHistogramPainter extends CustomPainter {
  const _AppHistogramPainter({
    required this.buckets,
    required this.series,
    required this.seriesColors,
    required this.visibleDomain,
    required this.hoverTime,
    required this.brushSelection,
    required this.annotations,
    required this.stacked,
    required this.colors,
    required this.resolveTone,
  });

  final List<ZylvaniHistogramBucket> buckets;
  final List<ZylvaniHistogramSeries> series;
  final Map<String, Color> seriesColors;
  final DateTimeRange visibleDomain;
  final DateTime? hoverTime;
  final DateTimeRange? brushSelection;
  final List<ZylvaniTimeAnnotation> annotations;
  final bool stacked;
  final ZylvaniSemanticColors colors;
  final Color Function(ZylvaniTelemetryTone, ZylvaniSemanticColors) resolveTone;

  @override
  void paint(Canvas canvas, Size size) {
    final startUs = visibleDomain.start.microsecondsSinceEpoch;
    final spanUs = visibleDomain.end.microsecondsSinceEpoch - startUs;
    if (spanUs <= 0 || size.width <= 0 || size.height <= 0) return;

    double xFor(DateTime t) =>
        ((t.microsecondsSinceEpoch - startUs) / spanUs) * size.width;

    // Subtle horizontal gridlines
    final gridPaint = Paint()
      ..color = colors.borderSubtle
      ..strokeWidth = 1;
    for (var i = 1; i <= 3; i++) {
      final y = size.height * (i / 4);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Compute max bar height
    double maxVal = 0;
    for (final b in buckets) {
      if (stacked) {
        maxVal = math.max(maxVal, b.total);
      } else {
        for (final s in series) {
          maxVal = math.max(maxVal, b.values[s.id] ?? 0);
        }
      }
    }
    if (maxVal <= 0) maxVal = 1;

    final topPad = 8.0;
    final usableHeight = math.max(1.0, size.height - topPad);

    // Draw bars
    for (final b in buckets) {
      final x0 = xFor(b.start).clamp(0.0, size.width);
      final x1 = xFor(b.end).clamp(0.0, size.width);
      final rawW = math.max(2.0, x1 - x0);
      final gap = rawW > 5 ? 1.5 : 0.5;
      final barW = math.max(1.0, rawW - gap);

      if (stacked) {
        double currentBottom = size.height;
        for (final s in series) {
          final v = math.max(0.0, b.values[s.id] ?? 0.0);
          if (v <= 0) continue;
          final h = (v / maxVal) * usableHeight;
          final rect = Rect.fromLTRB(
            x0 + gap * 0.5,
            currentBottom - h,
            x0 + gap * 0.5 + barW,
            currentBottom,
          );
          final paint = Paint()..color = seriesColors[s.id] ?? colors.accent;
          canvas.drawRRect(
            RRect.fromRectAndCorners(
              rect,
              topLeft: const Radius.circular(1.5),
              topRight: const Radius.circular(1.5),
            ),
            paint,
          );
          currentBottom -= h;
        }
      } else {
        final subW = math.max(1.0, barW / math.max(1, series.length));
        for (var i = 0; i < series.length; i++) {
          final s = series[i];
          final v = math.max(0.0, b.values[s.id] ?? 0.0);
          if (v <= 0) continue;
          final h = (v / maxVal) * usableHeight;
          final left = x0 + gap * 0.5 + i * subW;
          final rect = Rect.fromLTRB(
            left,
            size.height - h,
            left + math.max(1.0, subW - 0.5),
            size.height,
          );
          final paint = Paint()..color = seriesColors[s.id] ?? colors.accent;
          canvas.drawRect(rect, paint);
        }
      }
    }

    // Vertical annotation lines
    for (final ann in annotations) {
      if (ann.timestamp.isBefore(visibleDomain.start) ||
          ann.timestamp.isAfter(visibleDomain.end)) {
        continue;
      }
      final ax = xFor(ann.timestamp);
      final annColor = resolveTone(ann.tone, colors);
      final p = Paint()
        ..color = annColor.withValues(alpha: 0.7)
        ..strokeWidth = 1.25;
      canvas.drawLine(Offset(ax, 0), Offset(ax, size.height), p);
    }

    // Brush selection overlay + handles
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
      final handlePaint = Paint()
        ..color = colors.accent
        ..strokeWidth = 2;
      canvas.drawLine(
        Offset(rect.left, 0),
        Offset(rect.left, size.height),
        handlePaint,
      );
      canvas.drawLine(
        Offset(rect.right, 0),
        Offset(rect.right, size.height),
        handlePaint,
      );
    }

    // Synced hover crosshair
    if (hoverTime != null &&
        !hoverTime!.isBefore(visibleDomain.start) &&
        !hoverTime!.isAfter(visibleDomain.end)) {
      final hx = xFor(hoverTime!);
      final crossPaint = Paint()
        ..color = colors.text.withValues(alpha: 0.45)
        ..strokeWidth = 1;
      canvas.drawLine(Offset(hx, 0), Offset(hx, size.height), crossPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _AppHistogramPainter old) =>
      old.buckets != buckets ||
      old.series != series ||
      old.visibleDomain != visibleDomain ||
      old.hoverTime != hoverTime ||
      old.brushSelection != brushSelection ||
      old.annotations != annotations ||
      old.stacked != stacked ||
      old.colors != colors;
}
