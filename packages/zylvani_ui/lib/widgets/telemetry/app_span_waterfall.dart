import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../buttons/zylvani_interactive_surface.dart';
import '../dataviz/chart_hover_overlay.dart';
import '../dataviz/app_chart_state.dart';

/// Semantic kind of a distributed trace span.
enum ZylvaniSpanKind { server, client, internal, producer, consumer, llm, db }

/// Immutable node in a distributed trace rendered by [AppSpanWaterfall] and
/// [AppTraceMinimap].
@immutable
class ZylvaniSpanNode {
  const ZylvaniSpanNode({
    required this.id,
    required this.service,
    required this.operation,
    required this.startOffset,
    required this.duration,
    this.parentId,
    this.kind = ZylvaniSpanKind.internal,
    this.isError = false,
    this.isCriticalPath = false,
    this.attributes = const <String, String>{},
  });

  final String id;
  final String? parentId;
  final String service;
  final String operation;
  final ZylvaniSpanKind kind;
  final Duration startOffset;
  final Duration duration;
  final bool isError;
  final bool isCriticalPath;
  final Map<String, String> attributes;

  Duration get endOffset => startOffset + duration;
}

/// Flattened visible row produced by [flattenZylvaniSpans] for virtualized
/// single-pass waterfall rendering.
@immutable
class ZylvaniFlattenedSpanRow {
  const ZylvaniFlattenedSpanRow({
    required this.node,
    required this.depth,
    required this.hasChildren,
    required this.isCollapsed,
    required this.parentRowIndex,
  });

  final ZylvaniSpanNode node;
  final int depth;
  final bool hasChildren;
  final bool isCollapsed;
  final int? parentRowIndex;
}

/// Shared normalized viewport controller (0.0..1.0) syncing zoom windows and
/// hover crosshairs bidirectionally between [AppTraceMinimap] and
/// [AppSpanWaterfall].
class ZylvaniTraceViewportController extends ChangeNotifier {
  ZylvaniTraceViewportController({
    double startFraction = 0.0,
    double endFraction = 1.0,
  }) : _startFraction = startFraction.clamp(0.0, 0.99),
       _endFraction = endFraction.clamp(0.01, 1.0);

  static const double minWindowSpan = 0.01;

  double _startFraction;
  double _endFraction;
  double? _hoverFraction;

  double get startFraction => _startFraction;
  double get endFraction => _endFraction;
  double? get hoverFraction => _hoverFraction;

  bool get isZoomed => _startFraction > 0.0005 || _endFraction < 0.9995;

  void setRange(double start, double end) {
    var s = math.min(start, end).clamp(0.0, 1.0);
    var e = math.max(start, end).clamp(0.0, 1.0);
    if (e - s < minWindowSpan) {
      final mid = (s + e) / 2;
      s = (mid - minWindowSpan / 2).clamp(0.0, 1.0 - minWindowSpan);
      e = (s + minWindowSpan).clamp(minWindowSpan, 1.0);
    }
    if ((s - _startFraction).abs() < 1e-6 && (e - _endFraction).abs() < 1e-6) {
      return;
    }
    _startFraction = s;
    _endFraction = e;
    notifyListeners();
  }

  void setHoverFraction(double? fraction) {
    final next = fraction?.clamp(0.0, 1.0);
    if (_hoverFraction == next) return;
    _hoverFraction = next;
    notifyListeners();
  }

  void reset() {
    if (!isZoomed && _hoverFraction == null) return;
    _startFraction = 0.0;
    _endFraction = 1.0;
    notifyListeners();
  }
}

/// Computes the total trace duration across [spans] (at least 1 microsecond).
Duration computeZylvaniTraceDuration(List<ZylvaniSpanNode> spans) {
  var maxUs = 1;
  for (final s in spans) {
    final endUs = s.endOffset.inMicroseconds;
    if (endUs > maxUs) maxUs = endUs;
  }
  return Duration(microseconds: maxUs);
}

