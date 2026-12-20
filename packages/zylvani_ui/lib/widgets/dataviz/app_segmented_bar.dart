import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../foundation/zylvani_reduce_motion.dart';
import 'app_chart_state.dart';

/// A single proportional slice inside [AppSegmentedBar].
class AppSegmentedBarSegment {
  const AppSegmentedBarSegment({
    required this.label,
    required this.value,
    this.color,
    this.formattedValue,
  }) : assert(value >= 0, 'Segment value must be non-negative');

  final String label;
  final double value;
  final Color? color;
  final String? formattedValue;
}

/// Horizontal proportional breakdown bar (storage, token budget, pipeline mix)
/// with 220ms animated segment widths, interactive hover highlight, and inline
/// tabular legend pills.
class AppSegmentedBar extends StatefulWidget {
  const AppSegmentedBar({
    super.key,
    required this.segments,
    this.height = 10.0,
    this.gap = 3.0,
    this.showLegend = true,
    this.onSegmentTap,
    this.semanticsIdentifier,
    this.loading = false,
    this.error,
    this.onRetry,
    this.emptyTitle,
    this.emptyBody,
  });

  final List<AppSegmentedBarSegment> segments;
  final double height;
  final double gap;
  final bool showLegend;
  final ValueChanged<int>? onSegmentTap;
  final String? semanticsIdentifier;

  /// Cold-load placeholder. When true, the plot is replaced by the shared
  /// chart skeleton and empty/error data is ignored.
  final bool loading;

  /// Recoverable failure copy. When non-null, the plot is replaced by the
  /// shared chart error state.
  final String? error;

  /// Retry for [error].
  final VoidCallback? onRetry;

  /// Overrides the default empty title.
  final String? emptyTitle;

  /// Overrides the default empty body.
  final String? emptyBody;

  @override
  State<AppSegmentedBar> createState() => _AppSegmentedBarState();
}

class _AppSegmentedBarState extends State<AppSegmentedBar> {
  int? _hoveredIndex;

  Color _resolveColor(BuildContext context, int index, Color? explicit) {
    if (explicit != null) return explicit;
    final colors = ZylvaniTheme.of(context).colors;
    final palette = [
      colors.accent,
      colors.success,
      colors.warn,
      colors.info,
      colors.error,
      colors.textMuted,
    ];
    return palette[index % palette.length];
  }

  @override
  Widget build(BuildContext context) {
    final placeholder = AppChartStateView.maybe(
      loading: widget.loading,
      error: widget.error,
      empty:
          widget.segments.isEmpty ||
          widget.segments.fold<double>(0, (s, e) => s + e.value) <= 0,
      height: widget.height,
      emptyTitle: widget.emptyTitle ?? 'No segments',
      emptyBody: widget.emptyBody ?? 'Add a segment to show the breakdown.',
      onRetry: widget.onRetry,
      semanticsIdentifier: widget.semanticsIdentifier,
    );
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final duration = zylvaniReduceMotionOf(context)
        ? Duration.zero
        : ZylvaniPrimitiveMotion.normal;

    final total = widget.segments.fold<double>(0.0, (sum, s) => sum + s.value);

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-segmented-bar',
      label: 'Proportional breakdown bar',
      container: true,
      explicitChildNodes: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          placeholder ??
              LayoutBuilder(
                builder: (context, constraints) {
                  final positiveCount = widget.segments
                      .where((s) => s.value > 0)
                      .length;
                  final totalGaps = positiveCount > 1
                      ? (positiveCount - 1) * widget.gap
                      : 0.0;
                  final usableWidth = (constraints.maxWidth - totalGaps).clamp(
                    0.0,
                    double.infinity,
                  );

                  if (total <= 0) {
                    return Container(
                      height: widget.height,
                      decoration: BoxDecoration(
                        color: colors.borderSubtle,
                        borderRadius: BorderRadius.circular(
                          ZylvaniPrimitiveRadius.pill,
                        ),
                      ),
                    );
                  }

                  final children = <Widget>[];
                  var rendered = 0;
                  for (var i = 0; i < widget.segments.length; i++) {
                    final seg = widget.segments[i];
                    if (seg.value <= 0) continue;
                    if (rendered > 0) {
                      children.add(SizedBox(width: widget.gap));
                    }
                    rendered++;

                    final segWidth = (seg.value / total) * usableWidth;
                    final segColor = _resolveColor(context, i, seg.color);
                    final isDimmed =
                        _hoveredIndex != null && _hoveredIndex != i;

                    children.add(
                      MouseRegion(
                        cursor: widget.onSegmentTap != null
                            ? SystemMouseCursors.click
                            : SystemMouseCursors.basic,
                        onEnter: (_) => setState(() => _hoveredIndex = i),
                        onExit: (_) {
                          if (_hoveredIndex == i) {
                            setState(() => _hoveredIndex = null);
                          }
                        },
                        child: GestureDetector(
                          onTap: widget.onSegmentTap == null
                              ? null
                              : () => widget.onSegmentTap!(i),
                          child: AnimatedContainer(
                            duration: duration,
                            curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                            width: segWidth,
                            height: widget.height,
                            decoration: BoxDecoration(
                              color: segColor.withValues(
                                alpha: isDimmed ? 0.35 : 1.0,
                              ),
                              borderRadius: BorderRadius.circular(
                                ZylvaniPrimitiveRadius.pill,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }

                  return Row(children: children);
                },
              ),
          if (widget.showLegend) ...[
            const SizedBox(height: 12),
            if (widget.segments.isEmpty)
              ExcludeSemantics(
                child: Opacity(
                  opacity: 0,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: ZylvaniTheme.of(context).colors.surface,
                        borderRadius: BorderRadius.circular(
                          ZylvaniPrimitiveRadius.pill,
                        ),
                        border: Border.all(
                          color: ZylvaniTheme.of(context).colors.borderSubtle,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: ZylvaniTheme.of(context).colors.textMuted,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Text(
                            'Segment',
                            style: ZylvaniTheme.of(context).typography.caption
                                .copyWith(fontWeight: FontWeight.w500),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '0%',
                            style: ZylvaniTheme.of(context).typography.caption
                                .copyWith(fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              )
            else
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < widget.segments.length; i++)
                    _buildLegendPill(
                      context: context,
                      index: i,
                      segment: widget.segments[i],
                      total: total,
                      duration: duration,
                    ),
                ],
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildLegendPill({
    required BuildContext context,
    required int index,
    required AppSegmentedBarSegment segment,
    required double total,
    required Duration duration,
  }) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final segColor = _resolveColor(context, index, segment.color);
    final hovered = _hoveredIndex == index;
    final pct = total > 0 ? ((segment.value / total) * 100).round() : 0;

    return MouseRegion(
      cursor: widget.onSegmentTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hoveredIndex = index),
      onExit: (_) {
        if (_hoveredIndex == index) {
          setState(() => _hoveredIndex = null);
        }
      },
      child: GestureDetector(
        onTap: widget.onSegmentTap == null
            ? null
            : () => widget.onSegmentTap!(index),
        child: AnimatedContainer(
          duration: duration,
          curve: ZylvaniPrimitiveMotion.emphasizedCurve,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: hovered ? colors.raised : colors.surface,
            borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.pill),
            border: Border.all(
              color: hovered ? colors.border : colors.borderSubtle,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: segColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  segment.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.caption.copyWith(
                    color: hovered ? colors.text : colors.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                segment.formattedValue ?? '$pct%',
                style: theme.typography.caption.copyWith(
                  color: colors.text,
                  fontWeight: FontWeight.w500,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
