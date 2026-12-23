import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../buttons/zylvani_interactive_surface.dart';
import '../dataviz/chart_hover_overlay.dart';

/// Local-vs-cloud sync state for an asset controlled by [AppMediaTransport].
enum AppMediaSyncStatus { onDevice, cloudOnly, syncing }

/// Semantic category for a replay event marker on [AppMediaTransport].
enum AppMediaMarkerKind { error, click, network, navigation, marker }

/// An event marker tick rendered along the [AppMediaTransport] scrubber track.
@immutable
class AppMediaMarker {
  const AppMediaMarker({
    required this.position,
    required this.label,
    this.kind = AppMediaMarkerKind.marker,
    this.detail,
  });

  final Duration position;
  final String label;
  final AppMediaMarkerKind kind;
  final String? detail;
}

/// An inactivity interval rendered as a hatched region on [AppMediaTransport].
@immutable
class AppMediaGap {
  const AppMediaGap({required this.start, required this.end, this.label});

  final Duration start;
  final Duration end;
  final String? label;
}

/// Playback transport bar with Play/Pause, Skip Back / Forward, interactive
/// waveform/timeline scrubber (`CustomPainter` + `RepaintBoundary`), optional
/// replay event markers and hatched inactivity gaps, tabular elapsed/total
/// duration readout, Volume/Mute toggle, playback speed cycle pill
/// (`1x`, `1.25x`, `1.5x`, `2x`), optional Skip Idle toggle, and a
/// local-vs-cloud sync badge.
class AppMediaTransport extends StatefulWidget {
  const AppMediaTransport({
    super.key,
    required this.duration,
    required this.position,
    required this.isPlaying,
    this.title,
    this.subtitle,
    this.waveform = const [],
    this.playbackSpeed = 1.0,
    this.isMuted = false,
    this.syncStatus = AppMediaSyncStatus.onDevice,
    this.skipInterval = const Duration(seconds: 15),
    this.markers = const [],
    this.inactiveGaps = const [],
    this.skipInactive = false,
    this.onSkipInactiveChanged,
    this.onMarkerSelected,
    this.onPlayPause,
    this.onSeek,
    this.onSkipBackward,
    this.onSkipForward,
    this.onSpeedChanged,
    this.onMuteToggled,
    this.semanticsIdentifier,
  });

  final Duration duration;
  final Duration position;
  final bool isPlaying;
  final String? title;
  final String? subtitle;
  final List<double> waveform;
  final double playbackSpeed;
  final bool isMuted;
  final AppMediaSyncStatus syncStatus;
  final Duration skipInterval;
  final List<AppMediaMarker> markers;
  final List<AppMediaGap> inactiveGaps;
  final bool skipInactive;
  final ValueChanged<bool>? onSkipInactiveChanged;
  final ValueChanged<AppMediaMarker>? onMarkerSelected;
  final VoidCallback? onPlayPause;
  final ValueChanged<Duration>? onSeek;
  final VoidCallback? onSkipBackward;
  final VoidCallback? onSkipForward;
  final ValueChanged<double>? onSpeedChanged;
  final VoidCallback? onMuteToggled;
  final String? semanticsIdentifier;

  static const List<double> speedSteps = [1.0, 1.25, 1.5, 2.0];

  @override
  State<AppMediaTransport> createState() => _AppMediaTransportState();
}

class _AppMediaTransportState extends State<AppMediaTransport> {
  double? _hoverProgress;
  AppMediaMarker? _hoveredMarker;
  final GlobalKey _overlayAnchorKey = GlobalKey();
  final Map<int, GlobalKey> _markerKeys = <int, GlobalKey>{};

  double get _progress {
    final totalMs = widget.duration.inMilliseconds;
    if (totalMs <= 0) return 0;
    return (widget.position.inMilliseconds / totalMs).clamp(0.0, 1.0);
  }

  double _fractionFor(Duration d) {
    final totalMs = widget.duration.inMilliseconds;
    if (totalMs <= 0) return 0;
    return (d.inMilliseconds / totalMs).clamp(0.0, 1.0);
  }

  void _seekToOffset(Offset localPosition, double width) {
    if (widget.onSeek == null ||
        width <= 0 ||
        widget.duration.inMilliseconds <= 0) {
      return;
    }
    final ratio = (localPosition.dx / width).clamp(0.0, 1.0);
    final nextMs = (widget.duration.inMilliseconds * ratio).round();
    widget.onSeek!(Duration(milliseconds: nextMs));
  }

