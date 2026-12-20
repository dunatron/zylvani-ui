import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../dataviz/chart_hover_overlay.dart';
import '../dataviz/app_chart_state.dart';

/// One cohort row in [AppRetentionGrid].
@immutable
class ZylvaniRetentionCohort {
  const ZylvaniRetentionCohort({
    required this.label,
    required this.cohortSize,
    required this.percentages,
  });

  final String label;
  final int cohortSize;

  /// Retention percentages (0..100) per period; null for future periods.
  final List<double?> percentages;
}

/// Selection payload emitted by [AppRetentionGrid.onSelectCell].
@immutable
class ZylvaniRetentionCellSelection {
  const ZylvaniRetentionCellSelection({
    required this.cohortIndex,
    required this.periodIndex,
    required this.cohort,
    required this.percentage,
    required this.retainedCount,
  });

  final int cohortIndex;
  final int periodIndex;
  final ZylvaniRetentionCohort cohort;
  final double percentage;
  final int retainedCount;
}

/// Cohort retention matrix with a sequential intensity ramp derived strictly
/// from Warm Obsidian semantic tokens, tabular numerals, optional average
/// summary row, hover crosshair highlighting, and exact retained count readout.
class AppRetentionGrid extends StatefulWidget {
  const AppRetentionGrid({
    super.key,
    required this.cohorts,
    this.periodLabels,
    this.title,
    this.subtitle,
    this.showAverageRow = true,
    this.onSelectCell,
    this.semanticsIdentifier,
    this.loading = false,
    this.error,
    this.onRetry,
    this.emptyTitle,
    this.emptyBody,
  });

  final List<ZylvaniRetentionCohort> cohorts;
  final List<String>? periodLabels;
  final String? title;
  final String? subtitle;
  final bool showAverageRow;
  final ValueChanged<ZylvaniRetentionCellSelection>? onSelectCell;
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
  State<AppRetentionGrid> createState() => _AppRetentionGridState();
}

class _AppRetentionGridState extends State<AppRetentionGrid> {
  int? _hoveredRow;
  int? _hoveredCol;
  Offset? _hoverAnchor;
  final GlobalKey _overlayAnchorKey = GlobalKey();

  void _captureAnchor(Offset globalPosition) {
    final box = _overlayAnchorKey.currentContext?.findRenderObject();
    if (box is RenderBox && box.hasSize) {
      _hoverAnchor = box.globalToLocal(globalPosition);
    }
  }

  int get _periodCount {
    if (widget.periodLabels != null && widget.periodLabels!.isNotEmpty) {
      return widget.periodLabels!.length;
    }
    var maxLen = 0;
    for (final c in widget.cohorts) {
      maxLen = math.max(maxLen, c.percentages.length);
    }
    return maxLen;
  }

  List<String> get _resolvedLabels {
    final count = _periodCount;
    if (widget.periodLabels != null && widget.periodLabels!.length >= count) {
      return widget.periodLabels!.take(count).toList();
    }
    return List.generate(count, (i) => 'W$i');
  }

  List<double?> _computeAverages(
    int count, [
    List<ZylvaniRetentionCohort>? cohorts,
  ]) {
    final source = cohorts ?? widget.cohorts;
    final avgs = <double?>[];
    for (var col = 0; col < count; col++) {
      double sum = 0;
      int n = 0;
      for (final c in source) {
        if (col < c.percentages.length && c.percentages[col] != null) {
          sum += c.percentages[col]!.clamp(0.0, 100.0);
          n++;
        }
      }
      avgs.add(n > 0 ? sum / n : null);
    }
    return avgs;
  }

  (Color bg, Color fg) _cellColors(double? pct, ZylvaniSemanticColors colors) {
    if (pct == null) {
      return (colors.raised.withValues(alpha: 0.45), colors.textSubtle);
    }
    final t = (pct / 100.0).clamp(0.0, 1.0);
    final bg = Color.lerp(colors.raised, colors.accent, 0.10 + 0.85 * t)!;
    final fg = t >= 0.58 ? colors.accentInk : colors.text;
    return (bg, fg);
  }

