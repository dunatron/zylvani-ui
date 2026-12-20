import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import 'app_span_waterfall.dart';
import '../dataviz/app_chart_state.dart';

enum _MinimapDragMode { none, pan, resizeLeft, resizeRight, brushNew }

/// Compact full-trace overview bar rendered in a single [CustomPaint] inside a
/// [RepaintBoundary]. Displays all spans as micro-bars and provides a
/// draggable/resizable viewport brush synced bidirectionally with
/// [AppSpanWaterfall] via [ZylvaniTraceViewportController].
class AppTraceMinimap extends StatefulWidget {
  const AppTraceMinimap({
    super.key,
    required this.spans,
    required this.controller,
    this.totalDuration,
    this.height = 56,
    this.semanticsIdentifier,
    this.loading = false,
    this.error,
    this.onRetry,
    this.emptyTitle,
    this.emptyBody,
  });

  final List<ZylvaniSpanNode> spans;
  final ZylvaniTraceViewportController controller;
  final Duration? totalDuration;
  final double height;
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
  State<AppTraceMinimap> createState() => _AppTraceMinimapState();
}

class _AppTraceMinimapState extends State<AppTraceMinimap> {
  _MinimapDragMode _dragMode = _MinimapDragMode.none;
  double _dragAnchorFraction = 0.0;
  double _initialStart = 0.0;
  double _initialEnd = 1.0;

  void _onPanStart(DragStartDetails details, double width) {
    if (width <= 0) return;
    final frac = (details.localPosition.dx / width).clamp(0.0, 1.0);
    final s = widget.controller.startFraction;
    final e = widget.controller.endFraction;
    final handleTol = math.max(0.025, 10.0 / width);

    _dragAnchorFraction = frac;
    _initialStart = s;
    _initialEnd = e;

    if ((frac - s).abs() <= handleTol) {
      _dragMode = _MinimapDragMode.resizeLeft;
    } else if ((frac - e).abs() <= handleTol) {
      _dragMode = _MinimapDragMode.resizeRight;
    } else if (frac > s && frac < e && widget.controller.isZoomed) {
      _dragMode = _MinimapDragMode.pan;
    } else {
      _dragMode = _MinimapDragMode.brushNew;
      widget.controller.setRange(frac, math.min(1.0, frac + 0.02));
    }
  }

  void _onPanUpdate(DragUpdateDetails details, double width) {
    if (width <= 0 || _dragMode == _MinimapDragMode.none) return;
    final frac = (details.localPosition.dx / width).clamp(0.0, 1.0);
    switch (_dragMode) {
      case _MinimapDragMode.resizeLeft:
        widget.controller.setRange(
          math.min(
            frac,
            _initialEnd - ZylvaniTraceViewportController.minWindowSpan,
          ),
          _initialEnd,
        );
      case _MinimapDragMode.resizeRight:
        widget.controller.setRange(
          _initialStart,
          math.max(
            frac,
            _initialStart + ZylvaniTraceViewportController.minWindowSpan,
          ),
        );
      case _MinimapDragMode.pan:
        final delta = frac - _dragAnchorFraction;
        final span = _initialEnd - _initialStart;
        final nextStart = (_initialStart + delta).clamp(0.0, 1.0 - span);
        widget.controller.setRange(nextStart, nextStart + span);
      case _MinimapDragMode.brushNew:
        widget.controller.setRange(_dragAnchorFraction, frac);
      case _MinimapDragMode.none:
        break;
    }
  }

  void _onPanEnd(DragEndDetails _) {
    _dragMode = _MinimapDragMode.none;
  }

