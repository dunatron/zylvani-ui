import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../foundation/app_icons.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/zylvani_tokens.dart';
import '../../theme/tokens/measure.dart';
import '../data/count_badge.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../feedback/zylvani_list_skeleton.dart';
import '../layout/zylvani_layout.dart';
import 'shell_a11y.dart';
import 'shell_nav_models.dart';
import '../overlays/app_tooltip.dart';

/// Context submenu beside the rail (220 wide).
///
/// Header (typically [SubmenuOrgSwitcher]), module [title], primary [items],
/// headed [sections], optional saved-views block (loading / empty / items),
/// and a usage footer (`Pro · 61% of events`) that links to Billing.
class ShellSubmenu extends StatelessWidget {
  const ShellSubmenu({
    super.key,
    required this.title,
    this.header,
    this.items = const [],
    this.sections = const [],
    this.savedHeading,
    this.savedItems = const [],
    this.savedLoading = false,
    this.planName,
    this.usagePercent,
    this.usageUnit = 'of events',
    this.onSelect,
    this.onBillingTap,
    this.forcedStates,
    this.forcedStatesItemId,
  });

  /// Module title under the header (Home, Issues, …).
  final String title;

  /// Usually a [SubmenuOrgSwitcher].
  final Widget? header;

  /// Unsectioned destinations under [title].
  final List<ShellNavItem> items;

  /// Grouped destinations with caption headings.
  final List<ShellNavSection> sections;

  /// When non-null, shows the saved-views block (loading / empty / items).
  final String? savedHeading;

  final List<ShellNavItem> savedItems;
  final bool savedLoading;

  /// Plan label in the footer (e.g. `Pro`). Null hides the footer.
  final String? planName;

  /// Usage as a whole percent. Over-quota tone at `>= 100`.
  final int? usagePercent;

  /// Unit after the percent (default `of events`).
  final String usageUnit;

  final ValueChanged<String>? onSelect;
  final VoidCallback? onBillingTap;

  /// Catalogue-only states for one nav row.
  final Set<WidgetState>? forcedStates;

  /// Item id that receives [forcedStates]. Defaults to the selected item.
  final String? forcedStatesItemId;

  static const width = ZylvaniMeasure.submenu;

  static const _emptySavedCopy = 'No saved views';

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final typography = context.zylvaniTypography;
    final forcedId = forcedStatesItemId ?? _selectedId();

    return Semantics(
      container: true,
      explicitChildNodes: true,
      role: SemanticsRole.navigation,
      label: 'Section navigation',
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
              padding: EdgeInsets.fromLTRB(
                spacing.s2 + spacing.s0_5,
                spacing.s2 + spacing.s0_5,
                spacing.s2 + spacing.s0_5,
                spacing.s0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (header != null) ...[
                    header!,
                    SizedBox(height: spacing.s2),
                    Divider(
                      height: 1,
                      thickness: 1,
                      color: colors.borderSubtle,
                    ),
                    SizedBox(height: spacing.s1),
                  ],
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      spacing.s2,
                      spacing.s2 + spacing.s0_5,
                      spacing.s2,
                      spacing.s1 + spacing.s0_5,
                    ),
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: typography.title.copyWith(color: colors.fg),
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.zero,
                      children: [
                        for (final item in items)
                          _SubmenuItem(
                            item: item,
                            onSelect: onSelect,
                            forcedStates: item.id == forcedId
                                ? forcedStates
                                : null,
                          ),
                        for (final section in sections) ...[
                          _SectionHeading(label: section.heading),
                          for (final item in section.items)
                            _SubmenuItem(
                              item: item,
                              onSelect: onSelect,
                              forcedStates: item.id == forcedId
                                  ? forcedStates
                                  : null,
                            ),
                        ],
                        if (savedHeading != null) ...[
                          _SectionHeading(label: savedHeading!),
                          if (savedLoading)
                            _SavedViewsSkeleton(spacing: spacing)
                          else if (savedItems.isEmpty)
                            Padding(
                              padding: EdgeInsets.fromLTRB(
                                spacing.s2,
                                spacing.s1,
                                spacing.s2,
                                spacing.s2,
                              ),
                              child: Text(
                                _emptySavedCopy,
                                style: typography.caption.copyWith(
                                  color: colors.fgSubtle,
                                ),
                              ),
                            )
                          else
                            for (final item in savedItems)
                              _SubmenuItem(
                                item: item,
                                onSelect: onSelect,
                                forcedStates: item.id == forcedId
                                    ? forcedStates
                                    : null,
                              ),
                        ],
                      ],
                    ),
                  ),
                  if (planName != null && usagePercent != null)
                    _UsageFooter(
                      planName: planName!,
                      usagePercent: usagePercent!,
                      usageUnit: usageUnit,
                      onBillingTap: onBillingTap,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String? _selectedId() {
    for (final item in items) {
      if (item.selected) return item.id;
    }
    for (final section in sections) {
      for (final item in section.items) {
        if (item.selected) return item.id;
      }
    }
    for (final item in savedItems) {
      if (item.selected) return item.id;
    }
    return null;
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final typography = context.zylvaniTypography;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        spacing.s2,
        spacing.s4,
        spacing.s2,
        spacing.s1,
      ),
      child: Semantics(
        header: true,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: typography.captionStrong.copyWith(color: colors.fgSubtle),
        ),
      ),
    );
  }
}

