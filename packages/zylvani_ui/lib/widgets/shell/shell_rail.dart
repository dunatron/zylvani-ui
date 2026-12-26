import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/zylvani_tokens.dart';
import '../../theme/tokens/measure.dart';
import '../branding/zylvani_logo.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../layout/zylvani_layout.dart';
import 'shell_a11y.dart';
import 'shell_nav_models.dart';
import '../overlays/app_tooltip.dart';

/// Global icon rail: brand mark, primary destinations, bottom-anchored items.
///
/// Width is [ZylvaniMeasure.rail] (80). Item faces are [ZylvaniMeasure.railItem]
/// wide with a [ZylvaniMeasure.hitTarget] (44) minimum tap target. On-call is
/// the only fixture that sets [ShellNavItem.badgeDot] (6px [ZylvaniColors.dangerFg]).
class ShellRail extends StatelessWidget {
  const ShellRail({
    super.key,
    required this.primary,
    required this.bottom,
    this.onSelect,
    this.onHome,
    this.brandMark,
    this.brandLabel,
    this.forcedStates,
    this.forcedStatesItemId,
  });

  /// Destinations stacked under the brand mark.
  final List<ShellNavItem> primary;

  /// Anchored at the bottom (Projects, Settings).
  final List<ShellNavItem> bottom;

  /// Called with the destination [ShellNavItem.id].
  final ValueChanged<String>? onSelect;

  /// Opens home from the brand mark. Null leaves the mark decorative.
  final VoidCallback? onHome;

  /// Optional custom brand mark rendered at the top of the rail.
  /// Defaults to [ZylvaniMark] when omitted.
  final Widget? brandMark;

  /// Optional tooltip and semantics label for the brand mark.
  /// Defaults to `'Zylvani'` when omitted.
  final String? brandLabel;

  /// Catalogue-only states (hover, focused, disabled, selected, pressed).
  final Set<WidgetState>? forcedStates;

  /// Item that receives [forcedStates]. Defaults to the selected item.
  final String? forcedStatesItemId;

  /// Rail column width.
  static const width = ZylvaniMeasure.rail;

  /// Brand mark size (matches v2 home mock).
  static const markSize = 22.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final forcedId = forcedStatesItemId ?? _selectedId();

