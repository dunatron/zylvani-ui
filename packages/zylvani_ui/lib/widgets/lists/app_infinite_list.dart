import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../dataviz/app_chart_state.dart';
import 'list_window_end.dart';

/// Builder-based virtualized list with a fixed viewport height.
///
/// Loading, empty, and error fill the same viewport. Scrolling near the end
/// calls [onLoadMore] while [hasMore] is true. When the window is complete,
/// the list ends with [ListWindowEnd].
class AppInfiniteList extends StatefulWidget {
  const AppInfiniteList({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.height = 320,
    this.itemExtent,
    this.hasMore = false,
    this.isLoadingMore = false,
    this.onLoadMore,
    this.loadMoreExtent = 240,
    this.loading = false,
    this.error,
    this.onRetry,
    this.emptyTitle,
    this.emptyBody,
    this.endLabel,
    this.semanticsIdentifier,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final double height;
  final double? itemExtent;
  final bool hasMore;
  final bool isLoadingMore;
  final VoidCallback? onLoadMore;
  final double loadMoreExtent;
  final bool loading;
  final String? error;
  final VoidCallback? onRetry;
  final String? emptyTitle;
  final String? emptyBody;
  final String? endLabel;
  final String? semanticsIdentifier;

  @override
  State<AppInfiniteList> createState() => _AppInfiniteListState();
}

class _AppInfiniteListState extends State<AppInfiniteList> {
  bool _loadRequested = false;

  @override
  void didUpdateWidget(covariant AppInfiniteList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.itemCount != oldWidget.itemCount ||
        widget.isLoadingMore != oldWidget.isLoadingMore ||
        widget.hasMore != oldWidget.hasMore) {
      _loadRequested = false;
    }
  }

  bool _onScroll(ScrollNotification notification) {
    if (!widget.hasMore ||
        widget.isLoadingMore ||
        widget.onLoadMore == null ||
        _loadRequested) {
      return false;
    }
    final metrics = notification.metrics;
    if (metrics.pixels >= metrics.maxScrollExtent - widget.loadMoreExtent) {
      _loadRequested = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onLoadMore?.call();
      });
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final placeholder = AppChartStateView.maybe(
      loading: widget.loading,
      error: widget.error,
      empty: widget.itemCount == 0,
      height: widget.height,
      emptyTitle: widget.emptyTitle ?? 'No items',
      emptyBody: widget.emptyBody ?? 'Items appear here as they load.',
      onRetry: widget.onRetry,
      semanticsIdentifier: widget.semanticsIdentifier,
    );
    final colors = ZylvaniTheme.of(context).colors;
    final type = ZylvaniTheme.of(context).typography;

    final Widget body;
    if (placeholder != null) {
      body = placeholder;
    } else {
      body = NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: ListView.builder(
          itemExtent: widget.itemExtent,
          itemCount: widget.itemCount + 1,
          itemBuilder: (context, index) {
            if (index < widget.itemCount) {
              return widget.itemBuilder(context, index);
            }
            if (widget.isLoadingMore || widget.hasMore) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  widget.isLoadingMore ? 'Loading more' : 'Scroll for more',
                  textAlign: TextAlign.center,
                  style: type.caption.copyWith(color: colors.textMuted),
                ),
              );
            }
            return ListWindowEnd(label: widget.endLabel ?? 'End of list');
          },
        ),
      );
    }

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-infinite-list',
      label: 'Infinite list',
      container: true,
      explicitChildNodes: true,
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.card),
            border: Border.all(color: colors.borderSubtle),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.card),
            child: body,
          ),
        ),
      ),
    );
  }
}
