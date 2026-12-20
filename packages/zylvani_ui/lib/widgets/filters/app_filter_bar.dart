import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/app_button.dart';
import '../buttons/app_button_variant.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// Represents an active removable filter pill rendered inside [AppFilterBar].
class AppFilterChipItem {
  const AppFilterChipItem({
    required this.id,
    required this.label,
    this.value,
    this.icon,
  });

  final String id;
  final String label;
  final String? value;
  final IconData? icon;
}

/// Composable Warm Obsidian filter toolbar combining an optional search input,
/// filter trigger controls, active removable filter pills + Clear all action,
/// and a trailing actions slot.
class AppFilterBar extends StatefulWidget {
  const AppFilterBar({
    super.key,
    this.searchQuery,
    this.onSearchChanged,
    this.searchPlaceholder = 'Filter items...',
    this.triggers = const [],
    this.activeFilters = const [],
    this.onRemoveFilter,
    this.onClearAll,
    this.trailing,
    this.semanticsIdentifier,
  });

  final String? searchQuery;
  final ValueChanged<String>? onSearchChanged;
  final String searchPlaceholder;
  final List<Widget> triggers;
  final List<AppFilterChipItem> activeFilters;
  final ValueChanged<AppFilterChipItem>? onRemoveFilter;
  final VoidCallback? onClearAll;
  final Widget? trailing;
  final String? semanticsIdentifier;

  @override
  State<AppFilterBar> createState() => _AppFilterBarState();
}

class _AppFilterBarState extends State<AppFilterBar> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.searchQuery ?? '');
  }

  @override
  void didUpdateWidget(covariant AppFilterBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.searchQuery != null &&
        widget.searchQuery != _searchController.text) {
      _searchController.text = widget.searchQuery!;
      _searchController.selection = TextSelection.collapsed(
        offset: _searchController.text.length,
      );
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final id = widget.semanticsIdentifier ?? 'app-filter-bar';

    return ZylvaniTestSemantics(
      identifier: id,
      label: 'Filter bar',
      container: true,
      explicitChildNodes: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (widget.onSearchChanged != null)
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: 180,
                        maxWidth: 260,
                      ),
                      child: SizedBox(
                        height: 36,
                        child: TextField(
                          controller: _searchController,
                          onChanged: widget.onSearchChanged,
                          style: theme.typography.caption.copyWith(
                            color: colors.text,
                          ),
                          decoration: InputDecoration(
                            hintText: widget.searchPlaceholder,
                            hintStyle: theme.typography.caption.copyWith(
                              color: colors.textSubtle,
                            ),
                            isDense: true,
                            filled: true,
                            fillColor: colors.surface,
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              size: 16,
                              color: colors.textSubtle,
                            ),
                            prefixIconConstraints: const BoxConstraints(
                              minWidth: 34,
                              minHeight: 34,
                            ),
                            suffixIcon: _searchController.text.isNotEmpty
                                ? IconButton(
                                    iconSize: 15,
                                    padding: EdgeInsets.zero,
                                    icon: Icon(
                                      Icons.close_rounded,
                                      color: colors.textSubtle,
                                    ),
                                    onPressed: () {
                                      _searchController.clear();
                                      widget.onSearchChanged?.call('');
                                      setState(() {});
                                    },
                                  )
                                : null,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                ZylvaniPrimitiveRadius.pill,
                              ),
                              borderSide: BorderSide(
                                color: colors.borderSubtle,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                ZylvaniPrimitiveRadius.pill,
                              ),
                              borderSide: BorderSide(
                                color: colors.borderSubtle,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                ZylvaniPrimitiveRadius.pill,
                              ),
                              borderSide: BorderSide(color: colors.accent),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ...widget.triggers,
                ],
              ),
              if (widget.trailing != null) widget.trailing!,
            ],
          ),
          if (widget.activeFilters.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final item in widget.activeFilters)
                  _RemovableFilterPill(
                    item: item,
                    semanticsIdentifier: '$id-chip-${item.id}',
                    onRemove: widget.onRemoveFilter == null
                        ? null
                        : () => widget.onRemoveFilter!(item),
                  ),
                if (widget.onClearAll != null)
                  AppButton(
                    label: 'Clear all',
                    variant: AppButtonVariant.ghost,
                    size: AppButtonSize.sm,
                    semanticsIdentifier: '$id-clear-all',
                    onPressed: widget.onClearAll,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _RemovableFilterPill extends StatefulWidget {
  const _RemovableFilterPill({
    required this.item,
    this.onRemove,
    this.semanticsIdentifier,
  });

  final AppFilterChipItem item;
  final VoidCallback? onRemove;
  final String? semanticsIdentifier;

  @override
  State<_RemovableFilterPill> createState() => _RemovableFilterPillState();
}

class _RemovableFilterPillState extends State<_RemovableFilterPill> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final duration = zylvaniReduceMotionOf(context)
        ? Duration.zero
        : ZylvaniPrimitiveMotion.fast;
    final radius = BorderRadius.circular(ZylvaniPrimitiveRadius.pill);

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier,
      label: widget.item.value != null
          ? 'Remove filter ${widget.item.label}: ${widget.item.value}'
          : 'Remove filter ${widget.item.label}',
      button: widget.onRemove != null,
      child: FocusableActionDetector(
        mouseCursor: widget.onRemove != null
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onShowHoverHighlight: (v) => setState(() => _hovered = v),
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        actions: <Type, Action<Intent>>{
          if (widget.onRemove != null)
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) {
                widget.onRemove?.call();
                return null;
              },
            ),
        },
        child: KeyboardFocusRing(
          radius: radius,
          focused: _focused,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onRemove,
            child: AnimatedContainer(
              duration: duration,
              curve: ZylvaniPrimitiveMotion.emphasizedCurve,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: _hovered ? colors.hoverOverlay : colors.raised,
                borderRadius: radius,
                border: Border.all(
                  color: _hovered ? colors.border : colors.borderSubtle,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.item.icon != null) ...[
                    Icon(widget.item.icon, size: 13, color: colors.textMuted),
                    const SizedBox(width: 5),
                  ],
                  Flexible(
                    child: Text(
                      widget.item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.caption.copyWith(
                        color: colors.textSubtle,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  if (widget.item.value != null) ...[
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        widget.item.value!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.caption.copyWith(
                          color: colors.text,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                  if (widget.onRemove != null) ...[
                    const SizedBox(width: 5),
                    Icon(
                      Icons.close_rounded,
                      size: 13,
                      color: _hovered ? colors.text : colors.textSubtle,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
