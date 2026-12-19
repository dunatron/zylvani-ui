import 'package:flutter/material.dart';

import '../lists/list_window_end.dart';

/// Builds a [SliverList] (optionally separated) for paginated page bodies.
///
/// Pair with [AppPageScrollView.footer] for the [PaginationBar] — do not nest
/// a box [ListView] inside another scroll parent. A loaded window ends with
/// [ListWindowEnd] unless the caller paints that line itself.
class PaginatedSliverList<T> extends StatelessWidget {
  const PaginatedSliverList({
    super.key,
    required this.items,
    required this.itemBuilder,
    this.separatorBuilder,
    this.addAutomaticKeepAlives = false,
    this.showWindowEnd = true,
  });

  final List<T> items;
  final Widget Function(BuildContext context, T item, int index) itemBuilder;
  final Widget Function(BuildContext, int)? separatorBuilder;
  final bool addAutomaticKeepAlives;
  final bool showWindowEnd;

  @override
  Widget build(BuildContext context) {
    final list = separatorBuilder != null
        ? SliverList.separated(
            addAutomaticKeepAlives: addAutomaticKeepAlives,
            itemCount: items.length,
            separatorBuilder: separatorBuilder!,
            itemBuilder: (context, index) =>
                itemBuilder(context, items[index], index),
          )
        : SliverList.builder(
            addAutomaticKeepAlives: addAutomaticKeepAlives,
            itemCount: items.length,
            itemBuilder: (context, index) =>
                itemBuilder(context, items[index], index),
          );
    if (!showWindowEnd || items.isEmpty) return list;
    return SliverMainAxisGroup(
      slivers: [
        list,
        const SliverToBoxAdapter(child: ListWindowEnd()),
      ],
    );
  }
}
