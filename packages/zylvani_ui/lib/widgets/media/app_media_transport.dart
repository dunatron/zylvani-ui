import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/zylvani_interactive_surface.dart';

/// Local-vs-cloud sync state for an asset controlled by [AppMediaTransport].
enum AppMediaSyncStatus { onDevice, cloudOnly, syncing }

/// Playback transport bar with Play/Pause, Skip Back / Forward, interactive
/// waveform/timeline scrubber (`CustomPainter` + `RepaintBoundary`), tabular
/// elapsed/total duration readout, Volume/Mute toggle, playback speed cycle
/// pill (`1x`, `1.25x`, `1.5x`, `2x`), and a local-vs-cloud sync badge.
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

  double get _progress {
    final totalMs = widget.duration.inMilliseconds;
    if (totalMs <= 0) return 0;
    return (widget.position.inMilliseconds / totalMs).clamp(0.0, 1.0);
  }

  void _seekToOffset(Offset localPosition, double width) {
    if (widget.onSeek == null || width <= 0 || widget.duration.inMilliseconds <= 0) {
      return;
    }
    final ratio = (localPosition.dx / width).clamp(0.0, 1.0);
    final nextMs = (widget.duration.inMilliseconds * ratio).round();
    widget.onSeek!(Duration(milliseconds: nextMs));
  }

  void _cycleSpeed() {
    if (widget.onSpeedChanged == null) return;
    final idx = AppMediaTransport.speedSteps.indexOf(widget.playbackSpeed);
    final nextIdx =
        idx < 0 ? 0 : (idx + 1) % AppMediaTransport.speedSteps.length;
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
        return (
          'Cloud only',
          Icons.cloud_outlined,
          colors.info,
          colors.infoBg,
        );
      case AppMediaSyncStatus.syncing:
        return (
          'Syncing',
          Icons.sync_rounded,
          colors.warn,
          colors.warnBg,
        );
    }
  }

  List<double> _resolvedWaveform() {
    if (widget.waveform.isNotEmpty) return widget.waveform;
    return List<double>.generate(
      48,
      (i) => 0.25 + 0.65 * (0.5 + 0.5 * math.sin(i * 0.55) * math.cos(i * 0.23)).abs(),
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

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-media-transport',
      label:
          'Media transport${widget.title != null ? ' for ${widget.title}' : ''}, ${widget.isPlaying ? 'playing' : 'paused'}',
      container: true,
      explicitChildNodes: true,
      child: Container(
        padding: const EdgeInsets.all(ZylvaniPrimitiveSpace.s4),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.lg),
          border: Border.all(
            color: isDark ? colors.borderSubtle : colors.border,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.title != null || widget.subtitle != null) ...[
              Wrap(
                spacing: ZylvaniPrimitiveSpace.s3,
                runSpacing: ZylvaniPrimitiveSpace.s2,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (widget.title != null)
                        Text(
                          widget.title!,
                          style: type.bodyStrong.copyWith(color: colors.text),
                        ),
                      if (widget.subtitle != null)
                        Text(
                          widget.subtitle!,
                          style: type.caption.copyWith(color: colors.textMuted),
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
                        Text(
                          syncLabel,
                          style: type.labelSm.copyWith(color: syncFg),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: ZylvaniPrimitiveSpace.s3),
            ],
            // Waveform timeline scrubber
            Semantics(
              label: 'Playback timeline',
              value:
                  '${_formatDuration(widget.position)} of ${_formatDuration(widget.duration)}',
              slider: true,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return MouseRegion(
                    cursor: SystemMouseCursors.click,
                    onHover: (e) {
                      if (constraints.maxWidth > 0) {
                        setState(
                          () => _hoverProgress =
                              (e.localPosition.dx / constraints.maxWidth)
                                  .clamp(0.0, 1.0),
                        );
                      }
                    },
                    onExit: (_) => setState(() => _hoverProgress = null),
                    child: GestureDetector(
                      key: const ValueKey('media-waveform-scrubber'),
                      onTapDown: (d) =>
                          _seekToOffset(d.localPosition, constraints.maxWidth),
                      onHorizontalDragUpdate: (d) =>
                          _seekToOffset(d.localPosition, constraints.maxWidth),
                      child: SizedBox(
                        height: 44,
                        width: double.infinity,
                        child: RepaintBoundary(
                          child: CustomPaint(
                            painter: _WaveformPainter(
                              bars: bars,
                              progress: _progress,
                              hoverProgress: _hoverProgress,
                              playedColor: colors.accent,
                              unplayedColor: colors.borderStrong,
                              hoverColor: colors.accentHover,
                              playheadColor: colors.text,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: ZylvaniPrimitiveSpace.s3),
            // Transport controls + timecode + speed/volume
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
                      onTap: widget.onSkipBackward ??
                          (widget.onSeek != null
                              ? () {
                                  final next = widget.position - widget.skipInterval;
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
                      restingBorderColor: colors.accent,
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
                      onTap: widget.onSkipForward ??
                          (widget.onSeek != null
                              ? () {
                                  final next = widget.position + widget.skipInterval;
                                  widget.onSeek!(
                                    next > widget.duration ? widget.duration : next,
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
    );
  }
}

class _WaveformPainter extends CustomPainter {
  _WaveformPainter({
    required this.bars,
    required this.progress,
    required this.hoverProgress,
    required this.playedColor,
    required this.unplayedColor,
    required this.hoverColor,
    required this.playheadColor,
  });

  final List<double> bars;
  final double progress;
  final double? hoverProgress;
  final Color playedColor;
  final Color unplayedColor;
  final Color hoverColor;
  final Color playheadColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (bars.isEmpty || size.width <= 0 || size.height <= 0) return;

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
        oldDelegate.playedColor != playedColor ||
        oldDelegate.unplayedColor != unplayedColor;
  }
}
