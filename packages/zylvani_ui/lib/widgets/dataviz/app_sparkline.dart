import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../buttons/keyboard_focus_ring.dart';
import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../foundation/zylvani_reduce_motion.dart';
import 'app_chart_state.dart';

/// Semantic tone for [AppSparkline] and [AppMetricCard].
enum AppSparklineTone { neutral, positive, negative, accent }

/// Smooth custom-painted cubic Bézier sparkline chart with subtle area
/// gradient fade and interactive pointer-hover scrubbing.
class AppSparkline extends StatefulWidget {
  const AppSparkline({
    super.key,
    required this.values,
    this.tone = AppSparklineTone.accent,
    this.height = 48,
    this.strokeWidth = 2.0,
    this.showArea = true,
    this.interactive = true,
    this.onHoverPoint,
    this.semanticsIdentifier,
    this.semanticLabel,
    this.loading = false,
    this.error,
    this.onRetry,
    this.emptyTitle,
    this.emptyBody,
  });

  final List<double> values;
  final AppSparklineTone tone;
  final double height;
  final double strokeWidth;
  final bool showArea;
  final bool interactive;
  final void Function(int? index, double? value)? onHoverPoint;
  final String? semanticsIdentifier;
  final String? semanticLabel;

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
  State<AppSparkline> createState() => _AppSparklineState();
}

class _AppSparklineState extends State<AppSparkline> {
  int? _hoverIndex;

  void _updateHover(Offset localPosition, double width) {
    if (!widget.interactive || widget.values.length < 2 || width <= 0) return;
    final ratio = (localPosition.dx / width).clamp(0.0, 1.0);
    final idx = (ratio * (widget.values.length - 1)).round().clamp(
      0,
      widget.values.length - 1,
    );
    if (_hoverIndex != idx) {
      setState(() => _hoverIndex = idx);
      widget.onHoverPoint?.call(idx, widget.values[idx]);
    }
  }

