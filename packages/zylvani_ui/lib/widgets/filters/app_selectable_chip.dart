import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_typography.dart';

/// Single-select chip: selected = bgRaised, fg label, accent border (mock P2-19).
class AppSelectableChip extends StatelessWidget {
  const AppSelectableChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.enabled = true,
  });

  final Widget label;
  final bool selected;
  final ValueChanged<bool> onSelected;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final typography = context.zylvaniTypography;

    return Material(
      color: selected ? colors.bgRaised : colors.bgSurface,
      borderRadius: radii.smAll,
      child: InkWell(
        borderRadius: radii.smAll,
        onTap: !enabled ? null : () => onSelected(!selected),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: radii.smAll,
            border: Border.all(
              color: !enabled
                  ? colors.borderSubtle
                  : selected
                  ? colors.accent
                  : colors.borderStrong,
            ),
          ),
          child: DefaultTextStyle(
            style: typography.labelSm.copyWith(
              color: enabled ? colors.fg : colors.fgDisabled,
            ),
            child: label,
          ),
        ),
      ),
    );
  }
}
