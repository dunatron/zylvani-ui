import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../theme/tokens/breakpoints.dart';

/// Responsive adaptive sliver grid built on [SliverGrid.builder].
///
/// Automatically adapts column count across Zylvani breakpoints:
/// - < 720px: 1 column (optionally rendered via [compactItemBuilder])
/// - 720..1023px: [mediumColumns] (default 2)
/// - 1024..1439px: [expandedColumns] (default 3)
/// - >= 1440px: [largeColumns] (default 4)
class ZylvaniSliverCardGrid<T> extends StatelessWidget {
  const ZylvaniSliverCardGrid({
    super.key,
    required this.items,
    required this.itemBuilder,
    this.compactItemBuilder,
    this.mediumColumns = 2,
    this.expandedColumns = 3,
    this.largeColumns = 4,
    this.minTileWidth,
    this.mainAxisExtent,
    this.childAspectRatio = 1.45,
    this.mainAxisSpacing,
    this.crossAxisSpacing,
    this.emptySliver,
    this.addAutomaticKeepAlives = false,
    this.itemSemanticsIdentifierBuilder,
  });

  final List<T> items;
  final Widget Function(BuildContext context, T item, int index) itemBuilder;

  /// Optional list-row builder used on compact widths (< 720px).
  final Widget Function(BuildContext context, T item, int index)?
  compactItemBuilder;

  final int mediumColumns;
  final int expandedColumns;
  final int largeColumns;

  /// When set, computes columns from available width / [minTileWidth]
  /// (clamped to 1..[largeColumns]) instead of fixed breakpoint stops.
  final double? minTileWidth;

  /// Explicit tile height. Takes precedence over [childAspectRatio].
  final double? mainAxisExtent;

  final double childAspectRatio;
  final double? mainAxisSpacing;
  final double? crossAxisSpacing;

  /// Optional sliver rendered when [items] is empty.
  final Widget? emptySliver;

  final bool addAutomaticKeepAlives;

  /// Optional per-card automation locator builder.
  final String Function(T item, int index)? itemSemanticsIdentifierBuilder;

  int _columnsForWidth(double width) {
    if (width < ZylvaniBreakpoints.compactMax) return 1;
    if (minTileWidth != null && minTileWidth! > 0) {
      return math.max(
        1,
        math.min(largeColumns, (width / minTileWidth!).floor()),
      );
    }
    if (width < ZylvaniBreakpoints.splitMin) return mediumColumns;
    if (width < ZylvaniBreakpoints.largeMin) return expandedColumns;
    return largeColumns;
  }

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return emptySliver ?? const SliverToBoxAdapter(child: SizedBox.shrink());
    }

    final theme = ZylvaniTheme.of(context);
    final gap = theme.sliver.itemGap;
    final rowGap = mainAxisSpacing ?? gap;
    final colGap = crossAxisSpacing ?? gap;

    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.crossAxisExtent;
        final cols = _columnsForWidth(width);

        if (cols == 1 && compactItemBuilder != null) {
          return SliverList.separated(
            itemCount: items.length,
            addAutomaticKeepAlives: addAutomaticKeepAlives,
            itemBuilder: (context, index) {
              final child = compactItemBuilder!(context, items[index], index);
              final id = itemSemanticsIdentifierBuilder?.call(
                items[index],
                index,
              );
              if (id == null) return child;
              return ZylvaniTestSemantics(
                identifier: id,
                container: true,
                explicitChildNodes: true,
                child: child,
              );
            },
            separatorBuilder: (context, index) => SizedBox(height: rowGap),
          );
        }

        return SliverGrid.builder(
          itemCount: items.length,
          addAutomaticKeepAlives: addAutomaticKeepAlives,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            mainAxisSpacing: rowGap,
            crossAxisSpacing: colGap,
            mainAxisExtent: mainAxisExtent,
            childAspectRatio: mainAxisExtent == null ? childAspectRatio : 1.0,
          ),
          itemBuilder: (context, index) {
            final child = itemBuilder(context, items[index], index);
            final id = itemSemanticsIdentifierBuilder?.call(
              items[index],
              index,
            );
            if (id == null) return child;
            return ZylvaniTestSemantics(
              identifier: id,
              container: true,
              explicitChildNodes: true,
              child: child,
            );
          },
        );
      },
    );
  }
}
