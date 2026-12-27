import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../theme/tokens/elevation.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../buttons/zylvani_interactive_surface.dart';
import '../../foundation/zylvani_reduce_motion.dart';
import '../overlays/app_tooltip.dart';

/// Builder for a single item row inside [AppSortableList].
typedef AppSortableItemBuilder<T> =
    Widget Function(BuildContext context, T item, int index, bool isDragging);

/// Warm Obsidian drag-to-reorder list with tactile drag handles, elevated drag
/// feedback, subtle drop-target accent bars, and accessible keyboard
/// (Alt+ArrowUp / Alt+ArrowDown) plus optional button reordering.
///
/// [onReorder] receives normalized indices (after removal) so callers can
/// reorder directly with:
/// final moved = items.removeAt(oldIndex); items.insert(newIndex, moved);
class AppSortableList<T> extends StatefulWidget {
  const AppSortableList({
    super.key,
    required this.items,
    required this.itemBuilder,
    required this.onReorder,
    this.itemKey,
    this.showMoveButtons = false,
    this.shrinkWrap = true,
    this.physics,
    this.itemSpacing = 8,
    this.padding,
    this.semanticsIdentifier,
  });

  final List<T> items;
  final AppSortableItemBuilder<T> itemBuilder;

  /// Called with normalized [oldIndex] and [newIndex] (after removal).
  final void Function(int oldIndex, int newIndex) onReorder;

  /// Optional stable key generator per item. Defaults to [ValueKey] of the item.
  final Key Function(T item, int index)? itemKey;

  /// When true, renders compact move-up / move-down buttons on every row.
  final bool showMoveButtons;

  final bool shrinkWrap;
  final ScrollPhysics? physics;
  final double itemSpacing;
  final EdgeInsets? padding;
  final String? semanticsIdentifier;

  @override
  State<AppSortableList<T>> createState() => _AppSortableListState<T>();
}

class _AppSortableListState<T> extends State<AppSortableList<T>> {
  int? _draggingIndex;

  void _handleReorder(int oldIndex, int rawNewIndex) {
    final targetIndex = rawNewIndex > oldIndex ? rawNewIndex - 1 : rawNewIndex;
    if (targetIndex == oldIndex ||
        oldIndex < 0 ||
        oldIndex >= widget.items.length ||
        targetIndex < 0 ||
        targetIndex >= widget.items.length) {
      return;
    }
    widget.onReorder(oldIndex, targetIndex);
  }

  void _moveBy(int index, int delta) {
    final next = index + delta;
    if (next < 0 || next >= widget.items.length) return;
    widget.onReorder(index, next);
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final disableAnimations = zylvaniReduceMotionOf(context);
    final duration = disableAnimations
        ? Duration.zero
        : ZylvaniPrimitiveMotion.fast;

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-sortable-list',
      label: 'Sortable list with ${widget.items.length} items',
      container: true,
      explicitChildNodes: true,
      child: RepaintBoundary(
        child: ReorderableListView.builder(
          shrinkWrap: widget.shrinkWrap,
          physics:
              widget.physics ??
              (widget.shrinkWrap ? const NeverScrollableScrollPhysics() : null),
          padding: widget.padding ?? EdgeInsets.zero,
          buildDefaultDragHandles: false,
          itemCount: widget.items.length,
          onReorderStart: (index) => setState(() => _draggingIndex = index),
          onReorderEnd: (_) => setState(() => _draggingIndex = null),
          onReorder: _handleReorder,
          proxyDecorator: (child, index, animation) {
            return AnimatedBuilder(
              animation: animation,
              builder: (context, inner) {
                final t = disableAnimations ? 1.0 : animation.value;
                return Transform.scale(
                  scale: 1.0 + (0.015 * t),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.raised,
                      borderRadius: BorderRadius.circular(
                        ZylvaniPrimitiveRadius.md,
                      ),
                      border: Border.all(
                        color: colors.accent.withValues(alpha: 0.75),
                        width: 1.5,
                      ),
                      boxShadow: ZylvaniElevationTokens.forBrightness(
                        theme.brightness,
                      ),
                    ),
                    child: Material(color: Colors.transparent, child: inner),
                  ),
                );
              },
              child: child,
            );
          },
          itemBuilder: (context, index) {
            final item = widget.items[index];
            final rowKey =
                widget.itemKey?.call(item, index) ??
                ValueKey<Object>(item as Object? ?? index);
            final isDragging = _draggingIndex == index;
            return _SortableRow<T>(
              key: rowKey,
              index: index,
              total: widget.items.length,
              item: item,
              isDragging: isDragging,
              showMoveButtons: widget.showMoveButtons,
              itemSpacing: widget.itemSpacing,
              duration: duration,
              itemBuilder: widget.itemBuilder,
              onMoveUp: index > 0 ? () => _moveBy(index, -1) : null,
              onMoveDown: index < widget.items.length - 1
                  ? () => _moveBy(index, 1)
                  : null,
            );
          },
        ),
      ),
    );
  }
}

