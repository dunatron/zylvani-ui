import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/tokens/breakpoints.dart';
import '../../theme/tokens/measure.dart';

/// Responsive KPI grid. A row has as many columns as there are tiles,
/// up to 4. The last row keeps that column width so leftover tiles do
/// not stretch ragged against a 4-column grid.
class MetricsKpiGrid extends StatelessWidget {
  const MetricsKpiGrid({
    super.key,
    required this.children,
    this.minTileWidth = ZylvaniMeasure.kpiMinTile,
  });

  final List<Widget> children;
  final double minTileWidth;

  @override
  Widget build(BuildContext context) {
    final spacing = context.zylvaniSpacing;
    // Below the phone cut four cards are a 2 x 2 grid (UX prod 82ee285c).
    final phone =
        MediaQuery.sizeOf(context).width <
        ZylvaniBreakpoints.navigationPhoneMax;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final maxCols = kpiGridMaxColumns(children.length, phone: phone);
        var columns = 1;
        for (var n = maxCols; n >= 2; n--) {
          final orphan = leavesOrphan(children.length, n);
          if (orphan && !(phone && children.length == 5 && n == 2)) continue;
          if (width + ZylvaniMeasure.fitEpsilon >=
              minTileWidth * n + spacing.s4 * (n - 1)) {
            columns = n;
            break;
          }
        }
        final rows = (children.length / columns).ceil();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var row = 0; row < rows; row++) ...[
              if (row > 0) SizedBox(height: spacing.s4),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var column = 0; column < columns; column++) ...[
                      if (column > 0) SizedBox(width: spacing.s4),
                      Expanded(
                        child: row * columns + column < children.length
                            ? children[row * columns + column]
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// Most columns a KPI grid of [count] cards may use: five in one row on wide
/// panes (mock 13 LLM overview), up to four otherwise, and two below the
/// phone cut (2×2 plus one full-width tile when [count] is 5).
int kpiGridMaxColumns(int count, {required bool phone}) {
  if (phone) return count == 5 ? 2 : count.clamp(1, 2);
  if (count >= 5) return 5;
  return count.clamp(1, 4);
}

/// True when [columns] would leave one card alone on the last row
/// (4 cards in 3 columns). Never orphan a KPI card.
bool leavesOrphan(int count, int columns) =>
    count > columns && count % columns == 1;
