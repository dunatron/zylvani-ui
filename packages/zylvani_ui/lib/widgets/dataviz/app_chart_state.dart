import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/app_button.dart';
import '../buttons/app_button_variant.dart';
import '../feedback/app_empty_state.dart';
import '../feedback/app_error_state.dart';
import '../states/page_skeleton_chart.dart';

/// Async presentation for a chart: ready data, cold load, empty window, or
/// a recoverable error. Matches [ZylvaniDataTable] / [AppEmptyState] /
/// [AppErrorState] so dashboards stay consistent.
enum AppChartStatus { ready, loading, empty, error }

/// Shared loading, empty, and error surface for data-viz and telemetry charts.
///
/// Fills the chart's plot slot. Callers keep the ready chart chrome (legend,
/// header, axis labels, footer) around this view so loading, empty, and error
/// occupy the same outer size as the ready chart.
/// Compact charts (sparkline, minimap) use a one-line caption; taller plots
/// reuse the library empty/error anatomy, scaled down with [FittedBox] when
/// the plot box is short. Does not use [LayoutBuilder], so parents that ask
/// for intrinsic dimensions still succeed.
class AppChartStateView extends StatelessWidget {
  const AppChartStateView({
    super.key,
    required this.status,
    required this.height,
    this.width,
    this.title,
    this.body,
    this.onRetry,
    this.retryLabel = 'Try again',
    this.semanticsIdentifier,
  });

  final AppChartStatus status;
  final double height;

  /// When set, the placeholder is this wide. Donut charts pass [size] so the
  /// ring slot stays square. Null expands to the parent width.
  final double? width;
  final String? title;
  final String? body;
  final VoidCallback? onRetry;
  final String retryLabel;
  final String? semanticsIdentifier;

  /// Returns a placeholder when [loading], [error], or [empty] is set.
  /// Otherwise returns null so the caller can paint the ready chart.
  static Widget? maybe({
    required bool loading,
    required String? error,
    required bool empty,
    required double height,
    double? width,
    String? emptyTitle,
    String? emptyBody,
    String? errorTitle,
    String? errorBody,
    VoidCallback? onRetry,
    String? semanticsIdentifier,
  }) {
    if (loading) {
      return AppChartStateView(
        status: AppChartStatus.loading,
        height: height,
        width: width,
        title: 'Loading',
        body: 'Fetching chart data',
        semanticsIdentifier: semanticsIdentifier == null
            ? null
            : '$semanticsIdentifier-loading',
      );
    }
    if (error != null && error.isNotEmpty) {
      return AppChartStateView(
        status: AppChartStatus.error,
        height: height,
        width: width,
        title: errorTitle ?? 'Could not load chart',
        body: errorBody ?? error,
        onRetry: onRetry,
        semanticsIdentifier: semanticsIdentifier == null
            ? null
            : '$semanticsIdentifier-error',
      );
    }
    if (empty) {
      return AppChartStateView(
        status: AppChartStatus.empty,
        height: height,
        width: width,
        title: emptyTitle ?? 'No data',
        body: emptyBody ?? 'Nothing to plot in this window.',
        semanticsIdentifier: semanticsIdentifier == null
            ? null
            : '$semanticsIdentifier-empty',
      );
    }
    return null;
  }

  /// Keeps [ready]'s laid-out size and paints [placeholder] on top of it.
  /// Used when loading or error still has the ready data, so chrome and body
  /// height stay identical to the ready chart.
  static Widget holdSize({required Widget ready, required Widget placeholder}) {
    return Stack(
      children: [
        IgnorePointer(
          child: ExcludeSemantics(child: Opacity(opacity: 0, child: ready)),
        ),
        Positioned.fill(child: placeholder),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final compact = height < 112;
    final id = semanticsIdentifier ?? 'app-chart-state';

    final Widget content;
    switch (status) {
      case AppChartStatus.ready:
        content = const SizedBox.shrink();
      case AppChartStatus.loading:
        content = _LoadingBody(height: height, compact: compact);
      case AppChartStatus.empty:
        content = compact
            ? _CaptionBody(
                icon: AppIcons.inboxOutlined,
                title: title ?? 'No data',
                body: body,
                color: colors.textMuted,
              )
            : FittedBox(
                fit: BoxFit.scaleDown,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: AppEmptyState(
                    title: title ?? 'No data',
                    body: body ?? 'Nothing to plot in this window.',
                    compact: true,
                    centered: true,
                    semanticsIdentifier: '$id-empty-state',
                  ),
                ),
              );
      case AppChartStatus.error:
        content = compact
            ? _CaptionBody(
                icon: AppIcons.errorOutline,
                title: title ?? 'Could not load chart',
                body: body,
                color: colors.error,
                action: onRetry == null
                    ? null
                    : AppButton(
                        label: retryLabel,
                        onPressed: onRetry,
                        variant: AppButtonVariant.secondary,
                        size: AppButtonSize.sm,
                        semanticsIdentifier: '$id-retry',
                      ),
              )
            : FittedBox(
                fit: BoxFit.scaleDown,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: AppErrorState(
                    title: title ?? 'Could not load chart',
                    body: body ?? 'The query failed. Try again.',
                    onRetry: onRetry,
                    retryLabel: retryLabel,
                    compact: true,
                    actionSemanticsIdentifier: '$id-retry',
                    semanticsIdentifier: '$id-error-state',
                  ),
                ),
              );
    }

    return ZylvaniTestSemantics(
      identifier: id,
      label: title ?? status.name,
      liveRegion: status != AppChartStatus.empty,
      container: true,
      explicitChildNodes: true,
      child: SizedBox(
        height: height,
        width: width ?? double.infinity,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.md),
            border: Border.all(color: colors.borderSubtle),
          ),
          child: Padding(
            padding: EdgeInsets.all(compact ? 8 : 12),
            child: status == AppChartStatus.loading
                ? content
                : Center(child: content),
          ),
        ),
      ),
    );
  }
}

/// Reserves one caption line so an empty chart keeps the axis-label row
/// height of the ready chart.
class AppChartCaptionReserve extends StatelessWidget {
  const AppChartCaptionReserve({super.key});

  @override
  Widget build(BuildContext context) {
    final type = ZylvaniTheme.of(context).typography;
    return ExcludeSemantics(child: Text(' ', style: type.caption));
  }
}

class _LoadingBody extends StatelessWidget {
  const _LoadingBody({required this.height, required this.compact});

  final double height;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final plotHeight = math.max(24.0, height - (compact ? 28 : 52));
    // FittedBox keeps the skeleton inside the reserved plot box so tick
    // chrome never overflows the chart height.
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.center,
      child: SizedBox(
        width: 280,
        child: PageSkeletonChart(
          height: plotHeight,
          horizontalLines: compact ? 3 : 5,
          tickCount: compact ? 3 : 5,
        ),
      ),
    );
  }
}

class _CaptionBody extends StatelessWidget {
  const _CaptionBody({
    required this.icon,
    required this.title,
    required this.color,
    this.body,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? body;
  final Color color;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final type = ZylvaniTheme.of(context).typography;
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            body == null || body!.isEmpty ? title : '$title · $body',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: type.caption.copyWith(color: color),
          ),
        ),
        if (action != null) ...[const SizedBox(width: 8), action!],
      ],
    );
  }
}
