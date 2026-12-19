import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../theme/extensions/zylvani_typography.dart';

/// Semantic color tone for a shift block in [AppScheduleGrid].
enum ZylvaniScheduleTone { accent, info, success, warn, neutral }

/// One responder shift rendered inside a [ZylvaniScheduleLayer].
@immutable
class ZylvaniScheduleShift {
  const ZylvaniScheduleShift({
    required this.id,
    required this.assignee,
    required this.start,
    required this.end,
    this.isOverride = false,
    this.tone = ZylvaniScheduleTone.accent,
    this.note,
  });

  final String id;
  final String assignee;
  final DateTime start;
  final DateTime end;
  final bool isOverride;
  final ZylvaniScheduleTone tone;
  final String? note;
}

/// One horizontal escalation or rotation layer in [AppScheduleGrid].
@immutable
class ZylvaniScheduleLayer {
  const ZylvaniScheduleLayer({
    required this.id,
    required this.name,
    required this.shifts,
    this.subtitle,
  });

  final String id;
  final String name;
  final List<ZylvaniScheduleShift> shifts;
  final String? subtitle;
}

/// On-call rotation and shift schedule timeline with day/hour header ticks,
/// a crisp "Now" vertical indicator line, layered responder tracks with
/// override differentiation, and a "Current On-Call" summary strip.
class AppScheduleGrid extends StatefulWidget {
  const AppScheduleGrid({
    super.key,
    required this.layers,
    required this.rangeStart,
    required this.rangeEnd,
    this.now,
    this.title,
    this.selectedShiftId,
    this.onSelectShift,
    this.showCurrentOnCall = true,
    this.semanticsIdentifier,
  });

  final List<ZylvaniScheduleLayer> layers;
  final DateTime rangeStart;
  final DateTime rangeEnd;
  final DateTime? now;
  final String? title;
  final String? selectedShiftId;
  final ValueChanged<ZylvaniScheduleShift>? onSelectShift;
  final bool showCurrentOnCall;
  final String? semanticsIdentifier;

  @override
  State<AppScheduleGrid> createState() => _AppScheduleGridState();
}

class _AppScheduleGridState extends State<AppScheduleGrid> {
  String? _hoveredShiftId;

  (Color fg, Color bg, Color border) _toneColors(
    ZylvaniScheduleTone tone,
    bool isOverride,
    ZylvaniSemanticColors colors,
  ) {
    if (isOverride) {
      return (colors.warn, colors.warnBg, colors.warn);
    }
    return switch (tone) {
      ZylvaniScheduleTone.accent => (
        colors.accent,
        colors.accent.withValues(alpha: 0.14),
        colors.accent.withValues(alpha: 0.55),
      ),
      ZylvaniScheduleTone.info => (
        colors.info,
        colors.infoBg,
        colors.info.withValues(alpha: 0.55),
      ),
      ZylvaniScheduleTone.success => (
        colors.success,
        colors.successBg,
        colors.success.withValues(alpha: 0.55),
      ),
      ZylvaniScheduleTone.warn => (
        colors.warn,
        colors.warnBg,
        colors.warn.withValues(alpha: 0.55),
      ),
      ZylvaniScheduleTone.neutral => (
        colors.text,
        colors.raised,
        colors.borderStrong,
      ),
    };
  }

  List<(ZylvaniScheduleLayer, ZylvaniScheduleShift)> _activeShiftsAt(
    DateTime instant,
  ) {
    final result = <(ZylvaniScheduleLayer, ZylvaniScheduleShift)>[];
    for (final layer in widget.layers) {
      for (final shift in layer.shifts) {
        if (!instant.isBefore(shift.start) && instant.isBefore(shift.end)) {
          result.add((layer, shift));
          break;
        }
      }
    }
    return result;
  }

  ZylvaniScheduleShift? _findShift(String? id) {
    if (id == null) return null;
    for (final layer in widget.layers) {
      for (final shift in layer.shifts) {
        if (shift.id == id) return shift;
      }
    }
    return null;
  }

