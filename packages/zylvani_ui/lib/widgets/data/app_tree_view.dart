import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// A hierarchical node rendered by [AppTreeView].
class AppTreeNode<T> {
  const AppTreeNode({
    required this.id,
    required this.label,
    this.data,
    this.icon,
    this.badge,
    this.badgeColor,
    this.children = const [],
  });

  final String id;
  final String label;
  final T? data;
  final IconData? icon;
  final String? badge;
  final Color? badgeColor;
  final List<AppTreeNode<T>> children;

  bool get hasChildren => children.isNotEmpty;
}

class _FlatTreeEntry<T> {
  const _FlatTreeEntry({
    required this.node,
    required this.depth,
    required this.isExpanded,
  });

  final AppTreeNode<T> node;
  final int depth;
  final bool isExpanded;
}

/// Hierarchical collapsible workspace/file/spec tree with 180ms smooth
/// expand/collapse, subtle indent guide hairlines, pill-rounded hover & active
/// selection rows, keyboard arrow navigation, and :focus-visible rings.
class AppTreeView<T> extends StatefulWidget {
  const AppTreeView({
    super.key,
    required this.nodes,
    this.selectedId,
    this.initialExpandedIds = const {},
    this.onSelected,
    this.onToggleExpand,
    this.indentWidth = 18.0,
    this.semanticsIdentifier,
  });

  final List<AppTreeNode<T>> nodes;
  final String? selectedId;
  final Set<String> initialExpandedIds;
  final ValueChanged<AppTreeNode<T>>? onSelected;
  final void Function(AppTreeNode<T> node, bool expanded)? onToggleExpand;
  final double indentWidth;
  final String? semanticsIdentifier;

  @override
  State<AppTreeView<T>> createState() => _AppTreeViewState<T>();
}

class _AppTreeViewState<T> extends State<AppTreeView<T>> {
  late Set<String> _expandedIds;
  String? _hoveredId;
  String? _focusedId;
  final FocusNode _treeFocus = FocusNode();
  bool _treeHasFocus = false;

  @override
  void initState() {
    super.initState();
    _expandedIds = Set<String>.from(widget.initialExpandedIds);
  }

  @override
  void dispose() {
    _treeFocus.dispose();
    super.dispose();
  }

  void _toggleNode(AppTreeNode<T> node) {
    if (!node.hasChildren) return;
    final willExpand = !_expandedIds.contains(node.id);
    setState(() {
      if (willExpand) {
        _expandedIds.add(node.id);
      } else {
        _expandedIds.remove(node.id);
      }
    });
    widget.onToggleExpand?.call(node, willExpand);
  }

