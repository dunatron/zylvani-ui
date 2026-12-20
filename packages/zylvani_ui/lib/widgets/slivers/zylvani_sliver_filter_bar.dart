import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../theme/tokens/breakpoints.dart';
import '../../theme/zylvani_tokens.dart';

/// Pinned search, filter, sort, and chip bar sliver.
///
/// Uses [PinnedHeaderSliver] with a stable widget subtree so text fields
/// preserve focus and selection state across rebuilds and scroll thresholds.
class ZylvaniSliverFilterBar extends StatelessWidget {
  const ZylvaniSliverFilterBar({
    super.key,
    this.searchController,
    this.searchFocusNode,
    this.onSearchChanged,
    this.searchHint = 'Search…',
    this.showSearch = true,
    this.filters = const [],
    this.trailing = const [],
    this.child,
    this.pinned = true,
    this.showBorderOnScroll = true,
    this.alwaysShowBorder = true,
    this.maxWidth = 1280,
    this.backgroundColor,
    this.searchWidth = 260,
    this.semanticsIdentifier,
    this.searchSemanticsIdentifier,
  });

  final TextEditingController? searchController;
  final FocusNode? searchFocusNode;
  final ValueChanged<String>? onSearchChanged;
  final String searchHint;
  final bool showSearch;

  /// Filter chips or dropdowns placed beside the search input.
  final List<Widget> filters;

  /// Right-aligned controls (sort picker, view toggle, item count).
  final List<Widget> trailing;

  /// Optional custom body replacing the default search + filters + trailing row.
  final Widget? child;

  final bool pinned;
  final bool showBorderOnScroll;
  final bool alwaysShowBorder;
  final double? maxWidth;
  final Color? backgroundColor;
  final double searchWidth;

  /// Stable automation locator for the filter bar container.
  final String? semanticsIdentifier;

  /// Stable automation locator for the built-in search field.
  final String? searchSemanticsIdentifier;

  static const borderKey = ValueKey('zylvani-sliver-filter-bar-border');
  static const searchFieldKey = ValueKey('zylvani-sliver-filter-search');

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final sliverTheme = theme.sliver;
    final colors = theme.colors;
    final radii = theme.radii;
    final type = theme.typography;
    final bg = backgroundColor ?? sliverTheme.pinnedBarBackground;
    final duration = context.zylvaniDuration(theme.motion.base);

    final hasSearch =
        showSearch && (onSearchChanged != null || searchController != null);

    // Build the search field once outside conditional wrappers so its Element
    // identity stays stable across scroll offsets.
    final Widget? searchField = hasSearch
        ? SizedBox(
            width: searchWidth,
            height: theme.input.height.clamp(32.0, 44.0),
            child: Semantics(
              identifier:
                  searchSemanticsIdentifier ??
                  (semanticsIdentifier != null
                      ? '$semanticsIdentifier-search'
                      : null),
              label: searchHint,
              child: TextField(
                key: searchFieldKey,
                controller: searchController,
                focusNode: searchFocusNode,
                onChanged: onSearchChanged,
                style: type.body.copyWith(color: colors.text),
                decoration: InputDecoration(
                  hintText: searchHint,
                  hintStyle: type.body.copyWith(color: colors.textSubtle),
                  prefixIcon: Icon(
                    AppIcons.search,
                    size: 16,
                    color: colors.textMuted,
                  ),
                  prefixIconConstraints: const BoxConstraints(
                    minWidth: 34,
                    minHeight: 34,
                  ),
                  isDense: true,
                  filled: true,
                  fillColor: colors.bg,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(radii.sm),
                    borderSide: BorderSide(color: colors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(radii.sm),
                    borderSide: BorderSide(color: colors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(radii.sm),
                    borderSide: BorderSide(color: colors.focusRing, width: 1.5),
                  ),
                ),
              ),
            ),
          )
        : null;

    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.crossAxisExtent;
        final compact = width < ZylvaniBreakpoints.compactMax;
        final baseGutter = compact ? 16.0 : theme.config.gutterScale.value;
        double padX = baseGutter;
        if (maxWidth != null && width > maxWidth! + baseGutter * 2) {
          padX = math.max(baseGutter, (width - maxWidth!) / 2);
        }

        final scrolled = constraints.scrollOffset > 0;
        final showBorder = alwaysShowBorder || (showBorderOnScroll && scrolled);

        final body =
            child ??
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [?searchField, ...filters],
                  ),
                ),
                if (trailing.isNotEmpty) ...[
                  const SizedBox(width: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: trailing,
                  ),
                ],
              ],
            );

        final bar = ZylvaniTestSemantics(
          identifier: semanticsIdentifier,
          container: semanticsIdentifier != null,
          explicitChildNodes: true,
          child: Material(
            color: bg,
            clipBehavior: Clip.none,
            child: AnimatedContainer(
              key: borderKey,
              duration: duration,
              curve: context.tMotion.enter,
              decoration: BoxDecoration(
                color: bg,
                border: Border(
                  bottom: BorderSide(
                    color: showBorder
                        ? sliverTheme.borderColor
                        : Colors.transparent,
                  ),
                ),
                boxShadow: (pinned && scrolled && showBorder)
                    ? theme.elevation.e1
                    : const [],
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: sliverTheme.pinnedBarHeight,
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: padX, vertical: 8),
                  child: body,
                ),
              ),
            ),
          ),
        );

        if (pinned) {
          return PinnedHeaderSliver(child: bar);
        }
        return SliverToBoxAdapter(child: bar);
      },
    );
  }
}
