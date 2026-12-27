import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/zylvani_tokens.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../layout/zylvani_layout.dart';
import '../overlays/app_tooltip.dart';

/// Org mark, name and chevrons for the submenu header.
///
/// Height matches the v2 home mock (36). Catalogue demos pass [forcedStates]
/// and [open] to paint hover, focus, open and disabled without a live menu.
class SubmenuOrgSwitcher extends StatelessWidget {
  const SubmenuOrgSwitcher({
    super.key,
    required this.name,
    required this.markLabel,
    this.onPressed,
    this.open = false,
    this.enabled = true,
    this.disabledReason,
    this.forcedStates,
  });

  /// Organisation display name (fixture: Acme).
  final String name;

  /// First letter shown in the neutral org mark.
  final String markLabel;

  final VoidCallback? onPressed;

  /// True while the switcher menu is open (selected fill).
  final bool open;

  final bool enabled;

  /// Tooltip when disabled.
  final String? disabledReason;

  /// Catalogue-only states (hovered, focused, disabled, selected/open).
  final Set<WidgetState>? forcedStates;

  /// Face height from the v2 `.orgsw` mock (s8 + s1).
  static double heightOf(ZylvaniSpacing spacing) => spacing.s8 + spacing.s1;

  static const markSize = 20.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final spacing = context.zylvaniSpacing;
    final typography = context.zylvaniTypography;
    final forced = forcedStates ?? const <WidgetState>{};

    final disabled =
        !enabled || forced.contains(WidgetState.disabled) || onPressed == null;
    final hovered = forced.contains(WidgetState.hovered);
    final pressed = forced.contains(WidgetState.pressed);
    final showFocus = forced.contains(WidgetState.focused);
    final isOpen = open || forced.contains(WidgetState.selected);

    final Color fill;
    if (disabled) {
      fill = Colors.transparent;
    } else if (isOpen) {
      fill = colors.stateSelected;
    } else if (pressed) {
      fill = colors.statePressed;
    } else if (hovered) {
      fill = colors.stateHover;
    } else {
      fill = Colors.transparent;
    }

    final fg = disabled ? colors.fgDisabled : colors.fg;
    final chevron = disabled ? colors.fgDisabled : colors.fgSubtle;
    final height = heightOf(spacing);
    final radius = radii.smAll;

    final content = Row(
      children: [
        _OrgMark(label: markLabel, size: markSize),
        SizedBox(width: spacing.s2),
        Expanded(
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: typography.bodyStrong.copyWith(color: fg),
          ),
        ),
        Icon(AppIcons.unfoldMore, size: 14, color: chevron),
      ],
    );

    final box = Material(
      color: fill,
      borderRadius: radius,
      child: InkWell(
        onTap: disabled ? null : onPressed,
        borderRadius: radius,
        splashFactory: NoSplash.splashFactory,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        focusColor: Colors.transparent,
        hoverColor: context.zylvaniHoverEnabled ? null : Colors.transparent,
        overlayColor: disabled
            ? const WidgetStatePropertyAll(Colors.transparent)
            : ZylvaniStates.overlay(colors),
        child: SizedBox(
          height: height,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: spacing.s2),
            child: content,
          ),
        ),
      ),
    );

    Widget child = KeyboardFocusRing(
      radius: radius,
      forced: showFocus,
      child: box,
    );

    if (disabled && disabledReason != null && disabledReason!.isNotEmpty) {
      child = AppTooltip(message: disabledReason!, child: child);
    }

    return Semantics(
      key: const ValueKey('shell-org-switcher'),
      button: true,
      enabled: !disabled,
      expanded: isOpen,
      label: name,
      child: child,
    );
  }
}

/// Neutral org mark: fill [ZylvaniColors.fg], letter in [ZylvaniColors.bgCanvas].
///
/// Colour is reserved for status and data — orgs stay neutral (01-home mock).
class _OrgMark extends StatelessWidget {
  const _OrgMark({required this.label, required this.size});

  final String label;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final trimmed = label.trim();
    final letter = trimmed.isEmpty ? '?' : trimmed[0].toUpperCase();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.fg,
        borderRadius: BorderRadius.circular(radii.sm),
      ),
      child: Text(
        letter,
        style: TextStyle(
          color: colors.bgCanvas,
          fontSize: size * 0.56,
          fontWeight: FontWeight.w600,
          height: 1,
        ),
      ),
    );
  }
}
