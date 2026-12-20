import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import 'app_chart_state.dart';
import 'chart_hover_overlay.dart';

/// One scheduled task on [AppGanttChart].
@immutable
class AppGanttTask {
  const AppGanttTask({
    required this.id,
    required this.label,
    required this.start,
    required this.end,
    this.progress = 0,
  });

  final String id;
  final String label;
  final DateTime start;
  final DateTime end;

  /// Completion from 0 to 1.
  final double progress;
}

/// Gantt chart with a fixed plot height, hover readout, and keyboard row focus.
class AppGanttChart extends StatefulWidget {
  const AppGanttChart({
    super.key,
    required this.tasks,
    this.title,
    this.rangeStart,
    this.rangeEnd,
    this.height = 220,
    this.onSelectTask,
    this.semanticsIdentifier,
    this.loading = false,
    this.error,
    this.onRetry,
    this.emptyTitle,
    this.emptyBody,
  });

  final List<AppGanttTask> tasks;
  final String? title;
  final DateTime? rangeStart;
  final DateTime? rangeEnd;
  final double height;
  final ValueChanged<AppGanttTask>? onSelectTask;
  final String? semanticsIdentifier;
  final bool loading;
  final String? error;
  final VoidCallback? onRetry;
  final String? emptyTitle;
  final String? emptyBody;

  @override
  State<AppGanttChart> createState() => _AppGanttChartState();
}

