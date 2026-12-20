import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import 'app_chart_state.dart';
import 'chart_hover_overlay.dart';

/// Status of one [AppPipelineStage].
enum AppPipelineStatus { queued, running, passed, failed, skipped }

/// One stage in [AppPipelineGraph].
@immutable
class AppPipelineStage {
  const AppPipelineStage({
    required this.id,
    required this.label,
    required this.status,
    this.detail,
  });

  final String id;
  final String label;
  final AppPipelineStatus status;
  final String? detail;
}

/// Horizontal pipeline of stages with a fixed height, hover readout, and
/// keyboard focus. Stages scroll sideways so narrow widths do not grow height.
class AppPipelineGraph extends StatefulWidget {
  const AppPipelineGraph({
    super.key,
    required this.stages,
    this.title,
    this.height = 120,
    this.onSelectStage,
    this.semanticsIdentifier,
    this.loading = false,
    this.error,
    this.onRetry,
    this.emptyTitle,
    this.emptyBody,
  });

  final List<AppPipelineStage> stages;
  final String? title;
  final double height;
  final ValueChanged<AppPipelineStage>? onSelectStage;
  final String? semanticsIdentifier;
  final bool loading;
  final String? error;
  final VoidCallback? onRetry;
  final String? emptyTitle;
  final String? emptyBody;

  @override
  State<AppPipelineGraph> createState() => _AppPipelineGraphState();
}

class _AppPipelineGraphState extends State<AppPipelineGraph> {
  final FocusNode _focusNode = FocusNode();
  int? _activeIndex;
  Offset? _anchor;
  bool _focused = false;

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent || widget.stages.isEmpty) {
      return KeyEventResult.ignored;
    }
    final current = _activeIndex ?? 0;
    if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      setState(() => _activeIndex = (current + 1) % widget.stages.length);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      setState(() {
        _activeIndex =
            (current - 1 + widget.stages.length) % widget.stages.length;
      });
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.space) {
      widget.onSelectStage?.call(widget.stages[current]);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Color _tone(AppPipelineStatus status, ZylvaniSemanticColors colors) {
    return switch (status) {
      AppPipelineStatus.queued => colors.textMuted,
      AppPipelineStatus.running => colors.info,
      AppPipelineStatus.passed => colors.success,
      AppPipelineStatus.failed => colors.error,
      AppPipelineStatus.skipped => colors.warn,
    };
  }

  @override
  Widget build(BuildContext context) {
    final placeholder = AppChartStateView.maybe(
      loading: widget.loading,
      error: widget.error,
      empty: widget.stages.isEmpty,
      height: widget.height,
      emptyTitle: widget.emptyTitle ?? 'No stages',
      emptyBody:
          widget.emptyBody ?? 'Pipeline stages appear when a run starts.',
      onRetry: widget.onRetry,
      semanticsIdentifier: widget.semanticsIdentifier,
    );
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final active = _activeIndex != null && _activeIndex! < widget.stages.length
        ? widget.stages[_activeIndex!]
        : null;

    final plot = SizedBox(
      height: widget.height,
      width: double.infinity,
      child:
          placeholder ??
          ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: widget.stages.length,
            separatorBuilder: (_, _) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Icon(
                Icons.arrow_forward,
                size: 16,
                color: colors.textMuted,
              ),
            ),
            itemBuilder: (context, index) {
              final stage = widget.stages[index];
              final selected = _activeIndex == index;
              final tone = _tone(stage.status, colors);
              return MouseRegion(
                onEnter: (event) => setState(() {
                  _activeIndex = index;
                  _anchor = event.localPosition;
                }),
                onExit: (_) {
                  if (!_focused && _activeIndex == index) {
                    setState(() {
                      _activeIndex = null;
                      _anchor = null;
                    });
                  }
                },
                child: GestureDetector(
                  onTap: () {
                    _focusNode.requestFocus();
                    setState(() => _activeIndex = index);
                    widget.onSelectStage?.call(stage);
                  },
                  child: AnimatedContainer(
                    duration: context.zylvaniDuration(
                      ZylvaniPrimitiveMotion.fast,
                    ),
                    curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                    width: 132,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: selected ? colors.hoverOverlay : colors.raised,
                      borderRadius: BorderRadius.circular(
                        ZylvaniPrimitiveRadius.md,
                      ),
                      border: Border.all(
                        color: selected ? tone : colors.borderSubtle,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          stage.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: type.label.copyWith(color: colors.text),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          stage.status.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: type.caption.copyWith(color: tone),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
    );

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-pipeline-graph',
      label: widget.title ?? 'Pipeline graph',
      container: true,
      explicitChildNodes: true,
      child: Focus(
        focusNode: _focusNode,
        onFocusChange: (focused) => setState(() {
          _focused = focused;
          if (focused && widget.stages.isNotEmpty) {
            _activeIndex ??= 0;
          } else if (!focused) {
            _activeIndex = null;
            _anchor = null;
          }
        }),
        onKeyEvent: _onKey,
        child: ChartHoverOverlay(
          anchor: active == null ? null : (_anchor ?? const Offset(40, 24)),
          tooltip: active == null
              ? null
              : ChartTooltipBubble(
                  title: active.label,
                  rows: [
                    ChartTooltipRow(label: 'Status', value: active.status.name),
                    if (active.detail != null)
                      ChartTooltipRow(label: 'Detail', value: active.detail!),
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
