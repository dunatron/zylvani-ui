import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// Item definition for [AppAccordion].
class AppAccordionItem {
  const AppAccordionItem({
    required this.title,
    required this.body,
    this.subtitle,
    this.leading,
    this.initiallyExpanded = false,
    this.semanticsIdentifier,
  });

  final String title;
  final Widget body;
  final String? subtitle;
  final Widget? leading;
  final bool initiallyExpanded;
  final String? semanticsIdentifier;
}

/// Borderless bento expandable panels with smooth `220ms`
/// [ZylvaniPrimitiveMotion.emphasizedCurve] `AnimatedSize`, rotating chevron,
/// `180ms` hover header fill, and true `:focus-visible` ring.
class AppAccordion extends StatefulWidget {
  const AppAccordion({
    super.key,
    required this.items,
    this.allowMultiple = true,
    this.semanticsIdentifier,
  });

  final List<AppAccordionItem> items;
  final bool allowMultiple;
  final String? semanticsIdentifier;

  @override
  State<AppAccordion> createState() => _AppAccordionState();
}

class _AppAccordionState extends State<AppAccordion> {
  late Set<int> _expanded;
  final List<FocusNode> _headerNodes = <FocusNode>[];

  @override
  void initState() {
    super.initState();
    _expanded = {
      for (var i = 0; i < widget.items.length; i++)
        if (widget.items[i].initiallyExpanded) i,
    };
    _syncHeaderNodes();
  }

  @override
  void didUpdateWidget(covariant AppAccordion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items.length != widget.items.length) {
      _syncHeaderNodes();
    }
  }

  void _syncHeaderNodes() {
    while (_headerNodes.length < widget.items.length) {
      _headerNodes.add(FocusNode());
    }
    while (_headerNodes.length > widget.items.length) {
      _headerNodes.removeLast().dispose();
    }
  }

  @override
  void dispose() {
    for (final n in _headerNodes) {
      n.dispose();
    }
    super.dispose();
  }

  void _focusHeader(int index) {
    if (_headerNodes.isEmpty) return;
    final target =
        (index % _headerNodes.length + _headerNodes.length) %
        _headerNodes.length;
    _headerNodes[target].requestFocus();
  }

  void _toggle(int index) {
    setState(() {
      if (_expanded.contains(index)) {
        _expanded.remove(index);
      } else {
        if (!widget.allowMultiple) _expanded.clear();
        _expanded.add(index);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier,
      label: 'Accordion',
      container: true,
      explicitChildNodes: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < widget.items.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            _AccordionPanel(
              item: widget.items[i],
              focusNode: _headerNodes[i],
              expanded: _expanded.contains(i),
              onToggle: () => _toggle(i),
              onMoveHeader: (delta) => _focusHeader(i + delta),
              onFocusFirst: () => _focusHeader(0),
              onFocusLast: () => _focusHeader(widget.items.length - 1),
              semanticsIdentifier:
                  widget.items[i].semanticsIdentifier ??
                  (widget.semanticsIdentifier != null
                      ? '${widget.semanticsIdentifier}-$i'
                      : null),
            ),
          ],
        ],
      ),
    );
  }
}

class _AccordionPanel extends StatefulWidget {
  const _AccordionPanel({
    required this.item,
    required this.focusNode,
    required this.expanded,
    required this.onToggle,
    required this.onMoveHeader,
    required this.onFocusFirst,
    required this.onFocusLast,
    this.semanticsIdentifier,
  });

  final AppAccordionItem item;
  final FocusNode focusNode;
  final bool expanded;
  final VoidCallback onToggle;
  final ValueChanged<int> onMoveHeader;
  final VoidCallback onFocusFirst;
  final VoidCallback onFocusLast;
  final String? semanticsIdentifier;

  @override
  State<_AccordionPanel> createState() => _AccordionPanelState();
}

class _AccordionPanelState extends State<_AccordionPanel> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final isDark = theme.brightness == Brightness.dark;
    final reducedMotion = zylvaniReduceMotionOf(context);
    final stateDuration = reducedMotion
        ? Duration.zero
        : ZylvaniPrimitiveMotion.fast;
    final sizeDuration = reducedMotion
        ? Duration.zero
        : ZylvaniPrimitiveMotion.normal;

    final headerHover = colors.text.withValues(alpha: isDark ? 0.05 : 0.04);

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(theme.radii.md),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            expanded: widget.expanded,
            header: true,
            child: ZylvaniTestSemantics(
              identifier: widget.semanticsIdentifier,
              label: widget.item.title,
              button: true,
              selected: widget.expanded,
              child: KeyboardFocusRing(
                radius: BorderRadius.circular(theme.radii.md),
                child: Focus(
                  focusNode: widget.focusNode,
                  onKeyEvent: (_, event) {
                    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
                      return KeyEventResult.ignored;
                    }
                    final key = event.logicalKey;
                    if (key == LogicalKeyboardKey.enter ||
                        key == LogicalKeyboardKey.space) {
                      widget.onToggle();
                      return KeyEventResult.handled;
                    }
                    if (key == LogicalKeyboardKey.arrowDown) {
                      widget.onMoveHeader(1);
                      return KeyEventResult.handled;
                    }
                    if (key == LogicalKeyboardKey.arrowUp) {
                      widget.onMoveHeader(-1);
                      return KeyEventResult.handled;
                    }
                    if (key == LogicalKeyboardKey.home) {
                      widget.onFocusFirst();
                      return KeyEventResult.handled;
                    }
                    if (key == LogicalKeyboardKey.end) {
                      widget.onFocusLast();
                      return KeyEventResult.handled;
                    }
                    return KeyEventResult.ignored;
                  },
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    onEnter: (_) => setState(() => _hovered = true),
                    onExit: (_) => setState(() => _hovered = false),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: widget.onToggle,
                      child: AnimatedContainer(
                        duration: stateDuration,
                        curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                        color: _hovered ? headerHover : Colors.transparent,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            if (widget.item.leading != null) ...[
                              widget.item.leading!,
                              const SizedBox(width: 10),
                            ],
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    widget.item.title,
                                    style: type.label.copyWith(
                                      color: colors.text,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  if (widget.item.subtitle != null)
                                    Text(
                                      widget.item.subtitle!,
                                      style: type.caption.copyWith(
                                        color: colors.textMuted,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            AnimatedRotation(
                              turns: widget.expanded ? 0.5 : 0.0,
                              duration: sizeDuration,
                              curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                              child: Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 18,
                                color: colors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: sizeDuration,
            curve: ZylvaniPrimitiveMotion.emphasizedCurve,
            alignment: Alignment.topCenter,
            child: widget.expanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                    child: widget.item.body,
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}
