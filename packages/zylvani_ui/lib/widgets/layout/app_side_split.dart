import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/app_icons.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/tokens/elevation.dart';
import '../buttons/keyboard_focus_ring.dart';
import 'side_split_geometry.dart';

/// Side-by-side start|end split with a 0–100% vertical divider.
///
/// Panes relayout by their own width. Content stops shrinking at
/// [minStartContent] / [minEndContent]; past that the divider glides over the
/// pane and clips on the inner edge (with an 8 px fade). Collapsed edges leave
/// a 24 px strip with a restore chevron. Controlled: the parent owns [ratio]
/// and [lastOpenRatio].
class AppSideSplit extends StatefulWidget {
  const AppSideSplit({
    super.key,
    required this.start,
    required this.end,
    required this.ratio,
    required this.lastOpenRatio,
    required this.onRatioChanged,
    required this.onRatioCommitted,
    this.defaultRatio,
    this.onDragStarted,
    this.onReset,
    this.startLabel = 'Show waterfall',
    this.endLabel = 'Show span details',
    this.minStartContent = SideSplitGeometry.minStartContent,
    this.minEndContent = SideSplitGeometry.minEndContent,
  });

  static const separatorKey = ValueKey<String>('app-side-split-separator');
  static const separatorFocusKey = ValueKey<String>(
    'app-side-split-separator-focus',
  );

  final Widget start;
  final Widget end;
  final double ratio;
  final double lastOpenRatio;

  /// Fallback when [lastOpenRatio] would leave a pane under 48 px.
  final double? defaultRatio;
  final ValueChanged<double> onRatioChanged;
  final ValueChanged<double> onRatioCommitted;

  /// Fires with the painted [ratio] when a pointer drag begins so the parent
  /// can record a restore point before live updates.
  final ValueChanged<double>? onDragStarted;
  final VoidCallback? onReset;
  final String startLabel;
  final String endLabel;
  final double minStartContent;
  final double minEndContent;

  @override
  State<AppSideSplit> createState() => _AppSideSplitState();
}

class _AppSideSplitState extends State<AppSideSplit> {
  final _focus = FocusNode(debugLabel: 'app-side-split-separator');
  double? _dragOriginX;
  double? _dragOriginRatio;
  bool _dragging = false;

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _emit(double next, {required bool commit}) {
    final clamped = next.clamp(0.0, 1.0);
    widget.onRatioChanged(clamped);
    if (commit) widget.onRatioCommitted(clamped);
  }

  double _defaultRatio(double width) =>
      widget.defaultRatio ?? widget.lastOpenRatio;

  void _restore(double width) {
    final geometry = SideSplitGeometry(paneArea: width);
    _emit(
      geometry.restoreOpen(
        lastOpen: widget.lastOpenRatio,
        defaultRatio: _defaultRatio(width),
      ),
      commit: true,
    );
  }