/// Formats a span [Duration] into a compact human-readable label.
String formatZylvaniSpanDuration(Duration d) {
  final us = d.inMicroseconds;
  if (us < 1000) return '${us}us';
  if (us < 1000000) {
    final ms = us / 1000.0;
    return ms >= 100
        ? '${ms.toStringAsFixed(0)}ms'
        : '${ms.toStringAsFixed(1)}ms';
  }
  return '${(us / 1000000.0).toStringAsFixed(2)}s';
}

/// Resolves a semantic color for a [ZylvaniSpanNode] using Warm Obsidian tokens.
Color resolveZylvaniSpanColor(
  ZylvaniSpanNode node,
  ZylvaniSemanticColors colors,
) {
  if (node.isError) return colors.error;
  return switch (node.kind) {
    ZylvaniSpanKind.server => colors.accent,
    ZylvaniSpanKind.client => colors.info,
    ZylvaniSpanKind.db => colors.warn,
    ZylvaniSpanKind.llm => colors.success,
    ZylvaniSpanKind.producer => colors.link,
    ZylvaniSpanKind.consumer => colors.info,
    ZylvaniSpanKind.internal => colors.textMuted,
  };
}

/// Flattens a list of trace spans into visible DFS rows in O(n log n) time,
/// honoring collapsed parent IDs and optional error/slow/critical filters.
List<ZylvaniFlattenedSpanRow> flattenZylvaniSpans(
  List<ZylvaniSpanNode> spans, {
  Set<String> collapsedIds = const <String>{},
  bool errorsOnly = false,
  bool slowOnly = false,
  bool criticalPathOnly = false,
  Duration? slowThreshold,
}) {
  if (spans.isEmpty) return const <ZylvaniFlattenedSpanRow>[];

  final byId = <String, ZylvaniSpanNode>{};
  for (final s in spans) {
    byId[s.id] = s;
  }

  final childrenByParent = <String?, List<ZylvaniSpanNode>>{};
  for (final s in spans) {
    final parentKey =
        (s.parentId != null &&
            byId.containsKey(s.parentId) &&
            s.parentId != s.id)
        ? s.parentId
        : null;
    (childrenByParent[parentKey] ??= <ZylvaniSpanNode>[]).add(s);
  }

  for (final list in childrenByParent.values) {
    if (list.length > 1) {
      list.sort((a, b) => a.startOffset.compareTo(b.startOffset));
    }
  }

  final totalDuration = computeZylvaniTraceDuration(spans);
  final effectiveSlow =
      slowThreshold ??
      Duration(
        microseconds: math.max(
          1,
          (totalDuration.inMicroseconds * 0.15).round(),
        ),
      );

  final hasFilter = errorsOnly || slowOnly || criticalPathOnly;

  bool matchesFilter(ZylvaniSpanNode n) {
    if (errorsOnly && !n.isError) return false;
    if (slowOnly && n.duration < effectiveSlow) return false;
    if (criticalPathOnly && !n.isCriticalPath) return false;
    return true;
  }

  final result = <ZylvaniFlattenedSpanRow>[];
  final visited = <String>{};

  void walk(ZylvaniSpanNode node, int depth, int? parentRowIdx) {
    if (!visited.add(node.id)) return;
    final children = childrenByParent[node.id] ?? const <ZylvaniSpanNode>[];
    final hasChildren = children.isNotEmpty;
    final isCollapsed = hasChildren && collapsedIds.contains(node.id);

    int? myRowIdx = parentRowIdx;
    if (!hasFilter || matchesFilter(node)) {
      myRowIdx = result.length;
      result.add(
        ZylvaniFlattenedSpanRow(
          node: node,
          depth: hasFilter ? 0 : depth,
          hasChildren: !hasFilter && hasChildren,
          isCollapsed: isCollapsed,
          parentRowIndex: hasFilter ? null : parentRowIdx,
        ),
      );
    }

    if (!isCollapsed || hasFilter) {
      for (final child in children) {
        walk(child, depth + 1, myRowIdx);
      }
    } else {
      void markHidden(ZylvaniSpanNode hidden) {
        if (!visited.add(hidden.id)) return;
        final kids = childrenByParent[hidden.id] ?? const <ZylvaniSpanNode>[];
        for (final k in kids) {
          markHidden(k);
        }
      }

      for (final child in children) {
        markHidden(child);
      }
    }
  }

  final roots = childrenByParent[null] ?? const <ZylvaniSpanNode>[];
  for (final root in roots) {
    walk(root, 0, null);
  }
  if (visited.length < spans.length) {
    for (final s in spans) {
      if (!visited.contains(s.id)) {
        walk(s, 0, null);
      }
    }
  }

  return result;
}

