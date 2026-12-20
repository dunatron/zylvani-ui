import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../dataviz/app_chart_state.dart';
import '../dataviz/chart_hover_overlay.dart';

/// Standalone audio waveform with a playhead, hover readout, and keyboard seek.
///
/// [samples] are amplitudes from 0 to 1. The plot height stays fixed across
/// loading, empty, error, and ready states.
class AppAudioWaveform extends StatefulWidget {
  const AppAudioWaveform({
    super.key,
    required this.samples,
    this.progress = 0,
    this.duration = Duration.zero,
    this.height = 96,
    this.title,
    this.onSeek,
    this.semanticsIdentifier,
    this.loading = false,
    this.error,
    this.onRetry,
    this.emptyTitle,
    this.emptyBody,
  });

  final List<double> samples;
  final double progress;
  final Duration duration;
  final double height;
  final String? title;
  final ValueChanged<double>? onSeek;
  final String? semanticsIdentifier;
  final bool loading;
  final String? error;
  final VoidCallback? onRetry;
  final String? emptyTitle;
  final String? emptyBody;

  @override
  State<AppAudioWaveform> createState() => _AppAudioWaveformState();
}

class _AppAudioWaveformState extends State<AppAudioWaveform> {
  final FocusNode _focusNode = FocusNode();
  final GlobalKey _plotKey = GlobalKey();
  double? _hoverFraction;
  Offset? _anchor;
  bool _focused = false;

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _seek(double fraction) {
    widget.onSeek?.call(fraction.clamp(0.0, 1.0));
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent || widget.samples.isEmpty) {
      return KeyEventResult.ignored;
    }
    final step = 0.05;
    if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      _seek(widget.progress + step);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      _seek(widget.progress - step);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.home) {
      _seek(0);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.end) {
      _seek(1);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  String _timeAt(double fraction) {
    final ms = (widget.duration.inMilliseconds * fraction).round();
    final total = Duration(milliseconds: ms);
    final mm = total.inMinutes.remainder(60).toString().padLeft(2, '0');
    final ss = total.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$mm:$ss';
  }

  double _amplitudeAt(double fraction) {
    if (widget.samples.isEmpty) return 0;
    final index = (fraction * (widget.samples.length - 1)).round().clamp(
      0,
      widget.samples.length - 1,
    );
    return widget.samples[index].clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final placeholder = AppChartStateView.maybe(
      loading: widget.loading,
      error: widget.error,
      empty: widget.samples.isEmpty,
      height: widget.height,
      emptyTitle: widget.emptyTitle ?? 'No audio',
      emptyBody: widget.emptyBody ?? 'Waveform samples appear after analysis.',
      onRetry: widget.onRetry,
      semanticsIdentifier: widget.semanticsIdentifier,
    );
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final readout = _hoverFraction;

    final plot = SizedBox(
      height: widget.height,
      width: double.infinity,
      child:
          placeholder ??
          MouseRegion(
            key: _plotKey,
            onHover: (event) {
              final box = _plotKey.currentContext?.findRenderObject();
              if (box is! RenderBox || !box.hasSize || box.size.width <= 0) {
                return;
              }
              setState(() {
                _hoverFraction = (event.localPosition.dx / box.size.width)
                    .clamp(0.0, 1.0);
                _anchor = event.localPosition;
              });
            },
            onExit: (_) => setState(() {
              _hoverFraction = null;
              _anchor = null;
            }),
            child: GestureDetector(
              onTapDown: (details) {
                _focusNode.requestFocus();
                final box = _plotKey.currentContext?.findRenderObject();
                if (box is! RenderBox || box.size.width <= 0) return;
                _seek(details.localPosition.dx / box.size.width);
              },
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _WaveformPainter(
                    samples: widget.samples,
                    progress: widget.progress.clamp(0.0, 1.0),
                    played: colors.accent,
                    rest: colors.border,
                    playhead: colors.text,
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
    );

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-audio-waveform',
      label: widget.title ?? 'Audio waveform',
      value: '${(widget.progress * 100).round()} percent',
      container: true,
      explicitChildNodes: true,
      child: Focus(
        focusNode: _focusNode,
        onFocusChange: (focused) => setState(() => _focused = focused),
        onKeyEvent: _onKey,
        child: ChartHoverOverlay(
          anchor: readout == null ? null : _anchor,
          tooltip: readout == null
              ? null
              : ChartTooltipBubble(
                  title: _timeAt(readout),
                  rows: [
                    ChartTooltipRow(
                      label: 'Amplitude',
                      value: _amplitudeAt(readout).toStringAsFixed(2),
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

class _WaveformPainter extends CustomPainter {
  _WaveformPainter({
    required this.samples,
    required this.progress,
    required this.played,
    required this.rest,
    required this.playhead,
  });

  final List<double> samples;
  final double progress;
  final Color played;
  final Color rest;
  final Color playhead;

  @override
  void paint(Canvas canvas, Size size) {
    if (samples.isEmpty || size.width <= 0) return;
    final barWidth = math.max(1.0, size.width / samples.length - 1);
    final mid = size.height / 2;
    for (var i = 0; i < samples.length; i++) {
      final amp = samples[i].clamp(0.0, 1.0);
      final x = (i + 0.5) * size.width / samples.length;
      final h = math.max(2.0, amp * size.height);
      final paint = Paint()
        ..color = (i / samples.length) <= progress ? played : rest
        ..strokeWidth = barWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(x, mid - h / 2), Offset(x, mid + h / 2), paint);
    }
    final px = progress * size.width;
    canvas.drawLine(
      Offset(px, 0),
      Offset(px, size.height),
      Paint()
        ..color = playhead
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(covariant _WaveformPainter oldDelegate) {
    return oldDelegate.samples != samples || oldDelegate.progress != progress;
  }
}
