import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../buttons/zylvani_interactive_surface.dart';
import 'lttb_downsample.dart';
import '../dataviz/app_chart_state.dart';

/// Sort order for [AppPatternList].
enum ZylvaniPatternSort { countDesc, trendDesc, severityDesc }

/// Clustered log/event pattern item rendered by [AppPatternList].
@immutable
class ZylvaniLogPattern {
  const ZylvaniLogPattern({
    required this.id,
    required this.template,
    required this.count,
    required this.percentage,
    required this.severity,
    required this.sparkline,
    required this.sampleMessage,
    this.service,
  });

  final String id;
  final String template;
  final int count;
  final double percentage;
  final ZylvaniTelemetryTone severity;
  final List<double> sparkline;
  final String sampleMessage;
  final String? service;

  /// Trend delta between the second half and first half of [sparkline].
  double get trendDelta {
    if (sparkline.length < 2) return 0;
    final mid = sparkline.length ~/ 2;
    final first = sparkline.sublist(0, mid).fold<double>(0, (a, b) => a + b);
    final second = sparkline.sublist(mid).fold<double>(0, (a, b) => a + b);
    return second - first;
  }
}

/// Clustered log/event pattern list highlighting variable tokens
/// (`<*>`, `<uuid>`, `<num>`, etc.), rendering per-pattern mini sparklines,
/// sortable by count/trend/severity, with expandable sample messages and
/// quick include/exclude filter actions.
class AppPatternList extends StatefulWidget {
  const AppPatternList({
    super.key,
    required this.patterns,
    this.initialSort = ZylvaniPatternSort.countDesc,
    this.onInclude,
    this.onExclude,
    this.title,
    this.semanticsIdentifier,
    this.loading = false,
    this.error,
    this.onRetry,
    this.emptyTitle,
    this.emptyBody,
  });

  final List<ZylvaniLogPattern> patterns;
  final ZylvaniPatternSort initialSort;
  final ValueChanged<ZylvaniLogPattern>? onInclude;
  final ValueChanged<ZylvaniLogPattern>? onExclude;
  final String? title;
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
  State<AppPatternList> createState() => _AppPatternListState();
}

class _AppPatternListState extends State<AppPatternList> {
  late ZylvaniPatternSort _sort;
  final Set<String> _expandedIds = <String>{};

  static final RegExp _tokenRegex = RegExp(r'<[^>]+>');

  @override
  void initState() {
    super.initState();
    _sort = widget.initialSort;
  }

  int _severityRank(ZylvaniTelemetryTone t) => switch (t) {
    ZylvaniTelemetryTone.danger => 5,
    ZylvaniTelemetryTone.warning => 4,
    ZylvaniTelemetryTone.accent => 3,
    ZylvaniTelemetryTone.info => 2,
    ZylvaniTelemetryTone.success => 1,
    ZylvaniTelemetryTone.neutral => 0,
  };

  List<ZylvaniLogPattern> get _sortedPatterns {
    final list = List<ZylvaniLogPattern>.of(widget.patterns);
    list.sort((a, b) {
      return switch (_sort) {
        ZylvaniPatternSort.countDesc => b.count.compareTo(a.count),
        ZylvaniPatternSort.trendDesc => b.trendDelta.compareTo(a.trendDelta),
        ZylvaniPatternSort.severityDesc => _severityRank(
          b.severity,
        ).compareTo(_severityRank(a.severity)),
      };
    });
    return list;
  }

  Color _toneColor(ZylvaniTelemetryTone tone, ZylvaniSemanticColors colors) =>
      switch (tone) {
        ZylvaniTelemetryTone.danger => colors.error,
        ZylvaniTelemetryTone.warning => colors.warn,
        ZylvaniTelemetryTone.success => colors.success,
        ZylvaniTelemetryTone.info => colors.info,
        ZylvaniTelemetryTone.accent => colors.accent,
        ZylvaniTelemetryTone.neutral => colors.textMuted,
      };

