import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';

/// Semantic kind for a marker pin on [AppMediaTimeline].
enum AppMediaTimelineMarkerKind {
  /// Error or failure event.
  error,

  /// Warning or degraded event.
  warning,

  /// Informational event.
  info,

  /// Chapter boundary or major milestone.
  chapter,

  /// Generic interaction or custom event.
  event,
}

/// A timestamped marker pin rendered on [AppMediaTimeline].
@immutable
class AppMediaTimelineMarker {
  /// Creates a timeline marker pin.
  const AppMediaTimelineMarker({
    required this.timestamp,
    this.kind = AppMediaTimelineMarkerKind.event,
    this.label,
    this.color,
    this.data,
  });

  /// Position along the timeline.
  final Duration timestamp;

  /// Semantic marker kind used for default tinting.
  final AppMediaTimelineMarkerKind kind;

  /// Optional label shown on hover preview or accessibility tooltip.
  final String? label;

  /// Optional color override; defaults to the semantic color for [kind].
  final Color? color;

  /// Optional caller payload forwarded via [AppMediaTimeline.onMarkerTap].
  final Object? data;
}

/// Optional shaded interval on [AppMediaTimeline] (e.g., inactivity or highlight).
@immutable
class AppMediaTimelineRange {
  /// Creates a timeline range segment.
  const AppMediaTimelineRange({
    required this.start,
    required this.end,
    this.color,
    this.label,
  });

  /// Range start timestamp.
  final Duration start;

  /// Range end timestamp.
  final Duration end;

  /// Optional tint override.
  final Color? color;

  /// Optional label.
  final String? label;
}

/// Scrubbable timestamp timeline with typed marker pins, hover preview
/// timestamp, playback/buffered progress bar, and keyboard/pointer scrubbing.
///
/// Complementary to [AppMediaTransport] and reusable by both session replays
/// and media players.
class AppMediaTimeline extends StatefulWidget {
  /// Creates a scrubbable media timeline.
  const AppMediaTimeline({
    super.key,
    required this.duration,
    required this.position,
    this.buffered,
    this.markers = const <AppMediaTimelineMarker>[],
    this.ranges = const <AppMediaTimelineRange>[],
    this.onSeek,
    this.onScrubStart,
    this.onScrubUpdate,
    this.onScrubEnd,
    this.onMarkerTap,
    this.showTimestamps = true,
    this.showHoverPreview = true,
    this.formatTimestamp,
    this.keyboardStep = const Duration(seconds: 5),
    this.trackHeight = 6.0,
    this.semanticsIdentifier,
  });

  /// Total media duration.
  final Duration duration;

  /// Current playback position.
  final Duration position;

  /// Optional buffered position.
  final Duration? buffered;

  /// Typed marker pins rendered along the track.
  final List<AppMediaTimelineMarker> markers;

  /// Optional shaded interval ranges rendered on the track.
  final List<AppMediaTimelineRange> ranges;

  /// Called whenever the user seeks by click, drag, or keyboard.
  final ValueChanged<Duration>? onSeek;

  /// Called when a pointer drag scrub begins.
  final ValueChanged<Duration>? onScrubStart;

  /// Called continuously while pointer-scrubbing.
  final ValueChanged<Duration>? onScrubUpdate;

  /// Called when a pointer drag scrub ends.
  final ValueChanged<Duration>? onScrubEnd;

  /// Called when a marker pin is tapped.
  final ValueChanged<AppMediaTimelineMarker>? onMarkerTap;

  /// Whether to show current / total timestamp readouts beside the track.
  final bool showTimestamps;

  /// Whether to show a floating hover timestamp preview pill on pointer hover.
  final bool showHoverPreview;

  /// Optional custom timestamp formatter (defaults to `mm:ss` or `h:mm:ss`).
  final String Function(Duration)? formatTimestamp;

  /// Step duration used when scrubbing via Left/Right arrow keys.
  final Duration keyboardStep;

  /// Height of the progress track in logical pixels.
  final double trackHeight;

  /// Optional accessibility/test identifier.
  final String? semanticsIdentifier;

