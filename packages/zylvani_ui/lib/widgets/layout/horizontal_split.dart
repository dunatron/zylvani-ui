import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/tokens/measure.dart';

/// Horizontal split: [start] beside [end], each clipped to its half.
///
/// The split does not scroll. Each pane gets a bounded height and must own
/// its scroll (a lazy list, a pane scroll view). Never put a split inside a
/// page scroll with a guessed height; give it a fixed frame (`AppPage.fill`).
///
/// The start pane is clamped to [minStartPx]–[maxStartPx]. A drag stores a
/// ratio of start/total; [defaultStartPx] is used when no ratio is set.
@Deprecated('Use AppSplitPane instead; will be removed in v1.0.0.')
class HorizontalSplit extends StatefulWidget {
  const HorizontalSplit({
    super.key,
    required this.start,
    required this.end,
    this.ratio,
    this.onRatioChanged,
    this.onRatioChangeEnd,
    this.defaultStartPx = ZylvaniMeasure.issueList,
    this.minStartPx = ZylvaniMeasure.issueListMin,
    this.maxStartPx = ZylvaniMeasure.issueListMax,
  });

  static const kDividerExtent = 8.0;
  static const kArrowStepPx = 16.0;
  static const separatorKey = ValueKey<String>('horizontal-split-separator');
  static const separatorFocusKey = ValueKey<String>(
    'horizontal-split-separator-focus',
  );

  final Widget start;
  final Widget end;
  final double? ratio;
  final ValueChanged<double>? onRatioChanged;
  final VoidCallback? onRatioChangeEnd;
  final double defaultStartPx;
  final double minStartPx;
  final double maxStartPx;

  static double startWidthFor(
    double? ratio, {
    required double width,
    required double defaultStartPx,
    required double minStartPx,
    required double maxStartPx,
    double dividerExtent = kDividerExtent,
  }) {
    if (!width.isFinite || width <= 0) return 0;
    final usable = math.max(0.0, width - dividerExtent);
    final raw = ratio == null ? defaultStartPx : usable * ratio;
    final lo = math.min(minStartPx, usable);
    final hi = math.min(maxStartPx, usable);
    if (hi < lo) return usable / 2;
    return raw.clamp(lo, hi);
  }

  static double ratioForWidth(
    double startWidth, {
    required double width,
    double dividerExtent = kDividerExtent,
  }) {
    final usable = width - dividerExtent;
    if (!usable.isFinite || usable <= 0) return 0;
    return (startWidth / usable).clamp(0.0, 1.0);
  }

  @override
  State<HorizontalSplit> createState() => _HorizontalSplitState();
}

class _HorizontalSplitState extends State<HorizontalSplit> {
  double? _ratio;
  final _focus = FocusNode(debugLabel: 'horizontal-split-separator');

  @override
  void initState() {
    super.initState();
    _ratio = widget.ratio;
  }

