import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../foundation/zylvani_layout_size.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../layout/zylvani_layout.dart';

/// Equal-height plan cards: three columns from expanded width, one below.
///
/// Multi-column rows use [IntrinsicHeight] and ask each card to pin its
/// button. The cards themselves must not use [LayoutBuilder] to discover
/// that height.
class PlanCardGrid extends StatelessWidget {
  const PlanCardGrid({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
  });

  final int itemCount;
  final Widget Function(
    BuildContext context,
    int index, {
    required bool pinCta,
  })
  itemBuilder;

  @override
  Widget build(BuildContext context) {
    final spacing = context.zylvaniSpacing;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = ZylvaniLayout.fromWidth(constraints.maxWidth).size;
        final columns = size.atLeast(ZylvaniLayoutSize.expanded) ? 3 : 1;
        final gap = spacing.s4;
        final rowCount = columns == 0 ? 0 : (itemCount / columns).ceil();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var row = 0; row < rowCount; row++) ...[
              if (row > 0) SizedBox(height: gap),
              Builder(
                builder: (context) {
                  final start = row * columns;
                  final end = math.min(itemCount, start + columns);
                  final pinCta = columns > 1 && (end - start) > 1;
                  return _PlanCardRow(
                    gap: gap,
                    pinCta: pinCta,
                    children: [
                      for (var index = start; index < end; index++)
                        itemBuilder(context, index, pinCta: pinCta),
                    ],
                  );
                },
              ),
            ],
          ],
        );
      },
    );
  }
}

class _PlanCardRow extends StatelessWidget {
  const _PlanCardRow({
    required this.children,
    required this.gap,
    required this.pinCta,
  });

  final List<Widget> children;
  final double gap;
  final bool pinCta;

  @override
  Widget build(BuildContext context) {
    if (!pinCta || children.length < 2) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) SizedBox(height: gap),
            children[i],
          ],
        ],
      );
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) SizedBox(width: gap),
            Expanded(child: children[i]),
          ],
        ],
      ),
    );
  }
}