  List<_FlatTreeEntry<T>> _flattenVisible() {
    final result = <_FlatTreeEntry<T>>[];
    void walk(List<AppTreeNode<T>> list, int depth) {
      for (final node in list) {
        final expanded = _expandedIds.contains(node.id);
        result.add(
          _FlatTreeEntry<T>(node: node, depth: depth, isExpanded: expanded),
        );
        if (node.hasChildren && expanded) {
          walk(node.children, depth + 1);
        }
      }
    }

    walk(widget.nodes, 0);
    return result;
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final flat = _flattenVisible();
    if (flat.isEmpty) return KeyEventResult.ignored;

    final currentId = _focusedId ?? widget.selectedId ?? flat.first.node.id;
    var index = flat.indexWhere((e) => e.node.id == currentId);
    if (index < 0) index = 0;
    final current = flat[index];

    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      final nextIdx = (index + 1).clamp(0, flat.length - 1);
      setState(() => _focusedId = flat[nextIdx].node.id);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      final prevIdx = (index - 1).clamp(0, flat.length - 1);
      setState(() => _focusedId = flat[prevIdx].node.id);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.home) {
      setState(() => _focusedId = flat.first.node.id);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.end) {
      setState(() => _focusedId = flat.last.node.id);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      if (current.node.hasChildren && !current.isExpanded) {
        _toggleNode(current.node);
        return KeyEventResult.handled;
      }
      if (current.node.hasChildren && index + 1 < flat.length) {
        setState(() => _focusedId = flat[index + 1].node.id);
        return KeyEventResult.handled;
      }
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      if (current.node.hasChildren && current.isExpanded) {
        _toggleNode(current.node);
        return KeyEventResult.handled;
      }
    }
    if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.space) {
      widget.onSelected?.call(current.node);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Widget _buildBranch(
    BuildContext context,
    AppTreeNode<T> node,
    int depth,
    Duration duration,
  ) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final expanded = _expandedIds.contains(node.id);
    final selected = widget.selectedId == node.id;
    final hovered = _hoveredId == node.id;
    final focused = _treeHasFocus && _focusedId == node.id;
    final baseId = widget.semanticsIdentifier ?? 'app-tree-view';

    final rowBg = selected
        ? colors.raised
        : (hovered ? colors.hoverOverlay : Colors.transparent);

    final row = Semantics(
      expanded: node.hasChildren ? expanded : null,
      child: ZylvaniTestSemantics(
        identifier: '$baseId-node-${node.id}',
        label: node.label,
        selected: selected,
        button: true,
        child: KeyboardFocusRing(
          radius: BorderRadius.circular(ZylvaniPrimitiveRadius.md),
          focused: focused,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            onEnter: (_) => setState(() => _hoveredId = node.id),
            onExit: (_) {
              if (_hoveredId == node.id) {
                setState(() => _hoveredId = null);
              }
            },
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                setState(() => _focusedId = node.id);
                if (node.hasChildren) {
                  _toggleNode(node);
                }
                widget.onSelected?.call(node);
              },
              child: AnimatedContainer(
                duration: duration,
                curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                height: 32,
                padding: EdgeInsets.only(
                  left: 6.0 + depth * widget.indentWidth,
                  right: 10,
                ),
                decoration: BoxDecoration(
                  color: rowBg,
                  borderRadius: BorderRadius.circular(
                    ZylvaniPrimitiveRadius.md,
                  ),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: node.hasChildren
                          ? GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => _toggleNode(node),
                              child: AnimatedRotation(
                                turns: expanded ? 0.25 : 0.0,
                                duration: duration,
                                curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                                child: Icon(
                                  Icons.chevron_right_rounded,
                                  size: 16,
                                  color: selected
                                      ? colors.text
                                      : colors.textSubtle,
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                    const SizedBox(width: 4),
                    if (node.icon != null) ...[
                      Icon(
                        node.icon,
                        size: 15,
                        color: selected ? colors.accent : colors.textMuted,
                      ),
                      const SizedBox(width: 7),
                    ],
                    Expanded(
                      child: Text(
                        node.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.caption.copyWith(
                          color: selected ? colors.text : colors.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    if (node.badge != null) ...[
                      const SizedBox(width: 6),
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: (node.badgeColor ?? colors.borderSubtle)
                                .withValues(
                                  alpha: node.badgeColor != null ? 0.16 : 0.65,
                                ),
                            borderRadius: BorderRadius.circular(
                              ZylvaniPrimitiveRadius.pill,
                            ),
                          ),
                          child: Text(
                            node.badge!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.typography.caption.copyWith(
                              color: node.badgeColor ?? colors.textSubtle,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w500,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (!node.hasChildren) return row;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        row,
        AnimatedSize(
          duration: duration,
          curve: ZylvaniPrimitiveMotion.emphasizedCurve,
          alignment: Alignment.topCenter,
          child: expanded
              ? Stack(
                  children: [
                    // Subtle vertical indent guide hairline
                    Positioned(
                      left: 14.0 + depth * widget.indentWidth,
                      top: 2,
                      bottom: 4,
                      child: SizedBox(
                        width: 1,
                        child: ColoredBox(color: colors.borderSubtle),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final child in node.children)
                          _buildBranch(context, child, depth + 1, duration),
                      ],
                    ),
                  ],
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final duration = zylvaniReduceMotionOf(context)
        ? Duration.zero
        : ZylvaniPrimitiveMotion.fast;

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-tree-view',
      label: 'Tree view',
      container: true,
      explicitChildNodes: true,
      child: Focus(
        focusNode: _treeFocus,
        onFocusChange: (v) => setState(() => _treeHasFocus = v),
        onKeyEvent: _handleKeyEvent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final node in widget.nodes)
              _buildBranch(context, node, 0, duration),
          ],
        ),
      ),
    );
  }
}
