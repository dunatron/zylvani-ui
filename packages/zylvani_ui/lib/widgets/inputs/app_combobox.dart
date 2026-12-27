import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_theme_data.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../buttons/zylvani_interactive_surface.dart';
import '../../foundation/zylvani_reduce_motion.dart';
import '../overlays/app_tooltip.dart';

/// One selectable option in an [AppCombobox].
@immutable
class AppComboboxItem<T> {
  const AppComboboxItem({
    required this.value,
    required this.label,
    this.subtitle,
    this.leading,
    this.enabled = true,
    this.searchText,
  });

  final T value;
  final String label;
  final String? subtitle;
  final Widget? leading;
  final bool enabled;
  final String? searchText;

  String get _effectiveSearchText =>
      (searchText ?? '$label ${subtitle ?? ''}').toLowerCase();
}

/// Searchable single-select and multi-select Warm Obsidian combobox.
///
/// Features removable chips inside the trigger in [multiSelect] mode,
/// live filtering, custom [filterBuilder] and [itemBuilder], full
/// Arrow/Home/End/Enter/Escape keyboard navigation, and a
/// [FocusScope]-managed popover.
class AppCombobox<T> extends StatefulWidget {
  const AppCombobox({
    super.key,
    required this.items,
    this.value,
    this.onChanged,
    this.multiSelect = false,
    this.selectedValues = const [],
    this.onMultiChanged,
    this.label,
    this.placeholder = 'Select an option…',
    this.searchHint = 'Search…',
    this.emptyLabel = 'No matching results',
    this.hint,
    this.enabled = true,
    this.clearable = true,
    this.maxMenuHeight = 280,
    this.filterBuilder,
    this.itemBuilder,
    this.semanticsIdentifier,
  });

  final List<AppComboboxItem<T>> items;
  final T? value;
  final ValueChanged<T?>? onChanged;

  final bool multiSelect;
  final List<T> selectedValues;
  final ValueChanged<List<T>>? onMultiChanged;

  final String? label;
  final String placeholder;
  final String searchHint;
  final String emptyLabel;
  final String? hint;
  final bool enabled;
  final bool clearable;
  final double maxMenuHeight;

  final bool Function(AppComboboxItem<T> item, String query)? filterBuilder;
  final Widget Function(
    BuildContext context,
    AppComboboxItem<T> item,
    bool isSelected,
    bool isHighlighted,
  )?
  itemBuilder;

  final String? semanticsIdentifier;

  @override
  State<AppCombobox<T>> createState() => _AppComboboxState<T>();
}

class _AppComboboxState<T> extends State<AppCombobox<T>> {
  final LayerLink _layerLink = LayerLink();
  final OverlayPortalController _portalController = OverlayPortalController();
  final GlobalKey _triggerKey = GlobalKey();
  final FocusNode _triggerFocusNode = FocusNode(
    debugLabel: 'AppComboboxTrigger',
  );
  final FocusNode _searchFocusNode = FocusNode(debugLabel: 'AppComboboxSearch');
  final TextEditingController _searchController = TextEditingController();

  bool _isOpen = false;
  String _query = '';
  int _highlightedIndex = -1;
  double _triggerWidth = 260;

  @override
  void dispose() {
    _triggerFocusNode.dispose();
    _searchFocusNode.dispose();
    _searchController.dispose();
    super.dispose();
  }

  List<AppComboboxItem<T>> get _filteredItems {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return widget.items;
    return [
      for (final item in widget.items)
        if (widget.filterBuilder != null
            ? widget.filterBuilder!(item, q)
            : item._effectiveSearchText.contains(q))
          item,
    ];
  }

  bool _isSelected(T value) {
    if (widget.multiSelect) {
      return widget.selectedValues.contains(value);
    }
    return widget.value == value;
  }

