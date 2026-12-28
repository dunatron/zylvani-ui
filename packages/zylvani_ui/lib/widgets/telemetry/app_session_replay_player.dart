import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/zylvani_tokens.dart';
import '../overlays/app_tooltip.dart';

/// Semantic category for a recorded event on a session replay timeline.
enum AppReplayEventKind {
  /// Unhandled exception, console error, or failed assertion.
  error,

  /// HTTP, GraphQL, or WebSocket request/response.
  network,

  /// Console log, warning, or diagnostic output.
  console,

  /// Pointer click, tap, or keyboard activation.
  click,

  /// Route transition or page navigation.
  navigation,

  /// Domain-specific custom marker.
  custom,
}

/// Immutable timeline event displayed in [AppSessionReplayPlayer].
@immutable
class AppReplayEvent {
  const AppReplayEvent({
    required this.id,
    required this.offset,
    required this.kind,
    required this.title,
    this.subtitle,
    this.statusCode,
    this.metadata = const <String, Object?>{},
  });

  /// Stable identifier for selection, keys, and semantics.
  final String id;

  /// Time offset from the start of the replay.
  final Duration offset;

  /// Event category used for marker coloring and filtering.
  final AppReplayEventKind kind;

  /// Primary single-line summary shown in tooltips and the event rail.
  final String title;

  /// Optional secondary detail line (e.g. URL, stack frame, or target).
  final String? subtitle;

  /// Optional numeric status code (e.g. HTTP 200, 404, 500) for network events.
  final int? statusCode;

  /// Arbitrary domain-agnostic key/value metadata for inspector panels.
  final Map<String, Object?> metadata;

  AppReplayEvent copyWith({
    String? id,
    Duration? offset,
    AppReplayEventKind? kind,
    String? title,
    String? subtitle,
    int? statusCode,
    Map<String, Object?>? metadata,
  }) {
    return AppReplayEvent(
      id: id ?? this.id,
      offset: offset ?? this.offset,
      kind: kind ?? this.kind,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      statusCode: statusCode ?? this.statusCode,
      metadata: metadata ?? this.metadata,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppReplayEvent &&
        other.id == id &&
        other.offset == offset &&
        other.kind == kind &&
        other.title == title &&
        other.subtitle == subtitle &&
        other.statusCode == statusCode &&
        mapEquals(other.metadata, metadata);
  }

  @override
  int get hashCode => Object.hash(
    id,
    offset,
    kind,
    title,
    subtitle,
    statusCode,
    Object.hashAllUnordered(
      metadata.entries.map((e) => Object.hash(e.key, e.value)),
    ),
  );
}

/// Immutable idle period on a session replay timeline that can be shaded and
/// optionally skipped during playback.
@immutable
class AppReplayInactivityRange {
  const AppReplayInactivityRange({required this.start, required this.end});

  /// Inclusive start offset of the inactive period.
  final Duration start;

  /// Exclusive end offset of the inactive period.
  final Duration end;

  /// Effective length of the inactive period.
  Duration get duration => end > start ? end - start : Duration.zero;

  /// Whether [position] falls within `[start, end)`.
  bool contains(Duration position) => position >= start && position < end;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppReplayInactivityRange &&
        other.start == start &&
        other.end == end;
  }

  @override
  int get hashCode => Object.hash(start, end);
}

/// Playback controller for [AppSessionReplayPlayer].
///
/// Manages playback position, total duration, play/pause timer, playback speed
/// (`1x`, `2x`, `4x`, `8x`), and automatic skipping of [inactivityRanges].
class AppSessionReplayController extends ChangeNotifier {
  AppSessionReplayController({
    Duration duration = Duration.zero,
    Duration initialPosition = Duration.zero,
    double initialSpeed = 1.0,
    this._skipInactivity = true,
    List<AppReplayInactivityRange> inactivityRanges = const [],
    this.tickInterval = const Duration(milliseconds: 50),
  }) : assert(initialSpeed > 0, 'initialSpeed must be positive'),
       _duration = duration < Duration.zero ? Duration.zero : duration,
       _position = _clampDuration(
         initialPosition,
         Duration.zero,
         duration < Duration.zero ? Duration.zero : duration,
       ),
       _playbackSpeed = initialSpeed,
       _inactivityRanges = _normalizeRanges(inactivityRanges);

  /// Standard playback speed presets exposed in the transport bar.
  static const List<double> supportedSpeeds = <double>[1.0, 2.0, 4.0, 8.0];

  /// Wall-clock tick cadence while playing.
  final Duration tickInterval;

  Duration _duration;
  Duration _position;
  bool _isPlaying = false;
  double _playbackSpeed;
  bool _skipInactivity;
  List<AppReplayInactivityRange> _inactivityRanges;
  Timer? _timer;
  bool _disposed = false;

  /// Current playback offset within `[Duration.zero, duration]`.
  Duration get position => _position;

  /// Total session replay duration.
  Duration get duration => _duration;

  /// Whether playback is currently advancing.
  bool get isPlaying => _isPlaying;

  /// Current speed multiplier (e.g. `1.0`, `2.0`, `4.0`, `8.0`).
  double get playbackSpeed => _playbackSpeed;

  /// Whether playback automatically jumps over [inactivityRanges].
  bool get skipInactivity => _skipInactivity;

  /// Sorted, unmodifiable inactivity ranges shaded on the timeline.
  List<AppReplayInactivityRange> get inactivityRanges => _inactivityRanges;

  /// Normalized playback progress in `[0.0, 1.0]`.
  double get progress {
    if (_duration.inMicroseconds <= 0) return 0.0;
    return (_position.inMicroseconds / _duration.inMicroseconds).clamp(
      0.0,
      1.0,
    );
  }

  /// Updates the total [duration] and clamps [position] if needed.
  void setDuration(Duration value) {
    final normalized = value < Duration.zero ? Duration.zero : value;
    if (_duration == normalized) return;
    _duration = normalized;
    _position = _clampDuration(_position, Duration.zero, _duration);
    if (_position >= _duration && _isPlaying) {
      _stopTimer();
      _isPlaying = false;
    }
    _notify();
  }

