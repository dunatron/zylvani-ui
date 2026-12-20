import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../dataviz/chart_hover_overlay.dart';
import '../dataviz/app_chart_state.dart';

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
    this.loading = false,
    this.error,
    this.onRetry,
    this.emptyTitle,
    this.emptyBody,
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
  State<AppScheduleGrid> createState() => _AppScheduleGridState();
}

class _AppScheduleGridState extends State<AppScheduleGrid> {
  String? _hoveredShiftId;
  int? _keyboardIndex;

  List<ZylvaniScheduleShift> get _orderedShifts => [
    for (final layer in widget.layers) ...layer.shifts,
  ];

  void _moveKeyboard(int delta) {
    final shifts = _orderedShifts;
    if (shifts.isEmpty) return;
    final current = _keyboardIndex ?? (delta > 0 ? -1 : shifts.length);
    setState(() {
      _keyboardIndex = (current + delta).clamp(0, shifts.length - 1);
    });
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    final shifts = _orderedShifts;
    if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.arrowDown) {
      _moveKeyboard(1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.arrowUp) {
      _moveKeyboard(-1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.home && shifts.isNotEmpty) {
      setState(() => _keyboardIndex = 0);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.end && shifts.isNotEmpty) {
      setState(() => _keyboardIndex = shifts.length - 1);
      return KeyEventResult.handled;
    }
    if ((key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.space) &&
        _keyboardIndex != null &&
        _keyboardIndex! < shifts.length) {
      widget.onSelectShift?.call(shifts[_keyboardIndex!]);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape && _keyboardIndex != null) {
      setState(() => _keyboardIndex = null);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Offset? _hoverGlobal;
  final GlobalKey _overlayAnchorKey = GlobalKey();
  final Map<String, GlobalKey> _shiftKeys = <String, GlobalKey>{};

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
    final totalMs = widget.rangeEnd
        .difference(widget.rangeStart)
        .inMilliseconds;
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
    final placeholder = AppChartStateView.maybe(
      loading: widget.loading,
      error: widget.error,
      empty: widget.layers.isEmpty,
      height: 200,
      emptyTitle: widget.emptyTitle ?? 'No rotations',
      emptyBody: widget.emptyBody ?? 'Add a layer to see the on-call grid.',
      onRetry: widget.onRetry,
      semanticsIdentifier: widget.semanticsIdentifier,
    );
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final totalSpan = widget.rangeEnd.difference(widget.rangeStart);
    final totalMs = math.max(1, totalSpan.inMilliseconds);
    final nowTime = widget.now;
    final nowFraction =
        (nowTime != null &&
            !nowTime.isBefore(widget.rangeStart) &&
            !nowTime.isAfter(widget.rangeEnd))
        ? (nowTime.difference(widget.rangeStart).inMilliseconds / totalMs)
              .clamp(0.0, 1.0)
        : null;
    final currentOnCall = nowTime != null && widget.showCurrentOnCall
        ? _activeShiftsAt(nowTime)
        : const <(ZylvaniScheduleLayer, ZylvaniScheduleShift)>[];
    // Empty grids reserve one layer row, and the on-call line when a clock
    // is set, so the outer size matches a single-layer ready grid.
    final layoutLayers = widget.layers.isEmpty
        ? const [ZylvaniScheduleLayer(id: 'reserve', name: 'Layer', shifts: [])]
        : widget.layers;
    final reserveOnCall =
        currentOnCall.isEmpty &&
        widget.layers.isEmpty &&
        nowTime != null &&
        widget.showCurrentOnCall;
    final ticks = _buildTicks();
    final ordered = _orderedShifts;
    final keyboardShift =
        _hoveredShiftId == null &&
            _keyboardIndex != null &&
            _keyboardIndex! < ordered.length
        ? ordered[_keyboardIndex!]
        : null;
    final activeShift =
        _findShift(_hoveredShiftId) ??
        keyboardShift ??
        _findShift(widget.selectedShiftId);

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-schedule-grid',
      label: widget.title ?? 'On-call schedule grid',
      child: Focus(
        onFocusChange: (focused) => setState(() {
          if (focused && _orderedShifts.isNotEmpty) {
            _keyboardIndex ??= 0;
          } else if (!focused) {
            _keyboardIndex = null;
          }
        }),
        onKeyEvent: _handleKey,
        child: ChartHoverOverlay(
          anchor: _scheduleAnchor(activeShift),
          tooltip: activeShift == null
              ? null
              : ChartTooltipBubble(
                  title: activeShift.assignee,
                  rows: [
                    ChartTooltipRow(
                      label: activeShift.isOverride ? 'Override' : 'Shift',
                      value: _formatRange(activeShift.start, activeShift.end),
                    ),
                    if (activeShift.note != null &&
                        activeShift.note!.isNotEmpty)
                      ChartTooltipRow(label: 'Note', value: activeShift.note!),
                  ],
                ),
          child: Container(
            key: _overlayAnchorKey,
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
                if (widget.title != null ||
                    currentOnCall.isNotEmpty ||
                    reserveOnCall) ...[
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
                      if (reserveOnCall)
                        ExcludeSemantics(
                          child: Opacity(
                            opacity: 0,
                            child: Wrap(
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
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: ZylvaniPrimitiveSpace.s2,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colors.raised,
                                    borderRadius: BorderRadius.circular(
                                      ZylvaniPrimitiveRadius.pill,
                                    ),
                                    border: Border.all(
                                      color: colors.borderSubtle,
                                    ),
                                  ),
                                  child: Text(
                                    'Layer: On call',
                                    style: type.captionStrong.copyWith(
                                      color: colors.text,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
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
                if (placeholder != null)
                  AppChartStateView.holdSize(
                    ready: LayoutBuilder(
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
                            width: math.max(
                              constraints.maxWidth,
                              totalGridWidth,
                            ),
                            child: LayoutBuilder(
                              builder: (context, inner) {
                                final timelineWidth = math.max(
                                  240.0,
                                  inner.maxWidth - labelColWidth,
                                );
                                final tickFractions = [
                                  for (final t in ticks)
                                    (t
                                                .difference(widget.rangeStart)
                                                .inMilliseconds /
                                            totalMs)
                                        .clamp(0.0, 1.0),
                                ];

                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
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
                                              for (
                                                var i = 0;
                                                i < ticks.length;
                                                i++
                                              )
                                                Positioned(
                                                  left:
                                                      (tickFractions[i] *
                                                              timelineWidth)
                                                          .clamp(
                                                            0.0,
                                                            math.max(
                                                              0.0,
                                                              timelineWidth -
                                                                  72,
                                                            ),
                                                          ),
                                                  top: 0,
                                                  child: Text(
                                                    _formatTick(
                                                      ticks[i],
                                                      totalSpan,
                                                    ),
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
                                                  left:
                                                      (nowFraction *
                                                                  timelineWidth -
                                                              18)
                                                          .clamp(
                                                            0.0,
                                                            math.max(
                                                              0.0,
                                                              timelineWidth -
                                                                  36,
                                                            ),
                                                          ),
                                                  top: 0,
                                                  child: Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 5,
                                                          vertical: 1,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color: colors.accent,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            ZylvaniPrimitiveRadius
                                                                .pill,
                                                          ),
                                                    ),
                                                    child: Text(
                                                      'NOW',
                                                      style: type.labelSm
                                                          .copyWith(
                                                            color: colors
                                                                .accentInk,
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
                                    const SizedBox(
                                      height: ZylvaniPrimitiveSpace.s2,
                                    ),
                                    for (final layer in layoutLayers) ...[
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: ZylvaniPrimitiveSpace.s2,
                                        ),
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.center,
                                          children: [
                                            SizedBox(
                                              width: labelColWidth,
                                              child: Padding(
                                                padding: const EdgeInsets.only(
                                                  right:
                                                      ZylvaniPrimitiveSpace.s2,
                                                ),
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Text(
                                                      layer.name,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: type.label
                                                          .copyWith(
                                                            color: colors.text,
                                                          ),
                                                    ),
                                                    if (layer.subtitle != null)
                                                      Text(
                                                        layer.subtitle!,
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: type.caption
                                                            .copyWith(
                                                              color: colors
                                                                  .textSubtle,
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
                                                        painter:
                                                            _ScheduleTrackPainter(
                                                              tickFractions:
                                                                  tickFractions,
                                                              nowFraction:
                                                                  nowFraction,
                                                              trackBg:
                                                                  colors.raised,
                                                              gridLineColor: colors
                                                                  .borderSubtle,
                                                              nowLineColor:
                                                                  colors.accent,
                                                            ),
                                                      ),
                                                    ),
                                                  ),
                                                  for (final shift
                                                      in layer.shifts)
                                                    _buildShiftBlock(
                                                      shift: shift,
                                                      totalMs: totalMs,
                                                      timelineWidth:
                                                          timelineWidth,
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
                    placeholder: placeholder,
                  )
                else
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
                              final timelineWidth = math.max(
                                240.0,
                                inner.maxWidth - labelColWidth,
                              );
                              final tickFractions = [
                                for (final t in ticks)
                                  (t
                                              .difference(widget.rangeStart)
                                              .inMilliseconds /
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
                                            for (
                                              var i = 0;
                                              i < ticks.length;
                                              i++
                                            )
                                              Positioned(
                                                left:
                                                    (tickFractions[i] *
                                                            timelineWidth)
                                                        .clamp(
                                                          0.0,
                                                          math.max(
                                                            0.0,
                                                            timelineWidth - 72,
                                                          ),
                                                        ),
                                                top: 0,
                                                child: Text(
                                                  _formatTick(
                                                    ticks[i],
                                                    totalSpan,
                                                  ),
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
                                                left:
                                                    (nowFraction *
                                                                timelineWidth -
                                                            18)
                                                        .clamp(
                                                          0.0,
                                                          math.max(
                                                            0.0,
                                                            timelineWidth - 36,
                                                          ),
                                                        ),
                                                top: 0,
                                                child: Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 5,
                                                        vertical: 1,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: colors.accent,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          ZylvaniPrimitiveRadius
                                                              .pill,
                                                        ),
                                                  ),
                                                  child: Text(
                                                    'NOW',
                                                    style: type.labelSm
                                                        .copyWith(
                                                          color:
                                                              colors.accentInk,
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
                                  const SizedBox(
                                    height: ZylvaniPrimitiveSpace.s2,
                                  ),
                                  for (final layer in layoutLayers) ...[
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: ZylvaniPrimitiveSpace.s2,
                                      ),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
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
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: type.label.copyWith(
                                                      color: colors.text,
                                                    ),
                                                  ),
                                                  if (layer.subtitle != null)
                                                    Text(
                                                      layer.subtitle!,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: type.caption
                                                          .copyWith(
                                                            color: colors
                                                                .textSubtle,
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
                                                      painter:
                                                          _ScheduleTrackPainter(
                                                            tickFractions:
                                                                tickFractions,
                                                            nowFraction:
                                                                nowFraction,
                                                            trackBg:
                                                                colors.raised,
                                                            gridLineColor: colors
                                                                .borderSubtle,
                                                            nowLineColor:
                                                                colors.accent,
                                                          ),
                                                    ),
                                                  ),
                                                ),
                                                for (final shift
                                                    in layer.shifts)
                                                  _buildShiftBlock(
                                                    shift: shift,
                                                    totalMs: totalMs,
                                                    timelineWidth:
                                                        timelineWidth,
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
              ],
            ),
          ),
        ),
      ),
    );
  }

  Offset? _scheduleAnchor(ZylvaniScheduleShift? shift) {
    if (shift == null) return null;
    final anchorBox = _overlayAnchorKey.currentContext?.findRenderObject();
    if (anchorBox is! RenderBox || !anchorBox.hasSize) return null;
    if (_hoveredShiftId != null && _hoverGlobal != null) {
      return anchorBox.globalToLocal(_hoverGlobal!);
    }
    final box = _shiftKeys[shift.id]?.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    return anchorBox.globalToLocal(
      box.localToGlobal(Offset(box.size.width / 2, 0)),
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
        onEnter: (e) => setState(() {
          _hoveredShiftId = shift.id;
          _hoverGlobal = e.position;
        }),
        onHover: (e) {
          if (e.position != _hoverGlobal) {
            setState(() => _hoverGlobal = e.position);
          }
        },
        onExit: (_) {
          if (_hoveredShiftId == shift.id) {
            setState(() {
              _hoveredShiftId = null;
              _hoverGlobal = null;
            });
          }
        },
        child: GestureDetector(
          key: _shiftKeys.putIfAbsent(shift.id, GlobalKey.new),
          onTap: () => widget.onSelectShift?.call(shift),
          child: KeyedSubtree(
            key: ValueKey('schedule-shift-${shift.id}'),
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