    return Semantics(
      container: true,
      explicitChildNodes: true,
      role: SemanticsRole.navigation,
      label: 'Main navigation',
      child: Container(
        width: width,
        decoration: BoxDecoration(
          color: colors.bgCanvas,
          border: Border(right: BorderSide(color: colors.border)),
        ),
        child: Material(
          color: colors.bgCanvas,
          child: SafeArea(
            child: Padding(
              padding: EdgeInsets.only(
                top: spacing.s2 + spacing.s0_5,
                bottom: spacing.s3,
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final brandGap = spacing.s2 + spacing.s0_5;
                  final bottomBlock = bottom.length * ZylvaniMeasure.railItem;
                  final primaryExtent =
                      primary.length * ZylvaniMeasure.railItem;
                  final chrome =
                      ZylvaniMeasure.hitTarget + brandGap + bottomBlock;
                  final primaryBudget = constraints.maxHeight.isFinite
                      ? constraints.maxHeight - chrome
                      : primaryExtent;
                  final primaryOverflows = primaryExtent > primaryBudget;

                  final primaryColumn = Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final item in primary)
                        _RailItem(
                          item: item,
                          onSelect: onSelect,
                          forcedStates: item.id == forcedId
                              ? forcedStates
                              : null,
                        ),
                    ],
                  );

                  return Column(
                    children: [
                      _brand(context),
                      SizedBox(height: brandGap),
                      Expanded(
                        child: ClipRect(
                          child: primaryOverflows
                              ? SingleChildScrollView(
                                  physics: const ClampingScrollPhysics(),
                                  child: primaryColumn,
                                )
                              : Align(
                                  alignment: Alignment.topCenter,
                                  child: primaryColumn,
                                ),
                        ),
                      ),
                      for (final item in bottom)
                        _RailItem(
                          item: item,
                          onSelect: onSelect,
                          forcedStates: item.id == forcedId
                              ? forcedStates
                              : null,
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  String? _selectedId() {
    for (final item in [...primary, ...bottom]) {
      if (item.selected) return item.id;
    }
    return null;
  }

  Widget _brand(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final forced = forcedStatesItemId == 'brand'
        ? (forcedStates ?? const <WidgetState>{})
        : const <WidgetState>{};
    final showFocus = forced.contains(WidgetState.focused);
    final label = brandLabel ?? 'Zylvani';
    final mark = brandMark != null
        ? KeyedSubtree(
            key: const ValueKey('shell-rail-brand-mark'),
            child: brandMark!,
          )
        : ZylvaniMark(
            key: const ValueKey('shell-rail-brand-mark'),
            size: markSize,
            strokeColor: colors.fg,
          );
    if (onHome == null) {
      return Semantics(label: label, image: true, child: mark);
    }
    final button = Material(
      color: Colors.transparent,
      borderRadius: radii.smAll,
      child: InkWell(
        onTap: onHome,
        borderRadius: radii.smAll,
        splashFactory: NoSplash.splashFactory,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        focusColor: Colors.transparent,
        hoverColor: context.zylvaniHoverEnabled ? null : Colors.transparent,
        overlayColor: ZylvaniStates.overlay(colors),
        child: SizedBox(
          width: ZylvaniMeasure.hitTarget,
          height: ZylvaniMeasure.hitTarget,
          child: Center(child: mark),
        ),
      ),
    );
    return AppTooltip(
      message: label,
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        // The exclusion drops the child InkWell actions; keep tap on the node.
        onTap: onHome,
        child: KeyboardFocusRing(
          radius: radii.smAll,
          forced: showFocus,
          child: button,
        ),
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({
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
    final radius = radii.smAll;

    final face = Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(item.icon, size: 20, color: fg),
        SizedBox(height: spacing.s0_5 + 1),
        Text(
          item.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: typography.railLabel.copyWith(color: fg),
        ),
      ],
    );

    final stacked = Stack(
      clipBehavior: Clip.none,
      children: [
        face,
        if (item.badgeDot)
          Positioned(
            top: spacing.s1 + 1,
            right: spacing.s4,
            child: Container(
              key: ValueKey('shell-rail-badge-dot-${item.id}'),
              width: ZylvaniMeasure.railDot,
              height: ZylvaniMeasure.railDot,
              decoration: BoxDecoration(
                color: colors.dangerFg,
                shape: BoxShape.circle,
              ),
            ),
          ),
      ],
    );

    final select = onSelect;
    final box = Material(
      color: fill,
      borderRadius: radius,
      child: InkWell(
        onTap: disabled || select == null ? null : () => select(item.id),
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
          constraints: const BoxConstraints(
            minWidth: ZylvaniMeasure.hitTarget,
            minHeight: ZylvaniMeasure.hitTarget,
            maxWidth: ZylvaniMeasure.railItem,
          ),
          child: SizedBox(
            width: ZylvaniMeasure.railItem,
            child: Padding(
              padding: EdgeInsets.only(
                top: spacing.s1 + 3,
                bottom: spacing.s1 + 1,
              ),
              child: stacked,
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

    Widget child = Padding(
      padding: EdgeInsets.symmetric(vertical: spacing.s0_5),
      child: ring,
    );

    final reason = item.disabledReason;
    if (disabled && reason != null && reason.isNotEmpty) {
      child = AppTooltip(
        message: reason,
        child: child,
      );
    }

    return Semantics(
      key: ValueKey('shell-rail-item-${item.id}'),
      button: true,
      enabled: !disabled,
      selected: selected,
      label: item.label,
      identifier: shellRailSemanticsIdentifier(item),
      excludeSemantics: true,
      // The exclusion drops the child InkWell actions; keep tap on the node.
      onTap: disabled || select == null ? null : () => select(item.id),
      child: child,
    );
  }
}
