import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_typography.dart';
import 'filter_chip_option.dart';

/// Multi-select chip group. Empty [selected] means “no filter” (all).
class MultiFilterChipGroup<T> extends StatelessWidget {
  const MultiFilterChipGroup({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.keyPrefix,
  });

  final List<FilterChipOption<T>> options;
  final Set<T> selected;
  final ValueChanged<Set<T>> onChanged;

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
            color: selected.contains(option.value)
                ? colors.accentSoft
                : colors.bgSurface,
            borderRadius: radii.smAll,
            child: InkWell(
              borderRadius: radii.smAll,
              onTap: () {
                final next = Set<T>.from(selected);
                if (!next.add(option.value)) {
                  next.remove(option.value);
                }
                onChanged(next);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  borderRadius: radii.smAll,
                  border: Border.all(
                    color: selected.contains(option.value)
                        ? colors.accent
                        : colors.border,
                  ),
                ),
                child: Text(
                  option.label,
                  style: typography.labelSm.copyWith(
                    color: selected.contains(option.value)
                        ? colors.accent
                        : colors.fgMuted,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
