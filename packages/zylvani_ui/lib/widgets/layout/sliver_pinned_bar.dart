import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';

/// Pinned strip for filter bars and similar chrome inside a [CustomScrollView].
///
/// Uses [PinnedHeaderSliver] so the bar sizes to [child] (including wrapped
/// filter rows) instead of a fixed extent.
class SliverPinnedBar extends StatelessWidget {
  const SliverPinnedBar({
    super.key,
    required this.child,
    this.scrollDivider = false,
  });

  final Widget child;

  /// Paint, without changing the bar's extent, once rows pass under it.
  final bool scrollDivider;
  static const dividerKey = ValueKey('pinned-filter-scroll-divider');

  @override
  Widget build(BuildContext context) {
    return SliverLayoutBuilder(
      builder: (context, constraints) => PinnedHeaderSliver(
        child: Material(
          color: Theme.of(context).scaffoldBackgroundColor,
          clipBehavior: Clip.none,
          // Keep the element tree stable when pinning: filter fields must
          // retain their focus and local state across the scroll threshold.
          child: DecoratedBox(
            key: dividerKey,
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              border: scrollDivider && constraints.scrollOffset > 0
                  ? Border(
                      bottom: BorderSide(color: context.zylvaniColors.border),
                    )
                  : null,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
