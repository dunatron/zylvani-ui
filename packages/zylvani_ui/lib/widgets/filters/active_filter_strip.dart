import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/tokens/measure.dart';
import '../buttons/app_button.dart';
import '../buttons/app_button_variant.dart';
import '../layout/zylvani_layout.dart';
import 'active_filter_chip.dart';

/// Model for one active facet shown in [ActiveFilterStrip].
class ActiveFilter {
  const ActiveFilter({
    required this.id,
    required this.label,
    required this.onRemoved,
  });

  final String id;
  final String label;
  final VoidCallback onRemoved;
}

/// Horizontal scroll of [ActiveFilterChip]s with optional Clear action.
class ActiveFilterStrip extends StatelessWidget {
  const ActiveFilterStrip({
    super.key,
    required this.filters,
    this.onClearAll,
  });

  final List<ActiveFilter> filters;
  final VoidCallback? onClearAll;

  @override
  Widget build(BuildContext context) {
    if (filters.isEmpty) return const SizedBox.shrink();

    final spacing = context.zylvaniSpacing;
    final phone = context.zylvaniWindowLayout.isCompact;
    final rowHeight = phone ? ZylvaniMeasure.hitTarget : 40.0;

    return SizedBox(
      height: rowHeight,
      child: Row(
        children: [
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: filters.length,
              separatorBuilder: (_, _) => SizedBox(width: spacing.s2),
              itemBuilder: (context, index) {
                final f = filters[index];
                return ActiveFilterChip(
                  label: f.label,
                  onRemoved: f.onRemoved,
                );
              },
            ),
          ),
          if (onClearAll != null) ...[
            SizedBox(width: spacing.s2),
            AppButton(
              label: 'Clear',
              variant: AppButtonVariant.ghost,
              size: AppButtonSize.sm,
              onPressed: onClearAll,
            ),
          ],
        ],
      ),
    );
  }
}
