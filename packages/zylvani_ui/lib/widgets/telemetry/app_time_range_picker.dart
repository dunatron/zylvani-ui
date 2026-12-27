import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import 'time_domain_controller.dart';

/// A selectable time-range preset for [AppTimeRangePicker].
@immutable
class AppTimeRangePreset {
  const AppTimeRangePreset({
    required this.id,
    required this.shortLabel,
    required this.label,
    required this.duration,
  });

  /// Stable identifier (for example, '15m', '24h', '7d').
  final String id;

  /// Compact button label (for example, '15m', '1h', '7d').
  final String shortLabel;

  /// Accessible / descriptive label (for example, 'Last 15 minutes').
  final String label;

  /// Relative window duration ending at the domain end, or null for the full
  /// unzoomed domain.
  final Duration? duration;

  static const AppTimeRangePreset last15m = AppTimeRangePreset(
    id: '15m',
    shortLabel: '15m',
    label: 'Last 15 minutes',
    duration: Duration(minutes: 15),
  );

  static const AppTimeRangePreset last1h = AppTimeRangePreset(
    id: '1h',
    shortLabel: '1h',
    label: 'Last 1 hour',
    duration: Duration(hours: 1),
  );

  static const AppTimeRangePreset last6h = AppTimeRangePreset(
    id: '6h',
    shortLabel: '6h',
    label: 'Last 6 hours',
    duration: Duration(hours: 6),
  );

  static const AppTimeRangePreset last24h = AppTimeRangePreset(
    id: '24h',
    shortLabel: '24h',
    label: 'Last 24 hours',
    duration: Duration(hours: 24),
  );

  static const AppTimeRangePreset last7d = AppTimeRangePreset(
    id: '7d',
    shortLabel: '7d',
    label: 'Last 7 days',
    duration: Duration(days: 7),
  );

  static const AppTimeRangePreset last30d = AppTimeRangePreset(
    id: '30d',
    shortLabel: '30d',
    label: 'Last 30 days',
    duration: Duration(days: 30),
  );

  static const AppTimeRangePreset all = AppTimeRangePreset(
    id: 'all',
    shortLabel: 'All',
    label: 'Full range',
    duration: null,
  );

  /// Standard preset list: 15m, 1h, 6h, 24h, 7d, 30d.
  static const List<AppTimeRangePreset> defaults = <AppTimeRangePreset>[
    last15m,
    last1h,
    last6h,
    last24h,
    last7d,
    last30d,
  ];

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppTimeRangePreset &&
          id == other.id &&
          shortLabel == other.shortLabel &&
          label == other.label &&
          duration == other.duration;

  @override
  int get hashCode => Object.hash(id, shortLabel, label, duration);
}

/// Selectable display time zone for [AppTimeRangePicker].
@immutable
class AppTimeZoneOption {
  const AppTimeZoneOption({
    required this.id,
    required this.label,
    required this.shortLabel,
    this.offset,
    this.isLocal = false,
  });

  /// Stable identifier (for example, 'utc', 'local', 'Pacific/Auckland').
  final String id;

  /// Descriptive label displayed in the time-zone menu.
  final String label;

  /// Compact badge label (for example, 'UTC', 'Local', 'UTC+13').
  final String shortLabel;

  /// Fixed UTC offset applied when [isLocal] is false. Null defaults to UTC.
  final Duration? offset;

  /// When true, converts timestamps using `DateTime.toLocal()`.
  final bool isLocal;

  static const AppTimeZoneOption utc = AppTimeZoneOption(
    id: 'utc',
    label: 'UTC (Coordinated Universal Time)',
    shortLabel: 'UTC',
    offset: Duration.zero,
  );

  static const AppTimeZoneOption local = AppTimeZoneOption(
    id: 'local',
    label: 'Local browser time',
    shortLabel: 'Local',
    isLocal: true,
  );

  static const List<AppTimeZoneOption> defaults = <AppTimeZoneOption>[
    local,
    utc,
  ];

