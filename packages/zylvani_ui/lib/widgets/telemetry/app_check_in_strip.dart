import 'package:flutter/material.dart';

import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../overlays/app_tooltip.dart';

/// Discrete status for a single cell in [AppCheckInStrip].
enum AppCheckInStatus {
  /// Check-in arrived on time and succeeded.
  ok,

  /// Check-in arrived late or degraded.
  late,

  /// Expected check-in was missed or failed.
  missed,

  /// Job or heartbeat is currently in progress.
  inProgress,

  /// No data recorded for this interval.
  unknown,
}

/// A single discrete interval cell in [AppCheckInStrip].
@immutable
class AppCheckInCell {
  /// Creates a check-in cell.
  const AppCheckInCell({
    required this.status,
    this.timestamp,
    this.duration,
    this.label,
    this.tooltip,
  });

  /// Status for this check-in interval.
  final AppCheckInStatus status;

  /// Optional timestamp for tooltip display.
  final DateTime? timestamp;

  /// Optional execution duration for tooltip display.
  final Duration? duration;

  /// Optional short label shown in the tooltip.
  final String? label;

  /// Optional explicit tooltip override.
  final String? tooltip;
}

/// Compact horizontal check-in / heartbeat status strip with discrete status
/// cells, hover tooltips, and optional summary and time-axis labels.
class AppCheckInStrip extends StatefulWidget {
  /// Creates a compact check-in status strip.
  const AppCheckInStrip({
    super.key,
    required this.cells,
    this.summaryLabel,
    this.leadingLabel,
    this.trailingLabel,
    this.height = 24,
    this.cellGap = 2,
    this.onCellTap,
    this.semanticsIdentifier,
  });

  /// Ordered list of check-in status cells (oldest to newest).
  final List<AppCheckInCell> cells;

  /// Optional summary label rendered above/beside the strip (e.g., "99.4% on-time").
  final String? summaryLabel;

  /// Optional left time-axis caption (e.g., "24h ago").
  final String? leadingLabel;

  /// Optional right time-axis caption (e.g., "Now").
  final String? trailingLabel;

  /// Height of the status cells in logical pixels.
  final double height;

  /// Horizontal gap between cells in logical pixels.
  final double cellGap;

  /// Called when a cell is tapped.
  final ValueChanged<AppCheckInCell>? onCellTap;

  /// Optional accessibility/test identifier.
  final String? semanticsIdentifier;

  /// Human-readable status name.
  static String statusLabel(AppCheckInStatus status) {
    switch (status) {
      case AppCheckInStatus.ok:
        return 'OK';
      case AppCheckInStatus.late:
        return 'Late';
      case AppCheckInStatus.missed:
        return 'Missed';
      case AppCheckInStatus.inProgress:
        return 'In progress';
      case AppCheckInStatus.unknown:
        return 'No data';
    }
  }

  @override
  State<AppCheckInStrip> createState() => _AppCheckInStripState();
}

class _AppCheckInStripState extends State<AppCheckInStrip> {
  int? _hoveredIndex;

  Color _colorFor(AppCheckInStatus status, ZylvaniSemanticColors colors) {
    switch (status) {
      case AppCheckInStatus.ok:
        return colors.success;
      case AppCheckInStatus.late:
        return colors.warn;
      case AppCheckInStatus.missed:
        return colors.error;
      case AppCheckInStatus.inProgress:
        return colors.info;
      case AppCheckInStatus.unknown:
        return colors.muted;
    }
  }

  String _tooltipFor(AppCheckInCell cell) {
    if (cell.tooltip != null) return cell.tooltip!;
    final parts = <String>[
      if (cell.label != null) cell.label!,
      AppCheckInStrip.statusLabel(cell.status),
      if (cell.duration != null) '${cell.duration!.inMilliseconds}ms',
      if (cell.timestamp != null) cell.timestamp!.toIso8601String(),
    ];
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final spacing = theme.spacing;
    final radii = theme.radii;
    final typography = theme.typography;

    final hasAxisLabels =
        widget.leadingLabel != null || widget.trailingLabel != null;

    Widget strip;
    if (widget.cells.isEmpty) {
      strip = Container(
        key: const ValueKey('app_check_in_strip_empty'),
        height: widget.height,
        decoration: BoxDecoration(
          color: colors.muted,
          borderRadius: BorderRadius.circular(radii.xs),
          border: Border.all(color: colors.border),
        ),
      );
    } else {
      strip = SizedBox(
        height: widget.height,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < widget.cells.length; i++) ...[
              if (i > 0) SizedBox(width: widget.cellGap),
              Expanded(
                child: AppTooltip(
                  message: _tooltipFor(widget.cells[i]),
                  waitDuration: const Duration(milliseconds: 150),
                  child: MouseRegion(
                    cursor: widget.onCellTap != null
                        ? SystemMouseCursors.click
                        : SystemMouseCursors.basic,
                    onEnter: (_) => setState(() => _hoveredIndex = i),
                    onExit: (_) {
                      if (_hoveredIndex == i) {
                        setState(() => _hoveredIndex = null);
                      }
                    },
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: widget.onCellTap == null
                          ? null
                          : () => widget.onCellTap!(widget.cells[i]),
                      child: AnimatedContainer(
                        key: ValueKey('app_check_in_cell_$i'),
                        duration: const Duration(milliseconds: 100),
                        decoration: BoxDecoration(
                          color: _colorFor(widget.cells[i].status, colors)
                              .withValues(
                                alpha:
                                    _hoveredIndex == null || _hoveredIndex == i
                                    ? 1.0
                                    : 0.55,
                              ),
                          borderRadius: BorderRadius.circular(
                            radii.xs.clamp(1.0, 3.0),
                          ),
                          border: _hoveredIndex == i
                              ? Border.all(color: colors.text, width: 1)
                              : (widget.cells[i].status ==
                                        AppCheckInStatus.unknown
                                    ? Border.all(color: colors.border)
                                    : null),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    }

    Widget content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.summaryLabel != null)
          Padding(
            padding: EdgeInsets.only(bottom: spacing.s1 + 2),
            child: Text(
              widget.summaryLabel!,
              style: typography.captionStrong.copyWith(color: colors.text),
            ),
          ),
        strip,
        if (hasAxisLabels)
          Padding(
            padding: EdgeInsets.only(top: spacing.s1),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.leadingLabel ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typography.caption.copyWith(color: colors.textMuted),
                  ),
                ),
                SizedBox(width: spacing.s2),
                Flexible(
                  child: Text(
                    widget.trailingLabel ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: typography.caption.copyWith(color: colors.textMuted),
                  ),
                ),
              ],
            ),
          ),
      ],
    );

    if (widget.semanticsIdentifier != null) {
      content = Semantics(
        identifier: widget.semanticsIdentifier,
        container: true,
        child: content,
      );
    }

    return content;
  }
}