  @override
  void didUpdateWidget(HorizontalSplit old) {
    super.didUpdateWidget(old);
    if (widget.ratio != null && widget.ratio != old.ratio) {
      _ratio = widget.ratio;
    }
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _commit(double startWidth, double width, {required bool persist}) {
    final next = HorizontalSplit.startWidthFor(
      HorizontalSplit.ratioForWidth(startWidth, width: width),
      width: width,
      defaultStartPx: widget.defaultStartPx,
      minStartPx: widget.minStartPx,
      maxStartPx: widget.maxStartPx,
    );
    final ratio = HorizontalSplit.ratioForWidth(next, width: width);
    if (ratio != _ratio) {
      setState(() => _ratio = ratio);
      widget.onRatioChanged?.call(ratio);
    }
    if (persist) widget.onRatioChangeEnd?.call();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event, double width) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final start = HorizontalSplit.startWidthFor(
      _ratio,
      width: width,
      defaultStartPx: widget.defaultStartPx,
      minStartPx: widget.minStartPx,
      maxStartPx: widget.maxStartPx,
    );
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowLeft) {
      _commit(start - HorizontalSplit.kArrowStepPx, width, persist: true);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight) {
      _commit(start + HorizontalSplit.kArrowStepPx, width, persist: true);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.home) {
      _commit(widget.minStartPx, width, persist: true);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.end) {
      _commit(widget.maxStartPx, width, persist: true);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      _commit(widget.defaultStartPx, width, persist: true);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        if (!width.isFinite || width <= 0) {
          return Row(
            children: [
              Expanded(child: widget.start),
              Expanded(child: widget.end),
            ],
          );
        }
        final startWidth = HorizontalSplit.startWidthFor(
          _ratio,
          width: width,
          defaultStartPx: widget.defaultStartPx,
          minStartPx: widget.minStartPx,
          maxStartPx: widget.maxStartPx,
        );
        final ratio = HorizontalSplit.ratioForWidth(startWidth, width: width);
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: startWidth,
              child: ClipRect(child: widget.start),
            ),
            _Separator(
              focusNode: _focus,
              ratio: ratio,
              onKey: (node, event) => _onKey(node, event, width),
              onDrag: (delta) =>
                  _commit(startWidth + delta, width, persist: false),
              onDragEnd: () => widget.onRatioChangeEnd?.call(),
              onReset: () =>
                  _commit(widget.defaultStartPx, width, persist: true),
              onIncrease: () => _commit(
                startWidth + HorizontalSplit.kArrowStepPx,
                width,
                persist: true,
              ),
              onDecrease: () => _commit(
                startWidth - HorizontalSplit.kArrowStepPx,
                width,
                persist: true,
              ),
            ),
            Expanded(child: ClipRect(child: widget.end)),
          ],
        );
      },
    );
  }
}

class _Separator extends StatelessWidget {
  const _Separator({
    required this.focusNode,
    required this.ratio,
    required this.onKey,
    required this.onDrag,
    required this.onDragEnd,
    required this.onReset,
    required this.onIncrease,
    required this.onDecrease,
  });

  final FocusNode focusNode;
  final double ratio;
  final KeyEventResult Function(FocusNode, KeyEvent) onKey;
  final ValueChanged<double> onDrag;
  final VoidCallback onDragEnd;
  final VoidCallback onReset;
  final VoidCallback onIncrease;
  final VoidCallback onDecrease;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final percent = (ratio * 100).round();
    return Semantics(
      container: true,
      identifier: 'horizontal-split-separator',
      label: 'Resize panes',
      slider: true,
      value: '$percent%',
      increasedValue: '${(percent + 5).clamp(0, 100)}%',
      decreasedValue: '${(percent - 5).clamp(0, 100)}%',
      onIncrease: onIncrease,
      onDecrease: onDecrease,
      child: Focus(
        key: HorizontalSplit.separatorFocusKey,
        focusNode: focusNode,
        onKeyEvent: onKey,
        child: MouseRegion(
          cursor: SystemMouseCursors.resizeColumn,
          child: GestureDetector(
            key: HorizontalSplit.separatorKey,
            behavior: HitTestBehavior.opaque,
            onHorizontalDragUpdate: (details) => onDrag(details.delta.dx),
            onHorizontalDragEnd: (_) => onDragEnd(),
            onDoubleTap: onReset,
            onTap: focusNode.requestFocus,
            child: ListenableBuilder(
              listenable: focusNode,
              builder: (context, _) {
                final focused = focusNode.hasFocus;
                return SizedBox(
                  width: HorizontalSplit.kDividerExtent,
                  height: double.infinity,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned(
                        top: 12,
                        bottom: 12,
                        width: 1,
                        child: ColoredBox(
                          color: focused ? colors.accent : colors.border,
                        ),
                      ),
                      Container(
                        width: 4,
                        height: 28,
                        decoration: BoxDecoration(
                          color: focused ? colors.accent : colors.fgMuted,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