  TextSpan _buildTemplateSpan(
    String template,
    ZylvaniSemanticColors colors,
    ZylvaniTypography type,
  ) {
    final baseStyle = type.monoSm.copyWith(color: colors.text);
    final spans = <InlineSpan>[];
    var lastEnd = 0;
    for (final match in _tokenRegex.allMatches(template)) {
      if (match.start > lastEnd) {
        spans.add(
          TextSpan(
            text: template.substring(lastEnd, match.start),
            style: baseStyle,
          ),
        );
      }
      final token = match.group(0)!;
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 2),
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
              color: colors.accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.xs),
              border: Border.all(color: colors.accent.withValues(alpha: 0.4)),
            ),
            child: Text(
              token,
              style: type.monoSm.copyWith(
                color: colors.accent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      );
      lastEnd = match.end;
    }
    if (lastEnd < template.length) {
      spans.add(TextSpan(text: template.substring(lastEnd), style: baseStyle));
    }
    return TextSpan(children: spans);
  }

  @override
  Widget build(BuildContext context) {
    final placeholder = AppChartStateView.maybe(
      loading: widget.loading,
      error: widget.error,
      empty: widget.patterns.isEmpty,
      height: 180,
      emptyTitle: widget.emptyTitle ?? 'No patterns',
      emptyBody: widget.emptyBody ?? 'No clustered patterns in this window.',
      onRetry: widget.onRetry,
      semanticsIdentifier: widget.semanticsIdentifier,
    );
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final sorted = _sortedPatterns;

    return ZylvaniTestSemantics(
      identifier:
          widget.semanticsIdentifier ?? 'zylvani.telemetry.pattern_list',
      label: widget.title ?? 'Log patterns',
      child: Container(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.md),
          border: Border.all(color: colors.borderSubtle),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    widget.title ?? 'Log Patterns (${sorted.length})',
                    style: type.label.copyWith(color: colors.text),
                  ),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _SortPill(
                        label: 'Count',
                        active: _sort == ZylvaniPatternSort.countDesc,
                        onTap: () => setState(
                          () => _sort = ZylvaniPatternSort.countDesc,
                        ),
                      ),
                      _SortPill(
                        label: 'Trend',
                        active: _sort == ZylvaniPatternSort.trendDesc,
                        onTap: () => setState(
                          () => _sort = ZylvaniPatternSort.trendDesc,
                        ),
                      ),
                      _SortPill(
                        label: 'Severity',
                        active: _sort == ZylvaniPatternSort.severityDesc,
                        onTap: () => setState(
                          () => _sort = ZylvaniPatternSort.severityDesc,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Divider(height: 1, thickness: 1, color: colors.borderSubtle),
            if (placeholder != null)
              sorted.isEmpty
                  ? AppChartStateView.holdSize(
                      ready: _buildRow(
                        const ZylvaniLogPattern(
                          id: 'reserve',
                          template: 'pattern',
                          count: 0,
                          percentage: 0,
                          severity: ZylvaniTelemetryTone.neutral,
                          sparkline: [0, 0],
                          sampleMessage: '',
                        ),
                        colors,
                        type,
                      ),
                      placeholder: placeholder,
                    )
                  : AppChartStateView.holdSize(
                      ready: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0; i < sorted.length; i++) ...[
                            if (i > 0)
                              Divider(
                                height: 1,
                                thickness: 1,
                                color: colors.borderSubtle,
                              ),
                            _buildRow(sorted[i], colors, type),
                          ],
                        ],
                      ),
                      placeholder: placeholder,
                    )
            else if (sorted.isEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'No clustered patterns in this window.',
                  style: type.body.copyWith(color: colors.textSubtle),
                ),
              )
            else
              for (var i = 0; i < sorted.length; i++) ...[
                if (i > 0)
                  Divider(height: 1, thickness: 1, color: colors.borderSubtle),
                _buildRow(sorted[i], colors, type),
              ],
          ],
        ),
      ),
    );
  }

  Widget _buildRow(
    ZylvaniLogPattern pattern,
    ZylvaniSemanticColors colors,
    ZylvaniTypography type,
  ) {
    final isExpanded = _expandedIds.contains(pattern.id);
    final sevColor = _toneColor(pattern.severity, colors);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          ZylvaniInteractiveSurface(
            onTap: () => setState(() {
              if (isExpanded) {
                _expandedIds.remove(pattern.id);
              } else {
                _expandedIds.add(pattern.id);
              }
            }),
            borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.sm),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Wrap(
                spacing: 10,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 5, right: 8),
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: sevColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        Flexible(
                          child: Text.rich(
                            _buildTemplateSpan(pattern.template, colors, type),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Wrap(
                    spacing: 10,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      SizedBox(
                        width: 68,
                        height: 22,
                        child: RepaintBoundary(
                          child: CustomPaint(
                            painter: _PatternSparklinePainter(
                              values: pattern.sparkline,
                              color: sevColor,
                            ),
                          ),
                        ),
                      ),
                      Text(
                        '${pattern.count} (${pattern.percentage.toStringAsFixed(1)}%)',
                        style: type.monoSm.copyWith(color: colors.text),
                      ),
                      if (widget.onInclude != null)
                        _ActionChip(
                          label: 'Filter in',
                          color: colors.accent,
                          onTap: () => widget.onInclude!(pattern),
                        ),
                      if (widget.onExclude != null)
                        _ActionChip(
                          label: 'Exclude',
                          color: colors.error,
                          onTap: () => widget.onExclude!(pattern),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (isExpanded) const SizedBox(height: 8),
          if (isExpanded)
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: colors.raised,
                borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.sm),
                border: Border.all(color: colors.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    pattern.service != null
                        ? 'Sample · ${pattern.service}'
                        : 'Sample message',
                    style: type.caption.copyWith(color: colors.textSubtle),
                  ),
                  const SizedBox(height: 4),
                  SelectableText(
                    pattern.sampleMessage,
                    style: type.monoSm.copyWith(color: colors.textMuted),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _SortPill extends StatelessWidget {
  const _SortPill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;

    return ZylvaniInteractiveSurface(
      onTap: onTap,
      borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.pill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: active ? colors.accent.withValues(alpha: 0.16) : colors.raised,
          borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.pill),
          border: Border.all(
            color: active ? colors.accent : colors.borderSubtle,
          ),
        ),
        child: Text(
          label,
          style: type.caption.copyWith(
            color: active ? colors.accent : colors.textMuted,
            fontWeight: active ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final type = theme.typography;
    return ZylvaniInteractiveSurface(
      onTap: onTap,
      borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.xs),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.xs),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Text(
          label,
          style: type.caption.copyWith(
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _PatternSparklinePainter extends CustomPainter {
  _PatternSparklinePainter({required this.values, required this.color});

  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final minV = values.reduce(math.min);
    final maxV = values.reduce(math.max);
    final span = math.max(1e-6, maxV - minV);
    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = (i / (values.length - 1)) * size.width;
      final norm = (values[i] - minV) / span;
      final y = size.height - 2 - norm * (size.height - 4);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _PatternSparklinePainter oldDelegate) {
    return !identical(oldDelegate.values, values) || oldDelegate.color != color;
  }
}