  /// Converts [dt] into wall-clock components representing this time zone.
  DateTime apply(DateTime dt) {
    if (isLocal) return dt.toLocal();
    final utcTime = dt.toUtc();
    if (offset == null || offset == Duration.zero) return utcTime;
    return utcTime.add(offset!);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppTimeZoneOption &&
          id == other.id &&
          shortLabel == other.shortLabel &&
          offset == other.offset &&
          isLocal == other.isLocal;

  @override
  int get hashCode => Object.hash(id, shortLabel, offset, isLocal);
}

/// Compact time-range preset strip with optional custom-range trigger, reset,
/// time-zone selector, and integrated histogram brush
/// control, bound to [ZylvaniTimeDomainController] or standalone callbacks.
class AppTimeRangePicker extends StatefulWidget {
  const AppTimeRangePicker({
    super.key,
    this.controller,
    this.value,
    this.fullDomain,
    this.onChanged,
    this.presets = AppTimeRangePreset.defaults,
    this.selectedPresetId,
    this.showCustomRange = true,
    this.customRangeLabel = 'Custom',
    this.onCustomRange,
    this.onPickCustomRange,
    this.showReset = true,
    this.showTimeZone = false,
    this.timeZone,
    this.timeZones = AppTimeZoneOption.defaults,
    this.onTimeZoneChanged,
    this.showBrush = false,
    this.brushBucketValues,
    this.brushHeight = 44,
    this.brushShowLabels = true,
    this.nowBuilder,
    this.semanticsIdentifier,
  });

  /// Optional shared time-domain controller. When provided, preset taps and
  /// custom ranges update [ZylvaniTimeDomainController] directly.
  final ZylvaniTimeDomainController? controller;

  /// Standalone selected range (used when [controller] is null).
  final DateTimeRange? value;

  /// Standalone full-domain baseline (used when [controller] is null).
  final DateTimeRange? fullDomain;

  /// Callback invoked whenever a preset, custom range, or reset changes the
  /// selected [DateTimeRange].
  final ValueChanged<DateTimeRange>? onChanged;

  /// Configurable list of quick presets.
  final List<AppTimeRangePreset> presets;

  /// Optional explicit selected preset ID override.
  final String? selectedPresetId;

  /// Whether to show the custom-range trigger button.
  final bool showCustomRange;

  /// Label for the custom-range trigger button.
  final String customRangeLabel;

  /// Simple callback when the user taps the custom-range trigger.
  final VoidCallback? onCustomRange;

  /// Async custom-range picker callback; when neither [onCustomRange] nor
  /// [onPickCustomRange] is supplied, falls back to [showDateRangePicker].
  final Future<DateTimeRange?> Function(
    BuildContext context,
    DateTimeRange? current,
  )?
  onPickCustomRange;

  /// Whether to show a Reset button when the active window is zoomed inside
  /// the full domain.
  final bool showReset;

  /// Whether to show the time-zone selector pill (also shown automatically when
  /// [timeZone] or [onTimeZoneChanged] is provided).
  final bool showTimeZone;

  /// Active time-zone option for formatting displayed timestamps.
  final AppTimeZoneOption? timeZone;

  /// Available time-zone options in the selector menu.
  final List<AppTimeZoneOption> timeZones;

  /// Invoked when the user picks a different time zone.
  final ValueChanged<AppTimeZoneOption>? onTimeZoneChanged;

  /// Renders an integrated [AppTimeRangeBrush] below the preset strip.
  /// Also enabled automatically when [brushBucketValues] is non-null.
  final bool showBrush;

  /// Optional histogram density buckets rendered inside the integrated brush.
  final List<double>? brushBucketValues;

  /// Height of the integrated histogram brush strip.
  final double brushHeight;

  /// Whether to show start/end labels beneath the integrated brush.
  final bool brushShowLabels;

  /// Clock provider for relative preset calculations when no domain end exists.
  final DateTime Function()? nowBuilder;

  /// Optional accessibility/test identifier.
  final String? semanticsIdentifier;