class _SortableRow<T> extends StatefulWidget {
  const _SortableRow({
    super.key,
    required this.index,
    required this.total,
    required this.item,
    required this.isDragging,
    required this.showMoveButtons,
    required this.itemSpacing,
    required this.duration,
    required this.itemBuilder,
    required this.onMoveUp,
    required this.onMoveDown,
  });

  final int index;
  final int total;
  final T item;
  final bool isDragging;
  final bool showMoveButtons;
  final double itemSpacing;
  final Duration duration;
  final AppSortableItemBuilder<T> itemBuilder;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;

  @override
  State<_SortableRow<T>> createState() => _SortableRowState<T>();
}

class _SortableRowState<T> extends State<_SortableRow<T>> {
  bool _hovered = false;
  bool _focused = false;

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final altPressed = HardwareKeyboard.instance.isAltPressed;
    if (!altPressed) return KeyEventResult.ignored;

    if (event.logicalKey == LogicalKeyboardKey.arrowUp &&
        widget.onMoveUp != null) {
      widget.onMoveUp!();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowDown &&
        widget.onMoveDown != null) {
      widget.onMoveDown!();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final radius = BorderRadius.circular(ZylvaniPrimitiveRadius.md);

    final bgColor = widget.isDragging
        ? colors.raised
        : _hovered
        ? colors.raised
        : colors.surface;
    final borderColor = widget.isDragging
        ? colors.accent
        : _hovered
        ? colors.border
        : colors.borderSubtle;

    return Padding(
      padding: EdgeInsets.only(
        bottom: widget.index < widget.total - 1 ? widget.itemSpacing : 0,
      ),
      child: Focus(
        onFocusChange: (f) {
          if (_focused != f) setState(() => _focused = f);
        },
        onKeyEvent: _handleKeyEvent,
        child: KeyboardFocusRing(
          radius: radius,
          focused: _focused,
          child: MouseRegion(
            onEnter: (_) => setState(() => _hovered = true),
            onExit: (_) => setState(() => _hovered = false),
            child: AnimatedContainer(
              duration: widget.duration,
              curve: ZylvaniPrimitiveMotion.emphasizedCurve,
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: radius,
                border: Border.all(color: borderColor),
              ),
              child: Stack(
                children: [
                  if (widget.isDragging)
                    Positioned(
                      left: 0,
                      top: 0,
                      right: 0,
                      child: Container(
                        height: 2,
                        decoration: BoxDecoration(
                          color: colors.accent,
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(ZylvaniPrimitiveRadius.md),
                          ),
                        ),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        ReorderableDragStartListener(
                          index: widget.index,
                          child: MouseRegion(
                            cursor: SystemMouseCursors.grab,
                            child: ZylvaniTestSemantics(
                              label: 'Drag handle for item ${widget.index + 1}',
                              hint:
                                  'Drag to reorder or press Alt+Up / Alt+Down',
                              child: Padding(
                                padding: const EdgeInsets.all(4),
                                child: Icon(
                                  Icons.drag_indicator_rounded,
                                  size: 18,
                                  color: widget.isDragging || _hovered
                                      ? colors.text
                                      : colors.textSubtle,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: widget.itemBuilder(
                            context,
                            widget.item,
                            widget.index,
                            widget.isDragging,
                          ),
                        ),
                        if (widget.showMoveButtons) ...[
                          const SizedBox(width: 8),
                          _MoveControlButton(
                            icon: Icons.keyboard_arrow_up_rounded,
                            tooltip: 'Move up',
                            enabled: widget.onMoveUp != null,
                            onTap: widget.onMoveUp,
                          ),
                          const SizedBox(width: 4),
                          _MoveControlButton(
                            icon: Icons.keyboard_arrow_down_rounded,
                            tooltip: 'Move down',
                            enabled: widget.onMoveDown != null,
                            onTap: widget.onMoveDown,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MoveControlButton extends StatelessWidget {
  const _MoveControlButton({
    required this.icon,
    required this.tooltip,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = ZylvaniTheme.of(context).colors;
    return AppTooltip(
      message: tooltip,
      child: ZylvaniInteractiveSurface(
        enabled: enabled,
        onTap: onTap,
        semanticLabel: tooltip,
        borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.sm),
        padding: const EdgeInsets.all(4),
        restingColor: Colors.transparent,
        hoverColor: colors.raised,
        restingBorderColor: colors.borderSubtle,
        hoverBorderColor: colors.border,
        child: Icon(
          icon,
          size: 16,
          color: enabled
              ? colors.textMuted
              : colors.textSubtle.withValues(alpha: 0.45),
        ),
      ),
    );
  }
}
