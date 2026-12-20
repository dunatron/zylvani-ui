import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../dataviz/chart_hover_overlay.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../dataviz/app_chart_state.dart';

/// Health classification for a single time bucket in [AppStatusStrip].
enum ZylvaniStatusLevel { operational, degraded, outage, maintenance, unknown }

/// One time bucket rendered as a pill bar inside [AppStatusStrip].
@immutable
class ZylvaniStatusBucket {
  const ZylvaniStatusBucket({
    required this.id,
    required this.timestamp,
    required this.status,
    this.uptimePercent,
    this.incidentCount = 0,
    this.note,
    this.label,
  });

  final String id;
  final DateTime timestamp;
  final ZylvaniStatusLevel status;
  final double? uptimePercent;
  final int incidentCount;
  final String? note;
  final String? label;
}

/// Uptime and cron monitor status strip with pill bars inside a
/// [RepaintBoundary], overall uptime percentage readout, hover/focus detail
/// banner, and ArrowLeft/ArrowRight keyboard scrubbing.
class AppStatusStrip extends StatefulWidget {
  const AppStatusStrip({
    super.key,
    required this.buckets,
    this.title,
    this.subtitle,
    this.overallUptimePercent,
    this.selectedBucketId,
    this.onSelectBucket,
    this.barHeight = 28,
    this.startLabel,
    this.endLabel,
    this.semanticsIdentifier,
    this.loading = false,
    this.error,
    this.onRetry,
    this.emptyTitle,
    this.emptyBody,
  });

  final List<ZylvaniStatusBucket> buckets;
  final String? title;
  final String? subtitle;
  final double? overallUptimePercent;
  final String? selectedBucketId;
  final ValueChanged<ZylvaniStatusBucket>? onSelectBucket;
  final double barHeight;
  final String? startLabel;
  final String? endLabel;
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
  State<AppStatusStrip> createState() => _AppStatusStripState();
}

class _AppStatusStripState extends State<AppStatusStrip> {
  final FocusNode _focusNode = FocusNode(debugLabel: 'AppStatusStrip');
  int? _hoveredIndex;
  int? _focusedIndex;
  Offset? _hoverGlobal;
  final GlobalKey _overlayAnchorKey = GlobalKey();
  final GlobalKey _canvasKey = GlobalKey();
  bool _hasFocus = false;

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  int? get _selectedIndex {
    if (widget.selectedBucketId == null) return null;
    final idx = widget.buckets.indexWhere(
      (b) => b.id == widget.selectedBucketId,
    );
    return idx >= 0 ? idx : null;
  }

  int? get _activeIndex => _hoveredIndex ?? _focusedIndex ?? _selectedIndex;

  double get _computedOverallUptime {
    if (widget.overallUptimePercent != null) {
      return widget.overallUptimePercent!.clamp(0.0, 100.0);
    }
    if (widget.buckets.isEmpty) return 100.0;
    double sum = 0;
    int count = 0;
    for (final b in widget.buckets) {
      if (b.uptimePercent != null) {
        sum += b.uptimePercent!.clamp(0.0, 100.0);
        count++;
      } else if (b.status != ZylvaniStatusLevel.unknown) {
        sum += switch (b.status) {
          ZylvaniStatusLevel.operational => 100.0,
          ZylvaniStatusLevel.maintenance => 100.0,
          ZylvaniStatusLevel.degraded => 98.5,
          ZylvaniStatusLevel.outage => 0.0,
          ZylvaniStatusLevel.unknown => 0.0,
        };
        count++;
      }
    }
    if (count == 0) return 100.0;
    return (sum / count).clamp(0.0, 100.0);
  }

