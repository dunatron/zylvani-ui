import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import 'zylvani_sliver_state.dart';

/// Lazy virtualized sliver list with density-driven spacing, optional
/// dividers, built-in loading/error/empty states, and pagination trigger.
class ZylvaniSliverList<T> extends StatelessWidget {
  const ZylvaniSliverList({
    super.key,
    required this.items,
    required this.itemBuilder,
    this.itemExtent,
    this.spacing,
    this.showDividers = false,
    this.dividerColor,
    this.loading = false,
    this.loadingLabel,
    this.loadingBuilder,
    this.error,
    this.errorTitle = 'Something went wrong',
    this.errorBody,
    this.onRetry,
    this.errorBuilder,
    this.emptyTitle = 'Nothing here yet',
    this.emptyBody =
        'Items will appear here once created or matched by filters.',
    this.emptyBuilder,
    this.hasMore = false,
    this.isLoadingMore = false,
    this.onLoadMore,
    this.loadMoreThreshold = 3,
    this.addAutomaticKeepAlives = false,
    this.semanticsIdentifier,
    this.itemSemanticsIdentifierBuilder,
  });

  final List<T> items;
  final Widget Function(BuildContext context, T item, int index) itemBuilder;

  /// Fixed item extent when rows have uniform height (ignored when
  /// [showDividers] is true or [spacing] > 0).
  final double? itemExtent;

  /// Gap between items. Defaults to [ZylvaniSliverTheme.itemGap] when
  /// [showDividers] is false, or 0 when [showDividers] is true.
  final double? spacing;

  final bool showDividers;
  final Color? dividerColor;

  final bool loading;
  final String? loadingLabel;
  final WidgetBuilder? loadingBuilder;

  final Object? error;
  final String errorTitle;
  final String? errorBody;
  final VoidCallback? onRetry;
  final Widget Function(BuildContext context, Object error)? errorBuilder;

  final String emptyTitle;
  final String emptyBody;
  final WidgetBuilder? emptyBuilder;

  /// Pagination support: when true and [onLoadMore] is provided, fires
  /// [onLoadMore] as the user scrolls within [loadMoreThreshold] items of the
  /// end of the list.
  final bool hasMore;
  final bool isLoadingMore;
  final VoidCallback? onLoadMore;
  final int loadMoreThreshold;

  final bool addAutomaticKeepAlives;

  /// Stable automation locator prefix for list states.
  final String? semanticsIdentifier;

  /// Optional per-item automation locator builder.
  final String Function(T item, int index)? itemSemanticsIdentifierBuilder;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);

    if (loading && items.isEmpty) {
      if (loadingBuilder != null) {
        return ZylvaniSliverState.custom(child: loadingBuilder!(context));
      }
      return ZylvaniSliverState.loading(
        label: loadingLabel,
        semanticsIdentifier: semanticsIdentifier != null
            ? '$semanticsIdentifier-loading'
            : null,
      );
    }

    if (error != null && items.isEmpty) {
      if (errorBuilder != null) {
        return ZylvaniSliverState.custom(child: errorBuilder!(context, error!));
      }
      return ZylvaniSliverState.error(
        title: errorTitle,
        body: errorBody ?? error.toString(),
        onRetry: onRetry,
        semanticsIdentifier: semanticsIdentifier != null
            ? '$semanticsIdentifier-error'
            : null,
      );
    }

    if (items.isEmpty) {
      if (emptyBuilder != null) {
        return ZylvaniSliverState.custom(child: emptyBuilder!(context));
      }
      return ZylvaniSliverState.empty(
        title: emptyTitle,
        body: emptyBody,
        semanticsIdentifier: semanticsIdentifier != null
            ? '$semanticsIdentifier-empty'
            : null,
      );
    }

    final effectiveSpacing =
        spacing ?? (showDividers ? 0.0 : theme.sliver.itemGap);
    final divColor = dividerColor ?? theme.colors.border;

    Widget buildItem(BuildContext context, int index) {
      if (hasMore &&
          !isLoadingMore &&
          onLoadMore != null &&
          index >= items.length - loadMoreThreshold) {
        WidgetsBinding.instance.addPostFrameCallback((_) => onLoadMore?.call());
      }
      final itemWidget = itemBuilder(context, items[index], index);
      final itemId = itemSemanticsIdentifierBuilder?.call(items[index], index);
      if (itemId == null) return itemWidget;
      return ZylvaniTestSemantics(
        identifier: itemId,
        container: true,
        explicitChildNodes: true,
        child: itemWidget,
      );
    }

    final Widget listSliver;
    if (itemExtent != null && !showDividers && effectiveSpacing == 0) {
      listSliver = SliverFixedExtentList.builder(
        itemExtent: itemExtent!,
        itemCount: items.length,
        addAutomaticKeepAlives: addAutomaticKeepAlives,
        itemBuilder: buildItem,
      );
    } else if (showDividers || effectiveSpacing > 0) {
      listSliver = SliverList.separated(
        itemCount: items.length,
        addAutomaticKeepAlives: addAutomaticKeepAlives,
        itemBuilder: buildItem,
        separatorBuilder: (context, index) => showDividers
            ? Divider(height: 1, thickness: 1, color: divColor)
            : SizedBox(height: effectiveSpacing),
      );
    } else {
      listSliver = SliverList.builder(
        itemCount: items.length,
        addAutomaticKeepAlives: addAutomaticKeepAlives,
        itemBuilder: buildItem,
      );
    }

    if (!isLoadingMore) return listSliver;

    return SliverMainAxisGroup(
      slivers: [
        listSliver,
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: theme.colors.accent,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