  /// Default timestamp formatter (`mm:ss` or `h:mm:ss`).
  static String defaultFormatDuration(Duration d) {
    final totalSeconds = d.inSeconds < 0 ? 0 : d.inSeconds;
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    final mm = minutes.toString().padLeft(2, '0');
    final ss = seconds.toString().padLeft(2, '0');
    if (hours > 0) {
      return '$hours:$mm:$ss';
    }
    return '$mm:$ss';
  }

  @override
  State<AppMediaTimeline> createState() => _AppMediaTimelineState();
}

class _AppMediaTimelineState extends State<AppMediaTimeline> {
  double? _hoverFraction;
  double? _scrubFraction;
  bool _focused = false;

  int get _totalMs => widget.duration.inMilliseconds;

  double _fractionFor(Duration d) {
    if (_totalMs <= 0) return 0.0;
    return (d.inMilliseconds / _totalMs).clamp(0.0, 1.0);
  }

  Duration _durationFor(double fraction) {
    if (_totalMs <= 0) return Duration.zero;
    final ms = (fraction.clamp(0.0, 1.0) * _totalMs).round();
    return Duration(milliseconds: ms);
  }

  String _format(Duration d) {
    return widget.formatTimestamp?.call(d) ??
        AppMediaTimeline.defaultFormatDuration(d);
  }

  Color _markerColor(
    AppMediaTimelineMarkerKind kind,
    ZylvaniSemanticColors colors,
  ) {
    switch (kind) {
      case AppMediaTimelineMarkerKind.error:
        return colors.error;
      case AppMediaTimelineMarkerKind.warning:
        return colors.warn;
      case AppMediaTimelineMarkerKind.info:
        return colors.info;
      case AppMediaTimelineMarkerKind.chapter:
        return colors.accent;
      case AppMediaTimelineMarkerKind.event:
        return colors.textMuted;
    }
  }

  AppMediaTimelineMarker? _nearestMarker(double fraction, double trackWidth) {
    if (widget.markers.isEmpty || trackWidth <= 0 || _totalMs <= 0) {
      return null;
    }
    AppMediaTimelineMarker? best;
    var bestPx = 10.0;
    for (final marker in widget.markers) {
      final mf = _fractionFor(marker.timestamp);
      final distPx = (mf - fraction).abs() * trackWidth;
      if (distPx <= bestPx) {
        bestPx = distPx;
        best = marker;
      }
    }
    return best;
  }

