import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../buttons/zylvani_interactive_surface.dart';
import 'zylvani_layout.dart';

/// One cell in a [DashboardGrid]. [span] is out of 12 on tablet and desktop.
class DashboardSpan extends StatelessWidget {
  const DashboardSpan({
    super.key,
    required this.span,
    required this.child,
    this.id,
    this.title,
  });

  /// Column span from 1 to 12. Phone layout uses the full row.
  final int span;
  final Widget child;

  /// Optional stable identifier used by [DashboardGrid] edit callbacks.
  final String? id;

  /// Optional label shown in the edit-mode tile header.
  final String? title;

  @override
  Widget build(BuildContext context) => child;
}

/// Twelve-column page grid. The grid's own width decides the layout:
/// below mobile width every span becomes a full row.
///
/// When [isEditing] is `true`, each tile displays a calm Warm Obsidian edit
/// header with drag-reorder handle, move buttons, column-span cycle pill
/// (`1×`/`2×`/`3×`), and remove button, plus an optional "Add widget" slot.
class DashboardGrid extends StatelessWidget {
  const DashboardGrid({
    super.key,
    required this.children,
    this.gap,
    this.isEditing = false,
    this.onReorder,
    this.onResize,
    this.onRemove,
    this.onAddWidget,
    this.spanPresets = const [4, 6, 12],
  });

  final List<DashboardSpan> children;
  final double? gap;
  final bool isEditing;
  final void Function(int oldIndex, int newIndex)? onReorder;
  final void Function(String id, int newColumnSpan)? onResize;
  final ValueChanged<String>? onRemove;
  final VoidCallback? onAddWidget;

  /// Column spans cycled by the `1×`/`2×`/`3×` resize pill in edit mode.
  final List<int> spanPresets;

  static const int columns = 12;

  int _nextSpan(int current) {
    if (spanPresets.isEmpty) return current;
    final idx = spanPresets.indexOf(current);
    if (idx < 0) return spanPresets.first;
    return spanPresets[(idx + 1) % spanPresets.length];
  }

  String _spanLabel(int span) {
    final idx = spanPresets.indexOf(span);
    if (idx >= 0) return '${idx + 1}×';
    if (span <= 4) return '1×';
    if (span <= 8) return '2×';
    return '3×';
  }

