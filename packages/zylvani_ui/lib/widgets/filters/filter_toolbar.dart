import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/zylvani_tokens.dart';
import '../../theme/tokens/measure.dart';
import '../buttons/app_button.dart';
import '../layout/zylvani_popover.dart';
import '../buttons/app_button_variant.dart';

/// Which chips sit on the [FilterToolbar] row vs the Filters overflow.
class FilterToolbarPack {
  const FilterToolbarPack({
    required this.visibleStart,
    required this.total,
  });

  /// First index still on the row. Chips before this are in overflow.
  final int visibleStart;
  final int total;

  int get overflowCount => visibleStart;
  bool get hasOverflow => overflowCount > 0;
}

/// One measured filter row. Chips that do not fit move into a
/// `Filters (n)` overflow; the visible row never clips mid-chip.
/// Overflow starts at the left so Time range stays visible longest.
///
/// With [foldAll] every child lives in the overflow at every width, so the
/// row is just the `Filters (n)` button.
@Deprecated('Use AppFilterBar instead; will be removed in v1.0.0.')
class FilterToolbar extends StatelessWidget {
  const FilterToolbar({
    super.key,
    required this.children,
    required this.itemWidths,
    this.onOpenFilters,
    this.filtersLabel = 'Filters',
    this.foldAll = false,
    this.active,
    this.sectionLabels,
  }) : assert(children.length == itemWidths.length),
       assert(active == null || active.length == children.length),
       assert(sectionLabels == null || sectionLabels.length == children.length);

  final List<Widget> children;
  final List<double> itemWidths;
  final VoidCallback? onOpenFilters;
  final String filtersLabel;

  /// Put every child in the overflow, whatever the width.
  final bool foldAll;

  /// Which children currently hold a filter value. The n in `Filters (n)`
  /// counts the folded children that are active, so a clean load reads
  /// plain `Filters`. Null means none are active.
  final List<bool>? active;

  /// Optional heading per child, shown above it in the overflow popover.
  final List<String>? sectionLabels;

  static String overflowLabel(int count, {String filtersLabel = 'Filters'}) {
    return count <= 0 ? filtersLabel : '$filtersLabel ($count)';
  }

  /// Overflow from the start so later chips (Environment, Time range)
  /// stay on the row. [overflowButtonWidth] is the measured `Filters (n)`.
  static FilterToolbarPack pack({
    required List<double> itemWidths,
    required double maxWidth,
    required double gap,
    required double Function(int overflowCount) overflowButtonWidth,
  }) {
    final total = itemWidths.length;
    if (!maxWidth.isFinite || maxWidth <= 0) {
      return FilterToolbarPack(visibleStart: total, total: total);
    }

    double visibleWidth(int start) {
      if (start >= total) return 0;
      var width = 0.0;
      for (var i = start; i < total; i++) {
        if (i > start) width += gap;
        width += itemWidths[i];
      }
      return width;
    }

    for (var start = 0; start <= total; start++) {
      final overflow = start;
      final button = overflow == 0 ? 0.0 : overflowButtonWidth(overflow);
      var width = visibleWidth(start);
      if (overflow > 0 && start < total) {
        width += gap + button;
      } else if (overflow > 0) {
        width = button;
      }
      if (width <= maxWidth + ZylvaniMeasure.fitEpsilon) {
        return FilterToolbarPack(visibleStart: start, total: total);
      }
    }
    return FilterToolbarPack(visibleStart: total, total: total);
  }

  static double measureOverflowButton(
    BuildContext context,
    int count, {
    String filtersLabel = 'Filters',
  }) {
    final spacing = context.zylvaniSpacing;
    final painter = TextPainter(
      text: TextSpan(
        text: overflowLabel(count, filtersLabel: filtersLabel),
        style: context.zylvaniTypography.labelSm,
      ),
      maxLines: 1,
      textDirection: TextDirection.ltr,
    )..layout();
    return painter.width.ceilToDouble() + spacing.s3 * 2 + 2;
  }

