import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../src/theme/zylvani_theme.dart';

/// A node in a multi-step [AppFlowDiagram] column.
@immutable
class AppFlowNode {
  /// Creates a flow diagram node.
  const AppFlowNode({
    required this.id,
    required this.label,
    required this.step,
    this.value,
    this.color,
    this.subtitle,
  }) : assert(step >= 0, 'step must be non-negative');

  /// Unique node identifier referenced by [AppFlowLink.sourceId] and
  /// [AppFlowLink.targetId].
  final String id;

  /// Human-readable node label.
  final String label;

  /// Zero-based column index.
  final int step;

  /// Optional explicit node magnitude. When omitted, computed from incoming or
  /// outgoing link sums.
  final double? value;

  /// Optional fill color override.
  final Color? color;

  /// Optional secondary caption shown in tooltips.
  final String? subtitle;
}

/// A weighted directed link between two [AppFlowNode]s in [AppFlowDiagram].
@immutable
class AppFlowLink {
  /// Creates a weighted flow link.
  const AppFlowLink({
    required this.sourceId,
    required this.targetId,
    required this.value,
    this.color,
    this.label,
  }) : assert(value >= 0, 'link value must be non-negative');

  /// Source node [AppFlowNode.id].
  final String sourceId;

  /// Target node [AppFlowNode.id].
  final String targetId;

  /// Positive flow magnitude determining ribbon thickness.
  final double value;

  /// Optional ribbon color override.
  final Color? color;

  /// Optional label shown in tooltips.
  final String? label;
}

/// Generic multi-step Sankey / node-link flow diagram.
///
/// Renders columns of proportionally sized nodes connected by smooth cubic
/// Bezier ribbons, with interactive hover highlighting, clamped tooltips,
/// tap callbacks, and built-in loading and empty states.
class AppFlowDiagram extends StatefulWidget {
  /// Creates a multi-step flow diagram.
  const AppFlowDiagram({
    super.key,
    required this.nodes,
    required this.links,
    this.stepLabels,
    this.height = 300,
    this.nodeWidth = 14,
    this.nodeGap = 12,
    this.loading = false,
    this.emptyMessage = 'No flow data available',
    this.formatValue,
    this.onNodeTap,
    this.onLinkTap,
    this.semanticsIdentifier,
  });

  /// Nodes placed across step columns.
  final List<AppFlowNode> nodes;

  /// Directed weighted links between nodes.
  final List<AppFlowLink> links;

  /// Optional column header labels indexed by step order.
  final List<String>? stepLabels;

  /// Diagram canvas height in logical pixels.
  final double height;

  /// Width of each node bar.
  final double nodeWidth;

  /// Vertical gap between nodes in the same column.
  final double nodeGap;

  /// Renders a calm loading skeleton when true.
  final bool loading;

  /// Copy shown when [nodes] is empty.
  final String emptyMessage;

  /// Optional value formatter (defaults to compact integer/decimal formatting).
  final String Function(double value)? formatValue;

  /// Called when a node bar is tapped.
  final ValueChanged<AppFlowNode>? onNodeTap;

  /// Called when a flow ribbon is tapped.
  final ValueChanged<AppFlowLink>? onLinkTap;

  /// Optional accessibility/test identifier.
  final String? semanticsIdentifier;

  @override
  State<AppFlowDiagram> createState() => _AppFlowDiagramState();
}

class _LayoutNode {
  const _LayoutNode({
    required this.node,
    required this.rect,
    required this.computedValue,
    required this.color,
    required this.columnIndex,
    required this.columnCount,
  });

  final AppFlowNode node;
  final Rect rect;
  final double computedValue;
  final Color color;
  final int columnIndex;
  final int columnCount;
}

class _LayoutLink {
  const _LayoutLink({
    required this.link,
    required this.source,
    required this.target,
    required this.path,
    required this.color,
    required this.thickness,
    required this.midPoint,
  });

  final AppFlowLink link;
  final _LayoutNode source;
  final _LayoutNode target;
  final Path path;
  final Color color;
  final double thickness;
  final Offset midPoint;
}

class _FlowLayout {
  const _FlowLayout({
    required this.nodes,
    required this.links,
    required this.stepColumns,
  });

  final List<_LayoutNode> nodes;
  final List<_LayoutLink> links;
  final List<int> stepColumns;
}

class _AppFlowDiagramState extends State<AppFlowDiagram> {
  String? _hoveredNodeId;
  int? _hoveredLinkIndex;
  Offset? _hoverPos;