  @override
  Widget build(BuildContext context) {
    final spacing = context.zylvaniSpacing;
    final resolvedGap = gap ?? spacing.s4;

    final effectiveChildren = <DashboardSpan>[
      for (var i = 0; i < children.length; i++)
        if (isEditing)
          DashboardSpan(
            key: children[i].key,
            id: children[i].id,
            title: children[i].title,
            span: children[i].span,
            child: _EditableDashboardTile(
              index: i,
              totalCount: children.length,
              tileId: children[i].id ?? 'tile-$i',
              title: children[i].title,
              span: children[i].span,
              spanLabel: _spanLabel(children[i].span),
              onReorder: onReorder,
              onResize: onResize != null
                  ? () => onResize!(
                        children[i].id ?? 'tile-$i',
                        _nextSpan(children[i].span),
                      )
                  : null,
              onRemove: onRemove != null
                  ? () => onRemove!(children[i].id ?? 'tile-$i')
                  : null,
              child: children[i].child,
            ),
          )
        else
          children[i],
      if (isEditing && onAddWidget != null)
        DashboardSpan(
          span: 4,
          child: _AddWidgetSlot(onTap: onAddWidget!),
        ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final phone = width.isFinite
            ? ZylvaniLayout.fromWidth(width).preferPhoneLayout
            : context.zylvaniLayout.preferPhoneLayout;
        final rows = _pack(
          children: effectiveChildren,
          width: width,
          gap: resolvedGap,
          phone: phone,
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) SizedBox(height: resolvedGap),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var j = 0; j < rows[i].length; j++) ...[
                    if (j > 0) SizedBox(width: resolvedGap),
                    Expanded(
                      flex: rows[i][j].flex,
                      child: rows[i][j].child,
                    ),
                  ],
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

class _EditableDashboardTile extends StatefulWidget {
  const _EditableDashboardTile({
    required this.index,
    required this.totalCount,
    required this.tileId,
    required this.title,
    required this.span,
    required this.spanLabel,
    required this.onReorder,
    required this.onResize,
    required this.onRemove,
    required this.child,
  });

  final int index;
  final int totalCount;
  final String tileId;
  final String? title;
  final int span;
  final String spanLabel;
  final void Function(int oldIndex, int newIndex)? onReorder;
  final VoidCallback? onResize;
  final VoidCallback? onRemove;
  final Widget child;

  @override
  State<_EditableDashboardTile> createState() => _EditableDashboardTileState();
}

class _EditableDashboardTileState extends State<_EditableDashboardTile> {
  bool _isDropTarget = false;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;

    final tileBody = Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.card),
        border: Border.all(
          color: _isDropTarget ? colors.accent : colors.borderStrong,
          width: _isDropTarget ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: ZylvaniPrimitiveSpace.s3,
              vertical: ZylvaniPrimitiveSpace.s2,
            ),
            decoration: BoxDecoration(
              color: colors.raised,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(ZylvaniPrimitiveRadius.card),
              ),
              border: Border(
                bottom: BorderSide(color: colors.borderSubtle),
              ),
            ),
            child: Wrap(
              spacing: ZylvaniPrimitiveSpace.s2,
              runSpacing: ZylvaniPrimitiveSpace.s1,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.onReorder != null)
                      Draggable<int>(
                        data: widget.index,
                        feedback: Material(
                          color: Colors.transparent,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: ZylvaniPrimitiveSpace.s3,
                              vertical: ZylvaniPrimitiveSpace.s2,
                            ),
                            decoration: BoxDecoration(
                              color: colors.surface,
                              borderRadius: BorderRadius.circular(
                                ZylvaniPrimitiveRadius.md,
                              ),
                              border: Border.all(color: colors.accent),
                            ),
                            child: Text(
                              widget.title ?? widget.tileId,
                              style: type.captionStrong.copyWith(
                                color: colors.text,
                              ),
                            ),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: Icon(
                            Icons.drag_indicator_rounded,
                            size: 16,
                            color: colors.textMuted,
                          ),
                        ),
                      ),
                    Flexible(
                      child: Text(
                        widget.title ?? widget.tileId,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: type.captionStrong.copyWith(color: colors.text),
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (widget.onReorder != null) ...[
                      ZylvaniInteractiveSurface(
                        key: ValueKey('dashboard-move-prev-${widget.tileId}'),
                        semanticsIdentifier:
                            'dashboard-move-prev-${widget.tileId}',
                        semanticLabel: 'Move tile earlier',
                        onTap: widget.index > 0
                            ? () => widget.onReorder!(
                                  widget.index,
                                  widget.index - 1,
                                )
                            : null,
                        borderRadius: BorderRadius.circular(
                          ZylvaniPrimitiveRadius.xs,
                        ),
                        restingColor: colors.surface,
                        hoverColor: colors.hoverOverlay,
                        restingBorderColor: colors.borderSubtle,
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          Icons.arrow_back_rounded,
                          size: 14,
                          color: widget.index > 0
                              ? colors.text
                              : colors.textSubtle,
                        ),
                      ),
                      ZylvaniInteractiveSurface(
                        key: ValueKey('dashboard-move-next-${widget.tileId}'),
                        semanticsIdentifier:
                            'dashboard-move-next-${widget.tileId}',
                        semanticLabel: 'Move tile later',
                        onTap: widget.index < widget.totalCount - 1
                            ? () => widget.onReorder!(
                                  widget.index,
                                  widget.index + 1,
                                )
                            : null,
                        borderRadius: BorderRadius.circular(
                          ZylvaniPrimitiveRadius.xs,
                        ),
                        restingColor: colors.surface,
                        hoverColor: colors.hoverOverlay,
                        restingBorderColor: colors.borderSubtle,
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          Icons.arrow_forward_rounded,
                          size: 14,
                          color: widget.index < widget.totalCount - 1
                              ? colors.text
                              : colors.textSubtle,
                        ),
                      ),
                    ],
                    if (widget.onResize != null)
                      ZylvaniInteractiveSurface(
                        key: ValueKey('dashboard-resize-${widget.tileId}'),
                        semanticsIdentifier:
                            'dashboard-resize-${widget.tileId}',
                        semanticLabel:
                            'Cycle column width (${widget.spanLabel})',
                        onTap: widget.onResize,
                        borderRadius: BorderRadius.circular(
                          ZylvaniPrimitiveRadius.pill,
                        ),
                        restingColor: colors.surface,
                        hoverColor: colors.hoverOverlay,
                        restingBorderColor: colors.borderSubtle,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        child: Text(
                          widget.spanLabel,
                          style: type.monoSm.copyWith(
                            color: colors.text,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    if (widget.onRemove != null)
                      ZylvaniInteractiveSurface(
                        key: ValueKey('dashboard-remove-${widget.tileId}'),
                        semanticsIdentifier:
                            'dashboard-remove-${widget.tileId}',
                        semanticLabel: 'Remove tile',
                        onTap: widget.onRemove,
                        borderRadius: BorderRadius.circular(
                          ZylvaniPrimitiveRadius.xs,
                        ),
                        restingColor: colors.surface,
                        hoverColor: colors.errorBg,
                        restingBorderColor: colors.borderSubtle,
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          Icons.close_rounded,
                          size: 14,
                          color: colors.error,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(ZylvaniPrimitiveSpace.s2),
            child: widget.child,
          ),
        ],
      ),
    );