/// High-performance distributed trace waterfall built for CanvasKit:
/// flattens the span tree, virtualizes to the visible scroll viewport, and
/// paints span bars, parent-child connectors, error markers, and critical-path
/// accents in a single [CustomPaint] wrapped in [RepaintBoundary].
class AppSpanWaterfall extends StatefulWidget {
  const AppSpanWaterfall({
    super.key,
    required this.spans,
    this.controller,
    this.selectedSpanId,
    this.onSelectSpan,
    this.height = 320,
    this.rowHeight = 32,
    this.labelColumnWidth = 220,
    this.title,
    this.slowThreshold,
    this.initialHighlightCriticalPath = true,
    this.semanticsIdentifier,
    this.loading = false,
    this.error,
    this.onRetry,
    this.emptyTitle,
    this.emptyBody,
  });

  final List<ZylvaniSpanNode> spans;
  final ZylvaniTraceViewportController? controller;
  final String? selectedSpanId;
  final ValueChanged<ZylvaniSpanNode>? onSelectSpan;
  final double height;
  final double rowHeight;
  final double labelColumnWidth;
  final String? title;
  final Duration? slowThreshold;
  final bool initialHighlightCriticalPath;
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
  State<AppSpanWaterfall> createState() => _AppSpanWaterfallState();
}

class _AppSpanWaterfallState extends State<AppSpanWaterfall> {
  final FocusNode _focusNode = FocusNode(debugLabel: 'AppSpanWaterfall');
  final ScrollController _scrollController = ScrollController();
  ZylvaniTraceViewportController? _internalController;

  final Set<String> _collapsedIds = <String>{};
  bool _highlightCriticalPath = true;
  bool _errorsOnly = false;
  bool _slowOnly = false;
  bool _hasFocus = false;

  String? _selectedId;
  int? _hoveredRowIndex;
  Offset? _hoverPosition;

  ZylvaniFlattenedSpanRow? get _hoveredRow =>
      _hoveredRowIndex != null && _hoveredRowIndex! < _rows.length
      ? _rows[_hoveredRowIndex!]
      : null;
  double _scrollOffset = 0.0;

  List<ZylvaniFlattenedSpanRow> _rows = const <ZylvaniFlattenedSpanRow>[];
  Duration _totalDuration = const Duration(microseconds: 1);

  ZylvaniTraceViewportController get _viewport =>
      widget.controller ??
      (_internalController ??= ZylvaniTraceViewportController());

  @override
  void initState() {
    super.initState();
    _highlightCriticalPath = widget.initialHighlightCriticalPath;
    _selectedId = widget.selectedSpanId;
    _scrollController.addListener(_onScroll);
    _recomputeRows();
  }

