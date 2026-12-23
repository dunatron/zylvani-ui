import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';

import '../../theme/extensions/zylvani_colors.dart';

/// Vertical split: [top] over [bottom], independently scrollable panes.
///
/// Default ratio is 0.6 (60/40). Each pane is at least [minPanePx] and the
/// top pane is at most [maxTopRatio] unless its asymmetric row floor needs
/// more room. The separator is a focusable
/// `role=separator` control: arrows move it 5% (Shift 10%), Home/End jump
/// to min/max, Enter or double-click resets to [defaultRatio].
@Deprecated('Use AppSplitPane instead; will be removed in v1.0.0.')
class SplitPane extends StatefulWidget {
  const SplitPane({
    super.key,
    required this.top,
    required this.bottom,
    this.ratio,
    this.onRatioChanged,
    this.onRatioChangeEnd,
    this.defaultRatio = SplitPane.kDefaultRatio,
    this.minPanePx = SplitPane.kMinPanePx,
    this.maxTopRatio = SplitPane.kMaxTopRatio,
    this.minTopPanePx,
  });

  static const kDefaultRatio = 0.6;
  static const kMinPanePx = 160.0;
  static const kMaxTopRatio = 0.8;
  static const kArrowStep = 0.05;
  static const kShiftArrowStep = 0.10;
  static const kDividerExtent = 8.0;
  static const separatorKey = ValueKey<String>('split-pane-separator');
  static const separatorFocusKey = ValueKey<String>(
    'split-pane-separator-focus',
  );

  final Widget top;
  final Widget bottom;
  final double? ratio;
  final ValueChanged<double>? onRatioChanged;
  final VoidCallback? onRatioChangeEnd;
  final double defaultRatio;
  final double minPanePx;

  /// Optional asymmetric floor, e.g. trace chrome plus three visible rows.
  final double? minTopPanePx;
  final double maxTopRatio;

  /// True when both 160px floors plus the divider do not fit.
  static bool isCramped(
    double height, {
    double minPanePx = kMinPanePx,
    double dividerExtent = kDividerExtent,
  }) {
    return !height.isFinite || height < (minPanePx * 2) + dividerExtent;
  }

  /// Pixel height of the top pane. Clamps in pixels (not
  /// `(height − divider) * ratio`) so a 160px floor paints as 160px.
  static double topHeightFor(
    double ratio, {
    required double height,
    double minPanePx = kMinPanePx,
    double maxTopRatio = kMaxTopRatio,
    double? minTopPanePx,
    double dividerExtent = kDividerExtent,
  }) {
    if (!height.isFinite || height <= 0) return 0;
    if (isCramped(
      height,
      minPanePx: minPanePx,
      dividerExtent: dividerExtent,
    )) {
      return math.max(0.0, (height - dividerExtent) / 2);
    }
    final available = height - dividerExtent - minPanePx;
    final minTop = math.min(
      math.max(minPanePx, minTopPanePx ?? minPanePx),
      available,
    );
    final maxTop = math.max(minTop, math.min(height * maxTopRatio, available));
    return (height * ratio).clamp(minTop, maxTop);
  }

  /// Clamp [ratio] so each pane is at least [minPanePx] and top ≤ [maxTopRatio].
  ///
  /// When the viewport is cramped the saved ratio is returned unchanged —
  /// callers must not persist a 50/50 layout split.
  static double clampRatio(
    double ratio, {
    required double height,
    double minPanePx = kMinPanePx,
    double maxTopRatio = kMaxTopRatio,
    double? minTopPanePx,
    double dividerExtent = kDividerExtent,
  }) {
    final bounded = ratio.clamp(0.0, 1.0);
    if (height <= 0) return bounded;
    if (isCramped(
      height,
      minPanePx: minPanePx,
      dividerExtent: dividerExtent,
    )) {
      return bounded;
    }
    final top = topHeightFor(
      bounded,
      height: height,
      minPanePx: minPanePx,
      maxTopRatio: maxTopRatio,
      minTopPanePx: minTopPanePx,
      dividerExtent: dividerExtent,
    );
    if (height == 0) return bounded;
    return (top / height).clamp(0.0, 1.0);
  }

  @override
  State<SplitPane> createState() => _SplitPaneState();
}

class _SplitPaneState extends State<SplitPane> {
  late double _ratio;
  double? _dragOriginY, _dragOriginRatio;
  final _focus = FocusNode(debugLabel: 'split-pane-separator');

  @override
  void initState() {
    super.initState();
    _ratio = widget.ratio ?? widget.defaultRatio;
  }