  void _cycleSpeed() {
    if (widget.onSpeedChanged == null) return;
    final idx = AppMediaTransport.speedSteps.indexOf(widget.playbackSpeed);
    final nextIdx = idx < 0
        ? 0
        : (idx + 1) % AppMediaTransport.speedSteps.length;
    widget.onSpeedChanged!(AppMediaTransport.speedSteps[nextIdx]);
  }

  String _formatDuration(Duration d) {
    final totalSec = math.max(0, d.inSeconds);
    final hours = totalSec ~/ 3600;
    final mins = (totalSec % 3600) ~/ 60;
    final secs = totalSec % 60;
    String two(int n) => n.toString().padLeft(2, '0');
    if (hours > 0) return '$hours:${two(mins)}:${two(secs)}';
    return '${two(mins)}:${two(secs)}';
  }

  String _formatSpeed(double speed) {
    if (speed == speed.roundToDouble()) return '${speed.toInt()}x';
    return '${speed}x';
  }

  (String label, IconData icon, Color fg, Color bg) _syncMeta(
    ZylvaniSemanticColors colors,
  ) {
    switch (widget.syncStatus) {
      case AppMediaSyncStatus.onDevice:
        return (
          'On device',
          Icons.download_done_rounded,
          colors.success,
          colors.successBg,
        );
      case AppMediaSyncStatus.cloudOnly:
        return ('Cloud only', Icons.cloud_outlined, colors.info, colors.infoBg);
      case AppMediaSyncStatus.syncing:
        return ('Syncing', Icons.sync_rounded, colors.warn, colors.warnBg);
    }
  }

  (String label, Color fg, Color bg) _markerMeta(
    AppMediaMarkerKind kind,
    ZylvaniSemanticColors colors,
  ) {
    return switch (kind) {
      AppMediaMarkerKind.error => ('Error', colors.error, colors.errorBg),
      AppMediaMarkerKind.network => ('Network', colors.warn, colors.warnBg),
      AppMediaMarkerKind.click => (
        'Click',
        colors.accent,
        colors.accent.withValues(alpha: 0.16),
      ),
      AppMediaMarkerKind.navigation => ('Route', colors.info, colors.infoBg),
      AppMediaMarkerKind.marker => ('Event', colors.textMuted, colors.raised),
    };
  }

