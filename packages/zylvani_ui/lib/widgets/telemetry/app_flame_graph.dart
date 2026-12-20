import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../buttons/zylvani_interactive_surface.dart';
import 'lttb_downsample.dart';
import '../dataviz/app_chart_state.dart';

/// Orientation for [AppFlameGraph].
enum ZylvaniFlameOrientation {
  /// Top-down icicle layout (default for trace & CPU profiles).
  icicle,

  /// Bottom-up classic flame layout.
  flame,
}

/// Hierarchical frame node displayed in [AppFlameGraph].
@immutable
class ZylvaniFlameNode {
  const ZylvaniFlameNode({
    required this.id,
    required this.label,
    required this.totalValue,
    this.category,
    this.selfValue = 0,
    this.children = const <ZylvaniFlameNode>[],
    this.tone,
  });

  final String id;
  final String label;
  final String? category;
  final double totalValue;
  final double selfValue;
  final List<ZylvaniFlameNode> children;
  final ZylvaniTelemetryTone? tone;
}

class _FlameRect {
  const _FlameRect({
    required this.node,
    required this.depth,
    required this.x0,
    required this.x1,
    required this.path,
  });

  final ZylvaniFlameNode node;
  final int depth;
  final double x0;
  final double x1;
  final List<ZylvaniFlameNode> path;
}

/// Single-pass [CustomPaint] icicle / flame graph inside a [RepaintBoundary]
/// supporting click-to-zoom with breadcrumb reset, live search highlighting,
/// hover readout (total, self, % of root), and keyboard Escape zoom reset.
class AppFlameGraph extends StatefulWidget {
  const AppFlameGraph({
    super.key,
    required this.root,
    this.orientation = ZylvaniFlameOrientation.icicle,
    this.searchQuery = '',
    this.height = 240,
    this.rowHeight = 26,
    this.title,
    this.valueUnit = 'ms',
    this.valueFormatter,
    this.onZoomChanged,
    this.semanticsIdentifier,
    this.loading = false,
    this.error,
    this.onRetry,
    this.emptyTitle,
    this.emptyBody,
  });

  final ZylvaniFlameNode root;
  final ZylvaniFlameOrientation orientation;
  final String searchQuery;
  final double height;
  final double rowHeight;
  final String? title;
  final String valueUnit;
  final String Function(double value)? valueFormatter;
  final ValueChanged<ZylvaniFlameNode>? onZoomChanged;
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
  State<AppFlameGraph> createState() => _AppFlameGraphState();
}

class _AppFlameGraphState extends State<AppFlameGraph> {
  final FocusNode _focusNode = FocusNode(debugLabel: 'AppFlameGraph');
  late List<ZylvaniFlameNode> _zoomPath;
  late ZylvaniFlameOrientation _orientation;
  ZylvaniFlameNode? _hoveredNode;
  bool _hasFocus = false;

  @override
  void initState() {
    super.initState();
    _zoomPath = <ZylvaniFlameNode>[widget.root];
    _orientation = widget.orientation;
  }

  @override
  void didUpdateWidget(covariant AppFlameGraph oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.root.id != widget.root.id ||
        !identical(oldWidget.root, widget.root)) {
      _zoomPath = <ZylvaniFlameNode>[widget.root];
      _hoveredNode = null;
    }
    if (oldWidget.orientation != widget.orientation) {
      _orientation = widget.orientation;
    }
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  ZylvaniFlameNode get _currentRoot => _zoomPath.last;
  bool get _isZoomed => _zoomPath.length > 1;

  String _formatValue(double v) {
    if (widget.valueFormatter != null) return widget.valueFormatter!(v);
    if (v >= 100) return '${v.toStringAsFixed(0)}${widget.valueUnit}';
    return '${v.toStringAsFixed(1)}${widget.valueUnit}';
  }