  /// Updates the timeline [inactivityRanges].
  void setInactivityRanges(List<AppReplayInactivityRange> ranges) {
    final normalized = _normalizeRanges(ranges);
    if (listEquals(_inactivityRanges, normalized)) return;
    _inactivityRanges = normalized;
    _notify();
  }

  /// Starts or resumes playback. If already at the end, restarts from zero.
  void play() {
    if (_disposed || _duration <= Duration.zero) return;
    if (_isPlaying) return;
    if (_position >= _duration) {
      _position = Duration.zero;
    }
    if (_skipInactivity) {
      _position = _skipPastInactivity(_position);
    }
    if (_position >= _duration) {
      _position = _duration;
      _notify();
      return;
    }
    _isPlaying = true;
    _startTimer();
    _notify();
  }

  /// Pauses playback without changing [position].
  void pause() {
    if (!_isPlaying) return;
    _stopTimer();
    _isPlaying = false;
    _notify();
  }

  /// Toggles between playing and paused states.
  void togglePlay() {
    if (_isPlaying) {
      pause();
    } else {
      play();
    }
  }

  /// Seeks directly to [target], clamped to `[Duration.zero, duration]`.
  void seek(Duration target) {
    final clamped = _clampDuration(target, Duration.zero, _duration);
    if (clamped == _position) return;
    _position = clamped;
    if (_position >= _duration && _isPlaying) {
      _stopTimer();
      _isPlaying = false;
    }
    _notify();
  }

  /// Sets the playback speed multiplier.
  void setSpeed(double speed) {
    assert(speed > 0, 'speed must be positive');
    if (speed <= 0 || _playbackSpeed == speed) return;
    _playbackSpeed = speed;
    _notify();
  }

  /// Enables or disables automatic skipping over [inactivityRanges].
  void setSkipInactivity(bool value) {
    if (_skipInactivity == value) return;
    _skipInactivity = value;
    if (_skipInactivity && _isPlaying) {
      final jumped = _skipPastInactivity(_position);
      if (jumped != _position) {
        _position = jumped;
        if (_position >= _duration) {
          _stopTimer();
          _isPlaying = false;
        }
      }
    }
    _notify();
  }

  /// Advances [position] by [delta] (defaults to 5 seconds).
  void stepForward([Duration delta = const Duration(seconds: 5)]) {
    seek(_position + delta);
  }

  /// Rewinds [position] by [delta] (defaults to 5 seconds).
  void stepBackward([Duration delta = const Duration(seconds: 5)]) {
    seek(_position - delta);
  }

  /// Advances playback by a wall-clock [elapsed] slice multiplied by
  /// [playbackSpeed], honoring [skipInactivity] and pausing at [duration].
  void advanceBy(Duration elapsed) {
    if (_disposed || elapsed <= Duration.zero || _duration <= Duration.zero) {
      return;
    }
    final scaledMicros = (elapsed.inMicroseconds * _playbackSpeed).round();
    final rawNext = _position + Duration(microseconds: scaledMicros);
    var next = _clampDuration(rawNext, Duration.zero, _duration);
    if (_skipInactivity) {
      next = _skipOverEnteredInactivity(_position, next);
    }
    final reachedEnd = next >= _duration;
    if (reachedEnd) {
      next = _duration;
      if (_isPlaying) {
        _stopTimer();
        _isPlaying = false;
      }
    }
    if (next != _position || reachedEnd) {
      _position = next;
      _notify();
    }
  }

  Duration _skipPastInactivity(Duration pos) {
    var current = pos;
    for (final range in _inactivityRanges) {
      if (range.duration <= Duration.zero) continue;
      if (range.contains(current)) {
        current = _clampDuration(range.end, Duration.zero, _duration);
      }
    }
    return current;
  }

  Duration _skipOverEnteredInactivity(Duration prev, Duration next) {
    var current = next;
    for (final range in _inactivityRanges) {
      if (range.duration <= Duration.zero) continue;
      if (range.contains(current) ||
          (prev <= range.start &&
              current > range.start &&
              current < range.end)) {
        current = _clampDuration(range.end, Duration.zero, _duration);
      }
    }
    return current;
  }

  void _startTimer() {
    _stopTimer();
    _timer = Timer.periodic(tickInterval, (_) {
      advanceBy(tickInterval);
    });
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  static Duration _clampDuration(Duration value, Duration min, Duration max) {
    if (value < min) return min;
    if (value > max) return max;
    return value;
  }

  static List<AppReplayInactivityRange> _normalizeRanges(
    List<AppReplayInactivityRange> ranges,
  ) {
    final valid = ranges.where((r) => r.end > r.start).toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    return List<AppReplayInactivityRange>.unmodifiable(valid);
  }

  @override
  void dispose() {
    _disposed = true;
    _stopTimer();
    super.dispose();
  }
}

enum _ReplayEventFilter {
  all('All', null),
  errors('Errors', AppReplayEventKind.error),
  network('Network', AppReplayEventKind.network),
  console('Console', AppReplayEventKind.console),
  clicks('Clicks', AppReplayEventKind.click);

  const _ReplayEventFilter(this.label, this.kind);
  final String label;
  final AppReplayEventKind? kind;
}

/// Domain-agnostic session replay player with a pluggable viewport host,
/// interactive timeline scrubber with inactivity shading and color-coded event
/// markers, transport controls, event kind filters, synchronized event stream
/// inspector rail, and keyboard shortcuts (`Space`, `ArrowLeft`, `ArrowRight`).
class AppSessionReplayPlayer extends StatefulWidget {
  const AppSessionReplayPlayer({
    super.key,
    this.duration,
    this.controller,
    this.events = const <AppReplayEvent>[],
    this.inactivityRanges = const <AppReplayInactivityRange>[],
    this.frameBuilder,
    this.title,
    this.subtitle,
    this.trailing,
    this.showEventRail = true,
    this.eventRailWidth = 300,
    this.viewportAspectRatio = 16 / 9,
    this.viewportMinHeight = 200,
    this.viewportMaxHeight = 460,
    this.stepDuration = const Duration(seconds: 5),
    this.onEventSelected,
    this.onPositionChanged,
    this.semanticsIdentifier,
  }) : assert(
         controller != null || duration != null,
         'Either controller or duration must be provided.',
       );

