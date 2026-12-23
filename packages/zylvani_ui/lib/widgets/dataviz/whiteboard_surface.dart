import 'package:flutter/material.dart';

import '../../theme/zylvani_tokens.dart';

enum StickyTone { neutral, accent, warning, success, danger, ai }

/// Dotted 24 px canvas background for whiteboards. Wrap content in an
/// `InteractiveViewer`; provide a list view for screen readers alongside.
class WhiteboardSurface extends StatelessWidget {
  const WhiteboardSurface({super.key, required this.child, this.spacing = 24});
  final Widget child;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final c = context.tColors;
    return RepaintBoundary(
      child: CustomPaint(
        painter: _Dots(color: c.borderStrong, spacing: spacing),
        child: child,
      ),
    );
  }
}

class _Dots extends CustomPainter {
  _Dots({required this.color, required this.spacing});
  final Color color;
  final double spacing;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color;
    for (var x = spacing / 2; x < size.width; x += spacing) {
      for (var y = spacing / 2; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), 1, p);
      }
    }
  }

  @override
  bool shouldRepaint(_Dots old) => old.color != color || old.spacing != spacing;
}

/// Sticky note in semantic soft colours.
class StickyNote extends StatelessWidget {
  const StickyNote({
    super.key,
    required this.text,
    this.tone = StickyTone.warning,
    this.author,
  });
  final String text;
  final StickyTone tone;
  final String? author;

  @override
  Widget build(BuildContext context) {
    final c = context.tColors;
    final t = context.tText;
    final (bg, border) = switch (tone) {
      StickyTone.neutral => (c.bgMuted, c.border),
      StickyTone.accent => (c.accentSoft, c.accentBorder),
      StickyTone.warning => (c.warningSoft, c.warningBorder),
      StickyTone.success => (c.successSoft, c.successBorder),
      StickyTone.danger => (c.dangerSoft, c.dangerBorder),
      StickyTone.ai => (c.aiSoft, c.aiBorder),
    };
    return Container(
      width: 180,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(context.tRadii.sm),
        boxShadow: context.tElevation.e1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(text, style: t.body.copyWith(color: c.fg)),
          if (author != null) ...[
            const SizedBox(height: 8),
            Text(author!, style: t.caption.copyWith(color: c.fgMuted)),
          ],
        ],
      ),
    );
  }
}

/// Named live cursor for presence.
class PresenceCursor extends StatelessWidget {
  const PresenceCursor({super.key, required this.name, required this.color});
  final String name;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.navigation, size: 16, color: color),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(context.tRadii.xs),
          ),
          child: Text(
            name,
            style: context.tText.captionStrong.copyWith(
              color: context.tColors.fgOnAccent,
            ),
          ),
        ),
      ],
    );
  }
}