  String _fmt(double v) {
    if (widget.formatValue != null) return widget.formatValue!(v);
    if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(1)}M';
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(1)}k';
    if ((v - v.round()).abs() < 1e-6) return v.round().toString();
    return v.toStringAsFixed(1);
  }

  _FlowLayout _computeLayout(Size size, List<Color> palette) {
    final steps = <int>{for (final n in widget.nodes) n.step}.toList()..sort();
    if (steps.isEmpty) {
      return const _FlowLayout(nodes: [], links: [], stepColumns: []);
    }

    final inSum = <String, double>{};
    final outSum = <String, double>{};
    for (final link in widget.links) {
      if (link.value <= 0) continue;
      outSum[link.sourceId] = (outSum[link.sourceId] ?? 0) + link.value;
      inSum[link.targetId] = (inSum[link.targetId] ?? 0) + link.value;
    }

    final nodeValues = <String, double>{};
    for (final n in widget.nodes) {
      final derived = math.max(inSum[n.id] ?? 0, outSum[n.id] ?? 0);
      nodeValues[n.id] = math.max(
        0.001,
        n.value ?? (derived > 0 ? derived : 1),
      );
    }

    const padX = 12.0;
    const padY = 12.0;
    final usableW = math.max(1.0, size.width - padX * 2 - widget.nodeWidth);
    final usableH = math.max(1.0, size.height - padY * 2);

    final byId = <String, _LayoutNode>{};
    final layoutNodes = <_LayoutNode>[];

    for (var colIdx = 0; colIdx < steps.length; colIdx++) {
      final step = steps[colIdx];
      final colNodes = widget.nodes.where((n) => n.step == step).toList();
      final totalGap = widget.nodeGap * math.max(0, colNodes.length - 1);
      final availH = math.max(1.0, usableH - totalGap);
      final colTotal = colNodes.fold<double>(
        0.0,
        (sum, n) => sum + (nodeValues[n.id] ?? 1.0),
      );

      final x = steps.length == 1
          ? padX
          : padX + (colIdx / (steps.length - 1)) * usableW;

      var y = padY;
      for (var i = 0; i < colNodes.length; i++) {
        final node = colNodes[i];
        final v = nodeValues[node.id] ?? 1.0;
        final h = math.max(8.0, (v / math.max(0.001, colTotal)) * availH);
        final rect = Rect.fromLTWH(x, y, widget.nodeWidth, h);
        final color = node.color ?? palette[(colIdx + i) % palette.length];
        final ln = _LayoutNode(
          node: node,
          rect: rect,
          computedValue: v,
          color: color,
          columnIndex: colIdx,
          columnCount: steps.length,
        );
        layoutNodes.add(ln);
        byId[node.id] = ln;
        y += h + widget.nodeGap;
      }
    }

    final srcOffset = <String, double>{};
    final dstOffset = <String, double>{};
    final layoutLinks = <_LayoutLink>[];

    for (final link in widget.links) {
      if (link.value <= 0) continue;
      final src = byId[link.sourceId];
      final dst = byId[link.targetId];
      if (src == null || dst == null) continue;

      final srcTotal = math.max(outSum[src.node.id] ?? 0, src.computedValue);
      final dstTotal = math.max(inSum[dst.node.id] ?? 0, dst.computedValue);

      final srcH = (link.value / math.max(0.001, srcTotal)) * src.rect.height;
      final dstH = (link.value / math.max(0.001, dstTotal)) * dst.rect.height;

      final sy0 = src.rect.top + (srcOffset[src.node.id] ?? 0.0);
      final sy1 = math.min(src.rect.bottom, sy0 + math.max(1.5, srcH));
      srcOffset[src.node.id] = (srcOffset[src.node.id] ?? 0.0) + srcH;

      final ty0 = dst.rect.top + (dstOffset[dst.node.id] ?? 0.0);
      final ty1 = math.min(dst.rect.bottom, ty0 + math.max(1.5, dstH));
      dstOffset[dst.node.id] = (dstOffset[dst.node.id] ?? 0.0) + dstH;

      final x0 = src.rect.right;
      final x1 = dst.rect.left;
      final cx = (x0 + x1) / 2.0;

      final path = Path()
        ..moveTo(x0, sy0)
        ..cubicTo(cx, sy0, cx, ty0, x1, ty0)
        ..lineTo(x1, ty1)
        ..cubicTo(cx, ty1, cx, sy1, x0, sy1)
        ..close();

      layoutLinks.add(
        _LayoutLink(
          link: link,
          source: src,
          target: dst,
          path: path,
          color: link.color ?? src.color,
          thickness: (srcH + dstH) / 2.0,
          midPoint: Offset(cx, (sy0 + sy1 + ty0 + ty1) / 4.0),
        ),
      );
    }

    return _FlowLayout(
      nodes: layoutNodes,
      links: layoutLinks,
      stepColumns: steps,
    );
  }

  void _updateHover(Offset pos, _FlowLayout layout) {
    String? hitNode;
    int? hitLink;

    for (final n in layout.nodes) {
      if (n.rect.inflate(4).contains(pos)) {
        hitNode = n.node.id;
        break;
      }
    }

    if (hitNode == null) {
      for (var i = layout.links.length - 1; i >= 0; i--) {
        if (layout.links[i].path.contains(pos)) {
          hitLink = i;
          break;
        }
      }
    }

    if (hitNode != _hoveredNodeId ||
        hitLink != _hoveredLinkIndex ||
        _hoverPos != pos) {
      setState(() {
        _hoveredNodeId = hitNode;
        _hoveredLinkIndex = hitLink;
        _hoverPos = pos;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final spacing = theme.spacing;
    final radii = theme.radii;
    final typography = theme.typography;

    final palette = <Color>[
      colors.accent,
      colors.info,
      colors.success,
      colors.warn,
      colors.error,
    ];

    Widget body;
    if (widget.loading) {
      body = Container(
        key: const ValueKey('app_flow_diagram_loading'),
        height: widget.height,
        padding: EdgeInsets.all(spacing.s4),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(radii.md),
          border: Border.all(color: colors.border),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(
            3,
            (col) => Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(
                3,
                (row) => Container(
                  width: widget.nodeWidth,
                  height: 36.0 + ((col + row) % 3) * 14.0,
                  decoration: BoxDecoration(
                    color: colors.muted,
                    borderRadius: BorderRadius.circular(radii.xs),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    } else if (widget.nodes.isEmpty) {
      body = Container(
        key: const ValueKey('app_flow_diagram_empty'),
        height: widget.height,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(radii.md),
          border: Border.all(color: colors.border),
        ),
        child: Text(
          widget.emptyMessage,
          style: typography.body.copyWith(color: colors.textMuted),
        ),
      );
    } else {
      body = Container(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(radii.md),
          border: Border.all(color: colors.border),
        ),
        padding: EdgeInsets.all(spacing.s3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.stepLabels != null && widget.stepLabels!.isNotEmpty)
              Padding(
                padding: EdgeInsets.only(bottom: spacing.s2),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final label in widget.stepLabels!)
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typography.captionStrong.copyWith(
                            color: colors.textMuted,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            SizedBox(
              height: widget.height,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final canvasSize = Size(
                    constraints.maxWidth,
                    constraints.maxHeight,
                  );
                  final layout = _computeLayout(canvasSize, palette);

                  String? tooltipTitle;
                  String? tooltipDetail;
                  if (_hoveredNodeId != null) {
                    final match = layout.nodes
                        .where((n) => n.node.id == _hoveredNodeId)
                        .firstOrNull;
                    if (match != null) {
                      tooltipTitle = match.node.label;
                      tooltipDetail = match.node.subtitle != null
                          ? '${_fmt(match.computedValue)} · ${match.node.subtitle}'
                          : _fmt(match.computedValue);
                    }
                  } else if (_hoveredLinkIndex != null &&
                      _hoveredLinkIndex! < layout.links.length) {
                    final match = layout.links[_hoveredLinkIndex!];
                    final pct = match.source.computedValue > 0
                        ? (match.link.value / match.source.computedValue * 100)
                              .toStringAsFixed(1)
                        : '0.0';
                    tooltipTitle =
                        match.link.label ??
                        '${match.source.node.label} → ${match.target.node.label}';
                    tooltipDetail = '${_fmt(match.link.value)} ($pct%)';
                  }

                  return MouseRegion(
                    cursor:
                        (_hoveredNodeId != null || _hoveredLinkIndex != null)
                        ? SystemMouseCursors.click
                        : SystemMouseCursors.basic,
                    onHover: (e) => _updateHover(e.localPosition, layout),
                    onExit: (_) {
                      if (_hoveredNodeId != null || _hoveredLinkIndex != null) {
                        setState(() {
                          _hoveredNodeId = null;
                          _hoveredLinkIndex = null;
                          _hoverPos = null;
                        });
                      }
                    },
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapUp: (details) {
                        _updateHover(details.localPosition, layout);
                        if (_hoveredNodeId != null &&
                            widget.onNodeTap != null) {
                          final match = layout.nodes
                              .where((n) => n.node.id == _hoveredNodeId)
                              .firstOrNull;
                          if (match != null) {
                            widget.onNodeTap!(match.node);
                          }
                        } else if (_hoveredLinkIndex != null &&
                            _hoveredLinkIndex! < layout.links.length &&
                            widget.onLinkTap != null) {
                          widget.onLinkTap!(
                            layout.links[_hoveredLinkIndex!].link,
                          );
                        }
                      },
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _FlowDiagramPainter(
                                layout: layout,
                                hoveredNodeId: _hoveredNodeId,
                                hoveredLinkIndex: _hoveredLinkIndex,
                                labelStyle: typography.captionStrong.copyWith(
                                  color: colors.text,
                                ),
                                valueStyle: typography.monoSm.copyWith(
                                  fontSize: 10,
                                  color: colors.textMuted,
                                ),
                                formatValue: _fmt,
                                nodeRadius: radii.xs,
                              ),
                            ),
                          ),
                          if (tooltipTitle != null && _hoverPos != null)
                            Positioned(
                              left: (_hoverPos!.dx + 12).clamp(
                                4.0,
                                math.max(4.0, canvasSize.width - 190),
                              ),
                              top: (_hoverPos!.dy - 40).clamp(
                                4.0,
                                math.max(4.0, canvasSize.height - 52),
                              ),
                              child: IgnorePointer(
                                child: Container(
                                  key: const ValueKey(
                                    'app_flow_diagram_tooltip',
                                  ),
                                  constraints: const BoxConstraints(
                                    maxWidth: 184,
                                  ),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: spacing.s2,
                                    vertical: spacing.s1 + 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colors.raised,
                                    borderRadius: BorderRadius.circular(
                                      radii.sm,
                                    ),
                                    border: Border.all(
                                      color: colors.borderStrong,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        tooltipTitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: typography.captionStrong
                                            .copyWith(color: colors.text),
                                      ),
                                      if (tooltipDetail != null)
                                        Text(
                                          tooltipDetail,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: typography.monoSm.copyWith(
                                            fontSize: 11,
                                            color: colors.textMuted,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
    }

    if (widget.semanticsIdentifier != null) {
      body = Semantics(
        identifier: widget.semanticsIdentifier,
        container: true,
        child: body,
      );
    }

    return body;
  }
}

class _FlowDiagramPainter extends CustomPainter {
  const _FlowDiagramPainter({
    required this.layout,
    required this.hoveredNodeId,
    required this.hoveredLinkIndex,
    required this.labelStyle,
    required this.valueStyle,
    required this.formatValue,
    required this.nodeRadius,
  });

  final _FlowLayout layout;
  final String? hoveredNodeId;
  final int? hoveredLinkIndex;
  final TextStyle labelStyle;
  final TextStyle valueStyle;
  final String Function(double) formatValue;
  final double nodeRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final hasHover = hoveredNodeId != null || hoveredLinkIndex != null;

    // Draw links first
    for (var i = 0; i < layout.links.length; i++) {
      final l = layout.links[i];
      final isHighlighted =
          hoveredLinkIndex == i ||
          (hoveredNodeId != null &&
              (l.source.node.id == hoveredNodeId ||
                  l.target.node.id == hoveredNodeId));
      final alpha = !hasHover ? 0.28 : (isHighlighted ? 0.62 : 0.08);
      final paint = Paint()
        ..color = l.color.withValues(alpha: alpha)
        ..style = PaintingStyle.fill;
      canvas.drawPath(l.path, paint);
    }

    // Draw nodes and labels
    for (final n in layout.nodes) {
      final isHighlighted =
          hoveredNodeId == n.node.id ||
          (hoveredLinkIndex != null &&
              hoveredLinkIndex! < layout.links.length &&
              (layout.links[hoveredLinkIndex!].source.node.id == n.node.id ||
                  layout.links[hoveredLinkIndex!].target.node.id == n.node.id));
      final alpha = !hasHover ? 0.95 : (isHighlighted ? 1.0 : 0.35);

      final paint = Paint()
        ..color = n.color.withValues(alpha: alpha)
        ..style = PaintingStyle.fill;
      canvas.drawRRect(
        RRect.fromRectAndRadius(n.rect, Radius.circular(nodeRadius)),
        paint,
      );

      final isLastCol = n.columnIndex == n.columnCount - 1 && n.columnCount > 1;
      final tp = TextPainter(
        text: TextSpan(
          text: '${n.node.label} (${formatValue(n.computedValue)})',
          style: labelStyle.copyWith(
            color: labelStyle.color?.withValues(alpha: alpha),
          ),
        ),
        maxLines: 1,
        ellipsis: '…',
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: math.max(40.0, size.width * 0.28));

      final dx = isLastCol ? n.rect.left - tp.width - 8 : n.rect.right + 8;
      final dy = (n.rect.center.dy - tp.height / 2)
          .clamp(0.0, math.max(0.0, size.height - tp.height))
          .toDouble();
      tp.paint(
        canvas,
        Offset(
          dx.clamp(4.0, math.max(4.0, size.width - tp.width - 4)).toDouble(),
          dy,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _FlowDiagramPainter oldDelegate) {
    return oldDelegate.layout != layout ||
        oldDelegate.hoveredNodeId != hoveredNodeId ||
        oldDelegate.hoveredLinkIndex != hoveredLinkIndex;
  }
}