  int _indexForDx(double dx, double width) {
    if (widget.buckets.isEmpty || width <= 0) return 0;
    final raw = (dx / width * widget.buckets.length).floor();
    return raw.clamp(0, widget.buckets.length - 1);
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (widget.buckets.isEmpty) return KeyEventResult.ignored;

    final current = _focusedIndex ?? _selectedIndex ?? 0;
    if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      final next = math.min(widget.buckets.length - 1, current + 1);
      setState(() => _focusedIndex = next);
      widget.onSelectBucket?.call(widget.buckets[next]);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      final next = math.max(0, current - 1);
      setState(() => _focusedIndex = next);
      widget.onSelectBucket?.call(widget.buckets[next]);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.home) {
      setState(() => _focusedIndex = 0);
      widget.onSelectBucket?.call(widget.buckets[0]);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.end) {
      final last = widget.buckets.length - 1;
      setState(() => _focusedIndex = last);
      widget.onSelectBucket?.call(widget.buckets[last]);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.space) {
      final idx = _focusedIndex ?? _selectedIndex;
      if (idx != null && idx >= 0 && idx < widget.buckets.length) {
        widget.onSelectBucket?.call(widget.buckets[idx]);
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  (String label, Color fg, Color bg) _statusMeta(
    ZylvaniStatusLevel level,
    ZylvaniSemanticColors colors,
  ) {
    return switch (level) {
      ZylvaniStatusLevel.operational => (
        'Operational',
        colors.success,
        colors.successBg,
      ),
      ZylvaniStatusLevel.degraded => ('Degraded', colors.warn, colors.warnBg),
      ZylvaniStatusLevel.outage => ('Outage', colors.error, colors.errorBg),
      ZylvaniStatusLevel.maintenance => (
        'Maintenance',
        colors.info,
        colors.infoBg,
      ),
      ZylvaniStatusLevel.unknown => (
        'No data',
        colors.textMuted,
        colors.raised,
      ),
    };
  }

  String _formatDate(DateTime dt) {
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
    final m = months[(dt.month - 1).clamp(0, 11)];
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$m ${dt.day}, ${dt.year} · $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final placeholder = AppChartStateView.maybe(
      loading: widget.loading,
      error: widget.error,
      empty: widget.buckets.isEmpty,
      height: widget.barHeight,
      emptyTitle: widget.emptyTitle ?? 'No status history',
      emptyBody: widget.emptyBody ?? 'No buckets in this window.',
      onRetry: widget.onRetry,
      semanticsIdentifier: widget.semanticsIdentifier,
    );
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final overall = _computedOverallUptime;
    final overallLabel = '${overall.toStringAsFixed(2)}%';
    final activeIdx = _activeIndex;
    final activeBucket =
        (activeIdx != null &&
            activeIdx >= 0 &&
            activeIdx < widget.buckets.length)
        ? widget.buckets[activeIdx]
        : null;

    final overallColor = overall >= 99.9
        ? colors.success
        : overall >= 99.0
        ? colors.warn
        : colors.error;
    final overallBg = overall >= 99.9
        ? colors.successBg
        : overall >= 99.0
        ? colors.warnBg
        : colors.errorBg;

    final startText =
        widget.startLabel ??
        (widget.buckets.isNotEmpty
            ? '${widget.buckets.length} buckets'
            : 'No buckets');
    final endText = widget.endLabel ?? 'Now';

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-status-strip',
      label: widget.title != null
          ? '${widget.title}, $overallLabel uptime'
          : 'Status strip, $overallLabel uptime',
      child: Focus(
        focusNode: _focusNode,
        onFocusChange: (focused) {
          setState(() {
            _hasFocus = focused;
            if (focused && _focusedIndex == null && widget.buckets.isNotEmpty) {
              _focusedIndex = _selectedIndex ?? widget.buckets.length - 1;
            } else if (!focused) {
              _focusedIndex = null;
            }
          });
        },
        onKeyEvent: _handleKey,
        child: ChartHoverOverlay(
          anchor: _statusAnchor(activeIdx),
          tooltip: activeBucket == null
              ? null
              : ChartTooltipBubble(
                  child: _BucketDetailBanner(
                    bucket: activeBucket,
                    statusMeta: _statusMeta(activeBucket.status, colors),
                    formattedDate:
                        activeBucket.label ??
                        _formatDate(activeBucket.timestamp),
                  ),
                ),
          child: Container(
            key: _overlayAnchorKey,
            padding: const EdgeInsets.all(ZylvaniPrimitiveSpace.s4),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.card),
              border: Border.all(
                color: _hasFocus ? colors.focusRing : colors.borderSubtle,
                width: _hasFocus ? 2 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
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
                        horizontal: ZylvaniPrimitiveSpace.s3,
                        vertical: ZylvaniPrimitiveSpace.s1,
                      ),
                      decoration: BoxDecoration(
                        color: overallBg,
                        borderRadius: BorderRadius.circular(
                          ZylvaniPrimitiveRadius.pill,
                        ),
                      ),
                      child: Text(
                        '$overallLabel uptime',
                        style: type.monoSm.copyWith(
                          color: overallColor,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: ZylvaniPrimitiveSpace.s3),
                placeholder ??
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final width = constraints.maxWidth;
                        return MouseRegion(
                          cursor: widget.buckets.isNotEmpty
                              ? SystemMouseCursors.click
                              : SystemMouseCursors.basic,
                          onHover: (event) {
                            if (widget.buckets.isEmpty) return;
                            final idx = _indexForDx(
                              event.localPosition.dx,
                              width,
                            );
                            if (idx != _hoveredIndex ||
                                event.position != _hoverGlobal) {
                              setState(() {
                                _hoveredIndex = idx;
                                _hoverGlobal = event.position;
                              });
                            }
                          },
                          onExit: (_) {
                            if (_hoveredIndex != null) {
                              setState(() {
                                _hoveredIndex = null;
                                _hoverGlobal = null;
                              });
                            }
                          },
                          child: GestureDetector(
                            key: const ValueKey('status-strip-canvas'),
                            onTapUp: (details) {
                              if (widget.buckets.isEmpty) return;
                              _focusNode.requestFocus();
                              final idx = _indexForDx(
                                details.localPosition.dx,
                                width,
                              );
                              setState(() => _focusedIndex = idx);
                              widget.onSelectBucket?.call(widget.buckets[idx]);
                            },
                            child: SizedBox(
                              key: _canvasKey,
                              height: widget.barHeight,
                              width: double.infinity,
                              child: RepaintBoundary(
                                child: CustomPaint(
                                  painter: _StatusStripPainter(
                                    buckets: widget.buckets,
                                    activeIndex: activeIdx,
                                    operationalColor: colors.success,
                                    degradedColor: colors.warn,
                                    outageColor: colors.error,
                                    maintenanceColor: colors.info,
                                    unknownColor: colors.borderStrong,
                                    highlightColor: colors.text,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                const SizedBox(height: ZylvaniPrimitiveSpace.s2),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        startText,
                        overflow: TextOverflow.ellipsis,
                        style: type.caption.copyWith(color: colors.textSubtle),
                      ),
                    ),
                    const SizedBox(width: ZylvaniPrimitiveSpace.s2),
                    Flexible(
                      child: Text(
                        endText,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: type.caption.copyWith(color: colors.textSubtle),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Offset? _statusAnchor(int? activeIdx) {
    if (activeIdx == null || widget.buckets.isEmpty) return null;
    final anchorBox = _overlayAnchorKey.currentContext?.findRenderObject();
    if (anchorBox is! RenderBox || !anchorBox.hasSize) return null;
    if (_hoveredIndex != null && _hoverGlobal != null) {
      return anchorBox.globalToLocal(_hoverGlobal!);
    }
    final canvas = _canvasKey.currentContext?.findRenderObject();
    if (canvas is! RenderBox || !canvas.hasSize) return null;
    final slot = canvas.size.width / widget.buckets.length;
    final global = canvas.localToGlobal(Offset(slot * activeIdx + slot / 2, 0));
    return anchorBox.globalToLocal(global);
  }
}

class _BucketDetailBanner extends StatelessWidget {
  const _BucketDetailBanner({
    required this.bucket,
    required this.statusMeta,
    required this.formattedDate,
  });

  final ZylvaniStatusBucket bucket;
  final (String, Color, Color) statusMeta;
  final String formattedDate;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final (label, fg, bg) = statusMeta;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: ZylvaniPrimitiveSpace.s3,
        vertical: ZylvaniPrimitiveSpace.s2,
      ),
      decoration: BoxDecoration(
        color: colors.raised,
        borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.md),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Wrap(
        spacing: ZylvaniPrimitiveSpace.s3,
        runSpacing: ZylvaniPrimitiveSpace.s1,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: ZylvaniPrimitiveSpace.s2,
              vertical: 2,
            ),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.pill),
            ),
            child: Text(label, style: type.labelSm.copyWith(color: fg)),
          ),
          Text(
            formattedDate,
            style: type.monoSm.copyWith(
              color: colors.text,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (bucket.uptimePercent != null)
            Text(
              '${bucket.uptimePercent!.toStringAsFixed(2)}%',
              style: type.monoSm.copyWith(
                color: colors.textMuted,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          if (bucket.incidentCount > 0)
            Text(
              '${bucket.incidentCount} ${bucket.incidentCount == 1 ? 'incident' : 'incidents'}',
              style: type.caption.copyWith(color: fg),
            ),
          if (bucket.note != null && bucket.note!.isNotEmpty)
            Text(
              bucket.note!,
              style: type.caption.copyWith(color: colors.textMuted),
            ),
        ],
      ),
    );
  }
}

class _StatusStripPainter extends CustomPainter {
  _StatusStripPainter({
    required this.buckets,
    required this.activeIndex,
    required this.operationalColor,
    required this.degradedColor,
    required this.outageColor,
    required this.maintenanceColor,
    required this.unknownColor,
    required this.highlightColor,
  });

  final List<ZylvaniStatusBucket> buckets;
  final int? activeIndex;
  final Color operationalColor;
  final Color degradedColor;
  final Color outageColor;
  final Color maintenanceColor;
  final Color unknownColor;
  final Color highlightColor;

  Color _colorFor(ZylvaniStatusLevel level) => switch (level) {
    ZylvaniStatusLevel.operational => operationalColor,
    ZylvaniStatusLevel.degraded => degradedColor,
    ZylvaniStatusLevel.outage => outageColor,
    ZylvaniStatusLevel.maintenance => maintenanceColor,
    ZylvaniStatusLevel.unknown => unknownColor,
  };

  @override
  void paint(Canvas canvas, Size size) {
    if (buckets.isEmpty || size.width <= 0 || size.height <= 0) return;

    final count = buckets.length;
    final slot = size.width / count;
    final gap = count > 60 ? 1.5 : 2.5;
    final barWidth = math.max(1.5, slot - gap);
    final radius = Radius.circular(math.min(3.0, barWidth / 2));

    for (var i = 0; i < count; i++) {
      final bucket = buckets[i];
      final isActive = i == activeIndex;
      final x = i * slot + (slot - barWidth) / 2;
      final verticalInset = isActive ? 0.0 : 3.0;
      final rect = Rect.fromLTWH(
        x,
        verticalInset,
        barWidth,
        math.max(4.0, size.height - verticalInset * 2),
      );
      final rrect = RRect.fromRectAndRadius(rect, radius);
      final baseColor = _colorFor(bucket.status);
      final paint = Paint()
        ..color = activeIndex != null && !isActive
            ? baseColor.withValues(alpha: 0.72)
            : baseColor;
      canvas.drawRRect(rrect, paint);

      if (isActive) {
        canvas.drawRRect(
          rrect,
          Paint()
            ..color = highlightColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _StatusStripPainter oldDelegate) {
    return oldDelegate.buckets != buckets ||
        oldDelegate.activeIndex != activeIndex ||
        oldDelegate.operationalColor != operationalColor ||
        oldDelegate.degradedColor != degradedColor ||
        oldDelegate.outageColor != outageColor ||
        oldDelegate.maintenanceColor != maintenanceColor ||
        oldDelegate.unknownColor != unknownColor ||
        oldDelegate.highlightColor != highlightColor;
  }
}
