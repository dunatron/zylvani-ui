import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_theme_data.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../buttons/zylvani_interactive_surface.dart';

/// Named preset for [AppDateRangePicker].
@immutable
class AppDateRangePreset {
  const AppDateRangePreset({required this.label, required this.resolve});

  final String label;
  final DateTimeRange Function(DateTime now) resolve;
}

/// Warm Obsidian calendar range popover with quick presets, interactive
/// start/end selection with hover range highlight, month navigation,
/// clearable trigger pill, and [FocusScope] + Escape dismissal.
class AppDateRangePicker extends StatefulWidget {
  const AppDateRangePicker({
    super.key,
    this.value,
    this.onChanged,
    this.label,
    this.placeholder = 'Select date range',
    this.enabled = true,
    this.clearable = true,
    this.presets,
    this.firstDate,
    this.lastDate,
    this.timezoneLabel,
    this.isLive = false,
    this.onLiveChanged,
    this.semanticsIdentifier,
  });

  final DateTimeRange? value;
  final ValueChanged<DateTimeRange?>? onChanged;
  final String? label;
  final String placeholder;
  final bool enabled;
  final bool clearable;
  final List<AppDateRangePreset>? presets;
  final DateTime? firstDate;
  final DateTime? lastDate;

  /// Optional short timezone badge displayed next to the trigger (e.g. `UTC`).
  final String? timezoneLabel;

  /// Whether live streaming mode is active (rendered when [onLiveChanged] is set).
  final bool isLive;

  /// Optional callback enabling a Live toggle pill beside the range trigger.
  final ValueChanged<bool>? onLiveChanged;

  final String? semanticsIdentifier;

  /// Relative telemetry presets (`15m`, `1h`, `6h`, `24h`, `7d`, `30d`).
  static List<AppDateRangePreset> relativeTelemetryPresets() => [
    AppDateRangePreset(
      label: 'Last 15m',
      resolve: (now) => DateTimeRange(
        start: now.subtract(const Duration(minutes: 15)),
        end: now,
      ),
    ),
    AppDateRangePreset(
      label: 'Last 1h',
      resolve: (now) => DateTimeRange(
        start: now.subtract(const Duration(hours: 1)),
        end: now,
      ),
    ),
    AppDateRangePreset(
      label: 'Last 6h',
      resolve: (now) => DateTimeRange(
        start: now.subtract(const Duration(hours: 6)),
        end: now,
      ),
    ),
    AppDateRangePreset(
      label: 'Last 24h',
      resolve: (now) => DateTimeRange(
        start: now.subtract(const Duration(hours: 24)),
        end: now,
      ),
    ),
    AppDateRangePreset(
      label: 'Last 7d',
      resolve: (now) =>
          DateTimeRange(start: now.subtract(const Duration(days: 7)), end: now),
    ),
    AppDateRangePreset(
      label: 'Last 30d',
      resolve: (now) => DateTimeRange(
        start: now.subtract(const Duration(days: 30)),
        end: now,
      ),
    ),
  ];

  static List<AppDateRangePreset> defaultPresets() => [
    AppDateRangePreset(
      label: 'Today',
      resolve: (now) {
        final d = DateTime(now.year, now.month, now.day);
        return DateTimeRange(start: d, end: d);
      },
    ),
    AppDateRangePreset(
      label: 'Last 7 days',
      resolve: (now) {
        final end = DateTime(now.year, now.month, now.day);
        return DateTimeRange(
          start: end.subtract(const Duration(days: 6)),
          end: end,
        );
      },
    ),
    AppDateRangePreset(
      label: 'Last 30 days',
      resolve: (now) {
        final end = DateTime(now.year, now.month, now.day);
        return DateTimeRange(
          start: end.subtract(const Duration(days: 29)),
          end: end,
        );
      },
    ),
    AppDateRangePreset(
      label: 'This month',
      resolve: (now) {
        final start = DateTime(now.year, now.month, 1);
        final end = DateTime(now.year, now.month + 1, 0);
        return DateTimeRange(start: start, end: end);
      },
    ),
    AppDateRangePreset(
      label: 'This quarter',
      resolve: (now) {
        final qStartMonth = ((now.month - 1) ~/ 3) * 3 + 1;
        final start = DateTime(now.year, qStartMonth, 1);
        final end = DateTime(now.year, qStartMonth + 3, 0);
        return DateTimeRange(start: start, end: end);
      },
    ),
  ];

  @override
  State<AppDateRangePicker> createState() => _AppDateRangePickerState();
}

