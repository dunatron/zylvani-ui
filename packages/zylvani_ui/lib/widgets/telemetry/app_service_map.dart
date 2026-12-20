import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../dataviz/app_chart_state.dart';
import '../dataviz/chart_hover_overlay.dart';

/// One service node on [AppServiceMap].
@immutable
class ZylvaniServiceNode {
  const ZylvaniServiceNode({
    required this.id,
    required this.label,
    this.requestsPerMinute = 0,
    this.errorRate = 0,
  });

  final String id;
  final String label;
  final double requestsPerMinute;

  /// Error fraction from 0 to 1.
  final double errorRate;
}

/// Directed call between two [ZylvaniServiceNode]s.
@immutable
class ZylvaniServiceEdge {
  const ZylvaniServiceEdge({
    required this.from,
    required this.to,
    this.requestsPerMinute = 0,
  });

  final String from;
  final String to;
  final double requestsPerMinute;
}

/// Service dependency map with hover and keyboard readouts.
///
/// Nodes are placed on a fixed plot. Loading, empty, and error keep the
/// title and plot height so the surrounding layout does not shift.
class AppServiceMap extends StatefulWidget {
  const AppServiceMap({
    super.key,
    required this.nodes,
    this.edges = const [],
    this.title,
    this.height = 280,
    this.onSelectNode,
    this.semanticsIdentifier,
    this.loading = false,
    this.error,
    this.onRetry,
    this.emptyTitle,
    this.emptyBody,
  });

  final List<ZylvaniServiceNode> nodes;
  final List<ZylvaniServiceEdge> edges;
  final String? title;
  final double height;
  final ValueChanged<ZylvaniServiceNode>? onSelectNode;
  final String? semanticsIdentifier;
  final bool loading;
  final String? error;
  final VoidCallback? onRetry;
  final String? emptyTitle;
  final String? emptyBody;

  @override
  State<AppServiceMap> createState() => _AppServiceMapState();
}

class _AppServiceMapState extends State<AppServiceMap> {
  final FocusNode _focusNode = FocusNode();
  int? _activeIndex;
  Offset? _anchor;
  bool _focused = false;

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  List<Offset> _centers(Size size, int count) {
    if (count == 0) return const [];
    final cols = math.max(1, math.min(count, size.width < 420 ? 2 : 3));
    final rows = (count / cols).ceil();
    final cellW = size.width / cols;
    final cellH = size.height / rows;
    return [
      for (var i = 0; i < count; i++)
        Offset((i % cols + 0.5) * cellW, (i ~/ cols + 0.5) * cellH),
    ];
  }