  @override
  Widget build(BuildContext context) {
    final spacing = context.zylvaniSpacing;
    final gap = spacing.s2;
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 0.0;
        int activeIn(Iterable<int> indices) {
          final flags = active;
          if (flags == null) return 0;
          return indices.where((i) => flags[i]).length;
        }

        final packed = foldAll
            ? FilterToolbarPack(
                visibleStart: children.length,
                total: children.length,
              )
            : pack(
                itemWidths: itemWidths,
                maxWidth: maxWidth,
                gap: gap,
                overflowButtonWidth: (count) => measureOverflowButton(
                  context,
                  activeIn(Iterable<int>.generate(count)),
                  filtersLabel: filtersLabel,
                ),
              );
        final overflowCount = packed.overflowCount;
        final visible = [
          for (var i = packed.visibleStart; i < children.length; i++) i,
        ];
        final overflow = [for (var i = 0; i < packed.visibleStart; i++) i];
        final shownCount = activeIn(overflow);

        Widget chipRow(List<int> indices) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < indices.length; i++) ...[
                if (i > 0) SizedBox(width: gap),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: itemWidths[indices[i]],
                  ),
                  child: children[indices[i]],
                ),
              ],
            ],
          );
        }

        final overflowButton = overflowCount == 0
            ? null
            : _OverflowButton(
                label: overflowLabel(shownCount, filtersLabel: filtersLabel),
                onOpenFilters: visible.isEmpty ? onOpenFilters : null,
                overflowChildren: [
                  for (final i in overflow)
                    _OverflowSection(
                      label: sectionLabels?[i],
                      child: SizedBox(
                        width: itemWidths[i],
                        child: children[i],
                      ),
                    ),
                ],
              );

        Widget row;
        if (visible.isEmpty) {
          row = overflowButton ?? const SizedBox.shrink();
        } else if (overflowButton == null) {
          row = chipRow(visible);
        } else {
          row = Row(
            mainAxisAlignment: MainAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              chipRow(visible),
              SizedBox(width: gap),
              overflowButton,
            ],
          );
        }

        final rowWidth = _rowWidth(
          visible: visible,
          overflowCount: overflowCount,
          gap: gap,
          buttonWidth: overflowCount == 0
              ? 0
              : measureOverflowButton(
                  context,
                  shownCount,
                  filtersLabel: filtersLabel,
                ),
        );
        final scrolls =
            maxWidth > 0 && rowWidth > maxWidth + ZylvaniMeasure.fitEpsilon;
        Widget child = row;
        if (scrolls) {
          child = _FadeEdge(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: row,
            ),
          );
        }

        final aligned = Align(
          alignment: Alignment.centerLeft,
          widthFactor: 1,
          child: child,
        );
        if (maxWidth <= 0) return aligned;
        return ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: aligned,
        );
      },
    );
  }

  double _rowWidth({
    required List<int> visible,
    required int overflowCount,
    required double gap,
    required double buttonWidth,
  }) {
    var width = 0.0;
    if (overflowCount > 0) width += buttonWidth;
    for (var i = 0; i < visible.length; i++) {
      if (width > 0) width += gap;
      width += itemWidths[visible[i]];
    }
    return width;
  }
}

class _OverflowButton extends StatelessWidget {
  const _OverflowButton({
    required this.label,
    required this.overflowChildren,
    this.onOpenFilters,
  });

  final String label;
  final List<Widget> overflowChildren;
  final VoidCallback? onOpenFilters;

  @override
  Widget build(BuildContext context) {
    final button = AppButton(
      key: const ValueKey('filter-toolbar-overflow'),
      label: label,
      size: AppButtonSize.sm,
      variant: AppButtonVariant.secondary,
      onPressed: onOpenFilters,
    );
    if (onOpenFilters != null || overflowChildren.isEmpty) {
      return button;
    }
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final spacing = context.zylvaniSpacing;
    // Standard popover: 1px border token, md radius, shared e2 shadow, M3
    // menu elevation off (ZylvaniPopoverPanel).
    return MenuAnchor(
      consumeOutsideTap: true,
      style: zylvaniPopoverMenuStyle,
      builder: (context, controller, _) {
        return AppButton(
          key: const ValueKey('filter-toolbar-overflow'),
          label: label,
          size: AppButtonSize.sm,
          variant: AppButtonVariant.secondary,
          onPressed: () {
            if (controller.isOpen) {
              controller.close();
            } else {
              controller.open();
            }
          },
        );
      },
      menuChildren: [
        Padding(
          // Room for the shadow inside the menu overlay.
          padding: EdgeInsets.fromLTRB(
            spacing.s2,
            spacing.s1,
            spacing.s2,
            spacing.s3,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: ZylvaniMeasure.field),
            child: DecoratedBox(
              key: const ValueKey('filter-toolbar-popover'),
              decoration: BoxDecoration(
                color: colors.bgRaised,
                borderRadius: radii.mdAll,
                border: Border.all(color: colors.border),
                boxShadow: context.zylvaniElevation.e2,
              ),
              child: Material(
                type: MaterialType.transparency,
                child: Padding(
                  padding: EdgeInsets.all(spacing.s3),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < overflowChildren.length; i++) ...[
                        if (i > 0) SizedBox(height: spacing.s3),
                        overflowChildren[i],
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// One child in the overflow popover, with an optional small heading.
class _OverflowSection extends StatelessWidget {
  const _OverflowSection({required this.child, this.label});

  final String? label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final label = this.label;
    if (label == null) return child;
    final colors = context.zylvaniColors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: context.zylvaniTypography.labelSm.copyWith(
            color: colors.fgMuted,
          ),
        ),
        SizedBox(height: context.zylvaniSpacing.s1),
        child,
      ],
    );
  }
}

/// Fade the trailing edge of a filter scroller so a clipped chip is obvious.
class _FadeEdge extends StatelessWidget {
  const _FadeEdge({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final mask = context.zylvaniColors.fg;
    return ShaderMask(
      shaderCallback: (rect) {
        return LinearGradient(
          colors: [
            mask,
            mask,
            mask.withValues(alpha: 0),
          ],
          stops: const [0, 0.85, 1],
        ).createShader(rect);
      },
      blendMode: BlendMode.dstIn,
      child: child,
    );
  }
}
