import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_spacing.dart';
import 'zylvani_layout.dart';

/// One cell in a [DashboardGrid]. [span] is out of 12 on tablet and desktop.
class DashboardSpan extends StatelessWidget {
  const DashboardSpan({
    super.key,
    required this.span,
    required this.child,
  });

  /// Column span from 1 to 12. Phone layout uses the full row.
  final int span;
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// Twelve-column page grid. The grid's own width decides the layout:
/// below mobile width every span becomes a full row.
class DashboardGrid extends StatelessWidget {
  const DashboardGrid({
    super.key,
    required this.children,
    this.gap,
  });

  final List<DashboardSpan> children;
  final double? gap;

  static const int columns = 12;

  @override
  Widget build(BuildContext context) {
    final spacing = context.zylvaniSpacing;
    final resolvedGap = gap ?? spacing.s4;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final phone = width.isFinite
            ? ZylvaniLayout.fromWidth(width).preferPhoneLayout
            : context.zylvaniLayout.preferPhoneLayout;
        final rows = _pack(
          children: children,
          width: width,
          gap: resolvedGap,
          phone: phone,
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) SizedBox(height: resolvedGap),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var j = 0; j < rows[i].length; j++) ...[
                    if (j > 0) SizedBox(width: resolvedGap),
                    Expanded(
                      flex: rows[i][j].flex,
                      child: rows[i][j].child,
                    ),
                  ],
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

class _PlacedSpan {
  const _PlacedSpan({required this.flex, required this.child});

  final int flex;
  final Widget child;
}

List<List<_PlacedSpan>> _pack({
  required List<DashboardSpan> children,
  required double width,
  required double gap,
  required bool phone,
}) {
  if (children.isEmpty || !width.isFinite || width <= 0) {
    return const [];
  }

  final rows = <List<_PlacedSpan>>[];
  var row = <_PlacedSpan>[];
  var used = 0;

  for (final child in children) {
    final span = phone ? DashboardGrid.columns : child.span.clamp(1, 12);
    if (row.isNotEmpty && used + span > DashboardGrid.columns) {
      rows.add(row);
      row = [];
      used = 0;
    }
    row.add(_PlacedSpan(flex: span, child: child.child));
    used += span;
    if (used >= DashboardGrid.columns) {
      rows.add(row);
      row = [];
      used = 0;
    }
  }
  if (row.isNotEmpty) rows.add(row);
  return rows;
}
