import 'package:flutter/material.dart';

import '../../theme/zylvani_tokens.dart';

/// One dashboard widget: header 44, padding 16, independent loading and
/// error, stale badge, and edit mode (dashed border, grip, resize corner).
class WidgetFrame extends StatelessWidget {
  const WidgetFrame({
    super.key,
    required this.title,
    required this.child,
    this.loading = false,
    this.error,
    this.onRetry,
    this.stale = false,
    this.editing = false,
    this.actions = const [],
    this.height,
  });

  final String title;
  final Widget child;
  final bool loading;
  final String? error;
  final VoidCallback? onRetry;
  final bool stale;
  final bool editing;
  final List<Widget> actions;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final c = context.tColors;
    final t = context.tText;
    Widget body;
    if (loading) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final f in const [0.4, 0.9, 0.7])
            FractionallySizedBox(
              widthFactor: f,
              child: Container(
                height: 12,
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: c.skeletonBase,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
        ],
      );
    } else if (error != null) {
      body = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, color: c.dangerFg, size: 20),
            const SizedBox(height: 6),
            Text(
              error!,
              textAlign: TextAlign.center,
              style: t.body.copyWith(color: c.fgMuted),
            ),
            if (onRetry != null)
              TextButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      );
    } else {
      body = child;
    }
    final frame = Container(
      height: height,
      decoration: BoxDecoration(
        color: c.bgSurface,
        border: editing ? null : Border.all(color: c.border),
        borderRadius: BorderRadius.circular(context.tRadii.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 44,
            child: Padding(
              padding: const EdgeInsets.only(left: 16, right: 8),
              child: Row(
                children: [
                  if (editing) ...[
                    Icon(Icons.drag_indicator, size: 16, color: c.fgSubtle),
                    const SizedBox(width: 4),
                  ],
                  Expanded(
                    child: Text(
                      title,
                      overflow: TextOverflow.ellipsis,
                      style: t.title.copyWith(color: c.fg),
                    ),
                  ),
                  if (stale)
                    Tooltip(
                      message: 'Data may be out of date',
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: c.warningSoft,
                          border: Border.all(color: c.warningBorder),
                          borderRadius: BorderRadius.circular(
                            context.tRadii.xs,
                          ),
                        ),
                        child: Text(
                          'Stale',
                          style: t.captionStrong.copyWith(color: c.warningFg),
                        ),
                      ),
                    ),
                  ...actions,
                ],
              ),
            ),
          ),
          if (height == null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: body,
            )
          else
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: body,
              ),
            ),
        ],
      ),
    );
    if (!editing) return frame;
    return RepaintBoundary(child: CustomPaint(
      foregroundPainter: _DashedBorder(
        color: c.borderStrong,
        radius: context.tRadii.md,
      ),
      child: Stack(
        children: [
          frame,
          Positioned(
            right: 2,
            bottom: 2,
            child: Icon(Icons.south_east, size: 14, color: c.fgSubtle),
          ),
        ],
      ),
    ));
  }
}

class _DashedBorder extends CustomPainter {
  _DashedBorder({required this.color, required this.radius});
  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 8) {
        canvas.drawPath(m.extractPath(d, d + 4), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorder old) => old.color != color;
}
