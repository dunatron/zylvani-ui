import 'package:flutter/material.dart';

import 'zylvani_layout.dart';

/// Applies page gutters to a group of slivers. Content stretches — there is
/// no max-width and no centering gap.
///
/// Use inside a full-width [CustomScrollView] so the scrollbar tracks the
/// viewport edge.
class SliverContentConstraints extends StatelessWidget {
  const SliverContentConstraints({
    super.key,
    required this.slivers,
    this.padding,
  });

  final List<Widget> slivers;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: padding ?? context.zylvaniPagePaddingH,
      sliver: SliverMainAxisGroup(slivers: slivers),
    );
  }
}
