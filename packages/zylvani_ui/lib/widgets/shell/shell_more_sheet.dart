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
import 'submenu_org_switcher.dart';
import '../overlays/app_tooltip.dart';

/// Phone More sheet: scrim, caption heading, [ZylvaniMeasure.sheetRow] rows,
/// and an org switcher.
///
/// Destinations are typically Insights, Monitors, Boards, Projects, Settings.
class ShellMoreSheet extends StatelessWidget {
  const ShellMoreSheet({
    super.key,
    required this.items,
    this.heading = 'More',
    this.orgName = 'Acme',
    this.orgMarkLabel = 'A',
    this.onSelect,
    this.onOrgSwitch,
    this.onDismiss,
    this.forcedStates,
    this.forcedStatesItemId,
  });

  /// Sheet destinations (IA phone More sheet).
  final List<ShellNavItem> items;

  /// Caption heading above the rows (`caption` / [ZylvaniColors.fgSubtle]).
  final String heading;

  /// Organisation display name for the switcher (fixture: Acme).
  final String orgName;

  /// First letter shown in the org mark.
  final String orgMarkLabel;

  final ValueChanged<String>? onSelect;
  final VoidCallback? onOrgSwitch;
  final VoidCallback? onDismiss;

  /// Catalogue-only states for one row.
  final Set<WidgetState>? forcedStates;

  /// Item id that receives [forcedStates]. Defaults to the selected item.
  final String? forcedStatesItemId;

  static const rowHeight = ZylvaniMeasure.sheetRow;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final spacing = context.zylvaniSpacing;
    final typography = context.zylvaniTypography;
    final forcedId = forcedStatesItemId ?? _selectedId();

    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: GestureDetector(
            onTap: onDismiss,
            behavior: HitTestBehavior.opaque,
            child: ColoredBox(
              key: const ValueKey('shell-more-sheet-scrim'),
              color: colors.scrim,
            ),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: Material(
            color: colors.bgRaised,
            borderRadius: BorderRadius.vertical(top: Radius.circular(radii.lg)),
            clipBehavior: Clip.antiAlias,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  spacing.s2,
                  spacing.s3,
                  spacing.s2,
                  spacing.s2,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        spacing.s2,
                        spacing.s0,
                        spacing.s2,
                        spacing.s2,
                      ),
                      child: Semantics(
                        header: true,
                        child: Text(
                          heading,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typography.caption.copyWith(
                            color: colors.fgSubtle,
                          ),
                        ),
                      ),
                    ),
                    for (final item in items)
                      _SheetRow(
                        item: item,
                        onSelect: onSelect,
                        forcedStates: item.id == forcedId ? forcedStates : null,
                      ),
                    SizedBox(height: spacing.s2),
                    SubmenuOrgSwitcher(
                      key: const ValueKey('shell-more-sheet-org'),
                      name: orgName,
                      markLabel: orgMarkLabel,
                      onPressed: onOrgSwitch,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  String? _selectedId() {
    for (final item in items) {
      if (item.selected) return item.id;
    }
    return null;
  }
}

class _SheetRow extends StatelessWidget {
  const _SheetRow({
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

    final content = Row(
      children: [
        Icon(item.icon, size: 20, color: fg),
        SizedBox(width: spacing.s3),
        Expanded(
          child: Text(
            item.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: (selected ? typography.bodyStrong : typography.body)
                .copyWith(color: fg),
          ),
        ),
      ],
    );

    final box = Material(
      color: fill,
      borderRadius: radius,
      child: InkWell(
        onTap: disabled ? null : () => onSelect!(item.id),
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
          height: ShellMoreSheet.rowHeight,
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

    if (disabled &&
        item.disabledReason != null &&
        item.disabledReason!.isNotEmpty) {
      child = AppTooltip(
        message: item.disabledReason!,
        child: child,
      );
    }

    return Semantics(
      key: ValueKey('shell-more-sheet-item-${item.id}'),
      button: true,
      enabled: !disabled,
      selected: selected,
      label: item.label,
      identifier: shellMoreSheetSemanticsIdentifier(item),
      excludeSemantics: true,
      // The exclusion drops the child InkWell actions; keep tap on the node.
      onTap: disabled ? null : () => onSelect!(item.id),
      child: child,
    );
  }
}