  void _clearHover() {
    if (_hoverIndex != null) {
      setState(() => _hoverIndex = null);
      widget.onHoverPoint?.call(null, null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final placeholder = AppChartStateView.maybe(
      loading: widget.loading,
      error: widget.error,
      empty: widget.values.length < 2,
      height: widget.height,
      emptyTitle: widget.emptyTitle ?? 'No trend',
      emptyBody: widget.emptyBody ?? 'Need at least two points.',
      onRetry: widget.onRetry,
      semanticsIdentifier: widget.semanticsIdentifier,
    );
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final isDark = theme.brightness == Brightness.dark;

    final lineColor = switch (widget.tone) {
      AppSparklineTone.neutral => colors.textMuted,
      AppSparklineTone.positive => colors.success,
      AppSparklineTone.negative => colors.error,
      AppSparklineTone.accent => colors.accent,
    };

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier,
      label: widget.semanticLabel ?? 'Sparkline chart',
      child:
          placeholder ??
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth.isFinite
                  ? constraints.maxWidth
                  : 180.0;
              return MouseRegion(
                cursor: widget.interactive
                    ? SystemMouseCursors.precise
                    : MouseCursor.defer,
                onHover: (e) => _updateHover(e.localPosition, width),
                onExit: (_) => _clearHover(),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragUpdate: widget.interactive
                      ? (d) => _updateHover(d.localPosition, width)
                      : null,
                  onHorizontalDragEnd: widget.interactive
                      ? (_) => _clearHover()
                      : null,
                  child: SizedBox(
                    height: widget.height,
                    width: width,
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: _SparklinePainter(
                          values: widget.values,
                          lineColor: lineColor,
                          surfaceColor: colors.surface,
                          guideColor: colors.borderStrong,
                          strokeWidth: widget.strokeWidth,
                          showArea: widget.showArea,
                          hoverIndex: _hoverIndex,
                          isDark: isDark,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  _SparklinePainter({
    required this.values,
    required this.lineColor,
    required this.surfaceColor,
    required this.guideColor,
    required this.strokeWidth,
    required this.showArea,
    required this.hoverIndex,
    required this.isDark,
  });

  final List<double> values;
  final Color lineColor;
  final Color surfaceColor;
  final Color guideColor;
  final double strokeWidth;
  final bool showArea;
  final int? hoverIndex;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2 || size.width <= 0 || size.height <= 0) return;

    const topPad = 6.0;
    const bottomPad = 6.0;
    final usableHeight = math.max(1.0, size.height - topPad - bottomPad);

    var minVal = values.first;
    var maxVal = values.first;
    for (final v in values) {
      if (v < minVal) minVal = v;
      if (v > maxVal) maxVal = v;
    }
    final span = (maxVal - minVal).abs() < 1e-9 ? 1.0 : (maxVal - minVal);

    final points = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      final x = (i / (values.length - 1)) * size.width;
      final norm = (values[i] - minVal) / span;
      final y = topPad + (1.0 - norm) * usableHeight;
      points.add(Offset(x, y));
    }

    // Build smooth cubic Bézier path
    final strokePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 0; i < points.length - 1; i++) {
      final p0 = i > 0 ? points[i - 1] : points[i];
      final p1 = points[i];
      final p2 = points[i + 1];
      final p3 = i + 2 < points.length ? points[i + 2] : points[i + 1];

      const tension = 0.2;
      final cp1 = Offset(
        p1.dx + (p2.dx - p0.dx) * tension,
        (p1.dy + (p2.dy - p0.dy) * tension).clamp(
          topPad,
          size.height - bottomPad,
        ),
      );
      final cp2 = Offset(
        p2.dx - (p3.dx - p1.dx) * tension,
        (p2.dy - (p3.dy - p1.dy) * tension).clamp(
          topPad,
          size.height - bottomPad,
        ),
      );
      strokePath.cubicTo(cp1.dx, cp1.dy, cp2.dx, cp2.dy, p2.dx, p2.dy);
    }

    if (showArea) {
      final areaPath = Path.from(strokePath)
        ..lineTo(points.last.dx, size.height)
        ..lineTo(points.first.dx, size.height)
        ..close();

      final gradient = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          lineColor.withValues(alpha: isDark ? 0.22 : 0.16),
          lineColor.withValues(alpha: 0.0),
        ],
      );
      canvas.drawPath(
        areaPath,
        Paint()
          ..shader = gradient.createShader(Offset.zero & size)
          ..style = PaintingStyle.fill,
      );
    }

    canvas.drawPath(
      strokePath,
      Paint()
        ..color = lineColor
        ..strokeWidth = strokeWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    if (hoverIndex != null && hoverIndex! >= 0 && hoverIndex! < points.length) {
      final pt = points[hoverIndex!];
      // Vertical hairline guide
      canvas.drawLine(
        Offset(pt.dx, 2),
        Offset(pt.dx, size.height - 2),
        Paint()
          ..color = guideColor.withValues(alpha: 0.55)
          ..strokeWidth = 1.0,
      );
      // Outer soft halo
      canvas.drawCircle(
        pt,
        7,
        Paint()..color = lineColor.withValues(alpha: 0.20),
      );
      // Surface-cutout dot
      canvas.drawCircle(pt, 4.2, Paint()..color = surfaceColor);
      canvas.drawCircle(pt, 3.2, Paint()..color = lineColor);
    }
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.lineColor != lineColor ||
      oldDelegate.hoverIndex != hoverIndex ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.showArea != showArea ||
      oldDelegate.isDark != isDark;
}

/// Signature Warm Obsidian borderless bento KPI card with 500-weight tabular
/// display figure, semantic trend delta pill, optional caption, and embedded
/// interactive [AppSparkline].
@Deprecated('Use AppMetricTile instead; will be removed in v1.0.0.')
class AppMetricCard extends StatefulWidget {
  const AppMetricCard({
    super.key,
    required this.label,
    required this.value,
    this.delta,
    this.caption,
    this.sparklineValues,
    this.sparklineFormatter,
    this.tone = AppSparklineTone.accent,
    this.onTap,
    this.semanticsIdentifier,
  });

  final String label;
  final String value;
  final String? delta;
  final String? caption;
  final List<double>? sparklineValues;
  final String Function(double value)? sparklineFormatter;
  final AppSparklineTone tone;
  final VoidCallback? onTap;
  final String? semanticsIdentifier;

  @override
  State<AppMetricCard> createState() => _AppMetricCardState();
}

class _AppMetricCardState extends State<AppMetricCard> {
  double? _hoveredValue;
  bool _hovered = false;
  bool _focused = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final isDark = theme.brightness == Brightness.dark;
    final duration = zylvaniReduceMotionOf(context)
        ? Duration.zero
        : ZylvaniPrimitiveMotion.fast;

    final toneColor = switch (widget.tone) {
      AppSparklineTone.neutral => colors.textMuted,
      AppSparklineTone.positive => colors.success,
      AppSparklineTone.negative => colors.error,
      AppSparklineTone.accent => colors.accent,
    };

    final displayValue = _hoveredValue != null
        ? (widget.sparklineFormatter != null
              ? widget.sparklineFormatter!(_hoveredValue!)
              : _hoveredValue!.toStringAsFixed(1))
        : widget.value;

    final deltaIcon = switch (widget.tone) {
      AppSparklineTone.positive => Icons.north_east_rounded,
      AppSparklineTone.negative => Icons.south_east_rounded,
      _ => Icons.trending_flat_rounded,
    };

    final interactive = widget.onTap != null;
    final cardBg = interactive
        ? (_pressed
              ? colors.hoverOverlay
              : (_hovered ? colors.raised : colors.surface))
        : colors.surface;

    Widget card = AnimatedContainer(
      duration: duration,
      curve: ZylvaniPrimitiveMotion.emphasizedCurve,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.card),
        border: Border.all(
          color: isDark ? Colors.transparent : colors.borderSubtle,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: type.caption.copyWith(
                    color: colors.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (widget.delta != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3.5,
                  ),
                  decoration: BoxDecoration(
                    color: toneColor.withValues(alpha: isDark ? 0.14 : 0.11),
                    borderRadius: BorderRadius.circular(
                      ZylvaniPrimitiveRadius.pill,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(deltaIcon, size: 12, color: toneColor),
                      const SizedBox(width: 3),
                      Text(
                        widget.delta!,
                        style: type.captionStrong.copyWith(
                          color: toneColor,
                          fontSize: 11.5,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Text(
            displayValue,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: type.display.copyWith(
              fontSize: 28,
              fontWeight: FontWeight.w500,
              letterSpacing: -0.6,
              color: colors.text,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (widget.caption != null) ...[
            const SizedBox(height: 4),
            Text(
              _hoveredValue != null ? 'Scrubbing data point' : widget.caption!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: type.caption.copyWith(color: colors.textSubtle),
            ),
          ],
          if (widget.sparklineValues != null &&
              widget.sparklineValues!.length >= 2) ...[
            const SizedBox(height: 14),
            AppSparkline(
              values: widget.sparklineValues!,
              tone: widget.tone,
              height: 44,
              onHoverPoint: (_, val) {
                if (_hoveredValue != val) {
                  setState(() => _hoveredValue = val);
                }
              },
            ),
          ],
        ],
      ),
    );

    if (interactive) {
      card = Focus(
        onFocusChange: (f) => setState(() => _focused = f),
        child: Actions(
          actions: {
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) {
                widget.onTap?.call();
                return null;
              },
            ),
          },
          child: KeyboardFocusRing(
            radius: BorderRadius.circular(ZylvaniPrimitiveRadius.card),
            focused: _focused,
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              onEnter: (_) => setState(() => _hovered = true),
              onExit: (_) => setState(() {
                _hovered = false;
                _pressed = false;
              }),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: widget.onTap,
                onTapDown: (_) => setState(() => _pressed = true),
                onTapUp: (_) => setState(() => _pressed = false),
                onTapCancel: () => setState(() => _pressed = false),
                child: card,
              ),
            ),
          ),
        ),
      );
    }

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier,
      label: '${widget.label}: $displayValue',
      container: true,
      explicitChildNodes: true,
      child: card,
    );
  }
}
