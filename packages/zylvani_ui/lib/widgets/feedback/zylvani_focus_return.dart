import 'package:flutter/material.dart';

import '../../foundation/zylvani_reduce_motion.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/zylvani_tokens.dart';

/// Brief accent outline on the control that opened an overlay, after it closes.
void flashZylvaniFocus(FocusNode? node) {
  final context = node?.context;
  if (context == null || !context.mounted) return;
  final box = context.findRenderObject();
  if (box is! RenderBox || !box.attached || !box.hasSize) return;
  final overlay = Overlay.maybeOf(context);
  if (overlay == null) return;
  final rect = box.localToGlobal(Offset.zero) & box.size;
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (overlayContext) {
      final colors = overlayContext.zylvaniColors;
      return Positioned(
        left: rect.left,
        top: rect.top,
        width: rect.width,
        height: rect.height,
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: overlayContext.zylvaniRadii.smBr,
              border: Border.all(color: colors.accent, width: 2),
            ),
          ),
        ),
      );
    },
  );
  overlay.insert(entry);
  final hold = zylvaniReduceMotionOf(context)
      ? Duration.zero
      : ZylvaniMotion.standardMotion.slow;
  Future<void>.delayed(hold, () {
    if (entry.mounted) entry.remove();
  });
}
