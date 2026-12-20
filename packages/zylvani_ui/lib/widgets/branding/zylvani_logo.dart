import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../src/theme/zylvani_theme.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../typography/app_text.dart';

/// Zylvani "Zeta" brand mark: rounded leaning Z rotated -6 degrees with a
/// accent dot, matching zylvani.com's canonical SVG geometry
/// (64x64 viewBox: M15 15 H49 L15 49 H49, strokeWidth 10, dot at 50.5, 13.2 r 5).
class ZylvaniMark extends StatelessWidget {
  const ZylvaniMark({
    super.key,
    this.size = 24,
    this.strokeColor,
    this.dotColor,
    this.semanticsIdentifier,
  });

  final double size;

  /// Stroke color for the Z glyph. Defaults to [ZylvaniSemanticColors.text].
  final Color? strokeColor;

  /// Fill color for the accent dot. Defaults to [ZylvaniSemanticColors.accent].
  final Color? dotColor;

  /// Optional automation identifier for Maestro / Marionette.
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final colors = ZylvaniTheme.of(context).colors;
    return Semantics(
      identifier: semanticsIdentifier,
      label: 'Zylvani',
      image: true,
      child: SizedBox(
        width: size,
        height: size,
        child: RepaintBoundary(child: CustomPaint(
          painter: _ZetaMarkPainter(
            strokeColor: strokeColor ?? colors.text,
            dotColor: dotColor ?? colors.accent,
          ),
        )),
      ),
    );
  }
}

class _ZetaMarkPainter extends CustomPainter {
  const _ZetaMarkPainter({
    required this.strokeColor,
    required this.dotColor,
  });

  final Color strokeColor;
  final Color dotColor;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width, size.height) / 64.0;
    canvas.save();
    canvas.scale(scale, scale);

    // Leaning Z rotated -6 degrees around (32, 32).
    canvas.save();
    canvas.translate(32.0, 32.0);
    canvas.rotate(-6.0 * math.pi / 180.0);
    canvas.translate(-32.0, -32.0);

    final path = Path()
      ..moveTo(15.0, 15.0)
      ..lineTo(49.0, 15.0)
      ..lineTo(15.0, 49.0)
      ..lineTo(49.0, 49.0);

    final strokePaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10.0
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    canvas.drawPath(path, strokePaint);
    canvas.restore();

    // Cobalt dot at (50.5, 13.2), radius 5.
    final dotPaint = Paint()
      ..color = dotColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    canvas.drawCircle(const Offset(50.5, 13.2), 5.0, dotPaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(_ZetaMarkPainter oldDelegate) =>
      oldDelegate.strokeColor != strokeColor ||
      oldDelegate.dotColor != dotColor;
}

/// Brand lockup: [ZylvaniMark] plus optional "Zylvani" wordmark (and optional
/// product suffix such as "Desk" or "Build").
class ZylvaniLogo extends StatelessWidget {
  const ZylvaniLogo({
    super.key,
    this.size = 24,
    this.showWordmark = true,
    this.productName,
    this.strokeColor,
    this.dotColor,
    this.wordmarkAsDisplay = false,
  });

  final double size;
  final bool showWordmark;
  final String? productName;
  final Color? strokeColor;
  final Color? dotColor;
  final bool wordmarkAsDisplay;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final typography = context.zylvaniTypography;

    final mark = ZylvaniMark(
      size: size,
      strokeColor: strokeColor,
      dotColor: dotColor,
    );

    if (!showWordmark) return mark;

    final wordmark = wordmarkAsDisplay
        ? AppText.display('Zylvani')
        : Text(
            'Zylvani',
            style: typography.heading.copyWith(
              color: colors.text,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.3,
            ),
          );

    // Scale the wordmark down (never up) when the lockup is narrower than its
    // intrinsic width, e.g. 2x text in a compact sidebar, so it never overflows.
    // Only when the incoming width is bounded; an unbounded parent (a
    // horizontal scroll view) keeps the intrinsic lockup.
    return LayoutBuilder(
      builder: (context, constraints) {
        final bounded = constraints.maxWidth.isFinite;
        Widget fit(Widget child) => bounded
            ? Flexible(
                fit: FlexFit.loose,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: child,
                ),
              )
            : child;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            mark,
            const SizedBox(width: 8),
            fit(wordmark),
        if (productName != null && productName!.isNotEmpty) ...[
          const SizedBox(width: 6),
              fit(
                Text(
                  productName!,
                  maxLines: 1,
                  style: typography.heading.copyWith(
                    color: colors.textMuted,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