  @override
  State<AppTimeRangePicker> createState() => _AppTimeRangePickerState();
}

class _AppTimeRangePickerState extends State<AppTimeRangePicker> {
  @override
  void initState() {
    super.initState();
    widget.controller?.addListener(_onControllerChanged);
  }

  @override
  void didUpdateWidget(covariant AppTimeRangePicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_onControllerChanged);
      widget.controller?.addListener(_onControllerChanged);
    }
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_onControllerChanged);
    super.dispose();
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  DateTimeRange? get _effectiveRange =>
      widget.controller?.visibleDomain ?? widget.value;

  DateTimeRange? get _effectiveFull =>
      widget.controller?.fullDomain ?? widget.fullDomain;

  bool get _isZoomed {
    if (widget.controller != null) return widget.controller!.isZoomed;
    final range = widget.value;
    final full = widget.fullDomain;
    if (range == null || full == null) return false;
    return range.start.isAfter(full.start) || range.end.isBefore(full.end);
  }

  String? get _activePresetId {
    if (widget.selectedPresetId != null) return widget.selectedPresetId;
    final range = _effectiveRange;
    if (range == null) return null;
    final full = _effectiveFull;
    final dur = range.duration;
    for (final preset in widget.presets) {
      if (preset.duration == null) {
        if (full != null &&
            !range.start.isAfter(full.start) &&
            !range.end.isBefore(full.end)) {
          return preset.id;
        }
        continue;
      }
      final diff = (dur - preset.duration!).abs();
      if (diff <= const Duration(seconds: 60)) {
        return preset.id;
      }
    }
    return null;
  }

  void _selectPreset(AppTimeRangePreset preset) {
    final ctrl = widget.controller;
    final anchorEnd =
        ctrl?.fullDomain.end ??
        widget.fullDomain?.end ??
        widget.value?.end ??
        (widget.nowBuilder ?? DateTime.now)();

    if (preset.duration == null) {
      if (ctrl != null) {
        ctrl.resetZoom();
        widget.onChanged?.call(ctrl.visibleDomain);
      } else if (widget.fullDomain != null) {
        widget.onChanged?.call(widget.fullDomain!);
      }
      return;
    }

    final next = DateTimeRange(
      start: anchorEnd.subtract(preset.duration!),
      end: anchorEnd,
    );

    if (ctrl != null) {
      if (next.start.isBefore(ctrl.fullDomain.start) ||
          next.end.isAfter(ctrl.fullDomain.end)) {
        ctrl.setDomain(next, resetVisible: true);
      } else {
        ctrl.zoomTo(next);
      }
      widget.onChanged?.call(ctrl.visibleDomain);
    } else {
      widget.onChanged?.call(next);
    }
  }

  Future<void> _handleCustomRange() async {
    if (widget.onCustomRange != null) {
      widget.onCustomRange!.call();
      return;
    }
    final current = _effectiveRange;
    final DateTimeRange? picked;
    if (widget.onPickCustomRange != null) {
      picked = await widget.onPickCustomRange!(context, current);
    } else {
      final now = (widget.nowBuilder ?? DateTime.now)();
      picked = await showDateRangePicker(
        context: context,
        firstDate: now.subtract(const Duration(days: 365 * 5)),
        lastDate: now.add(const Duration(days: 365)),
        initialDateRange: current,
      );
    }
    if (picked == null || !mounted) return;
    final ctrl = widget.controller;
    if (ctrl != null) {
      if (picked.start.isBefore(ctrl.fullDomain.start) ||
          picked.end.isAfter(ctrl.fullDomain.end)) {
        ctrl.setDomain(picked, resetVisible: true);
      } else {
        ctrl.zoomTo(picked);
      }
      widget.onChanged?.call(ctrl.visibleDomain);
    } else {
      widget.onChanged?.call(picked);
    }
  }

  void _handleReset() {
    final ctrl = widget.controller;
    if (ctrl != null) {
      ctrl.resetZoom();
      widget.onChanged?.call(ctrl.visibleDomain);
    } else if (widget.fullDomain != null) {
      widget.onChanged?.call(widget.fullDomain!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final spacing = theme.spacing;
    final radii = theme.radii;
    final typography = theme.typography;
    final activeId = _activePresetId;

    final showTz =
        widget.showTimeZone ||
        widget.timeZone != null ||
        widget.onTimeZoneChanged != null;
    final activeTz =
        widget.timeZone ??
        (widget.timeZones.isNotEmpty
            ? widget.timeZones.first
            : AppTimeZoneOption.local);
    final showBrushStrip =
        (widget.showBrush || widget.brushBucketValues != null) &&
        (_effectiveFull != null || widget.controller != null);

    final controls = Wrap(
      spacing: spacing.s2,
      runSpacing: spacing.s2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: colors.muted,
            borderRadius: radii.smAll,
            border: Border.all(color: colors.border),
          ),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final preset in widget.presets)
                _PresetChip(
                  label: preset.shortLabel,
                  semanticLabel: preset.label,
                  selected: preset.id == activeId,
                  onTap: () => _selectPreset(preset),
                ),
            ],
          ),
        ),
        if (widget.showCustomRange)
          _ActionPill(
            icon: Icons.date_range_outlined,
            label: widget.customRangeLabel,
            selected: activeId == null && _effectiveRange != null,
            onTap: _handleCustomRange,
          ),
        if (showTz)
          _TimeZonePill(
            active: activeTz,
            options: widget.timeZones,
            onSelected: widget.onTimeZoneChanged,
          ),
        if (widget.showReset && _isZoomed)
          _ActionPill(
            icon: Icons.refresh_rounded,
            label: 'Reset',
            selected: false,
            onTap: _handleReset,
          ),
        if (_effectiveRange != null)
          Text(
            _formatRangeSummary(
              _effectiveRange!,
              timeZone: showTz ? activeTz : null,
            ),
            style: typography.monoSm.copyWith(
              color: colors.textMuted,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
      ],
    );

    return ZylvaniTestSemantics(
      container: true,
      explicitChildNodes: true,
      identifier: widget.semanticsIdentifier,
      label: 'Time range picker',
      child: showBrushStrip
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                controls,
                SizedBox(height: spacing.s2),
                AppTimeRangeBrush(
                  controller: widget.controller,
                  fullDomain: widget.controller == null ? _effectiveFull : null,
                  selection: widget.controller == null ? _effectiveRange : null,
                  bucketValues: widget.brushBucketValues,
                  height: widget.brushHeight,
                  showLabels: widget.brushShowLabels,
                  onSelectionEnd: widget.controller == null
                      ? widget.onChanged
                      : (range) => widget.onChanged?.call(range),
                ),
              ],
            )
          : controls,
    );
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({
    required this.label,
    required this.semanticLabel,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String semanticLabel;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final radii = theme.radii;
    final typography = theme.typography;

    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      child: Material(
        color: selected ? colors.surface : Colors.transparent,
        borderRadius: radii.smAll,
        child: InkWell(
          borderRadius: radii.smAll,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            child: Text(
              label,
              style: typography.labelSm.copyWith(
                color: selected ? colors.text : colors.textMuted,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionPill extends StatelessWidget {
  const _ActionPill({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final radii = theme.radii;
    final typography = theme.typography;

    return Material(
      color: selected ? colors.raised : colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: radii.smAll,
        side: BorderSide(color: selected ? colors.accent : colors.border),
      ),
      child: InkWell(
        borderRadius: radii.smAll,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 14,
                color: selected ? colors.accent : colors.textMuted,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: typography.labelSm.copyWith(
                  color: selected ? colors.text : colors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Interactive horizontal time-range brush bar with optional background
/// density bars, drag-to-select windowing, and double-tap zoom reset.
///
/// Binds directly to [ZylvaniTimeDomainController] or works standalone via
/// [fullDomain], [selection], [onSelectionChanged], and [onSelectionEnd].
class AppTimeRangeBrush extends StatefulWidget {
  const AppTimeRangeBrush({
    super.key,
    this.controller,
    this.fullDomain,
    this.selection,
    this.onSelectionChanged,
    this.onSelectionEnd,
    this.bucketValues,
    this.zoomOnCommit = true,
    this.showLabels = true,
    this.height = 40,
    this.semanticsIdentifier,
  }) : assert(
         controller != null || fullDomain != null,
         'AppTimeRangeBrush requires either controller or fullDomain.',
       );

  /// Optional shared time-domain controller.
  final ZylvaniTimeDomainController? controller;

  /// Standalone full-domain baseline (required when [controller] is null).
  final DateTimeRange? fullDomain;

  /// Standalone active selection range (used when [controller] is null).
  final DateTimeRange? selection;

  /// Called continuously while the user drags a brush selection.
  final ValueChanged<DateTimeRange>? onSelectionChanged;

  /// Called when the user finishes a drag selection.
  final ValueChanged<DateTimeRange>? onSelectionEnd;

  /// Optional density histogram values painted subtly inside the brush track.
  final List<double>? bucketValues;

  /// When bound to [controller], commits the brush as the new visible domain
  /// on drag end.
  final bool zoomOnCommit;

  /// Whether to show start and end timestamp captions below the brush track.
  final bool showLabels;

  /// Height of the interactive brush track.
  final double height;

  /// Optional accessibility/test identifier.
  final String? semanticsIdentifier;

  @override
  State<AppTimeRangeBrush> createState() => _AppTimeRangeBrushState();
}

class _AppTimeRangeBrushState extends State<AppTimeRangeBrush> {
  double? _dragStartFrac;
  double? _dragCurrentFrac;

  @override
  void initState() {
    super.initState();
    widget.controller?.addListener(_onControllerChanged);
  }

  @override
  void didUpdateWidget(covariant AppTimeRangeBrush oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_onControllerChanged);
      widget.controller?.addListener(_onControllerChanged);
    }
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_onControllerChanged);
    super.dispose();
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  DateTimeRange get _fullDomain =>
      widget.controller?.fullDomain ?? widget.fullDomain!;

  DateTimeRange? get _activeSelection {
    if (_dragStartFrac != null && _dragCurrentFrac != null) {
      final a = math.min(_dragStartFrac!, _dragCurrentFrac!);
      final b = math.max(_dragStartFrac!, _dragCurrentFrac!);
      return DateTimeRange(
        start: _timeForFraction(a),
        end: _timeForFraction(b),
      );
    }
    final ctrl = widget.controller;
    if (ctrl != null) {
      return ctrl.brushSelection ?? (ctrl.isZoomed ? ctrl.visibleDomain : null);
    }
    return widget.selection;
  }

  DateTime _timeForFraction(double frac) {
    final full = _fullDomain;
    final startUs = full.start.microsecondsSinceEpoch;
    final span = full.end.microsecondsSinceEpoch - startUs;
    final clamped = frac.clamp(0.0, 1.0);
    return DateTime.fromMicrosecondsSinceEpoch(
      startUs + (span * clamped).round(),
      isUtc: full.start.isUtc,
    );
  }

  double _fractionForTime(DateTime t) {
    final full = _fullDomain;
    final span =
        full.end.microsecondsSinceEpoch - full.start.microsecondsSinceEpoch;
    if (span <= 0) return 0.0;
    return ((t.microsecondsSinceEpoch - full.start.microsecondsSinceEpoch) /
            span)
        .clamp(0.0, 1.0);
  }

  void _startDrag(double dx, double width) {
    if (width <= 0) return;
    final f = (dx / width).clamp(0.0, 1.0);
    setState(() {
      _dragStartFrac = f;
      _dragCurrentFrac = f;
    });
  }

  void _updateDrag(double dx, double width) {
    if (width <= 0 || _dragStartFrac == null) return;
    final f = (dx / width).clamp(0.0, 1.0);
    setState(() {
      _dragCurrentFrac = f;
    });
    final range = _activeSelection;
    if (range != null && range.duration > Duration.zero) {
      widget.controller?.setBrushSelection(range);
      widget.onSelectionChanged?.call(range);
    }
  }

  void _endDrag() {
    final range = _activeSelection;
    setState(() {
      _dragStartFrac = null;
      _dragCurrentFrac = null;
    });
    if (range == null || range.duration <= Duration.zero) {
      widget.controller?.setBrushSelection(null);
      return;
    }
    final ctrl = widget.controller;
    if (ctrl != null) {
      if (widget.zoomOnCommit) {
        ctrl.zoomTo(range);
      } else {
        ctrl.setBrushSelection(range);
      }
    }
    widget.onSelectionEnd?.call(range);
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final spacing = theme.spacing;
    final radii = theme.radii;
    final typography = theme.typography;

    final sel = _activeSelection;
    final startFrac = sel != null ? _fractionForTime(sel.start) : 0.0;
    final endFrac = sel != null ? _fractionForTime(sel.end) : 1.0;

    return ZylvaniTestSemantics(
      container: true,
      explicitChildNodes: true,
      identifier: widget.semanticsIdentifier,
      label: 'Time range brush',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: widget.height,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragStart: (d) =>
                      _startDrag(d.localPosition.dx, width),
                  onHorizontalDragUpdate: (d) =>
                      _updateDrag(d.localPosition.dx, width),
                  onHorizontalDragEnd: (_) => _endDrag(),
                  onDoubleTap: () {
                    widget.controller?.resetZoom();
                    widget.onSelectionEnd?.call(_fullDomain);
                  },
                  child: ClipRRect(
                    borderRadius: radii.smAll,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: colors.bg,
                        borderRadius: radii.smAll,
                        border: Border.all(color: colors.border),
                      ),
                      child: RepaintBoundary(
                        child: CustomPaint(
                          size: Size(width, widget.height),
                          painter: _BrushPainter(
                            buckets: widget.bucketValues,
                            hasSelection: sel != null,
                            startFrac: startFrac,
                            endFrac: endFrac,
                            barColor: colors.textSubtle.withValues(alpha: 0.35),
                            selectionFill: colors.accent.withValues(
                              alpha: 0.16,
                            ),
                            selectionBorder: colors.accent,
                            dimFill: colors.bg.withValues(alpha: 0.55),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (widget.showLabels) ...[
            SizedBox(height: spacing.s1),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: spacing.s2,
              runSpacing: spacing.s1,
              children: [
                Text(
                  _formatStamp(_fullDomain.start, _fullDomain.duration),
                  style: typography.caption.copyWith(
                    color: colors.textSubtle,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (sel != null)
                  Text(
                    _formatRangeSummary(sel),
                    style: typography.captionStrong.copyWith(
                      color: colors.textMuted,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                Text(
                  _formatStamp(_fullDomain.end, _fullDomain.duration),
                  style: typography.caption.copyWith(
                    color: colors.textSubtle,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _BrushPainter extends CustomPainter {
  const _BrushPainter({
    required this.buckets,
    required this.hasSelection,
    required this.startFrac,
    required this.endFrac,
    required this.barColor,
    required this.selectionFill,
    required this.selectionBorder,
    required this.dimFill,
  });

  final List<double>? buckets;
  final bool hasSelection;
  final double startFrac;
  final double endFrac;
  final Color barColor;
  final Color selectionFill;
  final Color selectionBorder;
  final Color dimFill;

  @override
  void paint(Canvas canvas, Size size) {
    final data = buckets;
    if (data != null && data.isNotEmpty) {
      double maxV = 0;
      for (final v in data) {
        if (v > maxV) maxV = v;
      }
      if (maxV > 0) {
        final barPaint = Paint()..color = barColor;
        final step = size.width / data.length;
        final barW = math.max(1.0, step - 1.5);
        for (var i = 0; i < data.length; i++) {
          final h = (data[i].clamp(0.0, maxV) / maxV) * (size.height - 6);
          final x = i * step + (step - barW) / 2;
          canvas.drawRect(
            Rect.fromLTWH(x, size.height - h - 2, barW, h),
            barPaint,
          );
        }
      }
    }

    if (!hasSelection) return;

    final left = (startFrac * size.width).clamp(0.0, size.width);
    final right = (endFrac * size.width).clamp(left, size.width);

    final dimPaint = Paint()..color = dimFill;
    if (left > 0) {
      canvas.drawRect(Rect.fromLTWH(0, 0, left, size.height), dimPaint);
    }
    if (right < size.width) {
      canvas.drawRect(
        Rect.fromLTWH(right, 0, size.width - right, size.height),
        dimPaint,
      );
    }

    final selRect = Rect.fromLTWH(
      left,
      0,
      math.max(2.0, right - left),
      size.height,
    );
    canvas.drawRect(selRect, Paint()..color = selectionFill);

    final handlePaint = Paint()
      ..color = selectionBorder
      ..strokeWidth = 2.0;
    canvas.drawLine(Offset(left, 0), Offset(left, size.height), handlePaint);
    canvas.drawLine(Offset(right, 0), Offset(right, size.height), handlePaint);
  }

  @override
  bool shouldRepaint(covariant _BrushPainter oldDelegate) =>
      oldDelegate.buckets != buckets ||
      oldDelegate.hasSelection != hasSelection ||
      oldDelegate.startFrac != startFrac ||
      oldDelegate.endFrac != endFrac ||
      oldDelegate.barColor != barColor ||
      oldDelegate.selectionFill != selectionFill ||
      oldDelegate.selectionBorder != selectionBorder ||
      oldDelegate.dimFill != dimFill;
}

String _formatStamp(DateTime d, Duration span) {
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  if (span.inHours <= 48) {
    final h = d.hour.toString().padLeft(2, '0');
    final min = d.minute.toString().padLeft(2, '0');
    return '$m/$day $h:$min';
  }
  return '$m/$day';
}

class _TimeZonePill extends StatelessWidget {
  const _TimeZonePill({
    required this.active,
    required this.options,
    this.onSelected,
  });

  final AppTimeZoneOption active;
  final List<AppTimeZoneOption> options;
  final ValueChanged<AppTimeZoneOption>? onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final radii = theme.radii;
    final typography = theme.typography;

    final pill = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: radii.smAll,
        border: Border.all(color: colors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.public_rounded, size: 14, color: colors.textMuted),
          const SizedBox(width: 5),
          Text(
            active.shortLabel,
            style: typography.monoSm.copyWith(
              color: colors.text,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (onSelected != null && options.length > 1) ...[
            const SizedBox(width: 3),
            Icon(Icons.expand_more_rounded, size: 14, color: colors.textSubtle),
          ],
        ],
      ),
    );

    if (onSelected == null || options.length <= 1) {
      return Semantics(label: 'Time zone ${active.label}', child: pill);
    }

    return PopupMenuButton<AppTimeZoneOption>(
      tooltip: 'Time zone',
      onSelected: onSelected,
      itemBuilder: (context) => [
        for (final tz in options)
          PopupMenuItem<AppTimeZoneOption>(
            value: tz,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    tz.label,
                    style: typography.body.copyWith(
                      color: colors.text,
                      fontWeight: tz.id == active.id
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  tz.shortLabel,
                  style: typography.monoSm.copyWith(
                    color: colors.textMuted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (tz.id == active.id) ...[
                  const SizedBox(width: 6),
                  Icon(Icons.check_rounded, size: 14, color: colors.accent),
                ],
              ],
            ),
          ),
      ],
      child: pill,
    );
  }
}

String _formatRangeSummary(DateTimeRange range, {AppTimeZoneOption? timeZone}) {
  final span = range.duration;
  final start = timeZone != null ? timeZone.apply(range.start) : range.start;
  final end = timeZone != null ? timeZone.apply(range.end) : range.end;
  final suffix = timeZone != null ? ' ${timeZone.shortLabel}' : '';
  return '${_formatStamp(start, span)} → ${_formatStamp(end, span)}$suffix';
}
