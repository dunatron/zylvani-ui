import 'package:flutter/material.dart';

import '../../theme/tokens/measure.dart';
import '../buttons/app_button_variant.dart';

/// How a [PageAction] appears in [PageActionBar] when there is room.
enum PageActionDisplay {
  /// Labeled [AppButton]. Collapses before icon actions.
  labeled,

  /// Icon-only control with [label] as the tooltip.
  icon,

  /// Always lives in the overflow menu.
  overflowOnly,
}

/// Main-axis alignment for [PageActionBar].
enum PageActionAlign { start, end }

/// Descriptor for a page-header command. The bar measures width and packs;
/// leftover commands go to [AppOverflowMenu].
class PageAction {
  const PageAction({
    required this.label,
    this.onPressed,
    this.icon,
    this.iconWidget,
    this.variant = AppButtonVariant.secondary,
    this.size = AppButtonSize.md,
    this.display = PageActionDisplay.labeled,
    this.pinned = false,
    this.priority = 1,
    this.keepLabel = false,
    this.group,
    this.danger = false,
    this.loading = false,
    this.onSplit,
    this.child,
    this.childWidth,
    this.fill = false,
    this.outlined = false,
    this.actionKey,
    this.focusNode,
    this.semanticsIdentifier,
  }) : assert(icon == null || iconWidget == null),
       assert(child == null || childWidth != null);

  /// Custom control (live toggle, range selector, header chip). Unpinned
  /// children can overflow into More. A pinned custom child with [icon]
  /// or [iconWidget] stays labelled until the header decides the title
  /// would drop below its floor (Fix with your agent).
  factory PageAction.custom({
    required Widget child,
    required String label,
    required double width,
    VoidCallback? onPressed,
    bool pinned = false,
    int priority = 1,
    bool keepLabel = false,
    String? group,
    IconData? icon,
    Widget? iconWidget,
    String? semanticsIdentifier,
  }) {
    return PageAction(
      label: label,
      onPressed: onPressed,
      icon: icon,
      iconWidget: iconWidget,
      pinned: pinned,
      priority: priority,
      keepLabel: keepLabel,
      child: child,
      childWidth: width,
      group: group,
      semanticsIdentifier: semanticsIdentifier,
    );
  }

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Widget? iconWidget;
  final AppButtonVariant variant;

  /// Control size. Default [AppButtonSize.md]; may be [AppButtonSize.compact]
  /// for 36px desktop toolbars (typography / pad / icon match md).
  final AppButtonSize size;
  final PageActionDisplay display;
  final bool pinned;

  /// Lower stays on the row longer. 0 is the primary.
  final int priority;

  /// Stay labelled, or move straight to the menu. Never icon-only.
  final bool keepLabel;
  final String? group;
  final bool danger;
  final bool loading;

  /// Joined chevron beside the labelled button.
  final VoidCallback? onSplit;
  final Widget? child;
  final double? childWidth;

  /// Stretch this command across leftover width. Issue detail does this for
  /// Resolve on a phone.
  final bool fill;

  /// Bordered icon face, used for the phone Investigate button.
  final bool outlined;
  final Key? actionKey;
  final FocusNode? focusNode;

  /// Stable walk id for this command (kebab-case).
  final String? semanticsIdentifier;

  PageAction copyWith({
    PageActionDisplay? display,
    bool? pinned,
    int? priority,
    bool? keepLabel,
  }) {
    return PageAction(
      label: label,
      onPressed: onPressed,
      icon: icon,
      iconWidget: iconWidget,
      variant: variant,
      size: size,
      display: display ?? this.display,
      pinned: pinned ?? this.pinned,
      priority: priority ?? this.priority,
      keepLabel: keepLabel ?? this.keepLabel,
      group: group,
      danger: danger,
      loading: loading,
      onSplit: onSplit,
      child: child,
      childWidth: childWidth,
      fill: fill,
      outlined: outlined,
      actionKey: actionKey,
      focusNode: focusNode,
      semanticsIdentifier: semanticsIdentifier,
    );
  }
}

/// Result of [packPageActions].
class PackedPageActions {
  const PackedPageActions({
    required this.visible,
    required this.overflow,
  });

  /// Actions shown on the single toolbar row. Never a second band.
  final List<PageAction> visible;

  /// Actions shown only in More.
  final List<PageAction> overflow;
}

