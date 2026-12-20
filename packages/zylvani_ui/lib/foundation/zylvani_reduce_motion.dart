import 'package:flutter/widgets.dart';

/// True when the platform asks for reduced motion.
///
/// Honours both [MediaQueryData.disableAnimations] and
/// [MediaQueryData.accessibleNavigation], so widgets collapse decorative
/// animation for Reduce Motion and for screen-reader / switch-control users.
bool zylvaniReduceMotionOf(BuildContext context) {
  final data = MediaQuery.maybeOf(context);
  if (data == null) return false;
  return data.disableAnimations || data.accessibleNavigation;
}