  List<_FlameRect> _layoutFrames() {
    final frames = <_FlameRect>[];
    final root = _currentRoot;
    final denom = math.max(0.0001, root.totalValue);

    void visit(
      ZylvaniFlameNode node,
      int depth,
      double x0,
      double span,
      List<ZylvaniFlameNode> path,
    ) {
      frames.add(
        _FlameRect(node: node, depth: depth, x0: x0, x1: x0 + span, path: path),
      );
      if (node.children.isEmpty) return;
      var cursor = x0;
      for (final child in node.children) {
        final childSpan = (child.totalValue / denom).clamp(0.0, 1.0);
        if (childSpan <= 0) continue;
        final clampedSpan = math.min(childSpan, (x0 + span) - cursor);
        if (clampedSpan <= 0.0005) continue;
        visit(child, depth + 1, cursor, clampedSpan, <ZylvaniFlameNode>[
          ...path,
          child,
        ]);
        cursor += clampedSpan;
      }
    }

    visit(root, 0, 0.0, 1.0, _zoomPath);
    return frames;
  }

  _FlameRect? _hitTest(Offset localPos, Size size, List<_FlameRect> frames) {
    final rowH = widget.rowHeight;
    for (final f in frames) {
      final y = _orientation == ZylvaniFlameOrientation.icicle
          ? f.depth * rowH
          : (size.height - (f.depth + 1) * rowH);
      final left = f.x0 * size.width;
      final right = f.x1 * size.width;
      if (localPos.dx >= left &&
          localPos.dx <= right &&
          localPos.dy >= y &&
          localPos.dy <= y + rowH) {
        return f;
      }
    }
    return null;
  }

  void _zoomToPath(List<ZylvaniFlameNode> path) {
    if (path.isEmpty) return;
    setState(() {
      _zoomPath = path;
      _hoveredNode = null;
    });
    widget.onZoomChanged?.call(path.last);
  }

  void _resetZoom() {
    if (!_isZoomed) return;
    _zoomToPath(<ZylvaniFlameNode>[widget.root]);
  }

