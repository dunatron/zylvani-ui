import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/tokens/measure.dart';
import '../data/count_badge.dart';
import '../layout/app_scroll_row.dart';
import '../layout/zylvani_hit_area.dart';

/// Single tab definition for [AppTabs] and [AppTabBar].
class AppTab {
  const AppTab({
    required this.label,
    this.child,
    this.badge,
    this.id,

    /// Stable walk locator for this tab, e.g. `settings-tab-general`.
    this.semanticsIdentifier,
  });

  final String label;
  final Widget? child;
  final Widget? badge;

  /// Stable slug for [AppTabBar.semanticsIdentifierPrefix] derivation.
  final String? id;

  /// Playwright walk id (kebab-case).
  final String? semanticsIdentifier;
}

/// Underline tab labels. Use inside [SliverPinnedBar] when the bar must stay
/// visible while tab bodies scroll.
class AppTabBar extends StatelessWidget {
  const AppTabBar({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onChanged,
    this.semanticsIdentifierPrefix,
  });

  final List<AppTab> tabs;

  /// When set, tabs without [AppTab.semanticsIdentifier] use
  /// `$prefix-${AppTab.id}` when [AppTab.id] is set.
  final String? semanticsIdentifierPrefix;

  /// -1 leaves every tab unselected (for an unrepresented filter state).
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  /// Tabs never wrap. Overflow scrolls horizontally with edge fades, and the
  /// selected tab stays visible. Every page uses this same rule.
  static const compactBelow = 600.0;

  @override
  Widget build(BuildContext context) {
    assert(tabs.isNotEmpty, 'AppTabBar requires at least one tab');
    return _SingleRowTabBar(
      tabs: tabs,
      selectedIndex: selectedIndex.clamp(-1, tabs.length - 1),
      onChanged: onChanged,
      semanticsIdentifierPrefix: semanticsIdentifierPrefix,
    );
  }
}

/// Underline tab bar with dark SaaS styling. Prefer [AppTabBar] when the bar
/// must pin independently of the selected body.
class AppTabs extends StatelessWidget {
  const AppTabs({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onChanged,
    this.showBar = true,
    this.semanticsIdentifierPrefix,
  });

  final List<AppTab> tabs;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  /// False when [AppTabBar] is pinned above this body.
  final bool showBar;
  final String? semanticsIdentifierPrefix;

  @override
  Widget build(BuildContext context) {
    final spacing = context.zylvaniSpacing;

    assert(tabs.isNotEmpty, 'AppTabs requires at least one tab');
    final index = selectedIndex.clamp(0, tabs.length - 1);
    final child = tabs[index].child;
    assert(child != null, 'AppTabs requires each AppTab.child to be non-null');

    return LayoutBuilder(
      builder: (context, constraints) {
        final bar = showBar
            ? AppTabBar(
                tabs: tabs,
                selectedIndex: index,
                onChanged: onChanged,
                semanticsIdentifierPrefix: semanticsIdentifierPrefix,
              )
            : null;
        final gap = showBar
            ? SizedBox(height: spacing.s4)
            : const SizedBox.shrink();
        if (constraints.hasBoundedHeight && constraints.maxHeight.isFinite) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ?bar,
              gap,
              Expanded(child: child!),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [?bar, gap, child!],
        );
      },
    );
  }
}

class _SingleRowTabBar extends StatelessWidget {
  const _SingleRowTabBar({
    required this.tabs,
    required this.selectedIndex,
    required this.onChanged,
    this.semanticsIdentifierPrefix,
  });

  final List<AppTab> tabs;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final String? semanticsIdentifierPrefix;

  String? _tabSemanticsId(AppTab tab) {
    if (tab.semanticsIdentifier != null) return tab.semanticsIdentifier;
    final prefix = semanticsIdentifierPrefix;
    final slug = tab.id;
    if (prefix == null || slug == null) return null;
    return '$prefix-$slug';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    return Container(
      key: const ValueKey('app-tab-bar-single-row'),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < AppTabBar.compactBelow;
          final inset = compact ? ZylvaniSpace.md : 0.0;
          final gap = compact ? 0.0 : spacing.s6;
          return Semantics(
            container: true,
            explicitChildNodes: true,
            child: ClipRect(
              child: AppScrollRow(
                key: const ValueKey('app-tab-bar-scroll'),
                inset: inset,
                spacing: gap,
                selectedIndex: selectedIndex < 0 ? null : selectedIndex,
                // tabBar goes on the Row inside the scroll view, so its
                // direct semantic children are the tabs.
                semanticsRole: SemanticsRole.tabBar,
                children: [
                  for (var i = 0; i < tabs.length; i++)
                    _TabLabel(
                      label: tabs[i].label,
                      badge: tabs[i].badge,
                      selected: i == selectedIndex,
                      compact: compact,
                      onTap: () => onChanged(i),
                      wrapHitArea: compact,
                      semanticsIdentifier: _tabSemanticsId(tabs[i]),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

String tabSemanticsLabel(String label, Widget? badge) {
  if (badge is CountBadge) {
    return '$label, ${badge.count}';
  }
  if (badge is Text) {
    final text = badge.data?.trim();
    if (text != null && text.isNotEmpty) {
      return '$label, $text';
    }
  }
  return label;
}

class _TabLabel extends StatelessWidget {
  const _TabLabel({
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge,
    this.compact = false,
    this.wrapHitArea = false,
    this.semanticsIdentifier,
  });

  final String label;
  final Widget? badge;
  final bool selected;
  final VoidCallback onTap;

  /// Tight sides and count gap, for a [AppTabBar] bar on a phone.
  final bool compact;

  /// Phone: 44×44 hit area around the visual label.
  final bool wrapHitArea;
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final typography = context.zylvaniTypography;

    final semanticsLabel = tabSemanticsLabel(label, badge);
    final tab = Semantics(
      role: SemanticsRole.tab,
      selected: selected,
      label: semanticsLabel,
      identifier: semanticsIdentifier,
      excludeSemantics: true,
      // The exclusion drops the child InkWell actions; keep tap on the node.
      onTap: onTap,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              onTap();
              return null;
            },
          ),
        },
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Padding(
            // s2 sides keep seven tabs (project settings) on one row at
            // 1280px; compact uses s1 so five issue inbox labels fit at 390.
            padding: EdgeInsets.fromLTRB(
              compact ? spacing.s1 : spacing.s2,
              spacing.s3,
              compact ? spacing.s1 : spacing.s2,
              0,
            ),
            child: IntrinsicWidth(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        label,
                        softWrap: false,
                        maxLines: 1,
                        overflow: TextOverflow.clip,
                        style: typography.label.copyWith(
                          color: selected ? colors.fg : colors.fgMuted,
                        ),
                      ),
                      if (badge != null) ...[
                        SizedBox(width: compact ? spacing.s1 : spacing.s2),
                        DefaultTextStyle.merge(
                          style: typography.caption.copyWith(
                            color: colors.fgSubtle,
                          ),
                          child: IconTheme.merge(
                            data: IconThemeData(color: colors.fgSubtle),
                            child: badge!,
                          ),
                        ),
                      ],
                    ],
                  ),
                  SizedBox(height: spacing.s3),
                  // Indicator follows the label, not the padded hit area,
                  // so the last tab cannot overshoot the bar by s2 (~8 px).
                  Container(
                    height: 1,
                    color: selected ? colors.fg : Colors.transparent,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (!wrapHitArea) return tab;
    return ZylvaniHitArea(min: ZylvaniMeasure.hitTarget, child: tab);
  }
}
