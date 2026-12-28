import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_typography.dart';

/// Key and value shown as one quiet chip. Values stay verbatim.
class TagChip extends StatelessWidget {
  const TagChip({super.key, required this.labelKey, required this.value});

  final String labelKey;
  final String value;

  static const double _hPad = 6;
  static const double _gap = 4;

  double _measure(
    String text,
    TextStyle style,
    TextScaler scaler,
    TextDirection direction,
  ) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: direction,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final type = context.zylvaniTypography;
    final keyStyle = type.caption.copyWith(color: colors.fgSubtle);
    final valueStyle = type.monoSm.copyWith(color: colors.fg);

    return LayoutBuilder(
      builder: (context, constraints) {
        double? keyMax;
        double? valueMax;
        // Inside a bounded parent (Wrap, Column, constrained slot) cap the
        // labels only when they would not fit, so the chip keeps its natural
        // width whenever the content fits and ellipsizes instead of
        // overflowing when it does not. Unbounded parents (horizontal
        // scroll) keep the intrinsic width.
        if (constraints.hasBoundedWidth) {
          final scaler = MediaQuery.textScalerOf(context);
          final direction = Directionality.of(context);
          final keyWidth = _measure(labelKey, keyStyle, scaler, direction);
          final valueWidth = _measure(value, valueStyle, scaler, direction);
          final available = constraints.maxWidth - _hPad * 2 - _gap;
          if (keyWidth + valueWidth > available && available > 0) {
            final half = available / 2;
            if (keyWidth <= half) {
              keyMax = keyWidth;
              valueMax = available - keyWidth;
            } else if (valueWidth <= half) {
              valueMax = valueWidth;
              keyMax = available - valueWidth;
            } else {
              keyMax = half;
              valueMax = half;
            }
          }
        }

        Widget label(String text, TextStyle style, double? maxWidth) {
          final child = Text(
            text,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            style: style,
          );
          if (maxWidth == null) return child;
          return ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: child,
          );
        }

        return DecoratedBox(
          decoration: BoxDecoration(
            color: colors.bgMuted,
            borderRadius: context.zylvaniRadii.xsAll,
            border: Border.all(color: colors.border),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: _hPad),
            child: ConstrainedBox(
              // 20 px tall at 1x text, grows with the labels at larger scales.
              constraints: const BoxConstraints(minHeight: 20),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  label(labelKey, keyStyle, keyMax),
                  const SizedBox(width: _gap),
                  label(value, valueStyle, valueMax),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