  List<DateTime> _buildTicks() {
    final totalMs =
        widget.rangeEnd.difference(widget.rangeStart).inMilliseconds;
    if (totalMs <= 0) return const [];
    final totalHours = totalMs / (1000 * 3600);
    final stepHours = totalHours <= 24
        ? 4
        : totalHours <= 72
            ? 12
            : 24;
    final ticks = <DateTime>[];
    var cursor = widget.rangeStart;
    while (!cursor.isAfter(widget.rangeEnd) && ticks.length < 16) {
      ticks.add(cursor);
      cursor = cursor.add(Duration(hours: stepHours));
    }
    return ticks;
  }

  String _formatTick(DateTime dt, Duration totalSpan) {
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final wd = weekdays[(dt.weekday - 1).clamp(0, 6)];
    if (totalSpan.inHours <= 48) {
      final hh = dt.hour.toString().padLeft(2, '0');
      return '$wd $hh:00';
    }
    final m = months[(dt.month - 1).clamp(0, 11)];
    return '$wd $m ${dt.day}';
  }

  String _formatRange(DateTime start, DateTime end) {
    String fmt(DateTime d) {
      final hh = d.hour.toString().padLeft(2, '0');
      final mm = d.minute.toString().padLeft(2, '0');
      return '${d.month}/${d.day} $hh:$mm';
    }

    return '${fmt(start)} – ${fmt(end)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final totalSpan = widget.rangeEnd.difference(widget.rangeStart);
    final totalMs = math.max(1, totalSpan.inMilliseconds);
    final nowTime = widget.now;
    final nowFraction = (nowTime != null &&
            !nowTime.isBefore(widget.rangeStart) &&
            !nowTime.isAfter(widget.rangeEnd))
        ? (nowTime.difference(widget.rangeStart).inMilliseconds / totalMs)
            .clamp(0.0, 1.0)
        : null;
    final currentOnCall = nowTime != null && widget.showCurrentOnCall
        ? _activeShiftsAt(nowTime)
        : const <(ZylvaniScheduleLayer, ZylvaniScheduleShift)>[];
    final ticks = _buildTicks();
    final activeShift =
        _findShift(_hoveredShiftId) ?? _findShift(widget.selectedShiftId);

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-schedule-grid',
      label: widget.title ?? 'On-call schedule grid',
      child: Container(
        padding: const EdgeInsets.all(ZylvaniPrimitiveSpace.s4),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.card),
          border: Border.all(color: colors.borderSubtle),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.title != null || currentOnCall.isNotEmpty) ...[
              Wrap(
                spacing: ZylvaniPrimitiveSpace.s3,
                runSpacing: ZylvaniPrimitiveSpace.s2,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (widget.title != null)
                    Text(
                      widget.title!,
                      style: type.bodyStrong.copyWith(color: colors.text),
                    ),
                  if (currentOnCall.isNotEmpty)
                    Wrap(
                      spacing: ZylvaniPrimitiveSpace.s2,
                      runSpacing: ZylvaniPrimitiveSpace.s1,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Current On-Call:',
                          style: type.captionStrong.copyWith(
                            color: colors.textMuted,
                          ),
                        ),
                        for (final (layer, shift) in currentOnCall)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: ZylvaniPrimitiveSpace.s2,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: shift.isOverride
                                  ? colors.warnBg
                                  : colors.raised,
                              borderRadius: BorderRadius.circular(
                                ZylvaniPrimitiveRadius.pill,
                              ),
                              border: Border.all(
                                color: shift.isOverride
                                    ? colors.warn
                                    : colors.borderSubtle,
                              ),
                            ),
                            child: Text(
                              '${layer.name}: ${shift.assignee}${shift.isOverride ? ' (Override)' : ''}',
                              style: type.captionStrong.copyWith(
                                color: shift.isOverride
                                    ? colors.warn
                                    : colors.text,
                              ),
                            ),
                          ),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: ZylvaniPrimitiveSpace.s3),
            ],
            LayoutBuilder(
              builder: (context, constraints) {
                final minTimelineWidth = math.max(
                  420.0,
                  constraints.maxWidth - 136,
                );
                const labelColWidth = 128.0;
                const trackHeight = 40.0;
                final totalGridWidth = labelColWidth + minTimelineWidth;

                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: math.max(constraints.maxWidth, totalGridWidth),
                    child: LayoutBuilder(
                      builder: (context, inner) {
                        final timelineWidth =
                            math.max(240.0, inner.maxWidth - labelColWidth);
                        final tickFractions = [
                          for (final t in ticks)
                            (t.difference(widget.rangeStart).inMilliseconds /
                                    totalMs)
                                .clamp(0.0, 1.0),
                        ];

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                SizedBox(
                                  width: labelColWidth,
                                  child: Text(
                                    'Layer',
                                    style: type.labelSm.copyWith(
                                      color: colors.textSubtle,
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  width: timelineWidth,
                                  height: 24,
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      for (var i = 0; i < ticks.length; i++)
                                        Positioned(
                                          left: (tickFractions[i] *
                                                  timelineWidth)
                                              .clamp(
                                            0.0,
                                            math.max(0.0, timelineWidth - 72),
                                          ),
                                          top: 0,
                                          child: Text(
                                            _formatTick(ticks[i], totalSpan),
                                            style: type.monoSm.copyWith(
                                              color: colors.textSubtle,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                          ),
                                        ),
                                      if (nowFraction != null)
                                        Positioned(
                                          left: (nowFraction * timelineWidth -
                                                  18)
                                              .clamp(
                                            0.0,
                                            math.max(0.0, timelineWidth - 36),
                                          ),
                                          top: 0,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 5,
                                              vertical: 1,
                                            ),
                                            decoration: BoxDecoration(
                                              color: colors.accent,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                ZylvaniPrimitiveRadius.pill,
                                              ),
                                            ),
                                            child: Text(
                                              'NOW',
                                              style: type.labelSm.copyWith(
                                                color: colors.accentInk,
                                                fontSize: 10,
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: ZylvaniPrimitiveSpace.s2),
                            for (final layer in widget.layers) ...[
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: ZylvaniPrimitiveSpace.s2,
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    SizedBox(
                                      width: labelColWidth,
                                      child: Padding(
                                        padding: const EdgeInsets.only(
                                          right: ZylvaniPrimitiveSpace.s2,
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              layer.name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: type.label.copyWith(
                                                color: colors.text,
                                              ),
                                            ),
                                            if (layer.subtitle != null)
                                              Text(
                                                layer.subtitle!,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: type.caption.copyWith(
                                                  color: colors.textSubtle,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    SizedBox(
                                      width: timelineWidth,
                                      height: trackHeight,
                                      child: Stack(
                                        children: [
                                          Positioned.fill(
                                            child: RepaintBoundary(
                                              child: CustomPaint(
                                                painter: _ScheduleTrackPainter(
                                                  tickFractions: tickFractions,
                                                  nowFraction: nowFraction,
                                                  trackBg: colors.raised,
                                                  gridLineColor:
                                                      colors.borderSubtle,
                                                  nowLineColor: colors.accent,
                                                ),
                                              ),
                                            ),
                                          ),
                                          for (final shift in layer.shifts)
                                            _buildShiftBlock(
                                              shift: shift,
                                              totalMs: totalMs,
                                              timelineWidth: timelineWidth,
                                              trackHeight: trackHeight,
                                              colors: colors,
                                              type: type,
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        );
                      },
                    ),
                  ),
                );
              },
            ),
            if (activeShift != null) ...[
              const SizedBox(height: ZylvaniPrimitiveSpace.s2),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: ZylvaniPrimitiveSpace.s3,
                  vertical: ZylvaniPrimitiveSpace.s2,
                ),
                decoration: BoxDecoration(
                  color: colors.raised,
                  borderRadius:
                      BorderRadius.circular(ZylvaniPrimitiveRadius.md),
                  border: Border.all(color: colors.borderSubtle),
                ),
                child: Wrap(
                  spacing: ZylvaniPrimitiveSpace.s3,
                  runSpacing: ZylvaniPrimitiveSpace.s1,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      activeShift.assignee,
                      style: type.bodyStrong.copyWith(color: colors.text),
                    ),
                    if (activeShift.isOverride)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: colors.warnBg,
                          borderRadius: BorderRadius.circular(
                            ZylvaniPrimitiveRadius.pill,
                          ),
                        ),
                        child: Text(
                          'Override',
                          style: type.labelSm.copyWith(color: colors.warn),
                        ),
                      ),
                    Text(
                      _formatRange(activeShift.start, activeShift.end),
                      style: type.monoSm.copyWith(
                        color: colors.textMuted,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (activeShift.note != null &&
                        activeShift.note!.isNotEmpty)
                      Text(
                        activeShift.note!,
                        style: type.caption.copyWith(color: colors.textMuted),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildShiftBlock({
    required ZylvaniScheduleShift shift,
    required int totalMs,
    required double timelineWidth,
    required double trackHeight,
    required ZylvaniSemanticColors colors,
    required ZylvaniTypography type,
  }) {
    final startFrac =
        (shift.start.difference(widget.rangeStart).inMilliseconds / totalMs)
            .clamp(0.0, 1.0);
    final endFrac =
        (shift.end.difference(widget.rangeStart).inMilliseconds / totalMs)
            .clamp(0.0, 1.0);
    if (endFrac <= startFrac) return const SizedBox.shrink();

    final left = startFrac * timelineWidth + 1;
    final width = math.max(18.0, (endFrac - startFrac) * timelineWidth - 2);
    final (fg, bg, border) = _toneColors(shift.tone, shift.isOverride, colors);
    final isSelected = widget.selectedShiftId == shift.id;
    final isHovered = _hoveredShiftId == shift.id;

    return Positioned(
      left: left,
      top: 4,
      width: width,
      height: trackHeight - 8,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hoveredShiftId = shift.id),
        onExit: (_) {
          if (_hoveredShiftId == shift.id) {
            setState(() => _hoveredShiftId = null);
          }
        },
        child: GestureDetector(
          key: ValueKey('schedule-shift-${shift.id}'),
          onTap: () => widget.onSelectShift?.call(shift),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: isHovered ? bg.withValues(alpha: 0.95) : bg,
              borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.sm),
              border: Border.all(
                color: isSelected || isHovered ? fg : border,
                width: isSelected || shift.isOverride ? 1.5 : 1,
              ),
            ),
            alignment: Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (shift.isOverride && width > 72) ...[
                  Icon(Icons.bolt_rounded, size: 12, color: fg),
                  const SizedBox(width: 3),
                ],
                Expanded(
                  child: Text(
                    shift.assignee,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: type.captionStrong.copyWith(color: fg),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ScheduleTrackPainter extends CustomPainter {
  _ScheduleTrackPainter({
    required this.tickFractions,
    required this.nowFraction,
    required this.trackBg,
    required this.gridLineColor,
    required this.nowLineColor,
  });

  final List<double> tickFractions;
  final double? nowFraction;
  final Color trackBg;
  final Color gridLineColor;
  final Color nowLineColor;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(ZylvaniPrimitiveRadius.sm),
    );
    canvas.drawRRect(rrect, Paint()..color = trackBg);

    final gridPaint = Paint()
      ..color = gridLineColor
      ..strokeWidth = 1;
    for (final f in tickFractions) {
      final x = f * size.width;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }

    if (nowFraction != null) {
      final nx = (nowFraction! * size.width).clamp(1.0, size.width - 1.0);
      canvas.drawLine(
        Offset(nx, 0),
        Offset(nx, size.height),
        Paint()
          ..color = nowLineColor
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ScheduleTrackPainter oldDelegate) {
    return oldDelegate.tickFractions != tickFractions ||
        oldDelegate.nowFraction != nowFraction ||
        oldDelegate.trackBg != trackBg ||
        oldDelegate.gridLineColor != gridLineColor ||
        oldDelegate.nowLineColor != nowLineColor;
  }
}