  void _applyKey(SideSplitKey key, {required bool shift, required double width}) {
    final geometry = SideSplitGeometry(paneArea: width);
    final next = geometry.step(
      widget.ratio,
      key: key,
      shift: shift,
      lastOpen: widget.lastOpenRatio,
      defaultRatio: _defaultRatio(width),
    );
    _emit(next, commit: true);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event, double width) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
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
    if (key == LogicalKeyboardKey.arrowLeft) {
      _applyKey(SideSplitKey.left, shift: shift, width: width);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight) {
      _applyKey(SideSplitKey.right, shift: shift, width: width);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.home) {
      _applyKey(SideSplitKey.home, shift: false, width: width);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.end) {
      _applyKey(SideSplitKey.end, shift: false, width: width);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      _applyKey(SideSplitKey.enter, shift: false, width: width);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        if (!width.isFinite || width <= 0) {
          return Row(
            children: [
              Expanded(child: widget.start),
              Expanded(child: widget.end),
            ],
          );
        }

        final geometry = SideSplitGeometry(paneArea: width);
        final ratio = geometry.clampRatio(widget.ratio);
        final collapsedStart = ratio <= 0;
        final collapsedEnd = ratio >= 1;

        late final double startW;
        late final double endW;
        if (collapsedStart) {
          startW = SideSplitGeometry.strip;
          endW = math.max(0.0, width - startW);
        } else if (collapsedEnd) {
          endW = SideSplitGeometry.strip;
          startW = math.max(0.0, width - endW);
        } else {
          startW = ratio * width;
          endW = math.max(0.0, width - startW);
        }

        final dividerLeft = collapsedStart
            ? 0.0
            : collapsedEnd
                ? startW
                : startW - SideSplitGeometry.hit / 2;
        final dividerWidth = collapsedStart || collapsedEnd
            ? SideSplitGeometry.strip
            : SideSplitGeometry.hit;

        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: startW,
                  child: collapsedStart
                      ? const SizedBox.expand()
                      : _GlidePane(
                          paneWidth: startW,
                          minContent: widget.minStartContent,
                          height: height,
                          alignStart: true,
                          child: widget.start,
                        ),
                ),
                SizedBox(
                  width: endW,
                  child: collapsedEnd
                      ? const SizedBox.expand()
                      : _GlidePane(
                          paneWidth: endW,
                          minContent: widget.minEndContent,
                          height: height,
                          alignStart: false,
                          child: widget.end,
                        ),
                ),
              ],
            ),
            Positioned(
              left: dividerLeft.clamp(0.0, math.max(0.0, width - dividerWidth)),
              width: dividerWidth,
              top: 0,
              bottom: 0,
              child: _Divider(
                focusNode: _focus,
                ratio: ratio,
                paneArea: width,
                dragging: _dragging,
                collapsedStart: collapsedStart,
                collapsedEnd: collapsedEnd,
                startLabel: widget.startLabel,
                endLabel: widget.endLabel,
                onKey: (node, event) => _onKey(node, event, width),
                onIncrease: () =>
                    _applyKey(SideSplitKey.right, shift: false, width: width),
                onDecrease: () =>
                    _applyKey(SideSplitKey.left, shift: false, width: width),
                onDragStart: (x) {
                  _focus.requestFocus();
                  setState(() {
                    _dragging = true;
                    _dragOriginX = x;
                    _dragOriginRatio = ratio;
                  });
                  widget.onDragStarted?.call(ratio);
                },
                onDrag: (x) {
                  final originX = _dragOriginX ?? x;
                  final originRatio = _dragOriginRatio ?? ratio;
                  final next = geometry.clampRatio(
                    originRatio + (x - originX) / width,
                  );
                  widget.onRatioChanged(next);
                },
                onDragEnd: () {
                  final released = geometry.release(
                    geometry.clampRatio(widget.ratio),
                  );
                  setState(() {
                    _dragging = false;
                    _dragOriginX = null;
                    _dragOriginRatio = null;
                  });
                  widget.onRatioCommitted(released);
                },
                onReset: widget.onReset,
                onRestore: () => _restore(width),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _GlidePane extends StatelessWidget {
  const _GlidePane({
    required this.paneWidth,
    required this.minContent,
    required this.height,
    required this.alignStart,
    required this.child,
  });

  final double paneWidth;
  final double minContent;
  final double height;
  final bool alignStart;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final contentW = math.max(paneWidth, minContent);
    final clipped = contentW > paneWidth + 0.5;
    final finiteH = height.isFinite && height > 0;
    final shadow = ZylvaniElevationTokens.clipShadow(
      Theme.of(context).brightness,
    );

    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          OverflowBox(
            alignment:
                alignStart ? Alignment.centerLeft : Alignment.centerRight,
            minWidth: contentW,
            maxWidth: contentW,
            minHeight: finiteH ? height : 0,
            maxHeight: finiteH ? height : double.infinity,
            child: SizedBox(
              width: contentW,
              height: finiteH ? height : null,
              child: child,
            ),
          ),
          if (clipped)
            Positioned(
              top: 0,
              bottom: 0,
              width: SideSplitGeometry.fade,
              right: alignStart ? 0 : null,
              left: alignStart ? null : 0,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: alignStart
                          ? [
                              shadow.withValues(alpha: 0),
                              shadow,
                            ]
                          : [
                              shadow,
                              shadow.withValues(alpha: 0),
                            ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider({
    required this.focusNode,
    required this.ratio,
    required this.paneArea,
    required this.dragging,
    required this.collapsedStart,
    required this.collapsedEnd,
    required this.startLabel,
    required this.endLabel,
    required this.onKey,
    required this.onIncrease,
    required this.onDecrease,
    required this.onDragStart,
    required this.onDrag,
    required this.onDragEnd,
    required this.onReset,
    required this.onRestore,
  });

  final FocusNode focusNode;
  final double ratio;
  final double paneArea;
  final bool dragging;
  final bool collapsedStart;
  final bool collapsedEnd;
  final String startLabel;
  final String endLabel;
  final KeyEventResult Function(FocusNode, KeyEvent) onKey;
  final VoidCallback onIncrease;
  final VoidCallback onDecrease;
  final ValueChanged<double> onDragStart;
  final ValueChanged<double> onDrag;
  final VoidCallback onDragEnd;
  final VoidCallback? onReset;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final percent = (ratio * 100).round();
    final collapsed = collapsedStart || collapsedEnd;
    final stepFrac = SideSplitGeometry.arrowStep / paneArea;
    final increased =
        ((ratio + stepFrac) * 100).round().clamp(0, 100);
    final decreased =
        ((ratio - stepFrac) * 100).round().clamp(0, 100);

    final line = Center(
      child: SizedBox(
        width: 1,
        height: double.infinity,
        child: ColoredBox(
          color: dragging ? colors.accent : colors.borderSubtle,
        ),
      ),
    );

    final handle = MouseRegion(
      cursor: SystemMouseCursors.resizeColumn,
      child: GestureDetector(
        key: AppSideSplit.separatorKey,
        behavior: HitTestBehavior.opaque,
        dragStartBehavior: DragStartBehavior.down,
        onHorizontalDragStart: (details) =>
            onDragStart(details.globalPosition.dx),
        onHorizontalDragUpdate: (details) =>
            onDrag(details.globalPosition.dx),
        onHorizontalDragEnd: (_) => onDragEnd(),
        // Collapsed strip: no double-tap arena so restore fires on first tap.
        onDoubleTap: collapsed ? null : onReset,
        onTap: focusNode.requestFocus,
        child: SizedBox.expand(
          child: collapsed
              ? ColoredBox(
                  color: colors.bgSurface,
                  child: Stack(
                    children: [
                      line,
                      Positioned(
                        top: 10,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: _StripRestoreButton(
                            icon: collapsedStart
                                ? AppIcons.chevronRight
                                : AppIcons.chevronLeft,
                            tooltip:
                                collapsedStart ? startLabel : endLabel,
                            onPressed: onRestore,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : line,
        ),
      ),
    );

    final ring = KeyboardFocusRing(
      radius: radii.xsAll,
      child: Semantics(
        container: true,
        identifier: 'app-side-split-separator',
        label: 'Resize panes',
        slider: true,
        value: '$percent',
        increasedValue: '$increased',
        decreasedValue: '$decreased',
        onIncrease: onIncrease,
        onDecrease: onDecrease,
        child: Focus(
          key: AppSideSplit.separatorFocusKey,
          focusNode: focusNode,
          onKeyEvent: onKey,
          child: handle,
        ),
      ),
    );

    // Inset the focus ring 2 px when collapsed so the outer stroke is not
    // clipped off at the window edge. Always wrap (zero inset when open) so
    // the tree stays stable and a drag out of the strip keeps its gesture.
    return Padding(
      padding: EdgeInsets.only(
        left: collapsedStart ? 2 : 0,
        right: collapsedEnd ? 2 : 0,
      ),
      child: ring,
    );
  }
}

/// 24×24 restore chevron (radius 4) with a 44 px touch target.
class _StripRestoreButton extends StatefulWidget {
  const _StripRestoreButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  State<_StripRestoreButton> createState() => _StripRestoreButtonState();
}

class _StripRestoreButtonState extends State<_StripRestoreButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    // Fill on Material — never foregroundDecoration.
    final fill = _hovered ? colors.stateHover : Colors.transparent;

    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onPressed,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Align(
              alignment: Alignment.topCenter,
              child: Material(
                color: fill,
                borderRadius: radii.xsAll,
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: Icon(
                    widget.icon,
                    size: 16,
                    color: colors.fgMuted,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
