import 'package:flutter/material.dart';

import '../../foundation/zylvani_reduce_motion.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../theme/tokens/breakpoints.dart';

/// Mobile-first collapsible filter chrome bar.
///
/// On wide viewports (`width >= collapseBreakpoint`, defaulting to
/// [ZylvaniBreakpoints.compactMax] = 720px), [child] stays continuously
/// expanded. On narrow viewports, it collapses into a compact toggle pill with
/// an optional active-filter count badge and expands smoothly on demand.
class AppCollapsibleFilterBar extends StatefulWidget {
  /// Creates a responsive collapsible filter bar.
  const AppCollapsibleFilterBar({
    super.key,
    required this.child,
    this.activeFilterCount = 0,
    this.label = 'Filters',
    this.icon = Icons.tune_rounded,
    this.collapseBreakpoint = ZylvaniBreakpoints.compactMax,
    this.initiallyExpandedOnCompact = false,
    this.expanded,
    this.onExpandedChanged,
    this.onClearAll,
    this.clearLabel = 'Clear',
    this.trailing,
    this.padding,
    this.semanticsIdentifier,
  }) : assert(activeFilterCount >= 0, 'activeFilterCount must be non-negative');

  /// Filter controls rendered directly on wide viewports and inside the
  /// expandable tray on narrow viewports.
  final Widget child;

  /// Number of currently active filters; shown as a badge when > 0.
  final int activeFilterCount;

  /// Label displayed on the compact toggle pill.
  final String label;

  /// Leading icon displayed on the compact toggle pill.
  final IconData icon;

  /// Viewport width below which the bar collapses to a toggle pill.
  final double collapseBreakpoint;

  /// Initial expansion state on compact viewports when [expanded] is null.
  final bool initiallyExpandedOnCompact;

  /// Optional controlled expansion state for compact viewports.
  final bool? expanded;

  /// Called when the compact toggle pill is tapped.
  final ValueChanged<bool>? onExpandedChanged;

  /// Optional callback to clear all active filters when [activeFilterCount] > 0.
  final VoidCallback? onClearAll;

  /// Label for the clear button.
  final String clearLabel;

  /// Optional trailing widget kept visible on the compact bar row (e.g., sort
  /// or refresh control) and rendered beside [child] on wide viewports.
  final Widget? trailing;

  /// Optional outer padding.
  final EdgeInsetsGeometry? padding;

  /// Optional accessibility/test identifier.
  final String? semanticsIdentifier;

  @override
  State<AppCollapsibleFilterBar> createState() =>
      _AppCollapsibleFilterBarState();
}

class _AppCollapsibleFilterBarState extends State<AppCollapsibleFilterBar> {
  late bool _localExpanded;

  @override
  void initState() {
    super.initState();
    _localExpanded = widget.initiallyExpandedOnCompact;
  }

  bool get _isExpanded => widget.expanded ?? _localExpanded;

  void _toggle() {
    final next = !_isExpanded;
    if (widget.expanded == null) {
      setState(() => _localExpanded = next);
    }
    widget.onExpandedChanged?.call(next);
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final spacing = theme.spacing;
    final radii = theme.radii;
    final typography = theme.typography;
    final reduceMotion = zylvaniReduceMotionOf(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < widget.collapseBreakpoint;

        Widget content;
        if (!isCompact) {
          content = widget.trailing == null
              ? widget.child
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(child: widget.child),
                    SizedBox(width: spacing.s2),
                    widget.trailing!,
                  ],
                );
        } else {
          final hasActive = widget.activeFilterCount > 0;
          final expanded = _isExpanded;
          content = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  // The toggle and clear action share the space left of
                  // [trailing]; the toggle shrinks (and its label ellipsizes)
                  // when large text would otherwise overflow a narrow bar.
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: _toggle,
                              borderRadius: BorderRadius.circular(radii.full),
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: spacing.s3,
                                  vertical: spacing.s1 + 2,
                                ),
                                decoration: BoxDecoration(
                                  color: expanded || hasActive
                                      ? colors.raised
                                      : colors.surface,
                                  borderRadius: BorderRadius.circular(
                                    radii.full,
                                  ),
                                  border: Border.all(
                                    color: hasActive
                                        ? colors.accent
                                        : colors.border,
                                  ),
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        widget.icon,
                                        size: 14,
                                        color: hasActive
                                            ? colors.accent
                                            : colors.textMuted,
                                      ),
                                      SizedBox(width: spacing.s1 + 2),
                                      Text(
                                        widget.label,
                                        maxLines: 1,
                                        style: typography.labelSm.copyWith(
                                          color: colors.text,
                                        ),
                                      ),
                                      if (hasActive) ...[
                                        SizedBox(width: spacing.s1 + 2),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 1,
                                          ),
                                          decoration: BoxDecoration(
                                            color: colors.accent,
                                            borderRadius: BorderRadius.circular(
                                              radii.full,
                                            ),
                                          ),
                                          child: Text(
                                            '${widget.activeFilterCount}',
                                            style: typography.captionStrong
                                                .copyWith(
                                                  color: colors.accentInk,
                                                  fontSize: 11,
                                                ),
                                          ),
                                        ),
                                      ],
                                      SizedBox(width: spacing.s1),
                                      Icon(
                                        expanded
                                            ? Icons.keyboard_arrow_up_rounded
                                            : Icons.keyboard_arrow_down_rounded,
                                        size: 16,
                                        color: colors.textMuted,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (hasActive && widget.onClearAll != null) ...[
                          SizedBox(width: spacing.s2),
                          Flexible(
                            child: TextButton(
                              onPressed: widget.onClearAll,
                              style: TextButton.styleFrom(
                                foregroundColor: colors.textMuted,
                                padding: EdgeInsets.symmetric(
                                  horizontal: spacing.s2,
                                  vertical: spacing.s1,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: Text(
                                widget.clearLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: typography.captionStrong.copyWith(
                                  color: colors.textMuted,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (widget.trailing != null) ...[
                    SizedBox(width: spacing.s2),
                    Flexible(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: widget.trailing!,
                      ),
                    ),
                  ],
                ],
              ),
              AnimatedSize(
                duration: reduceMotion ? Duration.zero : theme.motion.fast,
                curve: theme.motion.standard,
                alignment: Alignment.topCenter,
                child: expanded
                    ? Padding(
                        padding: EdgeInsets.only(top: spacing.s2),
                        child: Container(
                          padding: EdgeInsets.all(spacing.s3),
                          decoration: BoxDecoration(
                            color: colors.surface,
                            borderRadius: BorderRadius.circular(radii.md),
                            border: Border.all(color: colors.border),
                          ),
                          child: widget.child,
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          );
        }

        if (widget.padding != null) {
          content = Padding(padding: widget.padding!, child: content);
        }

        if (widget.semanticsIdentifier != null) {
          content = Semantics(
            identifier: widget.semanticsIdentifier,
            container: true,
            child: content,
          );
        }

        return content;
      },
    );
  }
}