class _AppGanttChartState extends State<AppGanttChart> {
  final FocusNode _focusNode = FocusNode();
  int? _activeIndex;
  Offset? _anchor;
  bool _focused = false;

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  (DateTime, DateTime) get _range {
    if (widget.rangeStart != null && widget.rangeEnd != null) {
      return (widget.rangeStart!, widget.rangeEnd!);
    }
    if (widget.tasks.isEmpty) {
      final now = DateTime(2026, 1, 1);
      return (now, now.add(const Duration(days: 1)));
    }
    var start = widget.tasks.first.start;
    var end = widget.tasks.first.end;
    for (final task in widget.tasks) {
      if (task.start.isBefore(start)) start = task.start;
      if (task.end.isAfter(end)) end = task.end;
    }
    if (!end.isAfter(start)) end = start.add(const Duration(hours: 1));
    return (start, end);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent || widget.tasks.isEmpty) {
      return KeyEventResult.ignored;
    }
    final current = _activeIndex ?? 0;
    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      setState(() => _activeIndex = (current + 1) % widget.tasks.length);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      setState(() {
        _activeIndex =
            (current - 1 + widget.tasks.length) % widget.tasks.length;
      });
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.space) {
      widget.onSelectTask?.call(widget.tasks[current]);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  String _stamp(DateTime value) {
    final hh = value.hour.toString().padLeft(2, '0');
    final mm = value.minute.toString().padLeft(2, '0');
    return '${value.month}/${value.day} $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final placeholder = AppChartStateView.maybe(
      loading: widget.loading,
      error: widget.error,
      empty: widget.tasks.isEmpty,
      height: widget.height,
      emptyTitle: widget.emptyTitle ?? 'No tasks',
      emptyBody: widget.emptyBody ?? 'Scheduled work appears on this timeline.',
      onRetry: widget.onRetry,
      semanticsIdentifier: widget.semanticsIdentifier,
    );
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final active = _activeIndex != null && _activeIndex! < widget.tasks.length
        ? widget.tasks[_activeIndex!]
        : null;
    final range = _range;
    final spanMs = range.$2
        .difference(range.$1)
        .inMilliseconds
        .clamp(1, 1 << 30);

    final rowExtent =
        36 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
    final plot = SizedBox(
      height: widget.height,
      width: double.infinity,
      child:
          placeholder ??
          ListView.builder(
            itemCount: widget.tasks.length,
            itemExtent: rowExtent,
            itemBuilder: (context, index) {
              final task = widget.tasks[index];
              final startFrac =
                  task.start.difference(range.$1).inMilliseconds / spanMs;
              final endFrac =
                  task.end.difference(range.$1).inMilliseconds / spanMs;
              final selected = _activeIndex == index;
              return MouseRegion(
                onEnter: (event) => setState(() {
                  _activeIndex = index;
                  _anchor = event.localPosition;
                }),
                onExit: (_) {
                  if (!_focused && _activeIndex == index) {
                    setState(() {
                      _activeIndex = null;
                      _anchor = null;
                    });
                  }
                },
                child: GestureDetector(
                  onTap: () {
                    _focusNode.requestFocus();
                    setState(() => _activeIndex = index);
                    widget.onSelectTask?.call(task);
                  },
                  child: AnimatedContainer(
                    duration: context.zylvaniDuration(
                      ZylvaniPrimitiveMotion.fast,
                    ),
                    curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                    color: selected ? colors.hoverOverlay : colors.surface,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 88,
                          child: Text(
                            task.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: type.caption.copyWith(color: colors.text),
                          ),
                        ),
                        Expanded(
                          child: CustomPaint(
                            painter: _GanttBarPainter(
                              startFrac: startFrac.clamp(0.0, 1.0),
                              endFrac: endFrac.clamp(0.0, 1.0),
                              progress: task.progress.clamp(0.0, 1.0),
                              track: colors.borderSubtle,
                              fill: colors.accent,
                              progressColor: colors.success,
                            ),
                            child: const SizedBox.expand(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
    );

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-gantt-chart',
      label: widget.title ?? 'Gantt chart',
      container: true,
      explicitChildNodes: true,
      child: Focus(
        focusNode: _focusNode,
        onFocusChange: (focused) => setState(() {
          _focused = focused;
          if (focused && widget.tasks.isNotEmpty) {
            _activeIndex ??= 0;
          } else if (!focused) {
            _activeIndex = null;
            _anchor = null;
          }
        }),
        onKeyEvent: _onKey,
        child: ChartHoverOverlay(
          anchor: active == null ? null : (_anchor ?? const Offset(120, 18)),
          tooltip: active == null
              ? null
              : ChartTooltipBubble(
                  title: active.label,
                  rows: [
                    ChartTooltipRow(
                      label: 'Start',
                      value: _stamp(active.start),
                    ),
                    ChartTooltipRow(label: 'End', value: _stamp(active.end)),
                    ChartTooltipRow(
                      label: 'Progress',
                      value: '${(active.progress * 100).round()}%',
                    ),
                  ],
                ),
          child: Container(
            padding: const EdgeInsets.all(ZylvaniPrimitiveSpace.s4),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.card),
              border: Border.all(
                color: _focused ? colors.focusRing : colors.borderSubtle,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.title != null) ...[
                  Text(
                    widget.title!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: type.bodyStrong.copyWith(color: colors.text),
                  ),
                  const SizedBox(height: ZylvaniPrimitiveSpace.s3),
                ],
                plot,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GanttBarPainter extends CustomPainter {
  _GanttBarPainter({
    required this.startFrac,
    required this.endFrac,
    required this.progress,
    required this.track,
    required this.fill,
    required this.progressColor,
  });

  final double startFrac;
  final double endFrac;
  final double progress;
  final Color track;
  final Color fill;
  final Color progressColor;

  @override
  void paint(Canvas canvas, Size size) {
    final top = size.height * 0.28;
    final height = size.height * 0.44;
    final left = startFrac * size.width;
    final right = mathMax(left + 4, endFrac * size.width);
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTRB(left, top, right, top + height),
      const Radius.circular(4),
    );
    canvas.drawRRect(rect, Paint()..color = track);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(
          left,
          top,
          left + (right - left) * progress,
          top + height,
        ),
        const Radius.circular(4),
      ),
      Paint()..color = progressColor,
    );
    canvas.drawRRect(
      rect,
      Paint()
        ..color = fill
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  double mathMax(double a, double b) => a > b ? a : b;

  @override
  bool shouldRepaint(covariant _GanttBarPainter oldDelegate) {
    return oldDelegate.startFrac != startFrac ||
        oldDelegate.endFrac != endFrac ||
        oldDelegate.progress != progress;
  }
}