  /// Total replay duration. Optional when [controller] already holds a duration.
  final Duration? duration;

  /// Optional external [AppSessionReplayController]. When omitted, an internal
  /// controller is created and disposed automatically.
  final AppSessionReplayController? controller;

  /// Timeline events rendered as markers on the scrubber and rows in the rail.
  final List<AppReplayEvent> events;

  /// Inactive periods shaded on the timeline and skipped when enabled.
  final List<AppReplayInactivityRange> inactivityRanges;

  /// Builder for the active replay frame at [position]. When omitted, a clean
  /// theme-aware placeholder canvas is rendered.
  final Widget Function(BuildContext context, Duration position)? frameBuilder;

  /// Optional header title shown above the player viewport.
  final String? title;

  /// Optional header subtitle shown beside or below [title].
  final String? subtitle;

  /// Optional trailing widget placed in the player header bar.
  final Widget? trailing;

  /// Initial visibility of the synchronized event stream rail.
  final bool showEventRail;

  /// Width of the side-by-side event rail on wide viewports (`>= 840 px`).
  final double eventRailWidth;

  /// Preferred aspect ratio for the viewport host container.
  final double viewportAspectRatio;

  /// Minimum height of the viewport host container.
  final double viewportMinHeight;

  /// Maximum height of the viewport host container.
  final double viewportMaxHeight;

  /// Step delta used by the rewind/forward buttons and arrow keys.
  final Duration stepDuration;

  /// Called when the user selects an event marker or event rail row.
  final ValueChanged<AppReplayEvent>? onEventSelected;

  /// Called whenever the playback position changes.
  final ValueChanged<Duration>? onPositionChanged;

  /// Optional stable automation identifier for [ZylvaniTestSemantics].
  final String? semanticsIdentifier;

  @override
  State<AppSessionReplayPlayer> createState() => _AppSessionReplayPlayerState();
}

class _AppSessionReplayPlayerState extends State<AppSessionReplayPlayer> {
  static const double _splitRailBreakpoint = 840.0;
  static const int _maxPositionedMarkers = 160;

  AppSessionReplayController? _ownedController;
  late bool _railVisible;
  _ReplayEventFilter _activeFilter = _ReplayEventFilter.all;
  String? _selectedEventId;
  Duration? _lastNotifiedPosition;
  Duration? _hoverPosition;
  bool _isFocused = false;
  late final FocusNode _focusNode;

  AppSessionReplayController get _controller =>
      widget.controller ?? _ownedController!;

  @override
  void initState() {
    super.initState();
    _railVisible = widget.showEventRail;
    _focusNode = FocusNode(debugLabel: 'AppSessionReplayPlayer');
    _initController();
  }

  void _initController() {
    if (widget.controller == null) {
      _ownedController = AppSessionReplayController(
        duration: widget.duration ?? Duration.zero,
        inactivityRanges: widget.inactivityRanges,
      );
    } else {
      if (widget.duration != null) {
        widget.controller!.setDuration(widget.duration!);
      }
      if (widget.inactivityRanges.isNotEmpty) {
        widget.controller!.setInactivityRanges(widget.inactivityRanges);
      }
    }
    _lastNotifiedPosition = _controller.position;
    _controller.addListener(_onControllerChanged);
  }

