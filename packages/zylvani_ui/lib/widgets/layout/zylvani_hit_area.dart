import 'package:flutter/widgets.dart';

import '../../theme/tokens/breakpoints.dart';
import 'zylvani_layout.dart';

/// Minimum hit area below 720. The visual child may stay smaller.
const double kZylvaniCompactHitArea = 44;

/// Expands [child]'s tap target to [kZylvaniCompactHitArea] below 720.
class ZylvaniHitArea extends StatelessWidget {
  const ZylvaniHitArea({
    super.key,
    required this.child,
    this.min,
    this.childAlignment = AlignmentDirectional.centerStart,
  });

  final Widget child;
  final double? min;
  final AlignmentGeometry childAlignment;

  static bool of(BuildContext context) {
    return context.zylvaniWindowLayout.width < ZylvaniBreakpoints.compactMax;
  }

  @override
  Widget build(BuildContext context) {
    if (!of(context)) return child;
    final size = min ?? kZylvaniCompactHitArea;
    return ConstrainedBox(
      constraints: BoxConstraints(minWidth: size, minHeight: size),
      child: Align(alignment: childAlignment, child: child),
    );
  }
}
