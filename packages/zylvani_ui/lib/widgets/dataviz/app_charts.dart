import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/zylvani_interactive_surface.dart';
import 'chart_hover_overlay.dart';
import 'app_chart_state.dart';

/// Single category item for [AppBarChart] (supports one or more grouped values).
@immutable
class AppBarChartDatum {
  const AppBarChartDatum({required this.label, required this.values});

  final String label;
  final List<double> values;
}

/// Interactive vertical / grouped bar chart with subtle horizontal grid
/// hairlines, hover highlight + floating value readout, tabular numerals, and
/// `RepaintBoundary` isolation.
class AppBarChart extends StatefulWidget {
  const AppBarChart({
    super.key,
    required this.data,
    this.seriesLabels = const [],
    this.height = 220,
    this.valueFormatter,
    this.semanticsIdentifier,
    this.loading = false,
    this.error,
    this.onRetry,
    this.emptyTitle,
    this.emptyBody,
  });

  final List<AppBarChartDatum> data;
  final List<String> seriesLabels;
  final double height;
  final String Function(double value)? valueFormatter;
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
  State<AppBarChart> createState() => _AppBarChartState();
}

class _AppBarChartState extends State<AppBarChart> {
  int? _hoveredIndex;
  Offset? _hoverPosition;
  int? _keyboardIndex;
  double _chartWidth = 0;