  @override
  void didUpdateWidget(covariant AppSpanWaterfall oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedSpanId != oldWidget.selectedSpanId &&
        widget.selectedSpanId != null) {
      _selectedId = widget.selectedSpanId;
    }
    if (!identical(widget.spans, oldWidget.spans) ||
        widget.slowThreshold != oldWidget.slowThreshold) {
      _recomputeRows();
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _internalController?.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onScroll() {
    final next = _scrollController.hasClients ? _scrollController.offset : 0.0;
    if ((next - _scrollOffset).abs() > 0.5) {
      setState(() => _scrollOffset = next);
    }
  }

  void _recomputeRows() {
    _totalDuration = computeZylvaniTraceDuration(widget.spans);
    _rows = flattenZylvaniSpans(
      widget.spans,
      collapsedIds: _collapsedIds,
      errorsOnly: _errorsOnly,
      slowOnly: _slowOnly,
      slowThreshold: widget.slowThreshold,
    );
  }

  void _toggleCollapse(String spanId) {
    setState(() {
      if (_collapsedIds.contains(spanId)) {
        _collapsedIds.remove(spanId);
      } else {
        _collapsedIds.add(spanId);
      }
      _recomputeRows();
    });
  }

  void _selectRow(int index) {
    if (index < 0 || index >= _rows.length) return;
    final node = _rows[index].node;
    setState(() => _selectedId = node.id);
    widget.onSelectSpan?.call(node);
    _ensureRowVisible(index);
  }

  void _ensureRowVisible(int index) {
    if (!_scrollController.hasClients) return;
    final rowTop = index * widget.rowHeight;
    final rowBottom = rowTop + widget.rowHeight;
    final viewTop = _scrollController.offset;
    final viewBottom = viewTop + widget.height;
    if (rowTop < viewTop) {
      _scrollController.jumpTo(
        rowTop.clamp(0.0, _scrollController.position.maxScrollExtent),
      );
    } else if (rowBottom > viewBottom) {
      _scrollController.jumpTo(
        (rowBottom - widget.height).clamp(
          0.0,
          _scrollController.position.maxScrollExtent,
        ),
      );
    }
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (_rows.isEmpty) return KeyEventResult.ignored;

    final currentIdx = _rows.indexWhere((r) => r.node.id == _selectedId);
    final key = event.logicalKey;

    if (key == LogicalKeyboardKey.arrowDown) {
      final next = currentIdx < 0
          ? 0
          : math.min(_rows.length - 1, currentIdx + 1);
      _selectRow(next);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      final next = currentIdx < 0 ? 0 : math.max(0, currentIdx - 1);
      _selectRow(next);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight && currentIdx >= 0) {
      final row = _rows[currentIdx];
      if (row.hasChildren && row.isCollapsed) {
        _toggleCollapse(row.node.id);
        return KeyEventResult.handled;
      }
    }
    if (key == LogicalKeyboardKey.arrowLeft && currentIdx >= 0) {
      final row = _rows[currentIdx];
      if (row.hasChildren && !row.isCollapsed) {
        _toggleCollapse(row.node.id);
        return KeyEventResult.handled;
      } else if (row.parentRowIndex != null) {
        _selectRow(row.parentRowIndex!);
        return KeyEventResult.handled;
      }
    }
    if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.space) {
      if (currentIdx >= 0) {
        widget.onSelectSpan?.call(_rows[currentIdx].node);
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  void _handleTap(Offset localPos, double totalWidth) {
    _focusNode.requestFocus();
    final rowIndex = ((localPos.dy + _scrollOffset) / widget.rowHeight).floor();
    if (rowIndex < 0 || rowIndex >= _rows.length) return;
    final row = _rows[rowIndex];
    final labelWidth = math.min(widget.labelColumnWidth, totalWidth * 0.48);
    final chevronLeft = 8.0 + row.depth * 14.0;
    if (row.hasChildren &&
        localPos.dx < labelWidth &&
        localPos.dx >= chevronLeft - 6 &&
        localPos.dx <= chevronLeft + 20) {
      _toggleCollapse(row.node.id);
      return;
    }
    _selectRow(rowIndex);
  }

  void _handleHover(Offset localPos, double totalWidth) {
    _hoverPosition = localPos;
    final rowIndex = ((localPos.dy + _scrollOffset) / widget.rowHeight).floor();
    final validRow = (rowIndex >= 0 && rowIndex < _rows.length)
        ? rowIndex
        : null;
    if (validRow != _hoveredRowIndex) {
      setState(() => _hoveredRowIndex = validRow);
    }

    final labelWidth = math.min(widget.labelColumnWidth, totalWidth * 0.48);
    final timelineWidth = math.max(1.0, totalWidth - labelWidth - 12);
    if (localPos.dx >= labelWidth && localPos.dx <= totalWidth - 12) {
      final rel = ((localPos.dx - labelWidth) / timelineWidth).clamp(0.0, 1.0);
      final abs =
          _viewport.startFraction +
          rel * (_viewport.endFraction - _viewport.startFraction);
      _viewport.setHoverFraction(abs);
    } else {
      _viewport.setHoverFraction(null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final placeholder = AppChartStateView.maybe(
      loading: widget.loading,
      error: widget.error,
      empty: widget.spans.isEmpty,
      height: widget.height,
      emptyTitle: widget.emptyTitle ?? 'No spans',
      emptyBody: widget.emptyBody ?? 'This trace has no spans to show.',
      onRetry: widget.onRetry,
      semanticsIdentifier: widget.semanticsIdentifier,
    );
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final errorCount = widget.spans.where((s) => s.isError).length;

    return ZylvaniTestSemantics(
      identifier:
          widget.semanticsIdentifier ?? 'zylvani.telemetry.span_waterfall',
      label: widget.title ?? 'Trace span waterfall',
      child: Focus(
        focusNode: _focusNode,
        onFocusChange: (focused) => setState(() => _hasFocus = focused),
        onKeyEvent: _handleKeyEvent,
        child: ChartHoverOverlay(
          anchor: _hoveredRow != null ? _hoverPosition : null,
          tooltip: _hoveredRow == null
              ? null
              : ChartTooltipBubble(
                  title:
                      '${(_hoveredRow)!.node.service} · ${(_hoveredRow)!.node.operation}',
                  rows: [
                    ChartTooltipRow(
                      label: (_hoveredRow)!.node.kind.name.toUpperCase(),
                      value:
                          'dur ${formatZylvaniSpanDuration((_hoveredRow)!.node.duration)}',
                    ),
                    ChartTooltipRow(
                      label: 'Start',
                      value:
                          '+${formatZylvaniSpanDuration((_hoveredRow)!.node.startOffset)}',
                    ),
                  ],
                ),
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
                _buildToolbar(colors, type, errorCount),
                Divider(height: 1, thickness: 1, color: colors.borderSubtle),
                SizedBox(
                  height: widget.height,
                  child:
                      placeholder ??
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final width = constraints.maxWidth;
                          final viewportHeight = constraints.maxHeight;
                          final totalHeight = math.max(
                            viewportHeight,
                            _rows.length * widget.rowHeight,
                          );

                          return AnimatedBuilder(
                            animation: _viewport,
                            builder: (context, _) {
                              return MouseRegion(
                                onHover: (e) =>
                                    _handleHover(e.localPosition, width),
                                onExit: (_) {
                                  setState(() => _hoveredRowIndex = null);
                                  _viewport.setHoverFraction(null);
                                },
                                child: GestureDetector(
                                  behavior: HitTestBehavior.translucent,
                                  onTapUp: (d) =>
                                      _handleTap(d.localPosition, width),
                                  child: Stack(
                                    children: [
                                      Positioned.fill(
                                        child: RepaintBoundary(
                                          child: CustomPaint(
                                            key: const ValueKey<String>(
                                              'zylvani.telemetry.span_waterfall.canvas',
                                            ),
                                            size: Size(width, viewportHeight),
                                            painter: _SpanWaterfallPainter(
                                              rows: _rows,
                                              totalDuration: _totalDuration,
                                              scrollOffset: _scrollOffset,
                                              rowHeight: widget.rowHeight,
                                              labelColumnWidth: math.min(
                                                widget.labelColumnWidth,
                                                width * 0.48,
                                              ),
                                              startFraction:
                                                  _viewport.startFraction,
                                              endFraction:
                                                  _viewport.endFraction,
                                              hoverFraction:
                                                  _viewport.hoverFraction,
                                              selectedId: _selectedId,
                                              hoveredRowIndex: _hoveredRowIndex,
                                              highlightCriticalPath:
                                                  _highlightCriticalPath,
                                              colors: colors,
                                              typography: type,
                                            ),
                                          ),
                                        ),
                                      ),
                                      Scrollbar(
                                        controller: _scrollController,
                                        thumbVisibility:
                                            _rows.length * widget.rowHeight >
                                            viewportHeight,
                                        child: SingleChildScrollView(
                                          controller: _scrollController,
                                          child: SizedBox(
                                            width: width,
                                            height: totalHeight,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                ),
                _buildFooterBar(colors, type),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildToolbar(
    ZylvaniSemanticColors colors,
    ZylvaniTypography type,
    int errorCount,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                widget.title ?? 'Trace Waterfall',
                style: type.label.copyWith(color: colors.text),
              ),
              Text(
                '${_rows.length}/${widget.spans.length} spans · ${widget.spans.isEmpty ? '0.0ms' : formatZylvaniSpanDuration(_totalDuration)}',
                style: type.monoSm.copyWith(color: colors.textSubtle),
              ),
            ],
          ),
          AnimatedBuilder(
            animation: _viewport,
            builder: (context, _) {
              return Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _FilterChipButton(
                    label: 'Critical path',
                    active: _highlightCriticalPath,
                    accentColor: colors.accent,
                    onTap: () => setState(
                      () => _highlightCriticalPath = !_highlightCriticalPath,
                    ),
                  ),
                  _FilterChipButton(
                    label: errorCount > 0 ? 'Errors ($errorCount)' : 'Errors',
                    active: _errorsOnly,
                    accentColor: colors.error,
                    onTap: () => setState(() {
                      _errorsOnly = !_errorsOnly;
                      _recomputeRows();
                    }),
                  ),
                  _FilterChipButton(
                    label: 'Slow spans',
                    active: _slowOnly,
                    accentColor: colors.warn,
                    onTap: () => setState(() {
                      _slowOnly = !_slowOnly;
                      _recomputeRows();
                    }),
                  ),
                  if (_viewport.isZoomed)
                    _FilterChipButton(
                      label: 'Reset zoom',
                      active: false,
                      accentColor: colors.info,
                      onTap: _viewport.reset,
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFooterBar(ZylvaniSemanticColors colors, ZylvaniTypography type) {
    // Hover details float in an overlay; the footer only reflects selection
    // so hovering never changes the footer's height.
    final activeRow = (_selectedId != null
        ? _rows.cast<ZylvaniFlattenedSpanRow?>().firstWhere(
            (r) => r?.node.id == _selectedId,
            orElse: () => null,
          )
        : null);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: colors.raised,
        border: Border(top: BorderSide(color: colors.borderSubtle)),
      ),
      child: activeRow == null
          ? Text(
              'Click a span to inspect · Arrows to navigate · Double-click to reset zoom',
              style: type.caption.copyWith(color: colors.textSubtle),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            )
          : Wrap(
              spacing: 10,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '${activeRow.node.service} · ${activeRow.node.operation}',
                  style: type.labelSm.copyWith(color: colors.text),
                ),
                Text(
                  activeRow.node.kind.name.toUpperCase(),
                  style: type.monoSm.copyWith(
                    color: resolveZylvaniSpanColor(activeRow.node, colors),
                  ),
                ),
                Text(
                  'start +${formatZylvaniSpanDuration(activeRow.node.startOffset)}',
                  style: type.monoSm.copyWith(color: colors.textMuted),
                ),
                Text(
                  'dur ${formatZylvaniSpanDuration(activeRow.node.duration)}',
                  style: type.monoSm.copyWith(color: colors.text),
                ),
                if (activeRow.node.isCriticalPath)
                  Text(
                    'CRITICAL PATH',
                    style: type.monoSm.copyWith(color: colors.accent),
                  ),
                if (activeRow.node.isError)
                  Text(
                    'ERROR',
                    style: type.monoSm.copyWith(color: colors.error),
                  ),
              ],
            ),
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
    required this.label,
    required this.active,
    required this.accentColor,
    required this.onTap,
  });

  final String label;
  final bool active;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;

    return ZylvaniInteractiveSurface(
      onTap: onTap,
      borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.pill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: active ? accentColor.withValues(alpha: 0.16) : colors.raised,
          borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.pill),
          border: Border.all(color: active ? accentColor : colors.borderSubtle),
        ),
        child: Text(
          label,
          style: type.caption.copyWith(
            color: active ? accentColor : colors.textMuted,
            fontWeight: active ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _SpanWaterfallPainter extends CustomPainter {
  _SpanWaterfallPainter({
    required this.rows,
    required this.totalDuration,
    required this.scrollOffset,
    required this.rowHeight,
    required this.labelColumnWidth,
    required this.startFraction,
    required this.endFraction,
    required this.hoverFraction,
    required this.selectedId,
    required this.hoveredRowIndex,
    required this.highlightCriticalPath,
    required this.colors,
    required this.typography,
  });

  final List<ZylvaniFlattenedSpanRow> rows;
  final Duration totalDuration;
  final double scrollOffset;
  final double rowHeight;
  final double labelColumnWidth;
  final double startFraction;
  final double endFraction;
  final double? hoverFraction;
  final String? selectedId;
  final int? hoveredRowIndex;
  final bool highlightCriticalPath;
  final ZylvaniSemanticColors colors;
  final ZylvaniTypography typography;

  @override
  void paint(Canvas canvas, Size size) {
    final timelineLeft = labelColumnWidth;
    final timelineWidth = math.max(1.0, size.width - timelineLeft - 12);
    final totalUs = math.max(1, totalDuration.inMicroseconds);
    final windowSpan = math.max(0.0001, endFraction - startFraction);

    final gridPaint = Paint()
      ..color = colors.borderSubtle.withValues(alpha: 0.5)
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final gx = timelineLeft + timelineWidth * (i / 4);
      canvas.drawLine(Offset(gx, 0), Offset(gx, size.height), gridPaint);
    }

    canvas.drawLine(
      Offset(timelineLeft, 0),
      Offset(timelineLeft, size.height),
      Paint()
        ..color = colors.border
        ..strokeWidth = 1,
    );

    if (rows.isEmpty) {
      final tp = TextPainter(
        text: TextSpan(
          text: 'No spans match the current filter.',
          style: typography.body.copyWith(color: colors.textSubtle),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: size.width - 24);
      tp.paint(canvas, Offset(16, (size.height - tp.height) / 2));
      return;
    }

    final firstIndex = math.max(0, (scrollOffset / rowHeight).floor());
    final lastIndex = math.min(
      rows.length - 1,
      ((scrollOffset + size.height) / rowHeight).ceil(),
    );

    final rowDividerPaint = Paint()
      ..color = colors.borderSubtle.withValues(alpha: 0.45)
      ..strokeWidth = 1;
    final connectorPaint = Paint()
      ..color = colors.borderStrong
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    for (var i = firstIndex; i <= lastIndex; i++) {
      final row = rows[i];
      final node = row.node;
      final top = i * rowHeight - scrollOffset;
      final bottom = top + rowHeight;
      final isSelected = node.id == selectedId;
      final isHovered = i == hoveredRowIndex;

      if (isSelected) {
        canvas.drawRect(
          Rect.fromLTWH(0, top, size.width, rowHeight),
          Paint()..color = colors.accent.withValues(alpha: 0.14),
        );
      } else if (isHovered) {
        canvas.drawRect(
          Rect.fromLTWH(0, top, size.width, rowHeight),
          Paint()..color = colors.hoverOverlay,
        );
      } else if (i.isOdd) {
        canvas.drawRect(
          Rect.fromLTWH(0, top, size.width, rowHeight),
          Paint()..color = colors.raised.withValues(alpha: 0.35),
        );
      }

      canvas.drawLine(
        Offset(0, bottom),
        Offset(size.width, bottom),
        rowDividerPaint,
      );

      canvas.save();
      canvas.clipRect(Rect.fromLTWH(0, top, timelineLeft - 4, rowHeight));

      final indentX = 10.0 + row.depth * 14.0;
      if (row.depth > 0) {
        final cx = indentX - 7.0;
        final midY = top + rowHeight / 2;
        canvas.drawLine(Offset(cx, top), Offset(cx, midY), connectorPaint);
        canvas.drawLine(
          Offset(cx, midY),
          Offset(indentX - 1, midY),
          connectorPaint,
        );
      }

      if (row.hasChildren) {
        final chevronPaint = Paint()
          ..color = colors.textMuted
          ..strokeWidth = 1.5
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke;
        final midY = top + rowHeight / 2;
        final path = Path();
        if (row.isCollapsed) {
          path
            ..moveTo(indentX + 1, midY - 4)
            ..lineTo(indentX + 6, midY)
            ..lineTo(indentX + 1, midY + 4);
        } else {
          path
            ..moveTo(indentX, midY - 2)
            ..lineTo(indentX + 4, midY + 3)
            ..lineTo(indentX + 8, midY - 2);
        }
        canvas.drawPath(path, chevronPaint);
      }

      final barColor = resolveZylvaniSpanColor(node, colors);
      final dotX = indentX + (row.hasChildren ? 14.0 : 4.0);
      canvas.drawCircle(
        Offset(dotX, top + rowHeight / 2),
        3.5,
        Paint()..color = barColor,
      );

      final textLeft = dotX + 8.0;
      final availLabelW = math.max(10.0, timelineLeft - textLeft - 6);
      final labelPainter = TextPainter(
        text: TextSpan(
          children: [
            TextSpan(
              text: '${node.service} ',
              style: typography.caption.copyWith(
                color: colors.textSubtle,
                fontWeight: FontWeight.w600,
              ),
            ),
            TextSpan(
              text: node.operation,
              style: typography.caption.copyWith(color: colors.text),
            ),
          ],
        ),
        maxLines: 1,
        ellipsis: '…',
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: availLabelW);
      labelPainter.paint(
        canvas,
        Offset(textLeft, top + (rowHeight - labelPainter.height) / 2),
      );
      canvas.restore();

      final sFrac = node.startOffset.inMicroseconds / totalUs;
      final eFrac = node.endOffset.inMicroseconds / totalUs;
      if (eFrac < startFraction || sFrac > endFraction) {
        continue;
      }

      final visStart = ((sFrac - startFraction) / windowSpan).clamp(0.0, 1.0);
      final visEnd = ((eFrac - startFraction) / windowSpan).clamp(0.0, 1.0);
      final barX = timelineLeft + visStart * timelineWidth;
      final barW = math.max(3.0, (visEnd - visStart) * timelineWidth);
      final barH = math.max(10.0, rowHeight - 14.0);
      final barY = top + (rowHeight - barH) / 2;

      final dimmed =
          highlightCriticalPath && !node.isCriticalPath && !node.isError;
      final fillColor = dimmed ? barColor.withValues(alpha: 0.38) : barColor;
      final barRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(barX, barY, barW, barH),
        const Radius.circular(3),
      );
      canvas.drawRRect(barRect, Paint()..color = fillColor);

      if (highlightCriticalPath && node.isCriticalPath) {
        canvas.drawRRect(
          barRect,
          Paint()
            ..color = colors.text
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
      }

      if (node.isError) {
        canvas.drawCircle(
          Offset(
            math.min(barX + barW + 5, size.width - 8),
            top + rowHeight / 2,
          ),
          3.0,
          Paint()..color = colors.error,
        );
      }

      final durLabel = formatZylvaniSpanDuration(node.duration);
      final durPainter = TextPainter(
        text: TextSpan(
          text: durLabel,
          style: typography.monoSm.copyWith(
            fontSize: 10,
            color: barW > 56 ? colors.accentInk : colors.textMuted,
          ),
        ),
        maxLines: 1,
        textDirection: TextDirection.ltr,
      )..layout();

      if (barW > durPainter.width + 10) {
        durPainter.paint(
          canvas,
          Offset(barX + 5, top + (rowHeight - durPainter.height) / 2),
        );
      } else if (barX + barW + durPainter.width + 14 < size.width) {
        durPainter.paint(
          canvas,
          Offset(
            barX + barW + (node.isError ? 11 : 5),
            top + (rowHeight - durPainter.height) / 2,
          ),
        );
      }
    }

    if (hoverFraction != null &&
        hoverFraction! >= startFraction &&
        hoverFraction! <= endFraction) {
      final hx =
          timelineLeft +
          ((hoverFraction! - startFraction) / windowSpan) * timelineWidth;
      canvas.drawLine(
        Offset(hx, 0),
        Offset(hx, size.height),
        Paint()
          ..color = colors.accent.withValues(alpha: 0.7)
          ..strokeWidth = 1,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SpanWaterfallPainter oldDelegate) {
    return !identical(oldDelegate.rows, rows) ||
        oldDelegate.scrollOffset != scrollOffset ||
        oldDelegate.startFraction != startFraction ||
        oldDelegate.endFraction != endFraction ||
        oldDelegate.hoverFraction != hoverFraction ||
        oldDelegate.selectedId != selectedId ||
        oldDelegate.hoveredRowIndex != hoveredRowIndex ||
        oldDelegate.highlightCriticalPath != highlightCriticalPath ||
        oldDelegate.colors != colors;
  }
}
