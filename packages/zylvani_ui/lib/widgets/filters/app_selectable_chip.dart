import 'package:flutter/material.dart';

import '../../src/theme/zylvani_theme.dart';
import '../buttons/zylvani_interactive_surface.dart';

/// Single-select chip with distinct resting, hover, pressed, selected,
/// focus-visible, and disabled states driven by [ZylvaniChipTheme].
class AppSelectableChip extends StatelessWidget {
  const AppSelectableChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.enabled = true,
    this.forcedStates,
    this.semanticsIdentifier,
    this.semanticsLabel,
  });

  final Widget label;
  final bool selected;
  final ValueChanged<bool> onSelected;
  final bool enabled;

  /// Deterministic state overrides for showcase state matrices & tests.
  final Set<WidgetState>? forcedStates;
  final String? semanticsIdentifier;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final chip = theme.chip;
    final typography = theme.typography;
    final isDark = theme.brightness == Brightness.dark;
    final forced = forcedStates ?? const <WidgetState>{};
    final isDisabled = !enabled || forced.contains(WidgetState.disabled);
    final isSelected = selected || forced.contains(WidgetState.selected);

    final selectedBg = Color.alphaBlend(
      colors.accent.withValues(alpha: isDark ? 0.16 : 0.10),
      colors.raised,
    );

    return ZylvaniInteractiveSurface(
      enabled: enabled,
      selected: selected,
      forcedStates: forcedStates,
      semanticsIdentifier: semanticsIdentifier,
      semanticLabel: semanticsLabel,
      onTap: enabled ? () => onSelected(!selected) : null,
      borderRadius: BorderRadius.circular(chip.radius),
      padding: EdgeInsets.symmetric(
        horizontal: chip.paddingX,
        vertical: ((chip.height - 16) / 2).clamp(4.0, 10.0),
      ),
      restingColor: colors.surface,
      hoverColor: colors.raised,
      pressedColor: Color.alphaBlend(
        colors.accent.withValues(alpha: isDark ? 0.14 : 0.08),
        colors.raised,
      ),
      selectedColor: selectedBg,
      disabledColor: colors.muted,
      restingBorderColor: colors.borderStrong,
      hoverBorderColor: colors.textMuted,
      pressedBorderColor: colors.accent,
      selectedBorderColor: colors.accent,
      disabledBorderColor: colors.border,
      pressScale: 0.97,
      child: DefaultTextStyle(
        style: typography.labelSm.copyWith(
          color: isDisabled
              ? colors.textSubtle
              : (isSelected ? colors.text : colors.textMuted),
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
        ),
        child: label,
      ),
    );
  }
}