  void _moveKeyboard(int delta) {
    if (widget.data.isEmpty) return;
    final current = _keyboardIndex ?? (delta > 0 ? -1 : widget.data.length);
    setState(() {
      _keyboardIndex = (current + delta).clamp(0, widget.data.length - 1);
    });
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.arrowDown) {
      _moveKeyboard(1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.arrowUp) {
      _moveKeyboard(-1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.home && widget.data.isNotEmpty) {
      setState(() => _keyboardIndex = 0);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.end && widget.data.isNotEmpty) {
      setState(() => _keyboardIndex = widget.data.length - 1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape && _keyboardIndex != null) {
      setState(() => _keyboardIndex = null);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  String _format(double v) =>
      widget.valueFormatter?.call(v) ??
      (v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1));

  List<Color> _palette(ZylvaniSemanticColors colors) => [
    colors.accent,
    colors.success,
    colors.warn,
    colors.info,
    colors.error,
  ];

  void _updateHover(Offset localPosition, double width) {
    if (widget.data.isEmpty || width <= 0) return;
    _hoverPosition = localPosition;
    final slot = (localPosition.dx / (width / widget.data.length))
        .floor()
        .clamp(0, widget.data.length - 1);
    // Always rebuild so the floating readout follows the pointer.
    setState(() => _hoveredIndex = slot);
  }

  @override
  Widget build(BuildContext context) {
    final placeholder = AppChartStateView.maybe(
      loading: widget.loading,
      error: widget.error,
      empty: widget.data.isEmpty,
      height: widget.height,
      emptyTitle: widget.emptyTitle ?? 'No categories',
      emptyBody: widget.emptyBody ?? 'Add a series to plot this bar chart.',
      onRetry: widget.onRetry,
      semanticsIdentifier: widget.semanticsIdentifier,
    );
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final palette = _palette(colors);

    final keyboardActive =
        _hoveredIndex == null &&
        _keyboardIndex != null &&
        _keyboardIndex! < widget.data.length;
    final activeIndex =
        _hoveredIndex ?? (keyboardActive ? _keyboardIndex : null);
    final hovered = activeIndex != null && activeIndex < widget.data.length
        ? widget.data[activeIndex]
        : null;
    final readoutAnchor = keyboardActive && _chartWidth > 0
        ? Offset((activeIndex! + 0.5) * _chartWidth / widget.data.length, 0)
        : (hovered != null ? _hoverPosition : null);

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-bar-chart',
      label: 'Bar chart with ${widget.data.length} categories',
      container: true,
      explicitChildNodes: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top legend + dynamic hover readout
          Wrap(
            spacing: ZylvaniPrimitiveSpace.s3,
            runSpacing: ZylvaniPrimitiveSpace.s2,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (widget.seriesLabels.isNotEmpty)
                Wrap(
                  spacing: ZylvaniPrimitiveSpace.s3,
                  runSpacing: ZylvaniPrimitiveSpace.s1,
                  children: [
                    for (int i = 0; i < widget.seriesLabels.length; i++)
                      _LegendItem(
                        color: palette[i % palette.length],
                        label: widget.seriesLabels[i],
                      ),
                  ],
                )
              else
                const SizedBox.shrink(),
            ],
          ),
          const SizedBox(height: ZylvaniPrimitiveSpace.s3),
          SizedBox(
            height: widget.height,
            child:
                placeholder ??
                LayoutBuilder(
                  builder: (context, constraints) {
                    _chartWidth = constraints.maxWidth;
                    return MouseRegion(
                      onHover: (e) =>
                          _updateHover(e.localPosition, constraints.maxWidth),
                      onExit: (_) => setState(() => _hoveredIndex = null),
                      child: GestureDetector(
                        onTapDown: (d) =>
                            _updateHover(d.localPosition, constraints.maxWidth),
                        child: Focus(
                          onFocusChange: (focused) => setState(() {
                            if (focused && widget.data.isNotEmpty) {
                              _keyboardIndex ??= 0;
                            } else if (!focused) {
                              _keyboardIndex = null;
                            }
                          }),
                          onKeyEvent: _handleKey,
                          child: ChartHoverOverlay(
                            anchor: readoutAnchor,
                            tooltip: hovered == null
                                ? null
                                : ChartTooltipBubble(
                                    title: hovered.label,
                                    rows: [
                                      for (
                                        int i = 0;
                                        i < hovered.values.length;
                                        i++
                                      )
                                        ChartTooltipRow(
                                          label: i < widget.seriesLabels.length
                                              ? widget.seriesLabels[i]
                                              : 'Value',
                                          value: _format(hovered.values[i]),
                                          color: palette[i % palette.length],
                                        ),
                                    ],
                                  ),
                            child: RepaintBoundary(
                              child: CustomPaint(
                                size: Size(constraints.maxWidth, widget.height),
                                painter: _BarChartPainter(
                                  data: widget.data,
                                  palette: palette,
                                  gridColor: colors.borderSubtle,
                                  hoverBgColor: colors.hoverOverlay,
                                  hoveredIndex: activeIndex,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
          ),
          const SizedBox(height: ZylvaniPrimitiveSpace.s2),
          if (widget.data.isEmpty)
            const AppChartCaptionReserve()
          else
            Row(
              children: [
                for (int i = 0; i < widget.data.length; i++)
                  Expanded(
                    child: Text(
                      widget.data[i].label,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: type.caption.copyWith(
                        color: activeIndex == i
                            ? colors.text
                            : colors.textMuted,
                        fontWeight: activeIndex == i
                            ? FontWeight.w600
                            : FontWeight.w400,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _BarChartPainter extends CustomPainter {
  _BarChartPainter({
    required this.data,
    required this.palette,
    required this.gridColor,
    required this.hoverBgColor,
    required this.hoveredIndex,
  });

  final List<AppBarChartDatum> data;
  final List<Color> palette;
  final Color gridColor;
  final Color hoverBgColor;
  final int? hoveredIndex;

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty || size.width <= 0 || size.height <= 0) return;

    double maxVal = 0;
    for (final d in data) {
      for (final v in d.values) {
        if (v > maxVal) maxVal = v;
      }
    }
    if (maxVal <= 0) maxVal = 1;

    // 4 horizontal grid hairlines
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    const gridLines = 4;
    for (int i = 0; i <= gridLines; i++) {
      final y = size.height * (i / gridLines);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final slotWidth = size.width / data.length;
    final groupPadding = math.min(14.0, slotWidth * 0.18);

    for (int i = 0; i < data.length; i++) {
      final slotLeft = i * slotWidth;
      if (hoveredIndex == i) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(slotLeft + 2, 0, slotWidth - 4, size.height),
            const Radius.circular(8),
          ),
          Paint()..color = hoverBgColor,
        );
      }

      final values = data[i].values;
      if (values.isEmpty) continue;
      final usableWidth = math.max(8.0, slotWidth - groupPadding * 2);
      final barGap = values.length > 1 ? 4.0 : 0.0;
      final barWidth = math.max(
        4.0,
        (usableWidth - barGap * (values.length - 1)) / values.length,
      );

      for (int s = 0; s < values.length; s++) {
        final v = values[s].clamp(0.0, maxVal);
        final barHeight = (v / maxVal) * (size.height - 6);
        final x = slotLeft + groupPadding + s * (barWidth + barGap);
        final y = size.height - barHeight;
        final baseColor = palette[s % palette.length];
        final color = hoveredIndex != null && hoveredIndex != i
            ? baseColor.withValues(alpha: 0.45)
            : baseColor;
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(x, y, barWidth, barHeight),
            topLeft: const Radius.circular(6),
            topRight: const Radius.circular(6),
          ),
          Paint()..color = color,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BarChartPainter oldDelegate) {
    return oldDelegate.data != data ||
        oldDelegate.hoveredIndex != hoveredIndex ||
        oldDelegate.gridColor != gridColor ||
        oldDelegate.hoverBgColor != hoverBgColor;
  }
}

/// Series definition for [AppAreaChart].
@immutable
class AppAreaSeries {
  const AppAreaSeries({required this.name, required this.values, this.color});

  final String name;
  final List<double> values;
  final Color? color;
}

/// Smooth single- or multi-series area/line chart with subtle gradient fill,
/// interactive hover scrub guide + point markers + value readout, legend, and
/// `RepaintBoundary` isolation.
class AppAreaChart extends StatefulWidget {
  const AppAreaChart({
    super.key,
    required this.series,
    required this.labels,
    this.height = 220,
    this.valueFormatter,
    this.semanticsIdentifier,
    this.loading = false,
    this.error,
    this.onRetry,
    this.emptyTitle,
    this.emptyBody,
  });

  final List<AppAreaSeries> series;
  final List<String> labels;
  final double height;
  final String Function(double value)? valueFormatter;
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
  State<AppAreaChart> createState() => _AppAreaChartState();
}

class _AppAreaChartState extends State<AppAreaChart> {
  int? _scrubIndex;
  Offset? _scrubPosition;
  int? _keyboardIndex;
  double _chartWidth = 0;

  void _moveKeyboard(int delta) {
    final count = widget.labels.length;
    if (count == 0) return;
    final current = _keyboardIndex ?? (delta > 0 ? -1 : count);
    setState(() {
      _keyboardIndex = (current + delta).clamp(0, count - 1);
    });
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    final count = widget.labels.length;
    if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.arrowDown) {
      _moveKeyboard(1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.arrowUp) {
      _moveKeyboard(-1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.home && count > 0) {
      setState(() => _keyboardIndex = 0);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.end && count > 0) {
      setState(() => _keyboardIndex = count - 1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape && _keyboardIndex != null) {
      setState(() => _keyboardIndex = null);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  String _format(double v) =>
      widget.valueFormatter?.call(v) ??
      (v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1));

  void _updateScrub(Offset localPosition, double width) {
    final count = widget.labels.length;
    if (count == 0 || width <= 0) return;
    _scrubPosition = localPosition;
    final ratio = (localPosition.dx / width).clamp(0.0, 1.0);
    final idx = count == 1 ? 0 : (ratio * (count - 1)).round();
    // Always rebuild so the floating readout follows the pointer.
    setState(() => _scrubIndex = idx);
  }

  @override
  Widget build(BuildContext context) {
    final placeholder = AppChartStateView.maybe(
      loading: widget.loading,
      error: widget.error,
      empty: widget.series.isEmpty || widget.labels.isEmpty,
      height: widget.height,
      emptyTitle: widget.emptyTitle ?? 'No series',
      emptyBody: widget.emptyBody ?? 'Add a series to plot this area chart.',
      onRetry: widget.onRetry,
      semanticsIdentifier: widget.semanticsIdentifier,
    );
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final palette = [
      colors.accent,
      colors.success,
      colors.warn,
      colors.info,
      colors.error,
    ];

    final resolvedSeries = [
      for (int i = 0; i < widget.series.length; i++)
        (
          series: widget.series[i],
          color: widget.series[i].color ?? palette[i % palette.length],
        ),
    ];

    final keyboardActive =
        _scrubIndex == null &&
        _keyboardIndex != null &&
        _keyboardIndex! < widget.labels.length;
    final activeScrub = _scrubIndex ?? (keyboardActive ? _keyboardIndex : null);

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-area-chart',
      label: 'Area chart with ${widget.series.length} series',
      container: true,
      explicitChildNodes: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: ZylvaniPrimitiveSpace.s3,
            runSpacing: ZylvaniPrimitiveSpace.s2,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Wrap(
                spacing: ZylvaniPrimitiveSpace.s3,
                runSpacing: ZylvaniPrimitiveSpace.s1,
                children: [
                  if (resolvedSeries.isEmpty)
                    Opacity(
                      opacity: 0,
                      child: _LegendItem(
                        color: colors.borderSubtle,
                        label: 'Series',
                      ),
                    )
                  else
                    for (final entry in resolvedSeries)
                      _LegendItem(color: entry.color, label: entry.series.name),
                ],
              ),
            ],
          ),
          const SizedBox(height: ZylvaniPrimitiveSpace.s3),
          SizedBox(
            height: widget.height,
            child:
                placeholder ??
                LayoutBuilder(
                  builder: (context, constraints) {
                    _chartWidth = constraints.maxWidth;
                    return MouseRegion(
                      onHover: (e) =>
                          _updateScrub(e.localPosition, constraints.maxWidth),
                      onExit: (_) => setState(() => _scrubIndex = null),
                      child: GestureDetector(
                        onTapDown: (d) =>
                            _updateScrub(d.localPosition, constraints.maxWidth),
                        onHorizontalDragUpdate: (d) =>
                            _updateScrub(d.localPosition, constraints.maxWidth),
                        child: Focus(
                          onFocusChange: (focused) => setState(() {
                            if (focused && widget.labels.isNotEmpty) {
                              _keyboardIndex ??= 0;
                            } else if (!focused) {
                              _keyboardIndex = null;
                            }
                          }),
                          onKeyEvent: _handleKey,
                          child: ChartHoverOverlay(
                            anchor: keyboardActive && _chartWidth > 0
                                ? Offset(
                                    widget.labels.length == 1
                                        ? _chartWidth / 2
                                        : activeScrub! *
                                              _chartWidth /
                                              (widget.labels.length - 1),
                                    0,
                                  )
                                : (activeScrub != null &&
                                          activeScrub < widget.labels.length
                                      ? _scrubPosition
                                      : null),
                            tooltip:
                                activeScrub == null ||
                                    activeScrub >= widget.labels.length
                                ? null
                                : ChartTooltipBubble(
                                    title: widget.labels[activeScrub],
                                    rows: [
                                      for (final e in resolvedSeries)
                                        ChartTooltipRow(
                                          label: e.series.name,
                                          value: _format(
                                            activeScrub < e.series.values.length
                                                ? e.series.values[activeScrub]
                                                : 0.0,
                                          ),
                                          color: e.color,
                                        ),
                                    ],
                                  ),
                            child: RepaintBoundary(
                              child: CustomPaint(
                                size: Size(constraints.maxWidth, widget.height),
                                painter: _AreaChartPainter(
                                  series: resolvedSeries,
                                  pointCount: widget.labels.length,
                                  gridColor: colors.borderSubtle,
                                  guideColor: colors.borderStrong,
                                  surfaceColor: colors.surface,
                                  scrubIndex: activeScrub,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
          ),
          const SizedBox(height: ZylvaniPrimitiveSpace.s2),
          if (widget.labels.isEmpty)
            const AppChartCaptionReserve()
          else
            LayoutBuilder(
              builder: (context, labelConstraints) {
                // Thin out axis labels on narrow charts so neighbouring labels
                // never collide; the first and last labels always stay.
                final count = widget.labels.length;
                final scale = MediaQuery.textScalerOf(context).scale(1);
                final perLabel = count == 0
                    ? 1.0
                    : labelConstraints.maxWidth / count;
                final step = perLabel <= 0
                    ? 1
                    : math.max(1, (56 * scale / perLabel).ceil());
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (int i = 0; i < widget.labels.length; i++)
                      Flexible(
                        child: Text(
                          _showAxisLabel(i, count, step)
                              ? widget.labels[i]
                              : '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: type.caption.copyWith(
                            color: activeScrub == i
                                ? colors.text
                                : colors.textMuted,
                            fontWeight: activeScrub == i
                                ? FontWeight.w600
                                : FontWeight.w400,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}

class _AreaChartPainter extends CustomPainter {
  _AreaChartPainter({
    required this.series,
    required this.pointCount,
    required this.gridColor,
    required this.guideColor,
    required this.surfaceColor,
    required this.scrubIndex,
  });

  final List<({AppAreaSeries series, Color color})> series;
  final int pointCount;
  final Color gridColor;
  final Color guideColor;
  final Color surfaceColor;
  final int? scrubIndex;

  @override
  void paint(Canvas canvas, Size size) {
    if (series.isEmpty ||
        pointCount == 0 ||
        size.width <= 0 ||
        size.height <= 0) {
      return;
    }

    double maxVal = 0;
    for (final s in series) {
      for (final v in s.series.values) {
        if (v > maxVal) maxVal = v;
      }
    }
    if (maxVal <= 0) maxVal = 1;

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (int i = 0; i <= 4; i++) {
      final y = size.height * (i / 4);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final stepX = pointCount > 1 ? size.width / (pointCount - 1) : 0.0;
    const topPad = 10.0;
    final usableH = size.height - topPad;

    for (final entry in series) {
      final values = entry.series.values;
      if (values.isEmpty) continue;
      final points = <Offset>[];
      for (int i = 0; i < values.length; i++) {
        final x = i * stepX;
        final y =
            topPad + usableH * (1 - (values[i].clamp(0.0, maxVal) / maxVal));
        points.add(Offset(x, y));
      }

      final linePath = Path()..moveTo(points.first.dx, points.first.dy);
      for (int i = 1; i < points.length; i++) {
        final prev = points[i - 1];
        final curr = points[i];
        final midX = (prev.dx + curr.dx) / 2;
        linePath.cubicTo(midX, prev.dy, midX, curr.dy, curr.dx, curr.dy);
      }

      final areaPath = Path.from(linePath)
        ..lineTo(points.last.dx, size.height)
        ..lineTo(points.first.dx, size.height)
        ..close();

      final gradient = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          entry.color.withValues(alpha: 0.24),
          entry.color.withValues(alpha: 0.01),
        ],
      );
      canvas.drawPath(
        areaPath,
        Paint()..shader = gradient.createShader(Offset.zero & size),
      );
      canvas.drawPath(
        linePath,
        Paint()
          ..color = entry.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round,
      );
    }

    if (scrubIndex != null && scrubIndex! < pointCount) {
      final x = scrubIndex! * stepX;
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        Paint()
          ..color = guideColor
          ..strokeWidth = 1.0,
      );
      for (final entry in series) {
        final vals = entry.series.values;
        if (scrubIndex! >= vals.length) continue;
        final y =
            topPad +
            usableH * (1 - (vals[scrubIndex!].clamp(0.0, maxVal) / maxVal));
        canvas.drawCircle(Offset(x, y), 5, Paint()..color = entry.color);
        canvas.drawCircle(Offset(x, y), 2.2, Paint()..color = surfaceColor);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _AreaChartPainter oldDelegate) {
    return oldDelegate.series != series ||
        oldDelegate.scrubIndex != scrubIndex ||
        oldDelegate.gridColor != gridColor ||
        oldDelegate.guideColor != guideColor;
  }
}

/// Slice model for [AppDonutChart].
@immutable
class AppDonutSlice {
  const AppDonutSlice({required this.label, required this.value, this.color});

  final String label;
  final double value;
  final Color? color;
}

/// Ring/donut chart with dynamic center KPI readout that updates on slice or
/// legend hover, percentage/value breakdown, and `RepaintBoundary` isolation.
class AppDonutChart extends StatefulWidget {
  const AppDonutChart({
    super.key,
    required this.slices,
    this.centerLabel = 'Total',
    this.size = 180,
    this.strokeWidth = 22,
    this.valueFormatter,
    this.semanticsIdentifier,
    this.loading = false,
    this.error,
    this.onRetry,
    this.emptyTitle,
    this.emptyBody,
  });

  final List<AppDonutSlice> slices;
  final String centerLabel;
  final double size;
  final double strokeWidth;
  final String Function(double value)? valueFormatter;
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
  State<AppDonutChart> createState() => _AppDonutChartState();
}

class _AppDonutChartState extends State<AppDonutChart> {
  int? _activeIndex;

  void _moveKeyboard(int delta) {
    final count = widget.slices.length;
    if (count == 0) return;
    final current = _activeIndex ?? (delta > 0 ? -1 : count);
    setState(() => _activeIndex = (current + delta).clamp(0, count - 1));
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    final count = widget.slices.length;
    if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.arrowDown) {
      _moveKeyboard(1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.arrowUp) {
      _moveKeyboard(-1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.home && count > 0) {
      setState(() => _activeIndex = 0);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.end && count > 0) {
      setState(() => _activeIndex = count - 1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape && _activeIndex != null) {
      setState(() => _activeIndex = null);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  String _format(double v) =>
      widget.valueFormatter?.call(v) ??
      (v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1));

  void _hitTest(Offset localPosition) {
    final total = widget.slices.fold<double>(0, (sum, s) => sum + s.value);
    if (total <= 0) return;
    final center = Offset(widget.size / 2, widget.size / 2);
    final delta = localPosition - center;
    final dist = delta.distance;
    final outer = widget.size / 2;
    final inner = outer - widget.strokeWidth - 8;
    if (dist < inner || dist > outer + 4) {
      if (_activeIndex != null) setState(() => _activeIndex = null);
      return;
    }
    var angle = math.atan2(delta.dy, delta.dx) + math.pi / 2;
    if (angle < 0) angle += math.pi * 2;
    double acc = 0;
    for (int i = 0; i < widget.slices.length; i++) {
      final sweep = (widget.slices[i].value / total) * math.pi * 2;
      if (angle >= acc && angle <= acc + sweep) {
        if (_activeIndex != i) setState(() => _activeIndex = i);
        return;
      }
      acc += sweep;
    }
  }

  @override
  Widget build(BuildContext context) {
    final placeholder = AppChartStateView.maybe(
      loading: widget.loading,
      error: widget.error,
      empty:
          widget.slices.isEmpty ||
          widget.slices.fold<double>(0, (s, e) => s + e.value) <= 0,
      height: widget.size,
      width: widget.size,
      emptyTitle: widget.emptyTitle ?? 'No slices',
      emptyBody: widget.emptyBody ?? 'Add a slice to plot this donut chart.',
      onRetry: widget.onRetry,
      semanticsIdentifier: widget.semanticsIdentifier,
    );
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final palette = [
      colors.accent,
      colors.success,
      colors.warn,
      colors.info,
      colors.error,
    ];

    final total = widget.slices.fold<double>(0, (sum, s) => sum + s.value);
    final activeSlice =
        _activeIndex != null && _activeIndex! < widget.slices.length
        ? widget.slices[_activeIndex!]
        : null;
    final centerValue = activeSlice != null
        ? _format(activeSlice.value)
        : _format(total);
    final centerCaption = activeSlice?.label ?? widget.centerLabel;

    final resolvedSlices = [
      for (int i = 0; i < widget.slices.length; i++)
        (
          slice: widget.slices[i],
          color: widget.slices[i].color ?? palette[i % palette.length],
        ),
    ];

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-donut-chart',
      label: 'Donut chart ${widget.centerLabel}: ${_format(total)}',
      container: true,
      explicitChildNodes: true,
      child: Wrap(
        spacing: ZylvaniPrimitiveSpace.s6,
        runSpacing: ZylvaniPrimitiveSpace.s4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: widget.size,
            height: widget.size,
            child:
                placeholder ??
                MouseRegion(
                  onHover: (e) => _hitTest(e.localPosition),
                  onExit: (_) => setState(() => _activeIndex = null),
                  child: GestureDetector(
                    onTapDown: (d) => _hitTest(d.localPosition),
                    child: Focus(
                      onFocusChange: (focused) => setState(() {
                        if (focused && widget.slices.isNotEmpty) {
                          _activeIndex ??= 0;
                        } else if (!focused) {
                          _activeIndex = null;
                        }
                      }),
                      onKeyEvent: _handleKey,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          RepaintBoundary(
                            child: CustomPaint(
                              size: Size.square(widget.size),
                              painter: _DonutChartPainter(
                                slices: resolvedSlices,
                                total: total,
                                strokeWidth: widget.strokeWidth,
                                trackColor: colors.borderSubtle,
                                activeIndex: _activeIndex,
                              ),
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.all(widget.strokeWidth + 8),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  centerValue,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: type.heading.copyWith(
                                    color: colors.text,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                Text(
                                  centerCaption,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: type.caption.copyWith(
                                    color: colors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 180, maxWidth: 280),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (resolvedSlices.isEmpty)
                  ExcludeSemantics(
                    child: Opacity(
                      opacity: 0,
                      child: ZylvaniInteractiveSurface(
                        borderRadius: BorderRadius.circular(
                          ZylvaniPrimitiveRadius.sm,
                        ),
                        restingBorderColor: Colors.transparent,
                        selectedBorderColor: colors.borderSubtle,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 5,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: colors.textMuted,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Slice',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: type.body.copyWith(color: colors.text),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '0 (0%)',
                              style: type.monoSm.copyWith(
                                color: colors.textMuted,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                for (int i = 0; i < resolvedSlices.length; i++) ...[
                  if (i > 0) const SizedBox(height: 6),
                  () {
                    final entry = resolvedSlices[i];
                    final pct = total > 0
                        ? (entry.slice.value / total * 100)
                        : 0.0;
                    final isActive = _activeIndex == i;
                    return ZylvaniInteractiveSurface(
                      semanticsIdentifier: 'donut-legend-$i',
                      semanticLabel:
                          '${entry.slice.label}, ${_format(entry.slice.value)}, ${pct.toStringAsFixed(0)} percent',
                      selected: isActive,
                      onHoverChanged: (hovering) {
                        setState(() => _activeIndex = hovering ? i : null);
                      },
                      onTap: () => setState(
                        () => _activeIndex = _activeIndex == i ? null : i,
                      ),
                      borderRadius: BorderRadius.circular(
                        ZylvaniPrimitiveRadius.sm,
                      ),
                      restingColor: isActive
                          ? colors.hoverOverlay
                          : Colors.transparent,
                      selectedColor: colors.hoverOverlay,
                      hoverColor: colors.hoverOverlay,
                      restingBorderColor: Colors.transparent,
                      selectedBorderColor: colors.borderSubtle,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: entry.color,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              entry.slice.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: type.body.copyWith(color: colors.text),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${_format(entry.slice.value)} (${pct.toStringAsFixed(0)}%)',
                            style: type.monoSm.copyWith(
                              color: colors.textMuted,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }(),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DonutChartPainter extends CustomPainter {
  _DonutChartPainter({
    required this.slices,
    required this.total,
    required this.strokeWidth,
    required this.trackColor,
    required this.activeIndex,
  });

  final List<({AppDonutSlice slice, Color color})> slices;
  final double total;
  final double strokeWidth;
  final Color trackColor;
  final int? activeIndex;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    if (total <= 0 || slices.isEmpty) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = trackColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth,
      );
      return;
    }

    double startAngle = -math.pi / 2;
    const gap = 0.03;
    for (int i = 0; i < slices.length; i++) {
      final entry = slices[i];
      final sweep = (entry.slice.value / total) * math.pi * 2;
      final isActive = activeIndex == i;
      final paint = Paint()
        ..color = activeIndex != null && !isActive
            ? entry.color.withValues(alpha: 0.4)
            : entry.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = isActive ? strokeWidth + 3 : strokeWidth
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(
        rect,
        startAngle + gap / 2,
        math.max(0.01, sweep - gap),
        false,
        paint,
      );
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutChartPainter oldDelegate) {
    return oldDelegate.slices != slices ||
        oldDelegate.total != total ||
        oldDelegate.activeIndex != activeIndex ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: theme.typography.caption.copyWith(
              color: theme.colors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

/// Whether axis label [i] of [count] is drawn when only every [step]th label
/// fits. First and last always show; labels too close to the last are skipped.
bool _showAxisLabel(int i, int count, int step) {
  if (step <= 1 || i == 0 || i == count - 1) return true;
  if (i % step != 0) return false;
  return count - 1 - i >= step;
}