  @override
  void didUpdateWidget(covariant AppSessionReplayPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? _ownedController)?.removeListener(
        _onControllerChanged,
      );
      if (oldWidget.controller == null && widget.controller != null) {
        _ownedController?.dispose();
        _ownedController = null;
      }
      _initController();
    } else {
      if (widget.duration != null && widget.duration != oldWidget.duration) {
        _controller.setDuration(widget.duration!);
      }
      if (!listEquals(widget.inactivityRanges, oldWidget.inactivityRanges)) {
        _controller.setInactivityRanges(widget.inactivityRanges);
      }
    }
    if (widget.showEventRail != oldWidget.showEventRail) {
      _railVisible = widget.showEventRail;
    }
  }

  void _onControllerChanged() {
    final pos = _controller.position;
    if (pos != _lastNotifiedPosition) {
      _lastNotifiedPosition = pos;
      widget.onPositionChanged?.call(pos);
    }
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _ownedController?.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  List<AppReplayEvent> get _sortedEvents {
    final list = List<AppReplayEvent>.from(widget.events)
      ..sort((a, b) => a.offset.compareTo(b.offset));
    return list;
  }

  List<AppReplayEvent> _filteredEvents(List<AppReplayEvent> sorted) {
    final kind = _activeFilter.kind;
    if (kind == null) return sorted;
    return sorted.where((e) => e.kind == kind).toList(growable: false);
  }

  AppReplayEvent? _activeEventFor(
    List<AppReplayEvent> events,
    Duration position,
  ) {
    AppReplayEvent? latest;
    for (final event in events) {
      if (event.offset <= position) {
        latest = event;
      } else {
        break;
      }
    }
    return latest;
  }

  void _selectEvent(AppReplayEvent event) {
    setState(() => _selectedEventId = event.id);
    _controller.seek(event.offset);
    widget.onEventSelected?.call(event);
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.space) {
      if (event is KeyDownEvent) {
        _controller.togglePlay();
      }
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft) {
      _controller.stepBackward(widget.stepDuration);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight) {
      _controller.stepForward(widget.stepDuration);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final spacing = theme.spacing;
    final radii = theme.radii;
    final type = theme.typography;

    final sortedEvents = _sortedEvents;
    final filteredEvents = _filteredEvents(sortedEvents);
    final position = _controller.position;
    final duration = _controller.duration;
    final activeEvent = _activeEventFor(filteredEvents, position);
    final effectiveSelectedId = _selectedEventId ?? activeEvent?.id;

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'session-replay-player',
      label: widget.title ?? 'Session replay player',
      container: true,
      child: Focus(
        focusNode: _focusNode,
        onFocusChange: (focused) => setState(() => _isFocused = focused),
        onKeyEvent: _handleKeyEvent,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () {
            if (!_focusNode.hasFocus) {
              _focusNode.requestFocus();
            }
          },
          child: Container(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: radii.lgBr,
              border: Border.all(
                color: _isFocused ? colors.focusRing : colors.borderSubtle,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= _splitRailBreakpoint;
                final showHeader =
                    widget.title != null ||
                    widget.subtitle != null ||
                    widget.trailing != null ||
                    sortedEvents.isNotEmpty;

                final viewport = _buildViewport(
                  context,
                  colors: colors,
                  spacing: spacing,
                  radii: radii,
                  type: type,
                  position: position,
                  duration: duration,
                  activeEvent: activeEvent,
                );

                final eventRail = _buildEventRail(
                  context,
                  colors: colors,
                  spacing: spacing,
                  radii: radii,
                  type: type,
                  events: filteredEvents,
                  activeEventId: effectiveSelectedId,
                );

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (showHeader)
                      _buildHeader(
                        context,
                        colors: colors,
                        spacing: spacing,
                        radii: radii,
                        type: type,
                        totalEvents: sortedEvents.length,
                      ),
                    if (_railVisible && isWide)
                      Builder(
                        builder: (context) {
                          final railW = widget.eventRailWidth.clamp(
                            220.0,
                            (constraints.maxWidth * 0.42).clamp(
                              220.0,
                              widget.eventRailWidth,
                            ),
                          );
                          final vpW =
                              (constraints.maxWidth -
                                      railW -
                                      1 -
                                      spacing.s3 * 2)
                                  .clamp(120.0, double.infinity);
                          final idealVpH = (vpW / widget.viewportAspectRatio)
                              .clamp(
                                widget.viewportMinHeight,
                                widget.viewportMaxHeight,
                              );
                          final splitHeight = idealVpH + spacing.s3 * 2;
                          return SizedBox(
                            height: splitHeight,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(child: viewport),
                                VerticalDivider(
                                  width: 1,
                                  thickness: 1,
                                  color: colors.borderSubtle,
                                ),
                                SizedBox(width: railW, child: eventRail),
                              ],
                            ),
                          );
                        },
                      )
                    else
                      viewport,
                    Divider(
                      height: 1,
                      thickness: 1,
                      color: colors.borderSubtle,
                    ),
                    _buildControlsSection(
                      context,
                      colors: colors,
                      spacing: spacing,
                      radii: radii,
                      type: type,
                      sortedEvents: sortedEvents,
                      filteredEvents: filteredEvents,
                      position: position,
                      duration: duration,
                    ),
                    if (_railVisible && !isWide) ...[
                      Divider(
                        height: 1,
                        thickness: 1,
                        color: colors.borderSubtle,
                      ),
                      SizedBox(height: 240, child: eventRail),
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context, {
    required ZylvaniSemanticColors colors,
    required ZylvaniSpacing spacing,
    required ZylvaniRadii radii,
    required ZylvaniTypography type,
    required int totalEvents,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: spacing.s4,
        vertical: spacing.s3,
      ),
      decoration: BoxDecoration(
        color: colors.raised,
        border: Border(bottom: BorderSide(color: colors.borderSubtle)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Keep the trailing slot and events toggle within the header width;
          // their labels ellipsize instead of overflowing at large text scales.
          final actionsMaxWidth = constraints.maxWidth;
          return Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.title != null)
                      Text(
                        widget.title!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: type.bodyStrong.copyWith(color: colors.text),
                      ),
                    if (widget.subtitle != null)
                      Padding(
                        padding: EdgeInsets.only(top: spacing.s0_5),
                        child: Text(
                          widget.subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: type.caption.copyWith(color: colors.textMuted),
                        ),
                      ),
                  ],
                ),
              ),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: actionsMaxWidth),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.trailing != null) ...[
                      SizedBox(width: spacing.s2),
                      Flexible(child: widget.trailing!),
                    ],
                    SizedBox(width: spacing.s2),
                    Flexible(
                      child: ZylvaniTestSemantics(
                        identifier: 'replay-toggle-events-rail',
                        label: _railVisible
                            ? 'Hide event stream'
                            : 'Show event stream',
                        button: true,
                        toggled: _railVisible,
                        attachKey: true,
                        child: InkWell(
                          onTap: () =>
                              setState(() => _railVisible = !_railVisible),
                          borderRadius: radii.smBr,
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: spacing.s2,
                              vertical: spacing.s1,
                            ),
                            decoration: BoxDecoration(
                              color: _railVisible
                                  ? colors.accent.withValues(alpha: 0.14)
                                  : colors.surface,
                              borderRadius: radii.smBr,
                              border: Border.all(
                                color: _railVisible
                                    ? colors.accent.withValues(alpha: 0.45)
                                    : colors.border,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.view_sidebar_outlined,
                                  size: 14,
                                  color: _railVisible
                                      ? colors.accent
                                      : colors.textMuted,
                                ),
                                SizedBox(width: spacing.s1),
                                Flexible(
                                  child: Text(
                                    'Events ($totalEvents)',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: type.captionStrong.copyWith(
                                      color: _railVisible
                                          ? colors.accent
                                          : colors.textMuted,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildViewport(
    BuildContext context, {
    required ZylvaniSemanticColors colors,
    required ZylvaniSpacing spacing,
    required ZylvaniRadii radii,
    required ZylvaniTypography type,
    required Duration position,
    required Duration duration,
    required AppReplayEvent? activeEvent,
  }) {
    return Container(
      color: colors.bg,
      padding: EdgeInsets.all(spacing.s3),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: widget.viewportMinHeight,
          maxHeight: widget.viewportMaxHeight,
        ),
        child: AspectRatio(
          aspectRatio: widget.viewportAspectRatio,
          child: Container(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: radii.mdBr,
              border: Border.all(color: colors.borderSubtle),
            ),
            clipBehavior: Clip.antiAlias,
            child: widget.frameBuilder != null
                ? widget.frameBuilder!(context, position)
                : _DefaultReplayFrame(
                    colors: colors,
                    spacing: spacing,
                    radii: radii,
                    type: type,
                    position: position,
                    duration: duration,
                    isPlaying: _controller.isPlaying,
                    playbackSpeed: _controller.playbackSpeed,
                    activeEvent: activeEvent,
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildControlsSection(
    BuildContext context, {
    required ZylvaniSemanticColors colors,
    required ZylvaniSpacing spacing,
    required ZylvaniRadii radii,
    required ZylvaniTypography type,
    required List<AppReplayEvent> sortedEvents,
    required List<AppReplayEvent> filteredEvents,
    required Duration position,
    required Duration duration,
  }) {
    return Container(
      color: colors.surface,
      padding: EdgeInsets.symmetric(
        horizontal: spacing.s4,
        vertical: spacing.s3,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildTimelineScrubber(
            context,
            colors: colors,
            spacing: spacing,
            radii: radii,
            type: type,
            events: filteredEvents,
            position: position,
            duration: duration,
          ),
          SizedBox(height: spacing.s3),
          Wrap(
            spacing: spacing.s3,
            runSpacing: spacing.s2,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              _buildTransportGroup(
                colors: colors,
                spacing: spacing,
                radii: radii,
                type: type,
                position: position,
                duration: duration,
              ),
              Wrap(
                spacing: spacing.s2,
                runSpacing: spacing.s2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _buildSpeedSelector(
                    colors: colors,
                    spacing: spacing,
                    radii: radii,
                    type: type,
                  ),
                  _buildSkipInactivityChip(
                    colors: colors,
                    spacing: spacing,
                    radii: radii,
                    type: type,
                  ),
                ],
              ),
            ],
          ),
          SizedBox(height: spacing.s3),
          _buildFilterChips(
            colors: colors,
            spacing: spacing,
            radii: radii,
            type: type,
            sortedEvents: sortedEvents,
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineScrubber(
    BuildContext context, {
    required ZylvaniSemanticColors colors,
    required ZylvaniSpacing spacing,
    required ZylvaniRadii radii,
    required ZylvaniTypography type,
    required List<AppReplayEvent> events,
    required Duration position,
    required Duration duration,
  }) {
    final visibleMarkers = events.length <= _maxPositionedMarkers
        ? events
        : events.sublist(0, _maxPositionedMarkers);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth > 0 ? constraints.maxWidth : 1.0;

        Duration offsetFromDx(double dx) {
          if (duration.inMicroseconds <= 0) return Duration.zero;
          final fraction = (dx / width).clamp(0.0, 1.0);
          return Duration(
            microseconds: (duration.inMicroseconds * fraction).round(),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 36,
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                onHover: (e) {
                  setState(() {
                    _hoverPosition = offsetFromDx(e.localPosition.dx);
                  });
                },
                onExit: (_) => setState(() => _hoverPosition = null),
                child: ZylvaniTestSemantics(
                  identifier: 'replay-timeline-scrubber',
                  label: 'Replay timeline',
                  value:
                      '${_formatDuration(position)} of ${_formatDuration(duration)}',
                  attachKey: true,
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.centerLeft,
                    children: [
                      Positioned.fill(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTapDown: (details) {
                            _controller.seek(
                              offsetFromDx(details.localPosition.dx),
                            );
                          },
                          onHorizontalDragStart: (details) {
                            _controller.seek(
                              offsetFromDx(details.localPosition.dx),
                            );
                          },
                          onHorizontalDragUpdate: (details) {
                            _controller.seek(
                              offsetFromDx(details.localPosition.dx),
                            );
                          },
                          child: CustomPaint(
                            painter: _ReplayTimelinePainter(
                              progress: _controller.progress,
                              duration: duration,
                              inactivityRanges: _controller.inactivityRanges,
                              hoverProgress:
                                  _hoverPosition != null &&
                                      duration.inMicroseconds > 0
                                  ? (_hoverPosition!.inMicroseconds /
                                            duration.inMicroseconds)
                                        .clamp(0.0, 1.0)
                                  : null,
                              trackColor: colors.muted,
                              progressColor: colors.accent,
                              inactivityColor: colors.borderStrong.withValues(
                                alpha: 0.45,
                              ),
                              thumbColor: colors.text,
                              thumbBorderColor: colors.accent,
                              hoverColor: colors.textSubtle,
                            ),
                          ),
                        ),
                      ),
                      if (duration.inMicroseconds > 0)
                        for (final event in visibleMarkers)
                          _buildTimelineMarker(
                            event: event,
                            width: width,
                            duration: duration,
                            colors: colors,
                          ),
                    ],
                  ),
                ),
              ),
            ),
            if (_hoverPosition != null)
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'Hover ${_formatDuration(_hoverPosition!)}',
                  style: type.monoSm.copyWith(
                    color: colors.textSubtle,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildTimelineMarker({
    required AppReplayEvent event,
    required double width,
    required Duration duration,
    required ZylvaniSemanticColors colors,
  }) {
    final fraction = (event.offset.inMicroseconds / duration.inMicroseconds)
        .clamp(0.0, 1.0);
    const markerSize = 10.0;
    final left = (fraction * width - markerSize / 2).clamp(
      0.0,
      (width - markerSize).clamp(0.0, double.infinity),
    );
    final markerColor = _colorForEvent(event, colors);

    return Positioned(
      left: left,
      top: 1,
      child: AppTooltip(
        message: '${_formatDuration(event.offset)} · ${event.title}',
        child: ZylvaniTestSemantics(
          identifier: 'replay-marker-${event.id}',
          label: 'Jump to ${event.title}',
          button: true,
          attachKey: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _selectEvent(event),
            child: Container(
              width: markerSize,
              height: markerSize,
              decoration: BoxDecoration(
                color: markerColor,
                shape: BoxShape.circle,
                border: Border.all(color: colors.surface, width: 1.5),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTransportGroup({
    required ZylvaniSemanticColors colors,
    required ZylvaniSpacing spacing,
    required ZylvaniRadii radii,
    required ZylvaniTypography type,
    required Duration position,
    required Duration duration,
  }) {
    final stepSeconds = widget.stepDuration.inSeconds;
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _TransportIconButton(
          identifier: 'replay-step-back',
          tooltip: 'Back ${stepSeconds}s (Left arrow)',
          icon: Icons.replay_5_rounded,
          colors: colors,
          radii: radii,
          onPressed: () => _controller.stepBackward(widget.stepDuration),
        ),
        SizedBox(width: spacing.s1),
        ZylvaniTestSemantics(
          identifier: 'replay-play-pause',
          label: _controller.isPlaying ? 'Pause' : 'Play',
          button: true,
          attachKey: true,
          child: AppTooltip(
            message: _controller.isPlaying ? 'Pause (Space)' : 'Play (Space)',
            child: InkWell(
              onTap: _controller.togglePlay,
              borderRadius: radii.fullBr,
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: colors.accent,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _controller.isPlaying
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  size: 20,
                  color: colors.accentInk,
                ),
              ),
            ),
          ),
        ),
        SizedBox(width: spacing.s1),
        _TransportIconButton(
          identifier: 'replay-step-forward',
          tooltip: 'Forward ${stepSeconds}s (Right arrow)',
          icon: Icons.forward_5_rounded,
          colors: colors,
          radii: radii,
          onPressed: () => _controller.stepForward(widget.stepDuration),
        ),
        SizedBox(width: spacing.s3),
        Text(
          '${_formatDuration(position)} / ${_formatDuration(duration)}',
          style: type.monoSm.copyWith(
            color: colors.text,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }

  Widget _buildSpeedSelector({
    required ZylvaniSemanticColors colors,
    required ZylvaniSpacing spacing,
    required ZylvaniRadii radii,
    required ZylvaniTypography type,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: colors.raised,
        borderRadius: radii.smBr,
        border: Border.all(color: colors.borderSubtle),
      ),
      padding: const EdgeInsets.all(2),
      child: Wrap(
        children: [
          for (final speed in AppSessionReplayController.supportedSpeeds)
            _buildSpeedOption(
              speed: speed,
              colors: colors,
              spacing: spacing,
              radii: radii,
              type: type,
            ),
        ],
      ),
    );
  }

  Widget _buildSpeedOption({
    required double speed,
    required ZylvaniSemanticColors colors,
    required ZylvaniSpacing spacing,
    required ZylvaniRadii radii,
    required ZylvaniTypography type,
  }) {
    final active = _controller.playbackSpeed == speed;
    final label = '${speed.toStringAsFixed(0)}x';
    return ZylvaniTestSemantics(
      identifier: 'replay-speed-$label',
      label: 'Playback speed $label',
      button: true,
      selected: active,
      attachKey: true,
      child: InkWell(
        onTap: () => _controller.setSpeed(speed),
        borderRadius: radii.xsBr,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: spacing.s2,
            vertical: spacing.s1,
          ),
          decoration: BoxDecoration(
            color: active
                ? colors.accent.withValues(alpha: 0.14)
                : Colors.transparent,
            borderRadius: radii.xsBr,
          ),
          child: Text(
            label,
            style: type.captionStrong.copyWith(
              color: active ? colors.accent : colors.textMuted,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSkipInactivityChip({
    required ZylvaniSemanticColors colors,
    required ZylvaniSpacing spacing,
    required ZylvaniRadii radii,
    required ZylvaniTypography type,
  }) {
    final active = _controller.skipInactivity;
    return ZylvaniTestSemantics(
      identifier: 'replay-skip-inactivity',
      label: 'Skip inactivity',
      button: true,
      toggled: active,
      attachKey: true,
      child: InkWell(
        onTap: () => _controller.setSkipInactivity(!active),
        borderRadius: radii.smBr,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: spacing.s2,
            vertical: spacing.s1,
          ),
          decoration: BoxDecoration(
            color: active
                ? colors.accent.withValues(alpha: 0.14)
                : colors.raised,
            borderRadius: radii.smBr,
            border: Border.all(
              color: active
                  ? colors.accent.withValues(alpha: 0.45)
                  : colors.borderSubtle,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.fast_forward_rounded,
                size: 14,
                color: active ? colors.accent : colors.textMuted,
              ),
              SizedBox(width: spacing.s1),
              Flexible(
                child: Text(
                  'Skip inactivity',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: type.captionStrong.copyWith(
                    color: active ? colors.accent : colors.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChips({
    required ZylvaniSemanticColors colors,
    required ZylvaniSpacing spacing,
    required ZylvaniRadii radii,
    required ZylvaniTypography type,
    required List<AppReplayEvent> sortedEvents,
  }) {
    int countFor(_ReplayEventFilter filter) {
      if (filter.kind == null) return sortedEvents.length;
      return sortedEvents.where((e) => e.kind == filter.kind).length;
    }

    return Wrap(
      spacing: spacing.s2,
      runSpacing: spacing.s1,
      children: [
        for (final filter in _ReplayEventFilter.values)
          _buildFilterChip(
            filter: filter,
            count: countFor(filter),
            colors: colors,
            spacing: spacing,
            radii: radii,
            type: type,
          ),
      ],
    );
  }

  Widget _buildFilterChip({
    required _ReplayEventFilter filter,
    required int count,
    required ZylvaniSemanticColors colors,
    required ZylvaniSpacing spacing,
    required ZylvaniRadii radii,
    required ZylvaniTypography type,
  }) {
    final selected = _activeFilter == filter;
    return ZylvaniTestSemantics(
      identifier: 'replay-filter-${filter.name}',
      label: '${filter.label} events ($count)',
      button: true,
      selected: selected,
      attachKey: true,
      child: InkWell(
        onTap: () => setState(() => _activeFilter = filter),
        borderRadius: radii.fullBr,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: spacing.s2,
            vertical: spacing.s1,
          ),
          decoration: BoxDecoration(
            color: selected
                ? colors.accent.withValues(alpha: 0.14)
                : colors.raised,
            borderRadius: radii.fullBr,
            border: Border.all(
              color: selected
                  ? colors.accent.withValues(alpha: 0.45)
                  : colors.borderSubtle,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  filter.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: type.captionStrong.copyWith(
                    color: selected ? colors.accent : colors.textMuted,
                  ),
                ),
              ),
              SizedBox(width: spacing.s1),
              Text(
                '$count',
                style: type.monoSm.copyWith(
                  color: selected ? colors.accent : colors.textSubtle,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEventRail(
    BuildContext context, {
    required ZylvaniSemanticColors colors,
    required ZylvaniSpacing spacing,
    required ZylvaniRadii radii,
    required ZylvaniTypography type,
    required List<AppReplayEvent> events,
    required String? activeEventId,
  }) {
    return Container(
      color: colors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: spacing.s3,
              vertical: spacing.s2,
            ),
            decoration: BoxDecoration(
              color: colors.raised,
              border: Border(bottom: BorderSide(color: colors.borderSubtle)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Event Stream',
                    style: type.captionStrong.copyWith(color: colors.textMuted),
                  ),
                ),
                Text(
                  '${events.length}',
                  style: type.monoSm.copyWith(
                    color: colors.textSubtle,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: events.isEmpty
                ? Center(
                    child: Padding(
                      padding: EdgeInsets.all(spacing.s4),
                      child: Text(
                        'No matching events',
                        style: type.caption.copyWith(color: colors.textSubtle),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: EdgeInsets.zero,
                    itemCount: events.length,
                    separatorBuilder: (_, _) => Divider(
                      height: 1,
                      thickness: 1,
                      color: colors.borderSubtle,
                    ),
                    itemBuilder: (context, index) {
                      final event = events[index];
                      final isActive = event.id == activeEventId;
                      final eventColor = _colorForEvent(event, colors);
                      return ZylvaniTestSemantics(
                        identifier: 'replay-event-${event.id}',
                        label:
                            '${_formatDuration(event.offset)} ${event.title}',
                        button: true,
                        selected: isActive,
                        attachKey: true,
                        child: InkWell(
                          onTap: () => _selectEvent(event),
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: spacing.s3,
                              vertical: spacing.s2,
                            ),
                            decoration: BoxDecoration(
                              color: isActive
                                  ? colors.accent.withValues(alpha: 0.14)
                                  : Colors.transparent,
                              border: Border(
                                left: BorderSide(
                                  width: 3,
                                  color: isActive
                                      ? colors.accent
                                      : Colors.transparent,
                                ),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(top: 3),
                                  child: Icon(
                                    _iconForKind(event.kind),
                                    size: 14,
                                    color: eventColor,
                                  ),
                                ),
                                SizedBox(width: spacing.s2),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              event.title,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: type.captionStrong
                                                  .copyWith(color: colors.text),
                                            ),
                                          ),
                                          SizedBox(width: spacing.s2),
                                          Flexible(
                                            child: Text(
                                              _formatDuration(event.offset),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: type.monoSm.copyWith(
                                                color: colors.textSubtle,
                                                fontFeatures: const [
                                                  FontFeature.tabularFigures(),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (event.subtitle != null ||
                                          event.statusCode != null)
                                        Padding(
                                          padding: EdgeInsets.only(
                                            top: spacing.s0_5,
                                          ),
                                          child: Row(
                                            children: [
                                              if (event.statusCode != null) ...[
                                                _StatusPill(
                                                  statusCode: event.statusCode!,
                                                  colors: colors,
                                                  radii: radii,
                                                  type: type,
                                                ),
                                                SizedBox(width: spacing.s1),
                                              ],
                                              if (event.subtitle != null)
                                                Expanded(
                                                  child: Text(
                                                    event.subtitle!,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: type.caption
                                                        .copyWith(
                                                          color:
                                                              colors.textMuted,
                                                        ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _DefaultReplayFrame extends StatelessWidget {
  const _DefaultReplayFrame({
    required this.colors,
    required this.spacing,
    required this.radii,
    required this.type,
    required this.position,
    required this.duration,
    required this.isPlaying,
    required this.playbackSpeed,
    required this.activeEvent,
  });

  final ZylvaniSemanticColors colors;
  final ZylvaniSpacing spacing;
  final ZylvaniRadii radii;
  final ZylvaniTypography type;
  final Duration position;
  final Duration duration;
  final bool isPlaying;
  final double playbackSpeed;
  final AppReplayEvent? activeEvent;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(spacing.s4),
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isPlaying
                    ? Icons.play_circle_outline_rounded
                    : Icons.ondemand_video_rounded,
                size: 36,
                color: colors.textSubtle,
              ),
              SizedBox(height: spacing.s2),
              Text(
                '${_formatDuration(position)} / ${_formatDuration(duration)}',
                style: type.mono.copyWith(
                  color: colors.text,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              SizedBox(height: spacing.s1),
              Text(
                isPlaying
                    ? 'Playing at ${playbackSpeed.toStringAsFixed(0)}x'
                    : 'Paused · Press Space to play',
                style: type.caption.copyWith(color: colors.textMuted),
              ),
              if (activeEvent != null) ...[
                SizedBox(height: spacing.s3),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: spacing.s3,
                    vertical: spacing.s1,
                  ),
                  decoration: BoxDecoration(
                    color: colors.raised,
                    borderRadius: radii.fullBr,
                    border: Border.all(color: colors.borderSubtle),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _iconForKind(activeEvent!.kind),
                        size: 13,
                        color: _colorForEvent(activeEvent!, colors),
                      ),
                      SizedBox(width: spacing.s1),
                      Flexible(
                        child: Text(
                          activeEvent!.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: type.caption.copyWith(color: colors.text),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TransportIconButton extends StatelessWidget {
  const _TransportIconButton({
    required this.identifier,
    required this.tooltip,
    required this.icon,
    required this.colors,
    required this.radii,
    required this.onPressed,
  });

  final String identifier;
  final String tooltip;
  final IconData icon;
  final ZylvaniSemanticColors colors;
  final ZylvaniRadii radii;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return ZylvaniTestSemantics(
      identifier: identifier,
      label: tooltip,
      button: true,
      attachKey: true,
      child: AppTooltip(
        message: tooltip,
        child: InkWell(
          onTap: onPressed,
          borderRadius: radii.smBr,
          child: Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.raised,
              borderRadius: radii.smBr,
              border: Border.all(color: colors.borderSubtle),
            ),
            child: Icon(icon, size: 16, color: colors.text),
          ),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.statusCode,
    required this.colors,
    required this.radii,
    required this.type,
  });

  final int statusCode;
  final ZylvaniSemanticColors colors;
  final ZylvaniRadii radii;
  final ZylvaniTypography type;

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color fg;
    if (statusCode >= 500) {
      bg = colors.errorBg;
      fg = colors.error;
    } else if (statusCode >= 400) {
      bg = colors.warnBg;
      fg = colors.warn;
    } else {
      bg = colors.successBg;
      fg = colors.success;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(color: bg, borderRadius: radii.xsBr),
      child: Text(
        '$statusCode',
        style: type.monoSm.copyWith(
          color: fg,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

class _ReplayTimelinePainter extends CustomPainter {
  const _ReplayTimelinePainter({
    required this.progress,
    required this.duration,
    required this.inactivityRanges,
    required this.hoverProgress,
    required this.trackColor,
    required this.progressColor,
    required this.inactivityColor,
    required this.thumbColor,
    required this.thumbBorderColor,
    required this.hoverColor,
  });

  final double progress;
  final Duration duration;
  final List<AppReplayInactivityRange> inactivityRanges;
  final double? hoverProgress;
  final Color trackColor;
  final Color progressColor;
  final Color inactivityColor;
  final Color thumbColor;
  final Color thumbBorderColor;
  final Color hoverColor;

  @override
  void paint(Canvas canvas, Size size) {
    const trackHeight = 6.0;
    final trackTop = size.height * 0.62 - trackHeight / 2;
    final trackRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, trackTop, size.width, trackHeight),
      const Radius.circular(trackHeight / 2),
    );

    final trackPaint = Paint()..color = trackColor;
    canvas.drawRRect(trackRect, trackPaint);

    if (duration.inMicroseconds > 0 && inactivityRanges.isNotEmpty) {
      final idlePaint = Paint()..color = inactivityColor;
      canvas.save();
      canvas.clipRRect(trackRect);
      for (final range in inactivityRanges) {
        final startFrac = (range.start.inMicroseconds / duration.inMicroseconds)
            .clamp(0.0, 1.0);
        final endFrac = (range.end.inMicroseconds / duration.inMicroseconds)
            .clamp(0.0, 1.0);
        if (endFrac <= startFrac) continue;
        canvas.drawRect(
          Rect.fromLTWH(
            startFrac * size.width,
            trackTop,
            (endFrac - startFrac) * size.width,
            trackHeight,
          ),
          idlePaint,
        );
      }
      canvas.restore();
    }

    final clampedProgress = progress.clamp(0.0, 1.0);
    final fillWidth = clampedProgress * size.width;
    if (fillWidth > 0) {
      final fillRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(0, trackTop, fillWidth, trackHeight),
        const Radius.circular(trackHeight / 2),
      );
      canvas.drawRRect(fillRect, Paint()..color = progressColor);
    }

    if (hoverProgress != null) {
      final hx = hoverProgress!.clamp(0.0, 1.0) * size.width;
      canvas.drawLine(
        Offset(hx, trackTop - 3),
        Offset(hx, trackTop + trackHeight + 3),
        Paint()
          ..color = hoverColor
          ..strokeWidth = 1.0,
      );
    }

    final thumbCenter = Offset(fillWidth, trackTop + trackHeight / 2);
    canvas.drawCircle(thumbCenter, 6.5, Paint()..color = thumbBorderColor);
    canvas.drawCircle(thumbCenter, 4.0, Paint()..color = thumbColor);
  }

  @override
  bool shouldRepaint(covariant _ReplayTimelinePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.duration != duration ||
        oldDelegate.hoverProgress != hoverProgress ||
        !listEquals(oldDelegate.inactivityRanges, inactivityRanges) ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.progressColor != progressColor ||
        oldDelegate.inactivityColor != inactivityColor;
  }
}

Color _colorForEvent(AppReplayEvent event, ZylvaniSemanticColors colors) {
  switch (event.kind) {
    case AppReplayEventKind.error:
      return colors.error;
    case AppReplayEventKind.network:
      final code = event.statusCode;
      if (code != null && code >= 500) return colors.error;
      if (code != null && code >= 400) return colors.warn;
      return colors.accent;
    case AppReplayEventKind.console:
      return colors.warn;
    case AppReplayEventKind.click:
      return colors.success;
    case AppReplayEventKind.navigation:
      return colors.info;
    case AppReplayEventKind.custom:
      return colors.textSubtle;
  }
}

IconData _iconForKind(AppReplayEventKind kind) {
  switch (kind) {
    case AppReplayEventKind.error:
      return Icons.error_outline_rounded;
    case AppReplayEventKind.network:
      return Icons.swap_horiz_rounded;
    case AppReplayEventKind.console:
      return Icons.terminal_rounded;
    case AppReplayEventKind.click:
      return Icons.touch_app_outlined;
    case AppReplayEventKind.navigation:
      return Icons.route_outlined;
    case AppReplayEventKind.custom:
      return Icons.bookmark_border_rounded;
  }
}

String _formatDuration(Duration value) {
  final totalSeconds = value.inSeconds < 0 ? 0 : value.inSeconds;
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  final mm = minutes.toString().padLeft(2, '0');
  final ss = seconds.toString().padLeft(2, '0');
  if (hours > 0) {
    final hh = hours.toString().padLeft(2, '0');
    return '$hh:$mm:$ss';
  }
  return '$mm:$ss';
}
