import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../theme/tokens/elevation.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// Interactive before/after split comparison surface wrapped in a
/// [RepaintBoundary], supporting smooth pointer drag across the full surface
/// or center handle pill, plus keyboard scrubbing (ArrowLeft / ArrowRight /
/// Home / End) with :focus-visible [KeyboardFocusRing].
class AppCompareSlider extends StatefulWidget {
  const AppCompareSlider({
    super.key,
    required this.before,
    required this.after,
    this.initialPosition = 0.5,
    this.position,
    this.onChanged,
    this.beforeLabel = 'Before',
    this.afterLabel = 'After',
    this.showLabels = true,
    this.height = 240,
    this.borderRadius,
    this.step = 0.05,
    this.semanticsIdentifier,
  });

  final Widget before;
  final Widget after;
  final double initialPosition;

  /// Optional controlled split position in [0.0, 1.0].
  final double? position;
  final ValueChanged<double>? onChanged;
  final String beforeLabel;
  final String afterLabel;
  final bool showLabels;
  final double? height;
  final BorderRadius? borderRadius;
  final double step;
  final String? semanticsIdentifier;

  @override
  State<AppCompareSlider> createState() => _AppCompareSliderState();
}

class _AppCompareSliderState extends State<AppCompareSlider> {
  late double _internalPosition;
  bool _focused = false;
  bool _dragging = false;

  double get _position =>
      (widget.position ?? _internalPosition).clamp(0.0, 1.0);

  @override
  void initState() {
    super.initState();
    _internalPosition = widget.initialPosition.clamp(0.0, 1.0);
  }

  void _updatePosition(double next) {
    final clamped = next.clamp(0.0, 1.0);
    if (widget.position == null) {
      setState(() => _internalPosition = clamped);
    }
    widget.onChanged?.call(clamped);
  }

  void _updateFromLocalDx(double dx, double width) {
    if (width <= 0) return;
    _updatePosition(dx / width);
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowLeft) {
      _updatePosition(_position - widget.step);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight) {
      _updatePosition(_position + widget.step);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.home) {
      _updatePosition(0.0);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.end) {
      _updatePosition(1.0);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final radius =
        widget.borderRadius ?? BorderRadius.circular(ZylvaniPrimitiveRadius.lg);
    final disableAnimations = zylvaniReduceMotionOf(context);
    final pos = _position;
    final pct = (pos * 100).round();

    final incPct = ((pos + widget.step).clamp(0.0, 1.0) * 100).round();
    final decPct = ((pos - widget.step).clamp(0.0, 1.0) * 100).round();

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-compare-slider',
      label: '${widget.beforeLabel} versus ${widget.afterLabel} comparison',
      child: Semantics(
        slider: true,
        value: '$pct%',
        increasedValue: '$incPct%',
        decreasedValue: '$decPct%',
        onIncrease: () => _updatePosition(pos + widget.step),
        onDecrease: () => _updatePosition(pos - widget.step),
        child: Focus(
          onFocusChange: (f) {
            if (_focused != f) setState(() => _focused = f);
          },
          onKeyEvent: _handleKeyEvent,
          child: KeyboardFocusRing(
            radius: radius,
            focused: _focused,
            child: RepaintBoundary(
              child: SizedBox(
                height: widget.height,
                width: double.infinity,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.maxWidth;
                    final height = constraints.maxHeight;
                    final dividerX = width * pos;

                    return MouseRegion(
                      cursor: SystemMouseCursors.resizeLeftRight,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapDown: (details) =>
                            _updateFromLocalDx(details.localPosition.dx, width),
                        onHorizontalDragStart: (details) {
                          setState(() => _dragging = true);
                          _updateFromLocalDx(details.localPosition.dx, width);
                        },
                        onHorizontalDragUpdate: (details) =>
                            _updateFromLocalDx(details.localPosition.dx, width),
                        onHorizontalDragEnd: (_) =>
                            setState(() => _dragging = false),
                        onHorizontalDragCancel: () =>
                            setState(() => _dragging = false),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: radius,
                            border: Border.all(color: colors.borderSubtle),
                          ),
                          child: ClipRRect(
                            borderRadius: radius,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Positioned.fill(child: widget.after),
                                Positioned.fill(
                                  child: ClipRect(
                                    clipper: _HorizontalSplitClipper(pos),
                                    child: widget.before,
                                  ),
                                ),
                                if (widget.showLabels) ...[
                                  Positioned(
                                    left: 12,
                                    top: 12,
                                    child: AnimatedOpacity(
                                      opacity: pos > 0.14 ? 1.0 : 0.0,
                                      duration: disableAnimations
                                          ? Duration.zero
                                          : ZylvaniPrimitiveMotion.instant,
                                      child: _ComparePill(
                                        label: widget.beforeLabel,
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    right: 12,
                                    top: 12,
                                    child: AnimatedOpacity(
                                      opacity: pos < 0.86 ? 1.0 : 0.0,
                                      duration: disableAnimations
                                          ? Duration.zero
                                          : ZylvaniPrimitiveMotion.instant,
                                      child: _ComparePill(
                                        label: widget.afterLabel,
                                      ),
                                    ),
                                  ),
                                ],
                                Positioned(
                                  left: (dividerX - 1).clamp(0.0, width - 2),
                                  top: 0,
                                  bottom: 0,
                                  child: Container(
                                    width: 2,
                                    color: _dragging || _focused
                                        ? colors.accent
                                        : colors.text.withValues(alpha: 0.85),
                                  ),
                                ),
                                Positioned(
                                  left: (dividerX - 18).clamp(
                                    4.0,
                                    (width - 40).clamp(4.0, width),
                                  ),
                                  top: (height / 2) - 18,
                                  child: AnimatedScale(
                                    scale: _dragging ? 1.08 : 1.0,
                                    duration: disableAnimations
                                        ? Duration.zero
                                        : ZylvaniPrimitiveMotion.instant,
                                    child: Container(
                                      width: 36,
                                      height: 36,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: colors.raised,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: _dragging || _focused
                                              ? colors.accent
                                              : colors.border,
                                          width: 1.5,
                                        ),
                                        boxShadow:
                                            ZylvaniElevationTokens.forBrightness(
                                              theme.brightness,
                                            ),
                                      ),
                                      child: Icon(
                                        Icons.compare_arrows_rounded,
                                        size: 18,
                                        color: colors.text,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HorizontalSplitClipper extends CustomClipper<Rect> {
  const _HorizontalSplitClipper(this.fraction);

  final double fraction;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width * fraction.clamp(0.0, 1.0), size.height);

  @override
  bool shouldReclip(covariant _HorizontalSplitClipper oldClipper) =>
      oldClipper.fraction != fraction;
}

class _ComparePill extends StatelessWidget {
  const _ComparePill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: colors.bg.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.pill),
        border: Border.all(color: colors.borderSubtle.withValues(alpha: 0.8)),
      ),
      child: Text(
        label,
        style: type.caption.copyWith(
          color: colors.text,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
