import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/zylvani_tokens.dart';
import '../../theme/tokens/breakpoints.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../layout/zylvani_layout.dart';

/// Outlined scope / filter trigger: icon, label, optional count, chevron.
///
/// Height is [ZylvaniSpacing.controlSm] (28) from width 600, else
/// [ZylvaniSpacing.hitTarget] (44). Never an [InputChip]. Sizes to its
/// content (never expands under stretch). The label is left-aligned after
/// the icon, vertically centred, and not clipped. Resting border is
/// [ZylvaniColors.borderStrong] (DS-2).
class AppScopeTrigger extends StatelessWidget {
  const AppScopeTrigger({
    super.key,
    required this.icon,
    required this.label,
    this.count,
    this.selected = false,
    this.enabled = true,
    this.disabledReason,
    this.onPressed,
    this.focusNode,
    this.triggerKey,
    this.forcedStates,
  });

  final IconData icon;
  final String label;

  /// Optional count after the label (for example selected project count).
  final int? count;

  /// True when the trigger has a committed value (not "All").
  final bool selected;

  final bool enabled;

  /// Shown when the control is disabled; explains why.
  final String? disabledReason;

  final VoidCallback? onPressed;
  final FocusNode? focusNode;

  /// Anchors menus / sheets to this control's box.
  final Key? triggerKey;

  /// Catalogue-only states (hover, pressed, focused, disabled, selected).
  final Set<WidgetState>? forcedStates;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final spacing = context.zylvaniSpacing;
    final typography = context.zylvaniTypography;
    final forced = forcedStates ?? const <WidgetState>{};

    final disabled =
        !enabled ||
        forced.contains(WidgetState.disabled) ||
        onPressed == null;
    final hovered = forced.contains(WidgetState.hovered);
    final pressed = forced.contains(WidgetState.pressed);
    final showFocus = forced.contains(WidgetState.focused);
    final isSelected =
        selected || forced.contains(WidgetState.selected);

    final width = MediaQuery.sizeOf(context).width;
    final height = width >= ZylvaniBreakpoints.navigationPhoneMax
        ? spacing.controlSm
        : spacing.hitTarget;

    final Color fill;
    if (disabled) {
      fill = colors.bgSurface;
    } else if (isSelected) {
      fill = colors.stateSelected;
    } else if (pressed) {
      fill = Color.alphaBlend(colors.statePressed, colors.bgSurface);
    } else if (hovered) {
      fill = colors.stateHover;
    } else {
      fill = colors.bgSurface;
    }

    final fg = disabled ? colors.fgDisabled : colors.fg;
    final muted = disabled ? colors.fgDisabled : colors.fgMuted;
    final border = disabled ? colors.border : colors.borderStrong;
    final radius = radii.smAll;

    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: fg),
        SizedBox(width: spacing.s2),
        Text(
          label,
          style: typography.label.copyWith(color: fg),
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
        ),
        if (count != null) ...[
          SizedBox(width: spacing.s2),
          Text(
            '$count',
            style: typography.caption.copyWith(color: muted),
          ),
        ],
        SizedBox(width: spacing.s1),
        Icon(AppIcons.expandMore, size: 16, color: muted),
      ],
    );

    // No Container.alignment (that expands to max width). ConstrainedBox +
    // Align(widthFactor) + min Row size to content under loose or stretch.
    final box = Material(
      color: fill,
      borderRadius: radius,
      child: InkWell(
        onTap: disabled ? null : onPressed,
        focusNode: focusNode,
        borderRadius: radius,
        splashFactory: NoSplash.splashFactory,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        focusColor: Colors.transparent,
        hoverColor: context.zylvaniHoverEnabled ? null : Colors.transparent,
        overlayColor: disabled
            ? const WidgetStatePropertyAll(Colors.transparent)
            : ZylvaniStates.overlay(colors),
        child: ConstrainedBox(
          key: triggerKey,
          constraints: BoxConstraints(
            minWidth: 0,
            minHeight: height,
            maxHeight: height,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(color: border),
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: spacing.s2),
              child: Align(
                alignment: Alignment.centerLeft,
                widthFactor: 1,
                heightFactor: 1,
                child: content,
              ),
            ),
          ),
        ),
      ),
    );

    final ring = KeyboardFocusRing(
      radius: radius,
      forced: showFocus,
      child: box,
    );

    // Content-width under Wrap/Row; under stretch the slot may be wider but
    // the painted control stays content-sized (see width test).
    final sized = Align(
      alignment: Alignment.centerLeft,
      widthFactor: 1,
      child: ring,
    );

    if (disabled && disabledReason != null && disabledReason!.isNotEmpty) {
      return Tooltip(message: disabledReason!, child: sized);
    }
    return sized;
  }
}