  String _formatInt(int n) {
    final s = n.toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      final rev = s.length - i;
      if (i > 0 && rev % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    final placeholder = AppChartStateView.maybe(
      loading: widget.loading,
      error: widget.error,
      empty: widget.cohorts.isEmpty,
      height: 240,
      emptyTitle: widget.emptyTitle ?? 'No cohorts',
      emptyBody: widget.emptyBody ?? 'Retention appears once cohorts land.',
      onRetry: widget.onRetry,
      semanticsIdentifier: widget.semanticsIdentifier,
    );
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    // One reserved cohort row and the average row keep an empty grid the
    // same height as a single-cohort ready grid. Extra cohorts grow it.
    final layoutCohorts = widget.cohorts.isEmpty
        ? const [
            ZylvaniRetentionCohort(
              label: 'Cohort',
              cohortSize: 0,
              percentages: <double?>[null],
            ),
          ]
        : widget.cohorts;
    final periodCount = widget.cohorts.isEmpty
        ? layoutCohorts.first.percentages.length
        : _periodCount;
    final labels = widget.cohorts.isEmpty
        ? List.generate(periodCount, (i) => 'W$i')
        : _resolvedLabels;
    final averages = widget.showAverageRow
        ? _computeAverages(periodCount, layoutCohorts)
        : const <double?>[];

    ZylvaniRetentionCellSelection? hoveredInfo;
    if (_hoveredRow != null &&
        _hoveredCol != null &&
        _hoveredRow! >= 0 &&
        _hoveredRow! < widget.cohorts.length) {
      final cohort = widget.cohorts[_hoveredRow!];
      if (_hoveredCol! < cohort.percentages.length) {
        final pct = cohort.percentages[_hoveredCol!];
        if (pct != null) {
          hoveredInfo = ZylvaniRetentionCellSelection(
            cohortIndex: _hoveredRow!,
            periodIndex: _hoveredCol!,
            cohort: cohort,
            percentage: pct,
            retainedCount: (cohort.cohortSize * pct / 100.0).round(),
          );
        }
      }
    }

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-retention-grid',
      label: widget.title ?? 'Cohort retention grid',
      child: ChartHoverOverlay(
        anchor: hoveredInfo != null ? _hoverAnchor : null,
        tooltip: hoveredInfo == null
            ? null
            : ChartTooltipBubble(
                title:
                    '${hoveredInfo.cohort.label} · ${labels[hoveredInfo.periodIndex]}',
                rows: [
                  ChartTooltipRow(
                    label: 'Retained',
                    value: '${hoveredInfo.percentage.toStringAsFixed(1)}%',
                  ),
                  ChartTooltipRow(
                    label: 'Users',
                    value:
                        '${_formatInt(hoveredInfo.retainedCount)} of ${_formatInt(hoveredInfo.cohort.cohortSize)}',
                  ),
                ],
              ),
        child: Container(
          key: _overlayAnchorKey,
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
              if (widget.title != null || widget.subtitle != null) ...[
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
                const SizedBox(height: ZylvaniPrimitiveSpace.s3),
              ],
              if (placeholder != null)
                AppChartStateView.holdSize(
                  ready: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            SizedBox(
                              width: 112,
                              child: Text(
                                'Cohort',
                                style: type.labelSm.copyWith(
                                  color: colors.textSubtle,
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 68,
                              child: Text(
                                'Users',
                                textAlign: TextAlign.end,
                                style: type.labelSm.copyWith(
                                  color: colors.textSubtle,
                                ),
                              ),
                            ),
                            const SizedBox(width: ZylvaniPrimitiveSpace.s2),
                            for (var col = 0; col < periodCount; col++)
                              Container(
                                width: 60,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 2,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: _hoveredCol == col
                                      ? colors.hoverOverlay
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(
                                    ZylvaniPrimitiveRadius.xs,
                                  ),
                                ),
                                child: Text(
                                  labels[col],
                                  textAlign: TextAlign.center,
                                  style: type.monoSm.copyWith(
                                    color: _hoveredCol == col
                                        ? colors.text
                                        : colors.textSubtle,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: ZylvaniPrimitiveSpace.s1),
                        for (
                          var row = 0;
                          row < layoutCohorts.length;
                          row++
                        ) ...[
                          _buildCohortRow(
                            rowIndex: row,
                            cohort: layoutCohorts[row],
                            periodCount: periodCount,
                            colors: colors,
                            type: type,
                          ),
                          const SizedBox(height: 3),
                        ],
                        if (widget.showAverageRow && averages.isNotEmpty) ...[
                          const SizedBox(height: ZylvaniPrimitiveSpace.s1),
                          Container(
                            padding: const EdgeInsets.only(top: 6),
                            decoration: BoxDecoration(
                              border: Border(
                                top: BorderSide(color: colors.borderSubtle),
                              ),
                            ),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 112,
                                  child: Text(
                                    'Average',
                                    style: type.captionStrong.copyWith(
                                      color: colors.text,
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  width: 68,
                                  child: Text(
                                    _formatInt(
                                      layoutCohorts.fold<int>(
                                        0,
                                        (sum, c) => sum + c.cohortSize,
                                      ),
                                    ),
                                    textAlign: TextAlign.end,
                                    style: type.monoSm.copyWith(
                                      color: colors.textMuted,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: ZylvaniPrimitiveSpace.s2),
                                for (var col = 0; col < periodCount; col++)
                                  Container(
                                    width: 60,
                                    height: 30,
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 2,
                                    ),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: colors.raised,
                                      borderRadius: BorderRadius.circular(
                                        ZylvaniPrimitiveRadius.xs,
                                      ),
                                      border: Border.all(
                                        color: colors.borderSubtle,
                                      ),
                                    ),
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                        ),
                                        child: Text(
                                          averages[col] != null
                                              ? '${averages[col]!.toStringAsFixed(1)}%'
                                              : '—',
                                          style: type.monoSm.copyWith(
                                            color: colors.text,
                                            fontWeight: FontWeight.w600,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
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
                      ],
                    ),
                  ),
                  placeholder: placeholder,
                )
              else
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          SizedBox(
                            width: 112,
                            child: Text(
                              'Cohort',
                              style: type.labelSm.copyWith(
                                color: colors.textSubtle,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 68,
                            child: Text(
                              'Users',
                              textAlign: TextAlign.end,
                              style: type.labelSm.copyWith(
                                color: colors.textSubtle,
                              ),
                            ),
                          ),
                          const SizedBox(width: ZylvaniPrimitiveSpace.s2),
                          for (var col = 0; col < periodCount; col++)
                            Container(
                              width: 60,
                              margin: const EdgeInsets.symmetric(horizontal: 2),
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              decoration: BoxDecoration(
                                color: _hoveredCol == col
                                    ? colors.hoverOverlay
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(
                                  ZylvaniPrimitiveRadius.xs,
                                ),
                              ),
                              child: Text(
                                labels[col],
                                textAlign: TextAlign.center,
                                style: type.monoSm.copyWith(
                                  color: _hoveredCol == col
                                      ? colors.text
                                      : colors.textSubtle,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: ZylvaniPrimitiveSpace.s1),
                      for (var row = 0; row < layoutCohorts.length; row++) ...[
                        _buildCohortRow(
                          rowIndex: row,
                          cohort: layoutCohorts[row],
                          periodCount: periodCount,
                          colors: colors,
                          type: type,
                        ),
                        const SizedBox(height: 3),
                      ],
                      if (widget.showAverageRow && averages.isNotEmpty) ...[
                        const SizedBox(height: ZylvaniPrimitiveSpace.s1),
                        Container(
                          padding: const EdgeInsets.only(top: 6),
                          decoration: BoxDecoration(
                            border: Border(
                              top: BorderSide(color: colors.borderSubtle),
                            ),
                          ),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 112,
                                child: Text(
                                  'Average',
                                  style: type.captionStrong.copyWith(
                                    color: colors.text,
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 68,
                                child: Text(
                                  _formatInt(
                                    layoutCohorts.fold<int>(
                                      0,
                                      (sum, c) => sum + c.cohortSize,
                                    ),
                                  ),
                                  textAlign: TextAlign.end,
                                  style: type.monoSm.copyWith(
                                    color: colors.textMuted,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: ZylvaniPrimitiveSpace.s2),
                              for (var col = 0; col < periodCount; col++)
                                Container(
                                  width: 60,
                                  height: 30,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 2,
                                  ),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: colors.raised,
                                    borderRadius: BorderRadius.circular(
                                      ZylvaniPrimitiveRadius.xs,
                                    ),
                                    border: Border.all(
                                      color: colors.borderSubtle,
                                    ),
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                      ),
                                      child: Text(
                                        averages[col] != null
                                            ? '${averages[col]!.toStringAsFixed(1)}%'
                                            : '—',
                                        style: type.monoSm.copyWith(
                                          color: colors.text,
                                          fontWeight: FontWeight.w600,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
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
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCohortRow({
    required int rowIndex,
    required ZylvaniRetentionCohort cohort,
    required int periodCount,
    required ZylvaniSemanticColors colors,
    required ZylvaniTypography type,
  }) {
    final isRowHovered = _hoveredRow == rowIndex;
    return Row(
      children: [
        Container(
          width: 112,
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          decoration: BoxDecoration(
            color: isRowHovered ? colors.hoverOverlay : Colors.transparent,
            borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.xs),
          ),
          child: Text(
            cohort.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: type.captionStrong.copyWith(color: colors.text),
          ),
        ),
        SizedBox(
          width: 68,
          child: Text(
            _formatInt(cohort.cohortSize),
            textAlign: TextAlign.end,
            style: type.monoSm.copyWith(
              color: colors.textMuted,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(width: ZylvaniPrimitiveSpace.s2),
        for (var col = 0; col < periodCount; col++)
          _buildCell(
            rowIndex: rowIndex,
            colIndex: col,
            cohort: cohort,
            pct: col < cohort.percentages.length
                ? cohort.percentages[col]
                : null,
            colors: colors,
            type: type,
          ),
      ],
    );
  }

  Widget _buildCell({
    required int rowIndex,
    required int colIndex,
    required ZylvaniRetentionCohort cohort,
    required double? pct,
    required ZylvaniSemanticColors colors,
    required ZylvaniTypography type,
  }) {
    final (bg, fg) = _cellColors(pct, colors);
    final isCrosshair = _hoveredRow == rowIndex || _hoveredCol == colIndex;
    final isExact = _hoveredRow == rowIndex && _hoveredCol == colIndex;

    return MouseRegion(
      cursor: pct != null ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (e) => setState(() {
        _hoveredRow = rowIndex;
        _hoveredCol = colIndex;
        _captureAnchor(e.position);
      }),
      onHover: (e) {
        final box = _overlayAnchorKey.currentContext?.findRenderObject();
        if (box is RenderBox && box.hasSize) {
          final local = box.globalToLocal(e.position);
          if (local != _hoverAnchor) setState(() => _hoverAnchor = local);
        }
      },
      onExit: (_) {
        if (_hoveredRow == rowIndex && _hoveredCol == colIndex) {
          setState(() {
            _hoveredRow = null;
            _hoveredCol = null;
          });
        }
      },
      child: GestureDetector(
        key: ValueKey('retention-cell-$rowIndex-$colIndex'),
        onTap: pct == null
            ? null
            : () {
                widget.onSelectCell?.call(
                  ZylvaniRetentionCellSelection(
                    cohortIndex: rowIndex,
                    periodIndex: colIndex,
                    cohort: cohort,
                    percentage: pct,
                    retainedCount: (cohort.cohortSize * pct / 100.0).round(),
                  ),
                );
              },
        child: Container(
          width: 60,
          height: 30,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.xs),
            border: Border.all(
              color: isExact
                  ? colors.text
                  : isCrosshair
                  ? colors.borderStrong
                  : Colors.transparent,
              width: isExact ? 1.5 : 1,
            ),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                pct != null ? '${pct.toStringAsFixed(0)}%' : '—',
                style: type.monoSm.copyWith(
                  color: fg,
                  fontWeight: pct != null ? FontWeight.w600 : FontWeight.w400,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