  void _open() {
    if (!widget.enabled || _isOpen) return;
    final box = _triggerKey.currentContext?.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize) {
      _triggerWidth = box.size.width;
    }
    setState(() {
      _isOpen = true;
      _query = '';
      _searchController.clear();
      _highlightedIndex = _firstEnabledIndex(_filteredItems);
    });
    _portalController.show();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _isOpen) {
        _searchFocusNode.requestFocus();
      }
    });
  }

  void _close({bool returnFocus = true}) {
    if (!_isOpen) return;
    _portalController.hide();
    setState(() {
      _isOpen = false;
      _query = '';
      _searchController.clear();
      _highlightedIndex = -1;
    });
    if (returnFocus && mounted) {
      _triggerFocusNode.requestFocus();
    }
  }

  void _toggle() {
    if (_isOpen) {
      _close();
    } else {
      _open();
    }
  }

  int _firstEnabledIndex(List<AppComboboxItem<T>> list) {
    for (var i = 0; i < list.length; i++) {
      if (list[i].enabled) return i;
    }
    return -1;
  }

  int _lastEnabledIndex(List<AppComboboxItem<T>> list) {
    for (var i = list.length - 1; i >= 0; i--) {
      if (list[i].enabled) return i;
    }
    return -1;
  }

  void _moveHighlight(int delta) {
    final list = _filteredItems;
    if (list.isEmpty) {
      setState(() => _highlightedIndex = -1);
      return;
    }
    var idx = _highlightedIndex;
    for (var step = 0; step < list.length; step++) {
      idx = (idx + delta) % list.length;
      if (idx < 0) idx += list.length;
      if (list[idx].enabled) {
        setState(() => _highlightedIndex = idx);
        return;
      }
    }
  }

  void _selectItem(AppComboboxItem<T> item) {
    if (!item.enabled) return;
    if (widget.multiSelect) {
      final next = List<T>.from(widget.selectedValues);
      if (next.contains(item.value)) {
        next.remove(item.value);
      } else {
        next.add(item.value);
      }
      widget.onMultiChanged?.call(next);
    } else {
      widget.onChanged?.call(item.value);
      _close();
    }
  }

  void _removeChip(T value) {
    if (!widget.enabled || !widget.multiSelect) return;
    final next = List<T>.from(widget.selectedValues)..remove(value);
    widget.onMultiChanged?.call(next);
  }

  void _clearAll() {
    if (!widget.enabled) return;
    if (widget.multiSelect) {
      widget.onMultiChanged?.call(const []);
    } else {
      widget.onChanged?.call(null);
    }
  }

  KeyEventResult _handleOverlayKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape) {
      _close();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown) {
      _moveHighlight(1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      _moveHighlight(-1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.home) {
      setState(() => _highlightedIndex = _firstEnabledIndex(_filteredItems));
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.end) {
      setState(() => _highlightedIndex = _lastEnabledIndex(_filteredItems));
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter) {
      final list = _filteredItems;
      if (_highlightedIndex >= 0 && _highlightedIndex < list.length) {
        _selectItem(list[_highlightedIndex]);
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final reduceMotion = zylvaniReduceMotionOf(context);
    final duration = reduceMotion ? Duration.zero : ZylvaniPrimitiveMotion.fast;

    final selectedItems = widget.multiSelect
        ? [
            for (final v in widget.selectedValues)
              ...widget.items.where((i) => i.value == v),
          ]
        : [
            if (widget.value != null)
              ...widget.items.where((i) => i.value == widget.value),
          ];

    final hasSelection = selectedItems.isNotEmpty;
    final semanticValue = hasSelection
        ? selectedItems.map((e) => e.label).join(', ')
        : widget.placeholder;

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier,
      label: widget.label ?? widget.placeholder,
      value: semanticValue,
      enabled: widget.enabled,
      container: true,
      explicitChildNodes: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.label != null) ...[
            Text(
              widget.label!,
              style: type.label.copyWith(color: colors.textMuted),
            ),
            const SizedBox(height: 6),
          ],
          OverlayPortal(
            controller: _portalController,
            overlayChildBuilder: (overlayContext) =>
                _buildPopover(overlayContext, theme: theme, duration: duration),
            child: CompositedTransformTarget(
              link: _layerLink,
              child: KeyedSubtree(
                key: _triggerKey,
                child: ZylvaniInteractiveSurface(
                  focusNode: _triggerFocusNode,
                  enabled: widget.enabled,
                  onTap: _toggle,
                  borderRadius: BorderRadius.circular(
                    ZylvaniPrimitiveRadius.md,
                  ),
                  restingColor: colors.surface,
                  hoverColor: colors.raised,
                  pressedColor: colors.muted,
                  restingBorderColor: _isOpen
                      ? colors.borderStrong
                      : colors.border,
                  hoverBorderColor: colors.borderStrong,
                  pressScale: 1.0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  semanticLabel: widget.label ?? widget.placeholder,
                  semanticValue: semanticValue,
                  semanticsIdentifier: widget.semanticsIdentifier != null
                      ? '${widget.semanticsIdentifier}-trigger'
                      : null,
                  child: Row(
                    children: [
                      Expanded(
                        child: widget.multiSelect && hasSelection
                            ? Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  for (final item in selectedItems)
                                    _SelectedChip(
                                      label: item.label,
                                      enabled: widget.enabled,
                                      onRemove: () => _removeChip(item.value),
                                    ),
                                ],
                              )
                            : Text(
                                hasSelection
                                    ? selectedItems.first.label
                                    : widget.placeholder,
                                style: type.body.copyWith(
                                  color: hasSelection
                                      ? colors.text
                                      : colors.textSubtle,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                      ),
                      if (widget.clearable && hasSelection && widget.enabled)
                        Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: _ClearIconButton(
                            onTap: _clearAll,
                            tooltip: 'Clear selection',
                          ),
                        ),
                      const SizedBox(width: 4),
                      AnimatedRotation(
                        turns: _isOpen ? 0.5 : 0.0,
                        duration: duration,
                        curve: ZylvaniPrimitiveMotion.standardCurve,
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
          if (widget.hint != null) ...[
            const SizedBox(height: 6),
            Text(
              widget.hint!,
              style: type.caption.copyWith(color: colors.textSubtle),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPopover(
    BuildContext overlayContext, {
    required ZylvaniThemeData theme,
    required Duration duration,
  }) {
    final colors = theme.colors;
    final type = theme.typography;
    final filtered = _filteredItems;
    final screenWidth = MediaQuery.sizeOf(overlayContext).width;
    final menuWidth = _triggerWidth.clamp(220.0, screenWidth - 24.0);

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () => _close(returnFocus: false),
          ),
        ),
        CompositedTransformFollower(
          link: _layerLink,
          showWhenUnlinked: false,
          offset: const Offset(0, 6),
          targetAnchor: Alignment.bottomLeft,
          followerAnchor: Alignment.topLeft,
          child: FocusScope(
            autofocus: true,
            onKeyEvent: _handleOverlayKey,
            child: FocusTraversalGroup(
              child: Material(
                color: Colors.transparent,
                child: AnimatedContainer(
                  duration: duration,
                  curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                  width: menuWidth,
                  constraints: BoxConstraints(maxHeight: widget.maxMenuHeight),
                  decoration: BoxDecoration(
                    color: colors.raised,
                    borderRadius: BorderRadius.circular(
                      ZylvaniPrimitiveRadius.md,
                    ),
                    border: Border.all(color: colors.borderStrong),
                    boxShadow: theme.elevation.e2,
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                        child: KeyboardFocusRing(
                          radius: BorderRadius.circular(
                            ZylvaniPrimitiveRadius.sm,
                          ),
                          child: Container(
                            decoration: BoxDecoration(
                              color: colors.surface,
                              borderRadius: BorderRadius.circular(
                                ZylvaniPrimitiveRadius.sm,
                              ),
                              border: Border.all(color: colors.border),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 2,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.search_rounded,
                                  size: 16,
                                  color: colors.textSubtle,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextField(
                                    controller: _searchController,
                                    focusNode: _searchFocusNode,
                                    style: type.body.copyWith(
                                      color: colors.text,
                                    ),
                                    decoration: InputDecoration(
                                      isDense: true,
                                      hintText: widget.searchHint,
                                      hintStyle: type.body.copyWith(
                                        color: colors.textSubtle,
                                      ),
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            vertical: 8,
                                          ),
                                    ),
                                    onChanged: (val) {
                                      setState(() {
                                        _query = val;
                                        _highlightedIndex = _firstEnabledIndex(
                                          _filteredItems,
                                        );
                                      });
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Divider(height: 1, color: colors.borderSubtle),
                      Flexible(
                        child: filtered.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 20,
                                ),
                                child: Text(
                                  widget.emptyLabel,
                                  textAlign: TextAlign.center,
                                  style: type.caption.copyWith(
                                    color: colors.textSubtle,
                                  ),
                                ),
                              )
                            : ListView.builder(
                                shrinkWrap: true,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 4,
                                  horizontal: 4,
                                ),
                                itemCount: filtered.length,
                                itemBuilder: (context, index) {
                                  final item = filtered[index];
                                  final selected = _isSelected(item.value);
                                  final highlighted =
                                      index == _highlightedIndex;
                                  return _ComboboxOptionRow<T>(
                                    item: item,
                                    isSelected: selected,
                                    isHighlighted: highlighted,
                                    multiSelect: widget.multiSelect,
                                    customBuilder: widget.itemBuilder,
                                    onTap: () => _selectItem(item),
                                    onHover: (hovering) {
                                      if (hovering && item.enabled) {
                                        setState(
                                          () => _highlightedIndex = index,
                                        );
                                      }
                                    },
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ComboboxOptionRow<T> extends StatelessWidget {
  const _ComboboxOptionRow({
    required this.item,
    required this.isSelected,
    required this.isHighlighted,
    required this.multiSelect,
    required this.onTap,
    required this.onHover,
    this.customBuilder,
  });

  final AppComboboxItem<T> item;
  final bool isSelected;
  final bool isHighlighted;
  final bool multiSelect;
  final VoidCallback onTap;
  final ValueChanged<bool> onHover;
  final Widget Function(
    BuildContext context,
    AppComboboxItem<T> item,
    bool isSelected,
    bool isHighlighted,
  )?
  customBuilder;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;

    return ZylvaniInteractiveSurface(
      enabled: item.enabled,
      selected: isSelected,
      onTap: onTap,
      onHoverChanged: onHover,
      pressScale: 1.0,
      borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.sm),
      borderWidth: 0,
      restingColor: isHighlighted ? colors.muted : Colors.transparent,
      hoverColor: colors.muted,
      pressedColor: colors.muted,
      selectedColor: isHighlighted ? colors.muted : colors.hoverOverlay,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      semanticLabel: item.label,
      semanticToggled: multiSelect ? isSelected : null,
      child: customBuilder != null
          ? customBuilder!(context, item, isSelected, isHighlighted)
          : Row(
              children: [
                if (item.leading != null) ...[
                  item.leading!,
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item.label,
                        style: type.body.copyWith(
                          color: item.enabled ? colors.text : colors.textSubtle,
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                      if (item.subtitle != null)
                        Text(
                          item.subtitle!,
                          style: type.caption.copyWith(
                            color: colors.textSubtle,
                          ),
                        ),
                    ],
                  ),
                ),
                if (isSelected)
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: colors.accent,
                    ),
                  ),
              ],
            ),
    );
  }
}

class _SelectedChip extends StatelessWidget {
  const _SelectedChip({
    required this.label,
    required this.enabled,
    required this.onRemove,
  });

  final String label;
  final bool enabled;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;

    return Container(
      padding: const EdgeInsets.only(left: 10, right: 4, top: 3, bottom: 3),
      decoration: BoxDecoration(
        color: colors.muted,
        borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.pill),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              label,
              style: type.caption.copyWith(
                color: colors.text,
                fontWeight: FontWeight.w500,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (enabled) ...[
            const SizedBox(width: 4),
            ZylvaniInteractiveSurface(
              onTap: onRemove,
              borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.pill),
              borderWidth: 0,
              restingColor: Colors.transparent,
              hoverColor: colors.hoverOverlay,
              padding: const EdgeInsets.all(2),
              semanticLabel: 'Remove $label',
              child: Icon(
                Icons.close_rounded,
                size: 13,
                color: colors.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ClearIconButton extends StatelessWidget {
  const _ClearIconButton({required this.onTap, required this.tooltip});

  final VoidCallback onTap;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final colors = ZylvaniTheme.of(context).colors;
    return AppTooltip(
      message: tooltip,
      child: ZylvaniInteractiveSurface(
        onTap: onTap,
        borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.pill),
        borderWidth: 0,
        restingColor: Colors.transparent,
        hoverColor: colors.hoverOverlay,
        padding: const EdgeInsets.all(4),
        semanticLabel: tooltip,
        child: Icon(Icons.close_rounded, size: 15, color: colors.textMuted),
      ),
    );
  }
}