  @override
  Widget build(BuildContext context) {
    final placeholder = AppChartStateView.maybe(
      loading: widget.loading,
      error: widget.error,
      empty: widget.spans.isEmpty,
      height: widget.height,
      emptyTitle: widget.emptyTitle ?? 'No spans',
      emptyBody: widget.emptyBody ?? 'Nothing to overview.',
      onRetry: widget.onRetry,
      semanticsIdentifier: widget.semanticsIdentifier,
    );
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final totalDuration =
        widget.totalDuration ?? computeZylvaniTraceDuration(widget.spans);

    return ZylvaniTestSemantics(
      identifier:
          widget.semanticsIdentifier ?? 'zylvani.telemetry.trace_minimap',
      label: 'Trace viewport minimap',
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
            SizedBox(
              height: widget.height,
              child:
                  placeholder ??
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.maxWidth;
                      return AnimatedBuilder(
                        animation: widget.controller,
                        builder: (context, _) {
                          return MouseRegion(
                            cursor: SystemMouseCursors.resizeLeftRight,
                            onHover: (e) {
                              if (width > 0) {
                                widget.controller.setHoverFraction(
                                  (e.localPosition.dx / width).clamp(0.0, 1.0),
                                );
                              }
                            },
                            onExit: (_) =>
                                widget.controller.setHoverFraction(null),
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onDoubleTap: widget.controller.reset,
                              onHorizontalDragStart: (d) =>
                                  _onPanStart(d, width),
                              onHorizontalDragUpdate: (d) =>
                                  _onPanUpdate(d, width),
                              onHorizontalDragEnd: _onPanEnd,
                              child: RepaintBoundary(
                                child: CustomPaint(
                                  size: Size(width, widget.height),
                                  painter: _TraceMinimapPainter(
                                    spans: widget.spans,
                                    totalDuration: totalDuration,
                                    startFraction:
                                        widget.controller.startFraction,
                                    endFraction: widget.controller.endFraction,
                                    hoverFraction:
                                        widget.controller.hoverFraction,
                                    colors: colors,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
            ),
            AnimatedBuilder(
              animation: widget.controller,
              builder: (context, _) {
                final startUs =
                    (totalDuration.inMicroseconds *
                            widget.controller.startFraction)
                        .round();
                final endUs =
                    (totalDuration.inMicroseconds *
                            widget.controller.endFraction)
                        .round();
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colors.raised,
                    border: Border(top: BorderSide(color: colors.borderSubtle)),
                  ),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      Text(
                        'Window: ${formatZylvaniSpanDuration(Duration(microseconds: startUs))} – ${formatZylvaniSpanDuration(Duration(microseconds: endUs))}',
                        style: type.monoSm.copyWith(color: colors.textMuted),
                      ),
                      Text(
                        widget.controller.isZoomed
                            ? 'Double-click to reset'
                            : 'Drag to zoom',
                        style: type.caption.copyWith(color: colors.textSubtle),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _TraceMinimapPainter extends CustomPainter {
  _TraceMinimapPainter({
    required this.spans,
    required this.totalDuration,
    required this.startFraction,
    required this.endFraction,
    required this.hoverFraction,
    required this.colors,
  });

  final List<ZylvaniSpanNode> spans;
  final Duration totalDuration;
  final double startFraction;
  final double endFraction;
  final double? hoverFraction;
  final ZylvaniSemanticColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final totalUs = math.max(1, totalDuration.inMicroseconds);
    const padY = 6.0;
    final usableH = math.max(1.0, size.height - padY * 2);

    if (spans.isNotEmpty) {
      final count = spans.length;
      final stepY = usableH / math.max(1, count);
      final barH = stepY.clamp(1.2, 4.0);
      for (var i = 0; i < count; i++) {
        final s = spans[i];
        final x0 = (s.startOffset.inMicroseconds / totalUs) * size.width;
        final x1 = (s.endOffset.inMicroseconds / totalUs) * size.width;
        final w = math.max(2.0, x1 - x0);
        final y = padY + i * stepY;
        final color = resolveZylvaniSpanColor(s, colors);
        canvas.drawRect(
          Rect.fromLTWH(x0, y, w, barH),
          Paint()..color = color.withValues(alpha: s.isError ? 0.95 : 0.72),
        );
      }
    }

    final leftX = startFraction * size.width;
    final rightX = endFraction * size.width;
    final maskPaint = Paint()..color = colors.scrim.withValues(alpha: 0.32);
    if (leftX > 0) {
      canvas.drawRect(Rect.fromLTWH(0, 0, leftX, size.height), maskPaint);
    }
    if (rightX < size.width) {
      canvas.drawRect(
        Rect.fromLTWH(rightX, 0, size.width - rightX, size.height),
        maskPaint,
      );
    }

    final windowRect = Rect.fromLTRB(leftX, 1, rightX, size.height - 1);
    canvas.drawRect(
      windowRect,
      Paint()
        ..color = colors.accent.withValues(alpha: 0.08)
        ..style = PaintingStyle.fill,
    );
    canvas.drawRect(
      windowRect,
      Paint()
        ..color = colors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    final handlePaint = Paint()..color = colors.accent;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(leftX.clamp(3.0, size.width - 3.0), size.height / 2),
          width: 4,
          height: math.min(20, size.height * 0.45),
        ),
        const Radius.circular(2),
      ),
      handlePaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(rightX.clamp(3.0, size.width - 3.0), size.height / 2),
          width: 4,
          height: math.min(20, size.height * 0.45),
        ),
        const Radius.circular(2),
      ),
      handlePaint,
    );

    if (hoverFraction != null) {
      final hx = hoverFraction! * size.width;
      canvas.drawLine(
        Offset(hx, 0),
        Offset(hx, size.height),
        Paint()
          ..color = colors.text.withValues(alpha: 0.5)
          ..strokeWidth = 1,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TraceMinimapPainter oldDelegate) {
    return !identical(oldDelegate.spans, spans) ||
        oldDelegate.startFraction != startFraction ||
        oldDelegate.endFraction != endFraction ||
        oldDelegate.hoverFraction != hoverFraction ||
        oldDelegate.colors != colors;
  }
}