/// Width-aware packer. A breakpoint never hides a label. Collapse by
/// measured width only: labelled → icon (when it has one and [PageAction.keepLabel]
/// is false) → overflow. Lower priority leaves first; later ties leave first.
PackedPageActions packPageActions({
  required List<PageAction> actions,
  required double maxWidth,
  required double gap,
  required double moreWidth,
  required double Function(PageAction action) widthOf,
}) {
  if (actions.isEmpty) {
    return const PackedPageActions(
      visible: [],
      overflow: [],
    );
  }

  final overflow = <PageAction>[
    for (final action in actions)
      if (action.display == PageActionDisplay.overflowOnly) action,
  ];
  final visible = <PageAction>[
    for (final action in actions)
      if (action.display != PageActionDisplay.overflowOnly) action,
  ];

  bool fits(List<PageAction> vis, List<PageAction> ov) {
    if (vis.isEmpty) {
      return ov.isEmpty || moreWidth <= maxWidth;
    }
    var total = 0.0;
    for (var i = 0; i < vis.length; i++) {
      if (i > 0) total += gap;
      total += widthOf(vis[i]);
    }
    if (ov.isNotEmpty) {
      total += gap + moreWidth;
    }
    return total <= maxWidth + ZylvaniMeasure.fitEpsilon;
  }

  int? iconCandidate(List<PageAction> vis) {
    int? best;
    var bestScore = -0x7fffffff;
    for (var i = 0; i < vis.length; i++) {
      final action = vis[i];
      if (action.display != PageActionDisplay.labeled) continue;
      if (action.keepLabel) continue;
      if (action.icon == null && action.iconWidget == null) continue;
      // Pinned (Fix) stays labelled after unpinned overflow. The header
      // icon-collapses it only when the title TEXT would drop below
      // its floor.
      if (action.pinned) continue;
      // Higher priority number leaves first; later index wins a tie.
      final score = action.priority * 1000 + i;
      if (best == null || score > bestScore) {
        best = i;
        bestScore = score;
      }
    }
    return best;
  }

  int? overflowCandidate(List<PageAction> vis) {
    int? best;
    var bestScore = -0x7fffffff;
    for (var i = 0; i < vis.length; i++) {
      final action = vis[i];
      if (action.pinned) continue;
      final score = action.priority * 1000 + i;
      if (best == null || score > bestScore) {
        best = i;
        bestScore = score;
      }
    }
    return best;
  }

  int? pinnedIconCandidate(List<PageAction> vis) {
    int? best;
    var bestScore = -0x7fffffff;
    for (var i = 0; i < vis.length; i++) {
      final action = vis[i];
      if (!action.pinned) continue;
      if (action.display != PageActionDisplay.labeled) continue;
      if (action.keepLabel) continue;
      if (action.icon == null && action.iconWidget == null) continue;
      final score = action.priority * 1000 + i;
      if (best == null || score > bestScore) {
        best = i;
        bestScore = score;
      }
    }
    return best;
  }

  while (!fits(visible, overflow)) {
    final iconAt = iconCandidate(visible);
    if (iconAt != null) {
      visible[iconAt] = visible[iconAt].copyWith(
        display: PageActionDisplay.icon,
      );
      continue;
    }
    final leaveAt = overflowCandidate(visible);
    if (leaveAt != null) {
      overflow.add(visible.removeAt(leaveAt));
      continue;
    }
    // Last resort: icon-collapse pinned (Fix) after unpinned have
    // overflowed. Never park a custom child on a second Wrap row.
    final pinnedIconAt = pinnedIconCandidate(visible);
    if (pinnedIconAt != null) {
      visible[pinnedIconAt] = visible[pinnedIconAt].copyWith(
        display: PageActionDisplay.icon,
      );
      continue;
    }
    break;
  }

  overflow.sort(
    (a, b) => actions.indexOf(a).compareTo(actions.indexOf(b)),
  );

  return PackedPageActions(
    visible: visible,
    overflow: overflow,
  );
}

/// Tells a custom [PageAction.child] whether the packer collapsed it
/// to an icon so the child can keep its own menu in that mode.
/// Off-screen overflow slot: semantics for capture and [Tooltip] for tests.
class PageActionOverflowProbe extends StatelessWidget {
  const PageActionOverflowProbe({super.key, required this.action});

  final PageAction action;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: action.label,
      child: Semantics(
        button: true,
        label: action.label,
        identifier: action.semanticsIdentifier,
        enabled: action.onPressed != null && !action.loading,
        child: const SizedBox(width: 1, height: 1),
      ),
    );
  }
}

class PageActionDisplayScope extends InheritedWidget {
  const PageActionDisplayScope({
    super.key,
    required this.display,
    required super.child,
  });

  final PageActionDisplay display;

  static PageActionDisplay? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<PageActionDisplayScope>()
        ?.display;
  }

  @override
  bool updateShouldNotify(PageActionDisplayScope old) => display != old.display;
}
