import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../dataviz/app_chart_state.dart';

/// Layout orientation for [AppFunnelChart].
enum ZylvaniFunnelOrientation { horizontal, vertical }

/// One conversion step in [AppFunnelChart].
@immutable
class ZylvaniFunnelStep {
  const ZylvaniFunnelStep({
    required this.id,
    required this.label,
    required this.count,
    this.medianDuration,
    this.subtitle,
  });

  final String id;
  final String label;
  final int count;
  final Duration? medianDuration;
  final String? subtitle;
}

/// Multi-step conversion funnel with proportional Warm Obsidian bars inside
/// [RepaintBoundary], step-to-step conversion %, drop-off % badges, overall
/// conversion header, hover highlight, and [onSelectStep] callback.
class AppFunnelChart extends StatefulWidget {
  const AppFunnelChart({
    super.key,
    required this.steps,
    this.title,
    this.subtitle,
    this.orientation = ZylvaniFunnelOrientation.horizontal,
    this.selectedStepId,
    this.onSelectStep,
    this.semanticsIdentifier,
    this.loading = false,
    this.error,
    this.onRetry,
    this.emptyTitle,
    this.emptyBody,
  });

  final List<ZylvaniFunnelStep> steps;
  final String? title;
  final String? subtitle;
  final ZylvaniFunnelOrientation orientation;
  final String? selectedStepId;
  final ValueChanged<ZylvaniFunnelStep>? onSelectStep;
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
  State<AppFunnelChart> createState() => _AppFunnelChartState();
}

class _AppFunnelChartState extends State<AppFunnelChart> {
  String? _hoveredStepId;

  double get _overallConversion {
    if (widget.steps.length < 2) return 100.0;
    final first = widget.steps.first.count;
    if (first <= 0) return 0.0;
    return ((widget.steps.last.count / first) * 100).clamp(0.0, 100.0);
  }