    if (widget.onReorder == null) return tileBody;

    return DragTarget<int>(
      onWillAcceptWithDetails: (details) {
        final accept = details.data != widget.index;
        if (accept && !_isDropTarget) {
          setState(() => _isDropTarget = true);
        }
        return accept;
      },
      onLeave: (_) {
        if (_isDropTarget) setState(() => _isDropTarget = false);
      },
      onAcceptWithDetails: (details) {
        setState(() => _isDropTarget = false);
        widget.onReorder?.call(details.data, widget.index);
      },
      builder: (context, _, _) => tileBody,
    );
  }
}

class _AddWidgetSlot extends StatelessWidget {
  const _AddWidgetSlot({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;

    return ZylvaniTestSemantics(
      identifier: 'dashboard-add-widget',
      label: 'Add widget',
      child: ZylvaniInteractiveSurface(
        key: const ValueKey('dashboard-add-widget-slot'),
        semanticsIdentifier: 'dashboard-add-widget-btn',
        semanticLabel: 'Add widget to dashboard',
        onTap: onTap,
        borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.card),
        restingColor: colors.raised.withValues(alpha: 0.6),
        hoverColor: colors.hoverOverlay,
        restingBorderColor: colors.borderStrong,
        padding: const EdgeInsets.symmetric(
          horizontal: ZylvaniPrimitiveSpace.s4,
          vertical: ZylvaniPrimitiveSpace.s6,
        ),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add_rounded, size: 18, color: colors.accent),
              const SizedBox(width: ZylvaniPrimitiveSpace.s2),
              Flexible(
                child: Text(
                  'Add widget',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: type.label.copyWith(color: colors.text),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlacedSpan {
  const _PlacedSpan({required this.flex, required this.child});

  final int flex;
  final Widget child;
}

List<List<_PlacedSpan>> _pack({
  required List<DashboardSpan> children,
  required double width,
  required double gap,
  required bool phone,
}) {
  if (children.isEmpty || !width.isFinite || width <= 0) {
    return const [];
  }

  final rows = <List<_PlacedSpan>>[];
  var row = <_PlacedSpan>[];
  var used = 0;

  for (final child in children) {
    final span = phone ? DashboardGrid.columns : child.span.clamp(1, 12);
    if (row.isNotEmpty && used + span > DashboardGrid.columns) {
      rows.add(row);
      row = [];
      used = 0;
    }
    row.add(_PlacedSpan(flex: span, child: child.child));
    used += span;
    if (used >= DashboardGrid.columns) {
      rows.add(row);
      row = [];
      used = 0;
    }
  }
  if (row.isNotEmpty) rows.add(row);
  return rows;
}
