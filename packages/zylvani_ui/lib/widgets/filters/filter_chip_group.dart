import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../buttons/zylvani_interactive_surface.dart';
import '../layout/zylvani_hit_area.dart';
import 'filter_chip_option.dart';

class FilterChipGroup<T> extends StatelessWidget {
  const FilterChipGroup({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.allowNull = true,
    this.keyPrefix,
  });

  final List<FilterChipOption<T>> options;
  final T? selected;
  final ValueChanged<T?> onChanged;
  final bool allowNull;

  /// When set, each chip gets `ValueKey('$keyPrefix-${option.label}')`.
  final String? keyPrefix;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final typography = context.zylvaniTypography;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final option in options)
          KeyedSubtree(
            key: keyPrefix == null
                ? null
                : ValueKey('$keyPrefix-${option.label}'),
            child: ZylvaniInteractiveSurface(
              enabled: option.enabled,
              selected: selected == option.value,
              borderRadius: radii.smAll,
              restingColor: colors.bgSurface,
              hoverColor: colors.bgRaised,
              selectedColor: colors.bgRaised,
              disabledColor: colors.bgSurface,
              restingBorderColor: colors.borderStrong,
              hoverBorderColor: colors.borderStrong,
              selectedBorderColor: colors.accent,
              disabledBorderColor: colors.borderSubtle,
              semanticLabel: option.label,
              semanticButton: true,
              semanticToggled: selected == option.value,
              onTap: !option.enabled
                  ? null
                  : () {
                      if (selected == option.value && allowNull) {
                        onChanged(null);
                      } else {
                        onChanged(option.value);
                      }
                    },
              child: ZylvaniHitArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  child: Text(
                    option.label,
                    style: typography.labelSm.copyWith(
                      color: !option.enabled
                          ? colors.fgDisabled
                          : colors.fg,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