  String _formatCount(int n) {
    final s = n.toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      final rev = s.length - i;
      if (i > 0 && rev % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return buf.toString();
  }

  String _formatDuration(Duration d) {
    if (d.inHours >= 1) {
      return '${d.inHours}h ${d.inMinutes.remainder(60)}m';
    }
    if (d.inMinutes >= 1) {
      return '${d.inMinutes}m ${d.inSeconds.remainder(60)}s';
    }
    return '${d.inSeconds}s';
  }

  @override
  Widget build(BuildContext context) {
    final placeholder = AppChartStateView.maybe(
      loading: widget.loading,
      error: widget.error,
      empty: widget.steps.isEmpty,
      height: 220,
      emptyTitle: widget.emptyTitle ?? 'No steps',
      emptyBody: widget.emptyBody ?? 'Add funnel steps to see conversion.',
      onRetry: widget.onRetry,
      semanticsIdentifier: widget.semanticsIdentifier,
    );
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    // One reserved step keeps an empty funnel the same height as a
    // single-step ready funnel. Extra steps grow the ready chart.
    final layoutSteps = widget.steps.isEmpty
        ? const [ZylvaniFunnelStep(id: 'reserve', label: 'Step', count: 1)]
        : widget.steps;
    final maxCount = math.max(
      1,
      layoutSteps.map((s) => s.count).reduce(math.max),
    );
    final overallLabel = '${_overallConversion.toStringAsFixed(1)}%';

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-funnel-chart',
      label: widget.title != null
          ? '${widget.title}, overall conversion $overallLabel'
          : 'Funnel chart, overall conversion $overallLabel',
      child: Container(
        padding: const EdgeInsets.all(ZylvaniPrimitiveSpace.s4),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.card),
          border: Border.all(color: colors.borderSubtle),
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
                        style: type.caption.copyWith(color: colors.textMuted),
                      ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: ZylvaniPrimitiveSpace.s3,
                    vertical: ZylvaniPrimitiveSpace.s1,
                  ),
                  decoration: BoxDecoration(
                    color: colors.raised,
                    borderRadius: BorderRadius.circular(
                      ZylvaniPrimitiveRadius.pill,
                    ),
                    border: Border.all(color: colors.borderSubtle),
                  ),
                  child: Text(
                    'Overall $overallLabel',
                    style: type.monoSm.copyWith(
                      color: colors.text,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: ZylvaniPrimitiveSpace.s4),
            if (placeholder != null)
              AppChartStateView.holdSize(
                ready: widget.orientation == ZylvaniFunnelOrientation.horizontal
                    ? _buildHorizontal(colors, type, maxCount, layoutSteps)
                    : _buildVertical(colors, type, maxCount, layoutSteps),
                placeholder: placeholder,
              )
            else if (widget.orientation == ZylvaniFunnelOrientation.horizontal)
              _buildHorizontal(colors, type, maxCount, layoutSteps)
            else
              _buildVertical(colors, type, maxCount, layoutSteps),
          ],
        ),
      ),
    );
  }

  Widget _buildHorizontal(
    ZylvaniSemanticColors colors,
    ZylvaniTypography type,
    int maxCount,
    List<ZylvaniFunnelStep> steps,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          if (i > 0) const SizedBox(height: ZylvaniPrimitiveSpace.s3),
          _buildHorizontalRow(i, colors, type, maxCount, steps),
        ],
      ],
    );
  }

  Widget _buildHorizontalRow(
    int index,
    ZylvaniSemanticColors colors,
    ZylvaniTypography type,
    int maxCount,
    List<ZylvaniFunnelStep> steps,
  ) {
    final step = steps[index];
    final ratio = (step.count / maxCount).clamp(0.0, 1.0);
    final prev = index > 0 ? steps[index - 1] : null;
    final stepConversion = prev != null && prev.count > 0
        ? ((step.count / prev.count) * 100).clamp(0.0, 100.0)
        : 100.0;
    final dropOff = (100.0 - stepConversion).clamp(0.0, 100.0);
    final isSelected = widget.selectedStepId == step.id;
    final isHovered = _hoveredStepId == step.id;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hoveredStepId = step.id),
      onExit: (_) {
        if (_hoveredStepId == step.id) {
          setState(() => _hoveredStepId = null);
        }
      },
      child: GestureDetector(
        key: ValueKey('funnel-step-${step.id}'),
        onTap: () => widget.onSelectStep?.call(step),
        child: Container(
          padding: const EdgeInsets.all(ZylvaniPrimitiveSpace.s3),
          decoration: BoxDecoration(
            color: isHovered || isSelected ? colors.raised : colors.surface,
            borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.md),
            border: Border.all(
              color: isSelected
                  ? colors.accent
                  : isHovered
                  ? colors.borderStrong
                  : colors.borderSubtle,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                spacing: ZylvaniPrimitiveSpace.s2,
                runSpacing: ZylvaniPrimitiveSpace.s1,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Wrap(
                    spacing: ZylvaniPrimitiveSpace.s2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '${index + 1}. ${step.label}',
                        style: type.label.copyWith(color: colors.text),
                      ),
                      if (step.subtitle != null)
                        Text(
                          step.subtitle!,
                          style: type.caption.copyWith(
                            color: colors.textSubtle,
                          ),
                        ),
                    ],
                  ),
                  Wrap(
                    spacing: ZylvaniPrimitiveSpace.s2,
                    runSpacing: ZylvaniPrimitiveSpace.s1,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        _formatCount(step.count),
                        style: type.monoSm.copyWith(
                          color: colors.text,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      if (index > 0) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: colors.successBg,
                            borderRadius: BorderRadius.circular(
                              ZylvaniPrimitiveRadius.pill,
                            ),
                          ),
                          child: Text(
                            '${stepConversion.toStringAsFixed(1)}%',
                            style: type.monoSm.copyWith(
                              color: colors.success,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: colors.errorBg,
                            borderRadius: BorderRadius.circular(
                              ZylvaniPrimitiveRadius.pill,
                            ),
                          ),
                          child: Text(
                            '-${dropOff.toStringAsFixed(1)}%',
                            style: type.monoSm.copyWith(
                              color: colors.error,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ],
                      if (step.medianDuration != null)
                        Text(
                          _formatDuration(step.medianDuration!),
                          style: type.caption.copyWith(color: colors.textMuted),
                        ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: ZylvaniPrimitiveSpace.s2),
              SizedBox(
                height: 14,
                width: double.infinity,
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _FunnelBarPainter(
                      fraction: ratio,
                      fillColor: isHovered || isSelected
                          ? colors.accentHover
                          : colors.accent,
                      trackColor: colors.raised,
                      vertical: false,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVertical(
    ZylvaniSemanticColors colors,
    ZylvaniTypography type,
    int maxCount,
    List<ZylvaniFunnelStep> steps,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          if (i > 0) const SizedBox(width: ZylvaniPrimitiveSpace.s2),
          Expanded(
            child: _buildVerticalColumn(i, colors, type, maxCount, steps),
          ),
        ],
      ],
    );
  }

  Widget _buildVerticalColumn(
    int index,
    ZylvaniSemanticColors colors,
    ZylvaniTypography type,
    int maxCount,
    List<ZylvaniFunnelStep> steps,
  ) {
    final step = steps[index];
    final ratio = (step.count / maxCount).clamp(0.0, 1.0);
    final prev = index > 0 ? steps[index - 1] : null;
    final stepConversion = prev != null && prev.count > 0
        ? ((step.count / prev.count) * 100).clamp(0.0, 100.0)
        : 100.0;
    final isSelected = widget.selectedStepId == step.id;
    final isHovered = _hoveredStepId == step.id;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hoveredStepId = step.id),
      onExit: (_) {
        if (_hoveredStepId == step.id) {
          setState(() => _hoveredStepId = null);
        }
      },
      child: GestureDetector(
        key: ValueKey('funnel-step-${step.id}'),
        onTap: () => widget.onSelectStep?.call(step),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _formatCount(step.count),
              textAlign: TextAlign.center,
              style: type.monoSm.copyWith(
                color: colors.text,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 4),
            SizedBox(
              height: 120,
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _FunnelBarPainter(
                    fraction: ratio,
                    fillColor: isHovered || isSelected
                        ? colors.accentHover
                        : colors.accent,
                    trackColor: colors.raised,
                    vertical: true,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              step.label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: type.captionStrong.copyWith(color: colors.text),
            ),
            if (index > 0)
              Text(
                '${stepConversion.toStringAsFixed(1)}%',
                textAlign: TextAlign.center,
                style: type.monoSm.copyWith(
                  color: colors.success,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FunnelBarPainter extends CustomPainter {
  _FunnelBarPainter({
    required this.fraction,
    required this.fillColor,
    required this.trackColor,
    required this.vertical,
  });

  final double fraction;
  final Color fillColor;
  final Color trackColor;
  final bool vertical;

  @override
  void paint(Canvas canvas, Size size) {
    const radius = Radius.circular(ZylvaniPrimitiveRadius.sm);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, radius),
      Paint()..color = trackColor,
    );
    if (fraction <= 0) return;

    final Rect fillRect = vertical
        ? Rect.fromLTWH(
            0,
            size.height * (1 - fraction),
            size.width,
            math.max(4.0, size.height * fraction),
          )
        : Rect.fromLTWH(
            0,
            0,
            math.max(4.0, size.width * fraction),
            size.height,
          );
    canvas.drawRRect(
      RRect.fromRectAndRadius(fillRect, radius),
      Paint()..color = fillColor,
    );
  }

  @override
  bool shouldRepaint(covariant _FunnelBarPainter oldDelegate) {
    return oldDelegate.fraction != fraction ||
        oldDelegate.fillColor != fillColor ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.vertical != vertical;
  }
}
