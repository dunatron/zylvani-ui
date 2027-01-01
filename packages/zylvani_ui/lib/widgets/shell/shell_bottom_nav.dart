import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/tokens/measure.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../layout/zylvani_layout.dart';
import 'shell_a11y.dart';
import 'shell_nav_models.dart';
import '../overlays/app_tooltip.dart';

/// Phone bottom bar: five destinations, height [ZylvaniMeasure.bottomBar] (64).
///
/// Fixture set is Home · Issues · Explore · On-call · More. Selected items
/// use [ZylvaniColors.stateSelected]; On-call may show a [ShellNavItem.badgeDot].
class ShellBottomNav extends StatelessWidget {
  const ShellBottomNav({
    super.key,
    required this.items,
    this.onSelect,
    this.forcedStates,
    this.forcedStatesItemId,
  });

  /// Five destinations (IA phone chrome).
  final List<ShellNavItem> items;

  /// Called with the destination [ShellNavItem.id].
  final ValueChanged<String>? onSelect;

  /// Catalogue-only states (hover, focused, disabled, selected, pressed).
  final Set<WidgetState>? forcedStates;

  /// Item that receives [forcedStates]. Defaults to the selected item.
  final String? forcedStatesItemId;

  static const height = ZylvaniMeasure.bottomBar;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final forcedId = forcedStatesItemId ?? _selectedId();

    return Semantics(
      container: true,
      explicitChildNodes: true,
      role: SemanticsRole.navigation,
      label: 'Main navigation',
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: colors.bgCanvas,
          border: Border(top: BorderSide(color: colors.border)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final item in items)
              Expanded(
                child: _BottomItem(
                  item: item,
                  onSelect: onSelect,
                  forcedStates: item.id == forcedId ? forcedStates : null,
                ),
              ),
          ],
        ),
      ),
    );
  }

  String? _selectedId() {
    for (final item in items) {
      if (item.selected) return item.id;
    }
    return null;
  }
}

class _BottomItem extends StatelessWidget {
  const _BottomItem({
    required this.item,
    required this.onSelect,
    this.forcedStates,
  });

  final ShellNavItem item;
  final ValueChanged<String>? onSelect;
  final Set<WidgetState>? forcedStates;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final spacing = context.zylvaniSpacing;
    final typography = context.zylvaniTypography;
    final forced = forcedStates ?? const <WidgetState>{};

    final disabled =
        !item.enabled ||
        forced.contains(WidgetState.disabled) ||
        onSelect == null;
    final hovered = forced.contains(WidgetState.hovered);
    final pressed = forced.contains(WidgetState.pressed);
    final showFocus = forced.contains(WidgetState.focused);
    final selected = item.selected || forced.contains(WidgetState.selected);

    final Color fill;
    if (disabled) {
      fill = Colors.transparent;
    } else if (selected) {
      fill = colors.stateSelected;
    } else if (pressed) {
      fill = colors.statePressed;
    } else if (hovered) {
      fill = colors.stateHover;
    } else {
      fill = Colors.transparent;
    }

    final fg = disabled
        ? colors.fgDisabled
        : (selected ? colors.fg : colors.fgMuted);

    final select = onSelect;
    final face = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Icon(item.icon, size: 20, color: fg),
            if ((item.count ?? 0) > 0)
              Positioned(
                top: -spacing.s1,
                right: -spacing.s2,
                child: Container(
                  key: ValueKey('shell-bottom-nav-badge-count-${item.id}'),
                  padding: EdgeInsets.symmetric(
                    horizontal: spacing.s1,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: colors.dangerFg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    item.count! > 99 ? '99+' : '${item.count}',
                    style: typography.caption.copyWith(
                      color: colors.fgOnAccent,
                      fontSize: 10,
                      height: 1.1,
                    ),
                  ),
                ),
              )
            else if (item.badgeDot)
              Positioned(
                top: -spacing.s0_5,
                right: -spacing.s1,
                child: Container(
                  key: ValueKey('shell-bottom-nav-badge-dot-${item.id}'),
                  width: ZylvaniMeasure.railDot,
                  height: ZylvaniMeasure.railDot,
                  decoration: BoxDecoration(
                    color: colors.dangerFg,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
        SizedBox(height: spacing.s0_5 + 1),
        Text(
          item.label,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: typography.caption.copyWith(color: fg),
        ),
      ],
    );

    final box = Material(
      color: fill,
      borderRadius: radii.smAll,
      child: InkWell(
        onTap: disabled || select == null ? null : () => select(item.id),
        borderRadius: radii.smAll,
        splashFactory: NoSplash.splashFactory,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        focusColor: Colors.transparent,
        hoverColor: context.zylvaniHoverEnabled ? null : Colors.transparent,
        overlayColor: disabled
            ? const WidgetStatePropertyAll(Colors.transparent)
            : ZylvaniStates.overlay(colors),
        child: SizedBox.expand(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: ZylvaniMeasure.hitTarget,
                minHeight: ZylvaniMeasure.hitTarget,
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: spacing.s0_5),
                child: face,
              ),
            ),
          ),
        ),
      ),
    );

    Widget child = KeyboardFocusRing(
      radius: radii.smAll,
      forced: showFocus,
      child: box,
    );

    final reason = item.disabledReason;
    if (disabled && reason != null && reason.isNotEmpty) {
      child = AppTooltip(
        message: reason,
        child: child,
      );
    }

    return Semantics(
      key: ValueKey('shell-bottom-nav-item-${item.id}'),
      button: true,
      enabled: !disabled,
      selected: selected,
      label: item.label,
      identifier: shellBottomNavSemanticsIdentifier(item),
      excludeSemantics: true,
      // The exclusion drops the child InkWell actions; keep tap on the node.
      onTap: disabled || select == null ? null : () => select(item.id),
      child: SizedBox.expand(child: child),
    );
  }
}
