import 'package:flutter/material.dart';

import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/zylvani_interactive_surface.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// Borderless tonal pill chip with smooth 180ms resting, hover, pressed,
/// selected, focus-visible, and disabled states and zero horizontal layout
/// shift on selection.
class AppSelectableChip extends StatefulWidget {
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
  State<AppSelectableChip> createState() => _AppSelectableChipState();
}

class _AppSelectableChipState extends State<AppSelectableChip> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final chip = theme.chip;
    final typography = theme.typography;
    final isDark = theme.brightness == Brightness.dark;
    final reducedMotion = zylvaniReduceMotionOf(context);
    final forced = widget.forcedStates ?? const <WidgetState>{};

    final isDisabled = !widget.enabled || forced.contains(WidgetState.disabled);
    final isSelected = widget.selected || forced.contains(WidgetState.selected);
    final isHovered =
        !isDisabled && (_hovered || forced.contains(WidgetState.hovered));

    // Borderless tonal fills: zero stroke, zero width change on toggle.
    final restingBg = colors.text.withValues(alpha: isDark ? 0.04 : 0.04);
    final hoverBg = colors.text.withValues(alpha: isDark ? 0.07 : 0.06);
    final pressedBg = colors.text.withValues(alpha: isDark ? 0.12 : 0.10);
    final selectedBg = Color.alphaBlend(
      colors.text.withValues(alpha: isDark ? 0.12 : 0.10),
      colors.surface,
    );

    final Color textColor;
    if (isDisabled) {
      textColor = colors.textSubtle;
    } else if (isSelected) {
      textColor = colors.text;
    } else if (isHovered) {
      textColor = colors.text.withValues(alpha: 0.90);
    } else {
      textColor = colors.textMuted;
    }

    final duration = reducedMotion
        ? Duration.zero
        : ZylvaniPrimitiveMotion.fast;

    return ZylvaniInteractiveSurface(
      enabled: widget.enabled,
      selected: widget.selected,
      forcedStates: widget.forcedStates,
      semanticsIdentifier: widget.semanticsIdentifier,
      semanticLabel: widget.semanticsLabel,
      onHoverChanged: (v) {
        if (_hovered != v) setState(() => _hovered = v);
      },
      onTap: widget.enabled ? () => widget.onSelected(!widget.selected) : null,
      borderRadius: BorderRadius.circular(chip.radius),
      borderWidth: 0,
      duration: duration,
      curve: ZylvaniPrimitiveMotion.emphasizedCurve,
      padding: EdgeInsets.symmetric(
        horizontal: chip.paddingX,
        vertical: ((chip.height - 16) / 2).clamp(5.0, 10.0),
      ),
      restingColor: restingBg,
      hoverColor: hoverBg,
      pressedColor: pressedBg,
      selectedColor: selectedBg,
      disabledColor: colors.muted,
      pressScale: 0.97,
      // Constant FontWeight.w500 across selected/unselected guarantees zero
      // horizontal width jitter when toggling chips in a row.
      child: AnimatedDefaultTextStyle(
        duration: duration,
        curve: ZylvaniPrimitiveMotion.emphasizedCurve,
        style: typography.labelSm.copyWith(
          color: textColor,
          fontWeight: FontWeight.w500,
        ),
        child: widget.label,
      ),
    );
  }
}