  @override
  Widget build(BuildContext context) {
    final placeholder = AppChartStateView.maybe(
      loading: widget.loading,
      error: widget.error,
      empty: widget.root.children.isEmpty && widget.root.totalValue <= 0,
      height: widget.height,
      emptyTitle: widget.emptyTitle ?? 'No frames',
      emptyBody: widget.emptyBody ?? 'No profile samples in this window.',
      onRetry: widget.onRetry,
      semanticsIdentifier: widget.semanticsIdentifier,
    );
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final frames = _layoutFrames();
    final maxDepth = frames.fold<int>(0, (m, f) => math.max(m, f.depth));
    final canvasHeight = math.max(
      widget.height,
      (maxDepth + 1) * widget.rowHeight + 12,
    );
    final query = widget.searchQuery.trim().toLowerCase();

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'zylvani.telemetry.flame_graph',
      label: widget.title ?? 'Flame graph',
      child: Focus(
        focusNode: _focusNode,
        onFocusChange: (f) => setState(() => _hasFocus = f),
        onKeyEvent: (node, event) {
          if (event is KeyDownEvent &&
              event.logicalKey == LogicalKeyboardKey.escape &&
              _isZoomed) {
            _resetZoom();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: Container(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.md),
            border: Border.all(
              color: _hasFocus ? colors.focusRing : colors.borderSubtle,
              width: _hasFocus ? 1.5 : 1.0,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildHeader(colors, type),
              Divider(height: 1, thickness: 1, color: colors.borderSubtle),
              Padding(
                padding: const EdgeInsets.all(10),
                child: SizedBox(
                  height: canvasHeight,
                  child:
                      placeholder ??
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final size = Size(constraints.maxWidth, canvasHeight);
                          return MouseRegion(
                            cursor: SystemMouseCursors.click,
                            onHover: (e) {
                              final hit = _hitTest(
                                e.localPosition,
                                size,
                                frames,
                              );
                              if (hit?.node.id != _hoveredNode?.id) {
                                setState(() => _hoveredNode = hit?.node);
                              }
                            },
                            onExit: (_) => setState(() => _hoveredNode = null),
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTapUp: (d) {
                                _focusNode.requestFocus();
                                final hit = _hitTest(
                                  d.localPosition,
                                  size,
                                  frames,
                                );
                                if (hit != null) {
                                  _zoomToPath(hit.path);
                                }
                              },
                              child: RepaintBoundary(
                                child: CustomPaint(
                                  key: const ValueKey<String>(
                                    'zylvani.telemetry.flame_graph.canvas',
                                  ),
                                  size: size,
                                  painter: _FlameGraphPainter(
                                    frames: frames,
                                    orientation: _orientation,
                                    rowHeight: widget.rowHeight,
                                    searchQuery: query,
                                    hoveredId: _hoveredNode?.id,
                                    colors: colors,
                                    typography: type,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                ),
              ),
              _buildReadout(colors, type),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(ZylvaniSemanticColors colors, ZylvaniTypography type) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          Wrap(
            spacing: 4,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (widget.title != null)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Text(
                    widget.title!,
                    style: type.label.copyWith(color: colors.text),
                  ),
                ),
              for (var i = 0; i < _zoomPath.length; i++) ...[
                if (i > 0)
                  Text(
                    '/',
                    style: type.caption.copyWith(color: colors.textSubtle),
                  ),
                ZylvaniInteractiveSurface(
                  onTap: () => _zoomToPath(_zoomPath.sublist(0, i + 1)),
                  borderRadius: BorderRadius.circular(
                    ZylvaniPrimitiveRadius.xs,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                    child: Text(
                      _zoomPath[i].label,
                      style: type.caption.copyWith(
                        color: i == _zoomPath.length - 1
                            ? colors.text
                            : colors.link,
                        fontWeight: i == _zoomPath.length - 1
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ZylvaniInteractiveSurface(
                onTap: () => setState(() {
                  _orientation = _orientation == ZylvaniFlameOrientation.icicle
                      ? ZylvaniFlameOrientation.flame
                      : ZylvaniFlameOrientation.icicle;
                }),
                borderRadius: BorderRadius.circular(
                  ZylvaniPrimitiveRadius.pill,
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colors.raised,
                    borderRadius: BorderRadius.circular(
                      ZylvaniPrimitiveRadius.pill,
                    ),
                    border: Border.all(color: colors.borderSubtle),
                  ),
                  child: Text(
                    _orientation == ZylvaniFlameOrientation.icicle
                        ? 'Icicle'
                        : 'Flame',
                    style: type.caption.copyWith(color: colors.textMuted),
                  ),
                ),
              ),
              if (_isZoomed)
                ZylvaniInteractiveSurface(
                  onTap: _resetZoom,
                  borderRadius: BorderRadius.circular(
                    ZylvaniPrimitiveRadius.pill,
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: colors.accent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(
                        ZylvaniPrimitiveRadius.pill,
                      ),
                      border: Border.all(color: colors.accent),
                    ),
                    child: Text(
                      'Reset zoom',
                      style: type.caption.copyWith(
                        color: colors.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReadout(ZylvaniSemanticColors colors, ZylvaniTypography type) {
    final target = _hoveredNode ?? _currentRoot;
    final rootTotal = math.max(0.0001, widget.root.totalValue);
    final pct = ((target.totalValue / rootTotal) * 100).clamp(0.0, 100.0);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: colors.raised,
        border: Border(top: BorderSide(color: colors.borderSubtle)),
      ),
      // Always a single line: the frame label ellipsizes and the metrics
      // scale down when space is tight, so hovering a frame with a longer
      // label can never wrap the readout and change the graph's height.
      child: Row(
        children: [
          Expanded(
            child: Text(
              target.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: type.labelSm.copyWith(color: colors.text),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (target.category != null) ...[
                    Text(
                      target.category!,
                      style: type.monoSm.copyWith(color: colors.textSubtle),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Text(
                    'total ${_formatValue(target.totalValue)}',
                    style: type.monoSm.copyWith(color: colors.text),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'self ${_formatValue(target.selfValue)}',
                    style: type.monoSm.copyWith(color: colors.textMuted),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${pct.toStringAsFixed(1)}% of root',
                    style: type.monoSm.copyWith(color: colors.accent),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FlameGraphPainter extends CustomPainter {
  _FlameGraphPainter({
    required this.frames,
    required this.orientation,
    required this.rowHeight,
    required this.searchQuery,
    required this.hoveredId,
    required this.colors,
    required this.typography,
  });

  final List<_FlameRect> frames;
  final ZylvaniFlameOrientation orientation;
  final double rowHeight;
  final String searchQuery;
  final String? hoveredId;
  final ZylvaniSemanticColors colors;
  final ZylvaniTypography typography;

  Color _resolveFrameColor(ZylvaniFlameNode node, int depth) {
    if (node.tone != null) {
      return switch (node.tone!) {
        ZylvaniTelemetryTone.accent => colors.accent,
        ZylvaniTelemetryTone.info => colors.info,
        ZylvaniTelemetryTone.success => colors.success,
        ZylvaniTelemetryTone.warning => colors.warn,
        ZylvaniTelemetryTone.danger => colors.error,
        ZylvaniTelemetryTone.neutral => colors.textMuted,
      };
    }
    final palette = <Color>[
      colors.accent,
      colors.info,
      colors.warn,
      colors.success,
      colors.link,
    ];
    final hash = (node.category ?? node.label).codeUnits.fold<int>(
      depth * 7,
      (acc, c) => acc + c,
    );
    return palette[hash % palette.length];
  }

  @override
  void paint(Canvas canvas, Size size) {
    final hasSearch = searchQuery.isNotEmpty;

    for (final f in frames) {
      final left = f.x0 * size.width;
      final width = math.max(1.5, (f.x1 - f.x0) * size.width - 1.5);
      final top = orientation == ZylvaniFlameOrientation.icicle
          ? f.depth * rowHeight
          : size.height - (f.depth + 1) * rowHeight;
      final rect = Rect.fromLTWH(left, top + 1, width, rowHeight - 2.5);
      final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(3));

      final matches =
          !hasSearch ||
          f.node.label.toLowerCase().contains(searchQuery) ||
          (f.node.category?.toLowerCase().contains(searchQuery) ?? false);

      final baseColor = _resolveFrameColor(f.node, f.depth);
      final isHovered = f.node.id == hoveredId;
      final fillAlpha = !matches
          ? 0.22
          : isHovered
          ? 0.96
          : 0.82;

      canvas.drawRRect(
        rrect,
        Paint()..color = baseColor.withValues(alpha: fillAlpha),
      );

      if (isHovered || (hasSearch && matches)) {
        canvas.drawRRect(
          rrect,
          Paint()
            ..color = isHovered ? colors.text : colors.accent
            ..style = PaintingStyle.stroke
            ..strokeWidth = isHovered ? 1.5 : 1.0,
        );
      }

      if (width > 34) {
        final tp = TextPainter(
          text: TextSpan(
            text: f.node.label,
            style: typography.caption.copyWith(
              fontSize: 11,
              color: matches ? colors.accentInk : colors.textSubtle,
              fontWeight: FontWeight.w500,
            ),
          ),
          maxLines: 1,
          ellipsis: '…',
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: width - 8);
        tp.paint(
          canvas,
          Offset(left + 4, rect.top + (rect.height - tp.height) / 2),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _FlameGraphPainter oldDelegate) {
    return !identical(oldDelegate.frames, frames) ||
        oldDelegate.orientation != orientation ||
        oldDelegate.searchQuery != searchQuery ||
        oldDelegate.hoveredId != hoveredId ||
        oldDelegate.colors != colors;
  }
}