  @override
  void didUpdateWidget(SplitPane old) {
    super.didUpdateWidget(old);
    if (widget.ratio != null && widget.ratio != old.ratio) {
      _ratio = widget.ratio!;
    }
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _commit(double next, double height, {required bool persist}) {
    if (SplitPane.isCramped(
      height,
      minPanePx: widget.minPanePx,
    )) {
      return;
    }
    final clamped = SplitPane.clampRatio(
      next,
      height: height,
      minPanePx: widget.minPanePx,
      maxTopRatio: widget.maxTopRatio,
      minTopPanePx: widget.minTopPanePx,
    );
    if (clamped != _ratio) {
      setState(() => _ratio = clamped);
      widget.onRatioChanged?.call(clamped);
    }
    if (persist) widget.onRatioChangeEnd?.call();
  }

  void _reset(double height) =>
      _commit(widget.defaultRatio, height, persist: true);

  KeyEventResult _onKey(FocusNode node, KeyEvent event, double height) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (SplitPane.isCramped(height, minPanePx: widget.minPanePx)) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    final shift =
        HardwareKeyboard.instance.logicalKeysPressed.contains(
          LogicalKeyboardKey.shiftLeft,
        ) ||
        HardwareKeyboard.instance.logicalKeysPressed.contains(
          LogicalKeyboardKey.shiftRight,
        );
    final step = shift ? SplitPane.kShiftArrowStep : SplitPane.kArrowStep;
    if (key == LogicalKeyboardKey.arrowUp) {
      _commit(_ratio - step, height, persist: true);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown) {
      _commit(_ratio + step, height, persist: true);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.home) {
      _commit(0, height, persist: true);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.end) {
      _commit(1, height, persist: true);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      _reset(height);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = constraints.maxHeight;
        if (!height.isFinite || height <= 0) {
          return Column(
            children: [
              Expanded(child: widget.top),
              Expanded(child: widget.bottom),
            ],
          );
        }
        final cramped = SplitPane.isCramped(
          height,
          minPanePx: widget.minPanePx,
        );
        final ratio = cramped
            ? 0.5
            : SplitPane.clampRatio(
                _ratio,
                height: height,
                minPanePx: widget.minPanePx,
                maxTopRatio: widget.maxTopRatio,
                minTopPanePx: widget.minTopPanePx,
              );
        final topHeight = SplitPane.topHeightFor(
          cramped ? 0.5 : _ratio,
          height: height,
          minPanePx: widget.minPanePx,
          maxTopRatio: widget.maxTopRatio,
          minTopPanePx: widget.minTopPanePx,
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: topHeight,
              child: ClipRect(child: widget.top),
            ),
            _Separator(
              focusNode: _focus,
              ratio: ratio,
              enabled: !cramped,
              onKey: (node, event) => _onKey(node, event, height),
              onDragStart: cramped
                  ? null
                  : (y) {
                      _focus.requestFocus();
                      _dragOriginY = y;
                      _dragOriginRatio = ratio;
                    },
              onDrag: cramped
                  ? null
                  : (y) => _commit(
                      (_dragOriginRatio ?? ratio) +
                          (y - (_dragOriginY ?? y)) / height,
                      height,
                      persist: false,
                    ),
              onDragEnd: cramped ? null : () => widget.onRatioChangeEnd?.call(),
              onReset: cramped ? null : () => _reset(height),
              onIncrease: cramped
                  ? null
                  : () => _commit(
                      _ratio + SplitPane.kArrowStep,
                      height,
                      persist: true,
                    ),
              onDecrease: cramped
                  ? null
                  : () => _commit(
                      _ratio - SplitPane.kArrowStep,
                      height,
                      persist: true,
                    ),
            ),
            Expanded(child: ClipRect(child: widget.bottom)),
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
    required this.enabled,
    required this.onKey,
    required this.onDragStart,
    required this.onDrag,
    required this.onDragEnd,
    required this.onReset,
    required this.onIncrease,
    required this.onDecrease,
  });

  final FocusNode focusNode;
  final double ratio;
  final bool enabled;
  final KeyEventResult Function(FocusNode, KeyEvent) onKey;
  final ValueChanged<double>? onDragStart;
  final ValueChanged<double>? onDrag;
  final VoidCallback? onDragEnd;
  final VoidCallback? onReset;
  final VoidCallback? onIncrease;
  final VoidCallback? onDecrease;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final percent = (ratio * 100).round();
    // Flutter 3.47 has no SemanticsRole.separator; slider + identifier is
    // the closest mapping for a resizable split (ARIA role=separator).
    return Semantics(
      container: true,
      identifier: 'split-pane-separator',
      label: 'Resize panes',
      slider: true,
      enabled: enabled,
      value: '$percent%',
      increasedValue: '${(percent + 5).clamp(0, 100)}%',
      decreasedValue: '${(percent - 5).clamp(0, 100)}%',
      onIncrease: onIncrease,
      onDecrease: onDecrease,
      child: Focus(
        key: SplitPane.separatorFocusKey,
        focusNode: focusNode,
        onKeyEvent: onKey,
        child: MouseRegion(
          cursor: enabled
              ? SystemMouseCursors.resizeRow
              : SystemMouseCursors.basic,
          child: GestureDetector(
            key: SplitPane.separatorKey,
            behavior: HitTestBehavior.opaque,
            dragStartBehavior: DragStartBehavior.down,
            onVerticalDragStart: onDragStart == null
                ? null
                : (details) => onDragStart!(details.globalPosition.dy),
            onVerticalDragUpdate: onDrag == null
                ? null
                : (details) => onDrag!(details.globalPosition.dy),
            onVerticalDragEnd: onDragEnd == null ? null : (_) => onDragEnd!(),
            onDoubleTap: onReset,
            onTap: enabled ? focusNode.requestFocus : null,
            child: ListenableBuilder(
              listenable: focusNode,
              builder: (context, _) {
                final focused = enabled && focusNode.hasFocus;
                return SizedBox(
                  height: SplitPane.kDividerExtent,
                  width: double.infinity,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned(
                        left: 12,
                        right: 12,
                        height: 1,
                        child: ColoredBox(
                          color: focused ? colors.accent : colors.border,
                        ),
                      ),
                      Container(
                        width: 28,
                        height: 4,
                        decoration: BoxDecoration(
                          color: focused ? colors.accent : colors.fgMuted,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      if (focused)
                        Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: colors.accent,
                                width: 2,
                              ),
                            ),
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