class _SavedViewsSkeleton extends StatelessWidget {
  const _SavedViewsSkeleton({required this.spacing});

  final ZylvaniSpacing spacing;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: (spacing.s8 + spacing.s0_5) * 3,
      child: CustomScrollView(
        physics: const NeverScrollableScrollPhysics(),
        slivers: [
          ZylvaniListSkeleton(
            itemCount: 3,
            itemBuilder: (context, index) {
              return Padding(
                padding: EdgeInsets.only(
                  left: spacing.s2,
                  right: spacing.s2,
                  bottom: spacing.s0_5,
                ),
                child: SizedBox(
                  height: spacing.s8,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Bone(
                      width: 120 - (index * 16),
                      height: spacing.s3,
                      borderRadius: context.zylvaniRadii.smAll,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SubmenuItem extends StatelessWidget {
  const _SubmenuItem({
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

    final count = item.count;
    final showCount = count != null && count > 0;
    final content = Row(
      children: [
        Icon(item.icon, size: 16, color: fg),
        SizedBox(width: spacing.s2),
        Expanded(
          child: Text(
            item.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: (selected ? typography.bodyStrong : typography.body)
                .copyWith(color: fg),
          ),
        ),
        if (showCount)
          SizedBox(
            width: ZylvaniMeasure.submenuCountWidth,
            child: Align(
              alignment: Alignment.centerRight,
              child: CountBadge(count),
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
          height: spacing.s8,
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

    return Padding(
      padding: EdgeInsets.only(bottom: 1),
      child: Semantics(
        key: ValueKey('shell-submenu-item-${item.id}'),
        button: true,
        enabled: !disabled,
        selected: selected,
        label: item.label,
        identifier: shellSubmenuSemanticsIdentifier(item),
        excludeSemantics: true,
        // The exclusion drops the child InkWell actions; keep tap on the node.
        onTap: disabled ? null : () => onSelect!(item.id),
        child: child,
      ),
    );
  }
}

class _UsageFooter extends StatelessWidget {
  const _UsageFooter({
    required this.planName,
    required this.usagePercent,
    required this.usageUnit,
    this.onBillingTap,
  });

  final String planName;
  final int usagePercent;
  final String usageUnit;
  final VoidCallback? onBillingTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final spacing = context.zylvaniSpacing;
    final typography = context.zylvaniTypography;
    final overQuota = usagePercent >= 100;
    final tone = overQuota ? colors.dangerFg : colors.fgSubtle;
    final label = '$planName · $usagePercent% $usageUnit';

    final content = Row(
      children: [
        Icon(AppIcons.speedOutlined, size: 14, color: tone),
        SizedBox(width: spacing.s2),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: typography.caption.copyWith(color: tone),
          ),
        ),
      ],
    );

    final padded = Padding(padding: EdgeInsets.all(spacing.s2), child: content);

    final Widget body;
    if (onBillingTap == null) {
      body = padded;
    } else {
      body = Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onBillingTap,
          borderRadius: radii.smAll,
          splashFactory: NoSplash.splashFactory,
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          focusColor: Colors.transparent,
          hoverColor: context.zylvaniHoverEnabled ? null : Colors.transparent,
          overlayColor: ZylvaniStates.overlay(colors),
          child: padded,
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.borderSubtle)),
      ),
      child: Semantics(
        key: const ValueKey('shell-submenu-usage-footer'),
        button: onBillingTap != null,
        label: '$label. Billing',
        excludeSemantics: true,
        // The exclusion drops the child InkWell actions; keep tap on the node.
        onTap: onBillingTap,
        child: body,
      ),
    );
  }
}