  void _seekTo(Duration target) {
    final clamped = Duration(
      milliseconds: target.inMilliseconds.clamp(0, math.max(0, _totalMs)),
    );
    widget.onSeek?.call(clamped);
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (_totalMs <= 0) return KeyEventResult.ignored;

    final shift = HardwareKeyboard.instance.isShiftPressed;
    final step = shift ? widget.keyboardStep * 3 : widget.keyboardStep;

    if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      _seekTo(widget.position + step);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      _seekTo(widget.position - step);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.home) {
      _seekTo(Duration.zero);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.end) {
      _seekTo(widget.duration);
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
    final typography = theme.typography;

    final activeFraction = _scrubFraction ?? _fractionFor(widget.position);
    final bufferedFraction = widget.buffered == null
        ? 0.0
        : _fractionFor(widget.buffered!);
    final displayPosition = _scrubFraction != null
        ? _durationFor(_scrubFraction!)
        : widget.position;

    final Widget track = LayoutBuilder(
      builder: (context, constraints) {
        final trackWidth = math.max(1.0, constraints.maxWidth);
        final hoveredMarker = _hoverFraction == null
            ? null
            : _nearestMarker(_hoverFraction!, trackWidth);
        final hoverDuration = _hoverFraction == null
            ? null
            : _durationFor(_hoverFraction!);

        double localFraction(double dx) => (dx / trackWidth).clamp(0.0, 1.0);

        return MouseRegion(
          cursor: _totalMs > 0
              ? SystemMouseCursors.click
              : SystemMouseCursors.basic,
          onHover: (event) {
            if (!widget.showHoverPreview) return;
            setState(
              () => _hoverFraction = localFraction(event.localPosition.dx),
            );
          },
          onExit: (_) {
            if (_hoverFraction != null) {
              setState(() => _hoverFraction = null);
            }
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (details) {
              final f = localFraction(details.localPosition.dx);
              final hitMarker = _nearestMarker(f, trackWidth);
              if (hitMarker != null && widget.onMarkerTap != null) {
                widget.onMarkerTap!(hitMarker);
              }
              _seekTo(_durationFor(f));
            },
            onHorizontalDragStart: (details) {
              final f = localFraction(details.localPosition.dx);
              final d = _durationFor(f);
              setState(() => _scrubFraction = f);
              widget.onScrubStart?.call(d);
              _seekTo(d);
            },
            onHorizontalDragUpdate: (details) {
              final f = localFraction(details.localPosition.dx);
              final d = _durationFor(f);
              setState(() {
                _scrubFraction = f;
                if (widget.showHoverPreview) _hoverFraction = f;
              });
              widget.onScrubUpdate?.call(d);
              _seekTo(d);
            },
            onHorizontalDragEnd: (_) {
              final f = _scrubFraction ?? activeFraction;
              final d = _durationFor(f);
              setState(() => _scrubFraction = null);
              widget.onScrubEnd?.call(d);
            },
            child: SizedBox(
              height: widget.showHoverPreview ? 46 : 28,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.bottomLeft,
                children: [
                  // Floating hover timestamp preview (zero layout shift).
                  if (widget.showHoverPreview &&
                      _hoverFraction != null &&
                      hoverDuration != null)
                    Positioned(
                      top: 0,
                      left: (_hoverFraction! * trackWidth - 48).clamp(
                        0.0,
                        math.max(0.0, trackWidth - 96),
                      ),
                      child: IgnorePointer(
                        child: Container(
                          key: const ValueKey(
                            'app_media_timeline_hover_preview',
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: colors.raised,
                            borderRadius: BorderRadius.circular(radii.xs),
                            border: Border.all(color: colors.borderStrong),
                          ),
                          child: Text(
                            hoveredMarker?.label != null
                                ? '${_format(hoverDuration)} · ${hoveredMarker!.label}'
                                : _format(hoverDuration),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: typography.monoSm.copyWith(
                              fontSize: 10,
                              color: colors.text,
                            ),
                          ),
                        ),
                      ),
                    ),

                  // Track, buffered bar, ranges, markers, and playhead.
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 8,
                    height: math.max(widget.trackHeight, 12),
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.centerLeft,
                      children: [
                        // Base track
                        Container(
                          height: widget.trackHeight,
                          decoration: BoxDecoration(
                            color: colors.muted,
                            borderRadius: BorderRadius.circular(radii.full),
                            border: _focused
                                ? Border.all(color: colors.focusRing, width: 1)
                                : null,
                          ),
                        ),

                        // Buffered progress
                        if (bufferedFraction > 0)
                          FractionallySizedBox(
                            widthFactor: bufferedFraction,
                            child: Container(
                              height: widget.trackHeight,
                              decoration: BoxDecoration(
                                color: colors.borderStrong,
                                borderRadius: BorderRadius.circular(radii.full),
                              ),
                            ),
                          ),

                        // Highlight / inactivity ranges
                        for (final range in widget.ranges)
                          if (_totalMs > 0 && range.end > range.start)
                            Positioned(
                              left: _fractionFor(range.start) * trackWidth,
                              width: math.max(
                                2.0,
                                (_fractionFor(range.end) -
                                        _fractionFor(range.start)) *
                                    trackWidth,
                              ),
                              height: widget.trackHeight,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: (range.color ?? colors.info)
                                      .withValues(alpha: 0.35),
                                  borderRadius: BorderRadius.circular(
                                    radii.full,
                                  ),
                                ),
                              ),
                            ),

                        // Active playback progress
                        if (activeFraction > 0)
                          FractionallySizedBox(
                            widthFactor: activeFraction,
                            child: Container(
                              height: widget.trackHeight,
                              decoration: BoxDecoration(
                                color: colors.accent,
                                borderRadius: BorderRadius.circular(radii.full),
                              ),
                            ),
                          ),

                        // Typed marker pins
                        for (var i = 0; i < widget.markers.length; i++)
                          Positioned(
                            left:
                                (_fractionFor(widget.markers[i].timestamp) *
                                            trackWidth -
                                        4)
                                    .clamp(0.0, math.max(0.0, trackWidth - 8)),
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                widget.onMarkerTap?.call(widget.markers[i]);
                                _seekTo(widget.markers[i].timestamp);
                              },
                              child: Container(
                                key: ValueKey('app_media_timeline_marker_$i'),
                                width: 8,
                                height: 12,
                                alignment: Alignment.center,
                                child: Container(
                                  width: 4,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color:
                                        widget.markers[i].color ??
                                        _markerColor(
                                          widget.markers[i].kind,
                                          colors,
                                        ),
                                    borderRadius: BorderRadius.circular(
                                      radii.full,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),

                        // Playhead thumb
                        Positioned(
                          left: (activeFraction * trackWidth - 6).clamp(
                            0.0,
                            math.max(0.0, trackWidth - 12),
                          ),
                          child: Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: colors.accent,
                              shape: BoxShape.circle,
                              border: Border.all(color: colors.bg, width: 2),
                            ),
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
    );

    final Widget content = Focus(
      onFocusChange: (focused) => setState(() => _focused = focused),
      onKeyEvent: _handleKey,
      child: Semantics(
        identifier: widget.semanticsIdentifier,
        slider: true,
        label: 'Media timeline',
        value: '${_format(displayPosition)} of ${_format(widget.duration)}',
        increasedValue: _totalMs > 0
            ? _format(
                Duration(
                  milliseconds: (widget.position + widget.keyboardStep)
                      .inMilliseconds
                      .clamp(0, _totalMs),
                ),
              )
            : null,
        decreasedValue: _totalMs > 0
            ? _format(
                Duration(
                  milliseconds: (widget.position - widget.keyboardStep)
                      .inMilliseconds
                      .clamp(0, _totalMs),
                ),
              )
            : null,
        onIncrease: _totalMs > 0
            ? () => _seekTo(widget.position + widget.keyboardStep)
            : null,
        onDecrease: _totalMs > 0
            ? () => _seekTo(widget.position - widget.keyboardStep)
            : null,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final positionStyle = typography.monoSm.copyWith(
              color: colors.text,
            );
            final durationStyle = typography.monoSm.copyWith(
              color: colors.textMuted,
            );
            final positionText = _format(displayPosition);
            final durationText = _format(widget.duration);

            double measure(String text, TextStyle style) {
              final painter = TextPainter(
                text: TextSpan(text: text, style: style),
                textDirection: Directionality.of(context),
                textScaler: MediaQuery.textScalerOf(context),
                maxLines: 1,
              )..layout();
              final width = painter.width;
              painter.dispose();
              return width;
            }

            // Keep the timestamps beside the track while a usable stretch of
            // track remains; otherwise move them onto a line below the track
            // so large text on narrow viewports cannot overflow the row.
            const minTrackWidth = 48.0;
            final inlineTimestamps =
                !widget.showTimestamps ||
                !constraints.maxWidth.isFinite ||
                measure(positionText, positionStyle) +
                        measure(durationText, durationStyle) +
                        spacing.s3 * 2 +
                        minTrackWidth <=
                    constraints.maxWidth;

            if (inlineTimestamps) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (widget.showTimestamps) ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 7),
                      child: Text(positionText, style: positionStyle),
                    ),
                    SizedBox(width: spacing.s3),
                  ],
                  Expanded(child: track),
                  if (widget.showTimestamps) ...[
                    SizedBox(width: spacing.s3),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 7),
                      child: Text(durationText, style: durationStyle),
                    ),
                  ],
                ],
              );
            }

            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                track,
                SizedBox(height: spacing.s1),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        positionText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: positionStyle,
                      ),
                    ),
                    SizedBox(width: spacing.s2),
                    Flexible(
                      child: Text(
                        durationText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: durationStyle,
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );

    return content;
  }
}