class _AppDateRangePickerState extends State<AppDateRangePicker> {
  final LayerLink _layerLink = LayerLink();
  final OverlayPortalController _portalController = OverlayPortalController();
  final FocusNode _triggerFocusNode = FocusNode(
    debugLabel: 'AppDateRangePickerTrigger',
  );
  final FocusScopeNode _overlayFocusScope = FocusScopeNode(
    debugLabel: 'AppDateRangePickerOverlay',
  );

  bool _isOpen = false;
  late DateTime _visibleMonth;
  DateTime? _draftStart;
  DateTime? _draftEnd;
  DateTime? _hoveredDay;

  @override
  void initState() {
    super.initState();
    final anchor = widget.value?.start ?? DateTime.now();
    _visibleMonth = DateTime(anchor.year, anchor.month, 1);
  }

  @override
  void dispose() {
    _triggerFocusNode.dispose();
    _overlayFocusScope.dispose();
    super.dispose();
  }

  DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  String _formatRange(DateTimeRange range) {
    final fmt = DateFormat('MMM d, y');
    if (_dateOnly(range.start) == _dateOnly(range.end)) {
      return fmt.format(range.start);
    }
    return '${fmt.format(range.start)} – ${fmt.format(range.end)}';
  }

  void _open() {
    if (!widget.enabled || _isOpen) return;
    final anchor = widget.value?.start ?? DateTime.now();
    setState(() {
      _isOpen = true;
      _visibleMonth = DateTime(anchor.year, anchor.month, 1);
      _draftStart = widget.value != null
          ? _dateOnly(widget.value!.start)
          : null;
      _draftEnd = widget.value != null ? _dateOnly(widget.value!.end) : null;
      _hoveredDay = null;
    });
    _portalController.show();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _isOpen) {
        _overlayFocusScope.requestFocus();
      }
    });
  }

  void _close({bool returnFocus = true}) {
    if (!_isOpen) return;
    _portalController.hide();
    setState(() {
      _isOpen = false;
      _hoveredDay = null;
    });
    if (returnFocus && mounted) {
      _triggerFocusNode.requestFocus();
    }
  }

  void _selectDay(DateTime day) {
    final d = _dateOnly(day);
    if (_draftStart == null || (_draftStart != null && _draftEnd != null)) {
      setState(() {
        _draftStart = d;
        _draftEnd = null;
      });
    } else {
      final start = d.isBefore(_draftStart!) ? d : _draftStart!;
      final end = d.isBefore(_draftStart!) ? _draftStart! : d;
      setState(() {
        _draftStart = start;
        _draftEnd = end;
      });
      widget.onChanged?.call(DateTimeRange(start: start, end: end));
      _close();
    }
  }

  void _applyPreset(AppDateRangePreset preset) {
    final range = preset.resolve(DateTime.now());
    widget.onChanged?.call(range);
    _close();
  }

  void _shiftMonth(int delta) {
    setState(() {
      _visibleMonth = DateTime(
        _visibleMonth.year,
        _visibleMonth.month + delta,
        1,
      );
    });
  }

  KeyEventResult _handleOverlayKey(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.escape) {
      _close();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final hasValue = widget.value != null;
    final displayText = hasValue
        ? _formatRange(widget.value!)
        : widget.placeholder;

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier,
      label: widget.label ?? widget.placeholder,
      value: displayText,
      enabled: widget.enabled,
      container: true,
      explicitChildNodes: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.label != null) ...[
            Text(
              widget.label!,
              style: type.label.copyWith(color: colors.textMuted),
            ),
            const SizedBox(height: 6),
          ],
          Wrap(
            spacing: ZylvaniPrimitiveSpace.s2,
            runSpacing: ZylvaniPrimitiveSpace.s1,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OverlayPortal(
                controller: _portalController,
                overlayChildBuilder: (overlayContext) =>
                    _buildPopover(overlayContext, theme: theme),
                child: CompositedTransformTarget(
                  link: _layerLink,
                  child: ZylvaniInteractiveSurface(
                    focusNode: _triggerFocusNode,
                    enabled: widget.enabled,
                    onTap: () => _isOpen ? _close() : _open(),
                    pressScale: 1.0,
                    borderRadius: BorderRadius.circular(
                      ZylvaniPrimitiveRadius.pill,
                    ),
                    restingColor: colors.surface,
                    hoverColor: colors.raised,
                    pressedColor: colors.muted,
                    restingBorderColor: _isOpen
                        ? colors.borderStrong
                        : colors.border,
                    hoverBorderColor: colors.borderStrong,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    semanticLabel: widget.label ?? widget.placeholder,
                    semanticValue: displayText,
                    semanticsIdentifier: widget.semanticsIdentifier != null
                        ? '${widget.semanticsIdentifier}-trigger'
                        : null,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.calendar_today_outlined,
                          size: 15,
                          color: colors.textMuted,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            displayText,
                            style: type.body.copyWith(
                              color: hasValue ? colors.text : colors.textSubtle,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (widget.timezoneLabel != null &&
                            widget.timezoneLabel!.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: colors.raised,
                              borderRadius: BorderRadius.circular(
                                ZylvaniPrimitiveRadius.xs,
                              ),
                              border: Border.all(color: colors.border),
                            ),
                            child: Text(
                              widget.timezoneLabel!,
                              style: type.mono.copyWith(
                                fontSize: 10,
                                color: colors.textMuted,
                              ),
                            ),
                          ),
                        ],
                        if (widget.clearable && hasValue && widget.enabled) ...[
                          const SizedBox(width: 8),
                          ZylvaniInteractiveSurface(
                            onTap: () => widget.onChanged?.call(null),
                            borderWidth: 0,
                            borderRadius: BorderRadius.circular(
                              ZylvaniPrimitiveRadius.pill,
                            ),
                            restingColor: Colors.transparent,
                            hoverColor: colors.hoverOverlay,
                            padding: const EdgeInsets.all(2),
                            semanticLabel: 'Clear date range',
                            child: Icon(
                              Icons.close_rounded,
                              size: 14,
                              color: colors.textMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              if (widget.onLiveChanged != null)
                ZylvaniInteractiveSurface(
                  enabled: widget.enabled,
                  onTap: () => widget.onLiveChanged!(!widget.isLive),
                  borderRadius: BorderRadius.circular(
                    ZylvaniPrimitiveRadius.pill,
                  ),
                  restingColor: widget.isLive
                      ? colors.successBg
                      : colors.surface,
                  hoverColor: widget.isLive ? colors.successBg : colors.raised,
                  restingBorderColor: widget.isLive
                      ? colors.success
                      : colors.border,
                  hoverBorderColor: widget.isLive
                      ? colors.success
                      : colors.borderStrong,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  semanticLabel: widget.isLive
                      ? 'Live streaming enabled'
                      : 'Enable live streaming',
                  semanticsIdentifier: widget.semanticsIdentifier != null
                      ? '${widget.semanticsIdentifier}-live-toggle'
                      : 'date-range-live-toggle',
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: widget.isLive
                              ? colors.success
                              : colors.textSubtle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Live',
                        style: type.caption.copyWith(
                          fontWeight: FontWeight.w600,
                          color: widget.isLive
                              ? colors.success
                              : colors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPopover(
    BuildContext overlayContext, {
    required ZylvaniThemeData theme,
  }) {
    final colors = theme.colors;
    final type = theme.typography;
    final presets = widget.presets ?? AppDateRangePicker.defaultPresets();
    final screenWidth = MediaQuery.sizeOf(overlayContext).width;
    final compact = screenWidth < 540;
    final popoverWidth = compact
        ? (screenWidth - 24).clamp(260.0, 340.0)
        : 452.0.clamp(320.0, screenWidth - 24);

    final presetsList = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 4, 10, 6),
          child: Text(
            'PRESETS',
            style: type.caption.copyWith(
              color: colors.textSubtle,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.6,
            ),
          ),
        ),
        for (final preset in presets)
          ZylvaniInteractiveSurface(
            onTap: () => _applyPreset(preset),
            pressScale: 1.0,
            borderWidth: 0,
            borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.sm),
            restingColor: Colors.transparent,
            hoverColor: colors.muted,
            pressedColor: colors.muted,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            semanticLabel: preset.label,
            child: Text(
              preset.label,
              style: type.body.copyWith(color: colors.text),
            ),
          ),
      ],
    );

    final calendarPane = _buildCalendarPane(colors: colors, type: type);

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () => _close(returnFocus: false),
          ),
        ),
        CompositedTransformFollower(
          link: _layerLink,
          showWhenUnlinked: false,
          offset: const Offset(0, 8),
          targetAnchor: Alignment.bottomLeft,
          followerAnchor: Alignment.topLeft,
          child: FocusScope(
            node: _overlayFocusScope,
            autofocus: true,
            onKeyEvent: _handleOverlayKey,
            child: FocusTraversalGroup(
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: popoverWidth,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.raised,
                    borderRadius: BorderRadius.circular(
                      ZylvaniPrimitiveRadius.lg,
                    ),
                    border: Border.all(color: colors.borderStrong),
                    boxShadow: theme.elevation.e2,
                  ),
                  child: compact
                      ? SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              presetsList,
                              Divider(height: 16, color: colors.borderSubtle),
                              calendarPane,
                            ],
                          ),
                        )
                      : Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(width: 140, child: presetsList),
                            Container(
                              width: 1,
                              height: 248,
                              margin: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              color: colors.borderSubtle,
                            ),
                            Expanded(child: calendarPane),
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

  Widget _buildCalendarPane({
    required ZylvaniSemanticColors colors,
    required ZylvaniTypography type,
  }) {
    final monthLabel = DateFormat('MMMM y').format(_visibleMonth);
    final firstWeekday = _visibleMonth.weekday % 7;
    final daysInMonth = DateTime(
      _visibleMonth.year,
      _visibleMonth.month + 1,
      0,
    ).day;
    const weekdays = ['Su', 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa'];

    final effectiveEnd =
        _draftEnd ??
        (_draftStart != null && _hoveredDay != null ? _hoveredDay : null);
    DateTime? rangeStart = _draftStart;
    DateTime? rangeEnd = effectiveEnd;
    if (rangeStart != null &&
        rangeEnd != null &&
        rangeEnd.isBefore(rangeStart)) {
      final tmp = rangeStart;
      rangeStart = rangeEnd;
      rangeEnd = tmp;
    }

    final totalCells = firstWeekday + daysInMonth;
    final rowCount = (totalCells / 7).ceil();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            ZylvaniInteractiveSurface(
              onTap: () => _shiftMonth(-1),
              borderWidth: 0,
              borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.sm),
              restingColor: Colors.transparent,
              hoverColor: colors.muted,
              padding: const EdgeInsets.all(6),
              semanticLabel: 'Previous month',
              child: Icon(
                Icons.chevron_left_rounded,
                size: 18,
                color: colors.textMuted,
              ),
            ),
            Expanded(
              child: Text(
                monthLabel,
                textAlign: TextAlign.center,
                style: type.label.copyWith(
                  color: colors.text,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ZylvaniInteractiveSurface(
              onTap: () => _shiftMonth(1),
              borderWidth: 0,
              borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.sm),
              restingColor: Colors.transparent,
              hoverColor: colors.muted,
              padding: const EdgeInsets.all(6),
              semanticLabel: 'Next month',
              child: Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: colors.textMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final wd in weekdays)
              Expanded(
                child: Text(
                  wd,
                  textAlign: TextAlign.center,
                  style: type.caption.copyWith(color: colors.textSubtle),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        for (var r = 0; r < rowCount; r++)
          Row(
            children: [
              for (var c = 0; c < 7; c++)
                Expanded(
                  child: _buildDayCell(
                    cellIndex: r * 7 + c,
                    firstWeekday: firstWeekday,
                    daysInMonth: daysInMonth,
                    rangeStart: rangeStart,
                    rangeEnd: rangeEnd,
                    colors: colors,
                    type: type,
                  ),
                ),
            ],
          ),
      ],
    );
  }

  Widget _buildDayCell({
    required int cellIndex,
    required int firstWeekday,
    required int daysInMonth,
    required DateTime? rangeStart,
    required DateTime? rangeEnd,
    required ZylvaniSemanticColors colors,
    required ZylvaniTypography type,
  }) {
    final dayNum = cellIndex - firstWeekday + 1;
    if (dayNum < 1 || dayNum > daysInMonth) {
      return const SizedBox(height: 32);
    }
    final day = DateTime(_visibleMonth.year, _visibleMonth.month, dayNum);
    final isDisabled =
        (widget.firstDate != null &&
            day.isBefore(_dateOnly(widget.firstDate!))) ||
        (widget.lastDate != null && day.isAfter(_dateOnly(widget.lastDate!)));

    final isStart = rangeStart != null && day == rangeStart;
    final isEnd = rangeEnd != null && day == rangeEnd;
    final isSelected = isStart || isEnd;
    final inRange =
        rangeStart != null &&
        rangeEnd != null &&
        day.isAfter(rangeStart) &&
        day.isBefore(rangeEnd);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: ZylvaniInteractiveSurface(
        enabled: !isDisabled,
        selected: isSelected,
        onTap: () => _selectDay(day),
        onHoverChanged: (hovering) {
          if (_draftStart != null && _draftEnd == null) {
            setState(() => _hoveredDay = hovering ? day : null);
          }
        },
        pressScale: 1.0,
        borderWidth: 0,
        borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.sm),
        restingColor: isSelected
            ? colors.accent
            : inRange
            ? colors.muted
            : Colors.transparent,
        hoverColor: isSelected ? colors.accentHover : colors.muted,
        selectedColor: colors.accent,
        padding: const EdgeInsets.symmetric(vertical: 6),
        semanticLabel: DateFormat('MMMM d, y').format(day),
        child: Center(
          child: Text(
            '$dayNum',
            style: type.caption.copyWith(
              color: isDisabled
                  ? colors.textSubtle
                  : isSelected
                  ? colors.accentInk
                  : colors.text,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }
}
