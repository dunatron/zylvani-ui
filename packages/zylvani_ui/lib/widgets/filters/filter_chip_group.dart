import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_typography.dart';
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
          Material(
            key: keyPrefix == null
                ? null
                : ValueKey('$keyPrefix-${option.label}'),
            color: !option.enabled
                ? colors.bgSurface
                : selected == option.value
                ? colors.bgRaised
                : colors.bgSurface,
            borderRadius: radii.smAll,
            child: InkWell(
              borderRadius: radii.smAll,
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
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: radii.smAll,
                    border: Border.all(
                      color: !option.enabled
                          ? colors.borderSubtle
                          : selected == option.value
                          ? colors.accent
                          : colors.borderStrong,
                    ),
                  ),
                  child: Text(
                    option.label,
                    style: typography.labelSm.copyWith(
                      color: !option.enabled
                          ? colors.fgDisabled
                          : selected == option.value
                          ? colors.fg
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
