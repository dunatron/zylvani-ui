import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// Interactive 5-star Warm Obsidian rating control with smooth 180ms hover
/// preview highlight, click-to-set, optional read-only mode, and tabular
/// score caption (`4.5 / 5`).
class AppRating extends StatefulWidget {
  const AppRating({
    super.key,
    required this.value,
    this.maxRating = 5,
    this.onChanged,
    this.readOnly = false,
    this.showValue = true,
    this.iconSize = 22,
    this.semanticsIdentifier,
  }) : assert(maxRating >= 1 && maxRating <= 10);

  final double value;
  final int maxRating;
  final ValueChanged<double>? onChanged;
  final bool readOnly;
  final bool showValue;
  final double iconSize;
  final String? semanticsIdentifier;

  @override
  State<AppRating> createState() => _AppRatingState();
}

class _AppRatingState extends State<AppRating> {
  int? _hoverStar;

  bool get _interactive => !widget.readOnly && widget.onChanged != null;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final displayRating = _hoverStar != null
        ? _hoverStar!.toDouble()
        : widget.value.clamp(0.0, widget.maxRating.toDouble());

    final formattedValue = displayRating == displayRating.roundToDouble()
        ? displayRating.toInt().toString()
        : displayRating.toStringAsFixed(1);

    return Semantics(
      slider: true,
      value: '$formattedValue out of ${widget.maxRating}',
      increasedValue: _interactive && widget.value < widget.maxRating
          ? '${(widget.value + 1).clamp(1, widget.maxRating).toInt()} out of ${widget.maxRating}'
          : null,
      decreasedValue: _interactive && widget.value > 1
          ? '${(widget.value - 1).clamp(1, widget.maxRating).toInt()} out of ${widget.maxRating}'
          : null,
      onIncrease: _interactive && widget.value < widget.maxRating
          ? () => widget.onChanged?.call(
              (widget.value + 1).clamp(1.0, widget.maxRating.toDouble()),
            )
          : null,
      onDecrease: _interactive && widget.value > 1
          ? () => widget.onChanged?.call(
              (widget.value - 1).clamp(1.0, widget.maxRating.toDouble()),
            )
          : null,
      child: Focus(
        canRequestFocus: false,
        onKeyEvent: (_, event) {
          if (!_interactive ||
              (event is! KeyDownEvent && event is! KeyRepeatEvent)) {
            return KeyEventResult.ignored;
          }
          final key = event.logicalKey;
          if (key == LogicalKeyboardKey.arrowRight ||
              key == LogicalKeyboardKey.arrowUp) {
            final next = (widget.value + 1).clamp(
              1.0,
              widget.maxRating.toDouble(),
            );
            widget.onChanged?.call(next);
            return KeyEventResult.handled;
          }
          if (key == LogicalKeyboardKey.arrowLeft ||
              key == LogicalKeyboardKey.arrowDown) {
            final next = (widget.value - 1).clamp(
              1.0,
              widget.maxRating.toDouble(),
            );
            widget.onChanged?.call(next);
            return KeyEventResult.handled;
          }
          if (key == LogicalKeyboardKey.home) {
            widget.onChanged?.call(1.0);
            return KeyEventResult.handled;
          }
          if (key == LogicalKeyboardKey.end) {
            widget.onChanged?.call(widget.maxRating.toDouble());
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: ZylvaniTestSemantics(
          identifier: widget.semanticsIdentifier ?? 'app-rating',
          label: 'Rating $formattedValue out of ${widget.maxRating}',
          container: true,
          explicitChildNodes: true,
          child: MouseRegion(
            onExit: (_) {
              if (_hoverStar != null) setState(() => _hoverStar = null);
            },
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 1; i <= widget.maxRating; i++)
                    _StarButton(
                      index: i,
                      displayRating: displayRating,
                      isHoverTarget: _hoverStar == i,
                      interactive: _interactive,
                      iconSize: widget.iconSize,
                      semanticsIdentifier:
                          '${widget.semanticsIdentifier ?? 'app-rating'}-star-$i',
                      onHover: (hovering) {
                        if (!_interactive) return;
                        if (hovering) {
                          if (_hoverStar != i) setState(() => _hoverStar = i);
                        } else if (_hoverStar == i) {
                          setState(() => _hoverStar = null);
                        }
                      },
                      onTap: () => widget.onChanged?.call(i.toDouble()),
                    ),
                  if (widget.showValue) ...[
                    const SizedBox(width: 8),
                    Text(
                      '$formattedValue / ${widget.maxRating}',
                      style: type.captionStrong.copyWith(
                        color: colors.textMuted,
                        fontWeight: FontWeight.w500,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StarButton extends StatefulWidget {
  const _StarButton({
    required this.index,
    required this.displayRating,
    required this.isHoverTarget,
    required this.interactive,
    required this.iconSize,
    required this.onHover,
    required this.onTap,
    required this.semanticsIdentifier,
  });

  final int index;
  final double displayRating;
  final bool isHoverTarget;
  final bool interactive;
  final double iconSize;
  final ValueChanged<bool> onHover;
  final VoidCallback onTap;
  final String semanticsIdentifier;

  @override
  State<_StarButton> createState() => _StarButtonState();
}

class _StarButtonState extends State<_StarButton> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final duration = zylvaniReduceMotionOf(context)
        ? Duration.zero
        : ZylvaniPrimitiveMotion.fast;

    final full = widget.displayRating >= widget.index;
    final half = !full && widget.displayRating >= widget.index - 0.5;
    final icon = full
        ? Icons.star_rounded
        : (half ? Icons.star_half_rounded : Icons.star_outline_rounded);
    final color = (full || half) ? colors.warn : colors.textSubtle;

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier,
      label: '${widget.index} ${widget.index == 1 ? 'star' : 'stars'}',
      button: widget.interactive,
      child: FocusableActionDetector(
        enabled: widget.interactive,
        mouseCursor: widget.interactive
            ? SystemMouseCursors.click
            : MouseCursor.defer,
        onShowHoverHighlight: widget.onHover,
        onShowFocusHighlight: (v) {
          if (_focused != v) setState(() => _focused = v);
        },
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              if (widget.interactive) widget.onTap();
              return null;
            },
          ),
        },
        child: KeyboardFocusRing(
          radius: BorderRadius.circular(ZylvaniPrimitiveRadius.pill),
          focused: _focused,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.interactive ? widget.onTap : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
              child: AnimatedScale(
                scale: widget.isHoverTarget ? 1.15 : 1.0,
                duration: duration,
                curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                child: Icon(icon, size: widget.iconSize, color: color),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
