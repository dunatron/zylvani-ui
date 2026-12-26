import 'package:flutter/material.dart';

import '../../foundation/zylvani_layout_size.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import 'zylvani_layout.dart';

/// Main column plus a trailing rail when this split's own width is desktop.
///
/// Narrower widths keep a single column, with [rail] above [main].
@Deprecated('Use AppSplitPane instead; will be removed in v1.0.0.')
class DetailSplit extends StatelessWidget {
  const DetailSplit({
    super.key,
    required this.main,
    required this.rail,
    this.railWidth,
  });

  final Widget main;
  final Widget rail;

  /// Null uses the size class (300 expanded, 340 large).
  final double? railWidth;

  @override
  Widget build(BuildContext context) {
    final spacing = context.zylvaniSpacing;
    final gap = spacing.s4;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final layout = width.isFinite
            ? ZylvaniLayout.fromWidth(width)
            : context.zylvaniLayout;
        final resolvedRail = railWidth ?? layout.detailRailWidth;
        if (layout.detailRail == ZylvaniDetailRail.collapsible) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              main,
              SizedBox(height: gap),
              ExpansionTile(
                title: const Text('More details'),
                children: [rail],
              ),
            ],
          );
        }
        if (layout.detailRail != ZylvaniDetailRail.side || resolvedRail <= 0) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              rail,
              SizedBox(height: gap),
              main,
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: main),
            SizedBox(width: gap),
            SizedBox(width: resolvedRail, child: rail),
          ],
        );
      },
    );
  }
}
