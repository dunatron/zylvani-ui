import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../dataviz/app_chart_state.dart';

/// Month grid with a fixed six-week height, day selection, and keyboard moves.
///
/// Loading and error cover the grid without changing the outer size. An empty
/// month still shows the grid and reserves the event caption line.
class AppMonthCalendar extends StatefulWidget {
  const AppMonthCalendar({
    super.key,
    required this.month,
    this.selected,
    this.eventCounts = const {},
    this.onSelectDay,
    this.onMonthChanged,
    this.semanticsIdentifier,
    this.loading = false,
    this.error,
    this.onRetry,
    this.emptyTitle,
    this.emptyBody,
  });

  /// Any day in the month to display.
  final DateTime month;
  final DateTime? selected;

  /// Event counts keyed by day-of-month.
  final Map<int, int> eventCounts;
  final ValueChanged<DateTime>? onSelectDay;
  final ValueChanged<DateTime>? onMonthChanged;
  final String? semanticsIdentifier;
  final bool loading;
  final String? error;
  final VoidCallback? onRetry;
  final String? emptyTitle;
  final String? emptyBody;

  @override
  State<AppMonthCalendar> createState() => _AppMonthCalendarState();
}

class _AppMonthCalendarState extends State<AppMonthCalendar> {
  final FocusNode _focusNode = FocusNode();
  DateTime? _cursor;
  bool _focused = false;

  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  DateTime get _monthStart => DateTime(widget.month.year, widget.month.month);

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _shiftMonth(int delta) {
    final next = DateTime(_monthStart.year, _monthStart.month + delta);
    widget.onMonthChanged?.call(next);
  }

  void _moveCursor(int days) {
    final base = _cursor ?? widget.selected ?? _monthStart;
    final next = base.add(Duration(days: days));
    setState(() => _cursor = next);
    if (next.month == _monthStart.month && next.year == _monthStart.year) {
      widget.onSelectDay?.call(next);
    } else {
      widget.onMonthChanged?.call(DateTime(next.year, next.month));
      widget.onSelectDay?.call(next);
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      _moveCursor(1);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      _moveCursor(-1);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      _moveCursor(7);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      _moveCursor(-7);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.pageDown) {
      _shiftMonth(1);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.pageUp) {
      _shiftMonth(-1);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final placeholder = AppChartStateView.maybe(
      loading: widget.loading,
      error: widget.error,
      empty: false,
      height: 292,
      onRetry: widget.onRetry,
      semanticsIdentifier: widget.semanticsIdentifier,
    );
    final eventTotal = widget.eventCounts.values.fold<int>(0, (a, b) => a + b);
    final caption = eventTotal == 0
        ? (widget.emptyBody ?? widget.emptyTitle ?? 'No events this month')
        : '$eventTotal events this month';

    final leading = (_monthStart.weekday + 6) % 7; // Monday-first
    final daysInMonth = DateTime(
      _monthStart.year,
      _monthStart.month + 1,
      0,
    ).day;
    final selected = widget.selected;
    final cursor = _cursor;
    // Day cells keep a caption and an event mark. Grow the week row with the
    // text scaler so 2x text does not overflow the fixed six-week grid.
    final weekHeight =
        36 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 3.0);

    final grid = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            for (final day in _weekdays)
              Expanded(
                child: Text(
                  day,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: type.caption.copyWith(color: colors.textMuted),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        for (var week = 0; week < 6; week++)
          SizedBox(
            height: weekHeight,
            child: Row(
              children: [
                for (var dow = 0; dow < 7; dow++)
                  Expanded(
                    child: _dayCell(
                      index: week * 7 + dow,
                      leading: leading,
                      daysInMonth: daysInMonth,
                      selected: selected,
                      cursor: cursor,
                      colors: colors,
                      type: type,
                    ),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 8),
        Text(
          caption,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: type.caption.copyWith(color: colors.textMuted),
        ),
      ],
    );

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-month-calendar',
      label: '${_months[_monthStart.month - 1]} ${_monthStart.year}',
      container: true,
      explicitChildNodes: true,
      child: Focus(
        focusNode: _focusNode,
        onFocusChange: (focused) => setState(() {
          _focused = focused;
          if (focused) _cursor ??= widget.selected ?? _monthStart;
        }),
        onKeyEvent: _onKey,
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
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  _MonthNavButton(
                    label: 'Previous month',
                    icon: Icons.chevron_left,
                    onPressed: () => _shiftMonth(-1),
                  ),
                  Expanded(
                    child: Text(
                      '${_months[_monthStart.month - 1]} ${_monthStart.year}',
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: type.bodyStrong.copyWith(color: colors.text),
                    ),
                  ),
                  _MonthNavButton(
                    label: 'Next month',
                    icon: Icons.chevron_right,
                    onPressed: () => _shiftMonth(1),
                  ),
                ],
              ),
              const SizedBox(height: ZylvaniPrimitiveSpace.s3),
              if (placeholder != null)
                AppChartStateView.holdSize(
                  ready: grid,
                  placeholder: placeholder,
                )
              else
                grid,
            ],
          ),
        ),
      ),
    );
  }

  Widget _dayCell({
    required int index,
    required int leading,
    required int daysInMonth,
    required DateTime? selected,
    required DateTime? cursor,
    required ZylvaniSemanticColors colors,
    required ZylvaniTypography type,
  }) {
    final day = index - leading + 1;
    if (day < 1 || day > daysInMonth) {
      return const SizedBox.shrink();
    }
    final date = DateTime(_monthStart.year, _monthStart.month, day);
    final isSelected =
        selected != null &&
        selected.year == date.year &&
        selected.month == date.month &&
        selected.day == date.day;
    final isCursor =
        cursor != null &&
        cursor.year == date.year &&
        cursor.month == date.month &&
        cursor.day == date.day;
    final events = widget.eventCounts[day] ?? 0;
    return ZylvaniTestSemantics(
      identifier: 'month-day-$day',
      label: events == 0 ? '$day' : '$day, $events events',
      button: true,
      selected: isSelected,
      child: InkWell(
        onTap: () {
          _focusNode.requestFocus();
          setState(() => _cursor = date);
          widget.onSelectDay?.call(date);
        },
        child: AnimatedContainer(
          duration: context.zylvaniDuration(ZylvaniPrimitiveMotion.fast),
          curve: ZylvaniPrimitiveMotion.emphasizedCurve,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? colors.accent : colors.surface,
            borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.sm),
            border: Border.all(
              color: isCursor ? colors.focusRing : colors.surface,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '$day',
                style: type.caption.copyWith(
                  color: isSelected ? colors.accentInk : colors.text,
                ),
              ),
              SizedBox(
                height: 4,
                child: events > 0
                    ? Container(
                        width: 4,
                        height: 4,
                        decoration: BoxDecoration(
                          color: isSelected ? colors.accentInk : colors.accent,
                          shape: BoxShape.circle,
                        ),
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MonthNavButton extends StatelessWidget {
  const _MonthNavButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = ZylvaniTheme.of(context).colors;
    return ZylvaniTestSemantics(
      identifier: label == 'Previous month'
          ? 'month-calendar-prev'
          : 'month-calendar-next',
      label: label,
      button: true,
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(icon, color: colors.text),
        tooltip: label,
      ),
    );
  }
}