  List<double> _resolvedWaveform() {
    if (widget.waveform.isNotEmpty) return widget.waveform;
    return List<double>.generate(
      48,
      (i) =>
          0.25 +
          0.65 * (0.5 + 0.5 * math.sin(i * 0.55) * math.cos(i * 0.23)).abs(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final isDark = theme.brightness == Brightness.dark;
    final (syncLabel, syncIcon, syncFg, syncBg) = _syncMeta(colors);
    final bars = _resolvedWaveform();
    final gapRanges = [
      for (final g in widget.inactiveGaps)
        (_fractionFor(g.start), _fractionFor(g.end)),
    ];

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-media-transport',
      label: widget.title != null
          ? 'Media transport: ${widget.title}'
          : 'Media playback transport',
      child: ChartHoverOverlay(
        anchor: _markerAnchor(),
        tooltip: _hoveredMarker == null
            ? null
            : ChartTooltipBubble(
                child: _buildMarkerReadout(_hoveredMarker!, colors, type),
              ),
        child: Container(
          key: _overlayAnchorKey,
          padding: const EdgeInsets.all(ZylvaniPrimitiveSpace.s4),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.card),
            border: Border.all(
              color: isDark ? Colors.transparent : colors.borderSubtle,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.title != null || widget.subtitle != null) ...[
                Wrap(
                  spacing: ZylvaniPrimitiveSpace.s3,
                  runSpacing: ZylvaniPrimitiveSpace.s2,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.title != null)
                          Text(
                            widget.title!,
                            style: type.bodyStrong.copyWith(color: colors.text),
                          ),
                        if (widget.subtitle != null)
                          Text(
                            widget.subtitle!,
                            style: type.caption.copyWith(
                              color: colors.textMuted,
                            ),
                          ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: syncBg,
                        borderRadius: BorderRadius.circular(
                          ZylvaniPrimitiveRadius.pill,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(syncIcon, size: 14, color: syncFg),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              syncLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: type.labelSm.copyWith(color: syncFg),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: ZylvaniPrimitiveSpace.s3),
              ],
              // Waveform timeline scrubber + optional replay markers & gaps
              Semantics(
                label: 'Playback timeline',
                value:
                    '${_formatDuration(widget.position)} of ${_formatDuration(widget.duration)}',
                slider: true,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final trackWidth = constraints.maxWidth;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          height: widget.markers.isNotEmpty ? 54 : 44,
                          width: double.infinity,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Positioned(
                                left: 0,
                                right: 0,
                                top: widget.markers.isNotEmpty ? 10 : 0,
                                bottom: 0,
                                child: MouseRegion(
                                  cursor: SystemMouseCursors.click,
                                  onHover: (e) {
                                    if (trackWidth > 0) {
                                      setState(
                                        () => _hoverProgress =
                                            (e.localPosition.dx / trackWidth)
                                                .clamp(0.0, 1.0),
                                      );
                                    }
                                  },
                                  onExit: (_) =>
                                      setState(() => _hoverProgress = null),
                                  child: GestureDetector(
                                    key: const ValueKey(
                                      'media-waveform-scrubber',
                                    ),
                                    onTapDown: (d) => _seekToOffset(
                                      d.localPosition,
                                      trackWidth,
                                    ),
                                    onHorizontalDragUpdate: (d) =>
                                        _seekToOffset(
                                          d.localPosition,
                                          trackWidth,
                                        ),
                                    child: RepaintBoundary(
                                      child: CustomPaint(
                                        painter: _WaveformPainter(
                                          bars: bars,
                                          progress: _progress,
                                          hoverProgress: _hoverProgress,
                                          gapRanges: gapRanges,
                                          playedColor: colors.accent,
                                          unplayedColor: colors.borderStrong,
                                          hoverColor: colors.accentHover,
                                          playheadColor: colors.text,
                                          gapFillColor: colors.raised
                                              .withValues(alpha: 0.7),
                                          gapHatchColor: colors.borderStrong
                                              .withValues(alpha: 0.65),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              for (var i = 0; i < widget.markers.length; i++)
                                _buildMarkerTick(
                                  index: i,
                                  marker: widget.markers[i],
                                  trackWidth: trackWidth,
                                  colors: colors,
                                ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: ZylvaniPrimitiveSpace.s3),
              // Transport controls + timecode + speed/skip-idle/volume
              Wrap(
                spacing: ZylvaniPrimitiveSpace.s3,
                runSpacing: ZylvaniPrimitiveSpace.s2,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ZylvaniInteractiveSurface(
                        semanticsIdentifier: 'media-skip-back',
                        semanticLabel:
                            'Skip back ${widget.skipInterval.inSeconds} seconds',
                        onTap:
                            widget.onSkipBackward ??
                            (widget.onSeek != null
                                ? () {
                                    final next =
                                        widget.position - widget.skipInterval;
                                    widget.onSeek!(
                                      next.isNegative ? Duration.zero : next,
                                    );
                                  }
                                : null),
                        borderRadius: BorderRadius.circular(
                          ZylvaniPrimitiveRadius.pill,
                        ),
                        restingColor: colors.raised,
                        hoverColor: colors.hoverOverlay,
                        restingBorderColor: colors.borderSubtle,
                        padding: const EdgeInsets.all(8),
                        child: Icon(
                          Icons.replay_10_rounded,
                          size: 18,
                          color: colors.text,
                        ),
                      ),
                      ZylvaniInteractiveSurface(
                        semanticsIdentifier: 'media-play-pause',
                        semanticLabel: widget.isPlaying ? 'Pause' : 'Play',
                        onTap: widget.onPlayPause,
                        borderRadius: BorderRadius.circular(
                          ZylvaniPrimitiveRadius.pill,
                        ),
                        restingColor: colors.accent,
                        hoverColor: colors.accentHover,
                        padding: const EdgeInsets.all(10),
                        child: Icon(
                          widget.isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          size: 20,
                          color: colors.accentInk,
                        ),
                      ),
                      ZylvaniInteractiveSurface(
                        semanticsIdentifier: 'media-skip-forward',
                        semanticLabel:
                            'Skip forward ${widget.skipInterval.inSeconds} seconds',
                        onTap:
                            widget.onSkipForward ??
                            (widget.onSeek != null
                                ? () {
                                    final next =
                                        widget.position + widget.skipInterval;
                                    widget.onSeek!(
                                      next > widget.duration
                                          ? widget.duration
                                          : next,
                                    );
                                  }
                                : null),
                        borderRadius: BorderRadius.circular(
                          ZylvaniPrimitiveRadius.pill,
                        ),
                        restingColor: colors.raised,
                        hoverColor: colors.hoverOverlay,
                        restingBorderColor: colors.borderSubtle,
                        padding: const EdgeInsets.all(8),
                        child: Icon(
                          Icons.forward_10_rounded,
                          size: 18,
                          color: colors.text,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${_formatDuration(widget.position)} / ${_formatDuration(widget.duration)}',
                        style: type.monoSm.copyWith(
                          color: colors.textMuted,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (widget.onSkipInactiveChanged != null ||
                          widget.inactiveGaps.isNotEmpty)
                        ZylvaniInteractiveSurface(
                          semanticsIdentifier: 'media-skip-inactive-pill',
                          semanticLabel: 'Skip inactive periods',
                          semanticToggled: widget.skipInactive,
                          onTap: widget.onSkipInactiveChanged != null
                              ? () => widget.onSkipInactiveChanged!(
                                  !widget.skipInactive,
                                )
                              : null,
                          borderRadius: BorderRadius.circular(
                            ZylvaniPrimitiveRadius.pill,
                          ),
                          restingColor: widget.skipInactive
                              ? colors.accent.withValues(alpha: 0.16)
                              : colors.raised,
                          hoverColor: colors.hoverOverlay,
                          restingBorderColor: widget.skipInactive
                              ? colors.accent
                              : colors.borderSubtle,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.fast_forward_rounded,
                                size: 14,
                                color: widget.skipInactive
                                    ? colors.accent
                                    : colors.textMuted,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  'Skip idle',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: type.captionStrong.copyWith(
                                    color: widget.skipInactive
                                        ? colors.accent
                                        : colors.text,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ZylvaniInteractiveSurface(
                        semanticsIdentifier: 'media-speed-pill',
                        semanticLabel:
                            'Playback speed ${_formatSpeed(widget.playbackSpeed)}',
                        onTap: _cycleSpeed,
                        borderRadius: BorderRadius.circular(
                          ZylvaniPrimitiveRadius.pill,
                        ),
                        restingColor: colors.raised,
                        hoverColor: colors.hoverOverlay,
                        restingBorderColor: colors.borderSubtle,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        child: Text(
                          _formatSpeed(widget.playbackSpeed),
                          style: type.monoSm.copyWith(
                            color: colors.text,
                            fontWeight: FontWeight.w600,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      ZylvaniInteractiveSurface(
                        semanticsIdentifier: 'media-mute-btn',
                        semanticLabel: widget.isMuted ? 'Unmute' : 'Mute',
                        semanticToggled: widget.isMuted,
                        onTap: widget.onMuteToggled,
                        borderRadius: BorderRadius.circular(
                          ZylvaniPrimitiveRadius.pill,
                        ),
                        restingColor: colors.raised,
                        hoverColor: colors.hoverOverlay,
                        restingBorderColor: colors.borderSubtle,
                        padding: const EdgeInsets.all(7),
                        child: Icon(
                          widget.isMuted
                              ? Icons.volume_off_rounded
                              : Icons.volume_up_rounded,
                          size: 17,
                          color: widget.isMuted ? colors.warn : colors.text,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Offset? _markerAnchor() {
    final marker = _hoveredMarker;
    if (marker == null) return null;
    final anchorBox = _overlayAnchorKey.currentContext?.findRenderObject();
    final index = widget.markers.indexOf(marker);
    final box = _markerKeys[index]?.currentContext?.findRenderObject();
    if (anchorBox is! RenderBox || !anchorBox.hasSize) return null;
    if (box is! RenderBox || !box.hasSize) return null;
    return anchorBox.globalToLocal(
      box.localToGlobal(Offset(box.size.width / 2, 0)),
    );
  }

  Widget _buildMarkerTick({
    required int index,
    required AppMediaMarker marker,
    required double trackWidth,
    required ZylvaniSemanticColors colors,
  }) {
    final frac = _fractionFor(marker.position);
    final (_, fg, _) = _markerMeta(marker.kind, colors);
    final isHovered = _hoveredMarker == marker;
    final left = (frac * trackWidth - 6)
        .clamp(0.0, math.max(0.0, trackWidth - 12))
        .toDouble();

    return Positioned(
      left: left,
      top: 0,
      width: 12,
      height: 16,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hoveredMarker = marker),
        onExit: (_) {
          if (_hoveredMarker == marker) {
            setState(() => _hoveredMarker = null);
          }
        },
        child: KeyedSubtree(
          key: _markerKeys.putIfAbsent(index, GlobalKey.new),
          child: GestureDetector(
            key: ValueKey('media-marker-$index'),
            onTap: () {
              setState(() => _hoveredMarker = marker);
              widget.onMarkerSelected?.call(marker);
              widget.onSeek?.call(marker.position);
            },
            child: Center(
              child: Container(
                width: isHovered ? 10 : 8,
                height: isHovered ? 10 : 8,
                decoration: BoxDecoration(
                  color: fg,
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.surface, width: 1.5),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMarkerReadout(
    AppMediaMarker marker,
    ZylvaniSemanticColors colors,
    ZylvaniTypography type,
  ) {
    final (kindLabel, fg, bg) = _markerMeta(marker.kind, colors);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: ZylvaniPrimitiveSpace.s3,
        vertical: ZylvaniPrimitiveSpace.s1,
      ),
      decoration: BoxDecoration(
        color: colors.raised,
        borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.sm),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Wrap(
        spacing: ZylvaniPrimitiveSpace.s2,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.pill),
            ),
            child: Text(kindLabel, style: type.labelSm.copyWith(color: fg)),
          ),
          Text(
            _formatDuration(marker.position),
            style: type.monoSm.copyWith(
              color: colors.textMuted,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          Text(
            marker.label,
            style: type.captionStrong.copyWith(color: colors.text),
          ),
          if (marker.detail != null)
            Text(
              marker.detail!,
              style: type.caption.copyWith(color: colors.textMuted),
            ),
        ],
      ),
    );
  }
}

class _WaveformPainter extends CustomPainter {
  _WaveformPainter({
    required this.bars,
    required this.progress,
    required this.hoverProgress,
    required this.gapRanges,
    required this.playedColor,
    required this.unplayedColor,
    required this.hoverColor,
    required this.playheadColor,
    required this.gapFillColor,
    required this.gapHatchColor,
  });

  final List<double> bars;
  final double progress;
  final double? hoverProgress;
  final List<(double, double)> gapRanges;
  final Color playedColor;
  final Color unplayedColor;
  final Color hoverColor;
  final Color playheadColor;
  final Color gapFillColor;
  final Color gapHatchColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (bars.isEmpty || size.width <= 0 || size.height <= 0) return;

    // Draw hatched inactivity gaps behind the waveform bars.
    for (final (startFrac, endFrac) in gapRanges) {
      if (endFrac <= startFrac) continue;
      final left = startFrac * size.width;
      final right = endFrac * size.width;
      final rect = Rect.fromLTRB(left, 2, right, size.height - 2);
      canvas.save();
      canvas.clipRRect(RRect.fromRectAndRadius(rect, const Radius.circular(4)));
      canvas.drawRect(rect, Paint()..color = gapFillColor);
      final hatchPaint = Paint()
        ..color = gapHatchColor
        ..strokeWidth = 1;
      const step = 6.0;
      for (double x = left - size.height; x < right + size.height; x += step) {
        canvas.drawLine(
          Offset(x, size.height),
          Offset(x + size.height, 0),
          hatchPaint,
        );
      }
      canvas.restore();
    }

    final slot = size.width / bars.length;
    final barW = math.max(2.0, slot * 0.56);
    final midY = size.height / 2;

    for (int i = 0; i < bars.length; i++) {
      final ratio = (i + 0.5) / bars.length;
      final amp = bars[i].clamp(0.12, 1.0);
      final h = amp * (size.height - 6);
      final x = i * slot + (slot - barW) / 2;
      final top = midY - h / 2;

      Color color = ratio <= progress ? playedColor : unplayedColor;
      if (hoverProgress != null &&
          ratio > progress &&
          ratio <= hoverProgress!) {
        color = hoverColor.withValues(alpha: 0.65);
      }

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, top, barW, h),
          Radius.circular(barW / 2),
        ),
        Paint()..color = color,
      );
    }

    final headX = (progress * size.width).clamp(1.0, size.width - 1.0);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(headX - 1, 2, 2, size.height - 4),
        const Radius.circular(1),
      ),
      Paint()..color = playheadColor,
    );
  }

  @override
  bool shouldRepaint(covariant _WaveformPainter oldDelegate) {
    return oldDelegate.bars != bars ||
        oldDelegate.progress != progress ||
        oldDelegate.hoverProgress != hoverProgress ||
        oldDelegate.gapRanges != gapRanges ||
        oldDelegate.playedColor != playedColor ||
        oldDelegate.unplayedColor != unplayedColor ||
        oldDelegate.gapFillColor != gapFillColor ||
        oldDelegate.gapHatchColor != gapHatchColor;
  }
}