  int? _hit(Offset local, Size size) {
    final centers = _centers(size, widget.nodes.length);
    var best = -1;
    var bestDist = 36.0;
    for (var i = 0; i < centers.length; i++) {
      final d = (centers[i] - local).distance;
      if (d < bestDist) {
        bestDist = d;
        best = i;
      }
    }
    return best < 0 ? null : best;
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent || widget.nodes.isEmpty) {
      return KeyEventResult.ignored;
    }
    final current = _activeIndex ?? 0;
    if (event.logicalKey == LogicalKeyboardKey.arrowRight ||
        event.logicalKey == LogicalKeyboardKey.arrowDown) {
      setState(() {
        _activeIndex = (current + 1) % widget.nodes.length;
        _anchor = null;
      });
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowLeft ||
        event.logicalKey == LogicalKeyboardKey.arrowUp) {
      setState(() {
        _activeIndex =
            (current - 1 + widget.nodes.length) % widget.nodes.length;
        _anchor = null;
      });
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.space) {
      widget.onSelectNode?.call(widget.nodes[current]);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final placeholder = AppChartStateView.maybe(
      loading: widget.loading,
      error: widget.error,
      empty: widget.nodes.isEmpty,
      height: widget.height,
      emptyTitle: widget.emptyTitle ?? 'No services',
      emptyBody: widget.emptyBody ?? 'Service calls appear once traffic lands.',
      onRetry: widget.onRetry,
      semanticsIdentifier: widget.semanticsIdentifier,
    );
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final active = _activeIndex != null && _activeIndex! < widget.nodes.length
        ? widget.nodes[_activeIndex!]
        : null;

    final plot = SizedBox(
      height: widget.height,
      width: double.infinity,
      child:
          placeholder ??
          _ServiceMapPlot(
            nodes: widget.nodes,
            edges: widget.edges,
            activeIndex: _activeIndex,
            colors: colors,
            type: type,
            centersFor: _centers,
            textScaler: MediaQuery.textScalerOf(context),
            onHover: (local, size) {
              final hit = _hit(local, size);
              setState(() {
                _activeIndex = hit;
                _anchor = hit == null ? null : local;
              });
            },
            onExit: () => setState(() {
              if (!_focused) {
                _activeIndex = null;
                _anchor = null;
              }
            }),
            onTap: (local, size) {
              _focusNode.requestFocus();
              final hit = _hit(local, size);
              if (hit == null) return;
              setState(() {
                _activeIndex = hit;
                _anchor = local;
              });
              widget.onSelectNode?.call(widget.nodes[hit]);
            },
          ),
    );

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-service-map',
      label: widget.title ?? 'Service map',
      container: true,
      explicitChildNodes: true,
      child: Focus(
        focusNode: _focusNode,
        onFocusChange: (focused) => setState(() {
          _focused = focused;
          if (focused && widget.nodes.isNotEmpty) {
            _activeIndex ??= 0;
          } else if (!focused) {
            _activeIndex = null;
            _anchor = null;
          }
        }),
        onKeyEvent: _onKey,
        child: ChartHoverOverlay(
          anchor: active == null ? null : (_anchor ?? const Offset(24, 24)),
          tooltip: active == null
              ? null
              : ChartTooltipBubble(
                  title: active.label,
                  rows: [
                    ChartTooltipRow(
                      label: 'Requests',
                      value:
                          '${active.requestsPerMinute.toStringAsFixed(0)}/min',
                    ),
                    ChartTooltipRow(
                      label: 'Errors',
                      value: '${(active.errorRate * 100).toStringAsFixed(1)}%',
                    ),
                  ],
                ),
          child: Container(
            padding: const EdgeInsets.all(ZylvaniPrimitiveSpace.s4),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.card),
              border: Border.all(
                color: _focused ? colors.focusRing : colors.borderSubtle,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.title != null) ...[
                  Text(
                    widget.title!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: type.bodyStrong.copyWith(color: colors.text),
                  ),
                  const SizedBox(height: ZylvaniPrimitiveSpace.s3),
                ],
                plot,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ServiceMapPlot extends StatelessWidget {
  const _ServiceMapPlot({
    required this.nodes,
    required this.edges,
    required this.activeIndex,
    required this.colors,
    required this.type,
    required this.centersFor,
    required this.textScaler,
    required this.onHover,
    required this.onExit,
    required this.onTap,
  });

  final List<ZylvaniServiceNode> nodes;
  final List<ZylvaniServiceEdge> edges;
  final int? activeIndex;
  final ZylvaniSemanticColors colors;
  final ZylvaniTypography type;
  final List<Offset> Function(Size size, int count) centersFor;
  final TextScaler textScaler;
  final void Function(Offset local, Size size) onHover;
  final VoidCallback onExit;
  final void Function(Offset local, Size size) onTap;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onHover: (event) {
        final box = context.findRenderObject();
        if (box is RenderBox && box.hasSize) {
          onHover(event.localPosition, box.size);
        }
      },
      onExit: (_) => onExit(),
      child: GestureDetector(
        onTapDown: (details) {
          final box = context.findRenderObject();
          if (box is RenderBox && box.hasSize) {
            onTap(details.localPosition, box.size);
          }
        },
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _ServiceMapPainter(
              nodes: nodes,
              edges: edges,
              activeIndex: activeIndex,
              colors: colors,
              type: type,
              centersFor: centersFor,
              textScaler: textScaler,
            ),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}

class _ServiceMapPainter extends CustomPainter {
  _ServiceMapPainter({
    required this.nodes,
    required this.edges,
    required this.activeIndex,
    required this.colors,
    required this.type,
    required this.centersFor,
    required this.textScaler,
  });

  final List<ZylvaniServiceNode> nodes;
  final List<ZylvaniServiceEdge> edges;
  final int? activeIndex;
  final ZylvaniSemanticColors colors;
  final ZylvaniTypography type;
  final List<Offset> Function(Size size, int count) centersFor;
  final TextScaler textScaler;

  @override
  void paint(Canvas canvas, Size size) {
    final centers = centersFor(size, nodes.length);
    final indexById = <String, int>{
      for (var i = 0; i < nodes.length; i++) nodes[i].id: i,
    };
    final edgePaint = Paint()
      ..color = colors.border
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    for (final edge in edges) {
      final from = indexById[edge.from];
      final to = indexById[edge.to];
      if (from == null || to == null) continue;
      canvas.drawLine(centers[from], centers[to], edgePaint);
    }
    for (var i = 0; i < nodes.length; i++) {
      final node = nodes[i];
      final center = centers[i];
      final labelHeight = textScaler.scale(type.caption.fontSize ?? 12);
      final rect = Rect.fromCenter(
        center: center,
        width: 108,
        height: math.max(44, labelHeight + 16),
      );
      final fill = Paint()
        ..color = i == activeIndex ? colors.hoverOverlay : colors.raised;
      final border = Paint()
        ..color = node.errorRate >= 0.05 ? colors.error : colors.borderSubtle
        ..style = PaintingStyle.stroke
        ..strokeWidth = i == activeIndex ? 2 : 1;
      final rrect = RRect.fromRectAndRadius(
        rect,
        const Radius.circular(ZylvaniPrimitiveRadius.sm),
      );
      canvas.drawRRect(rrect, fill);
      canvas.drawRRect(rrect, border);
      final painter = TextPainter(
        text: TextSpan(
          text: node.label,
          style: type.caption.copyWith(color: colors.text),
        ),
        maxLines: 1,
        ellipsis: '…',
        textDirection: TextDirection.ltr,
        textScaler: textScaler,
      )..layout(maxWidth: 96);
      painter.paint(
        canvas,
        Offset(center.dx - painter.width / 2, center.dy - painter.height / 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ServiceMapPainter oldDelegate) {
    return oldDelegate.textScaler != textScaler ||
        oldDelegate.nodes != nodes ||
        oldDelegate.edges != edges ||
        oldDelegate.activeIndex != activeIndex;
  }
}
