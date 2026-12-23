import 'package:flutter/material.dart';

import 'zylvani_layout.dart';

/// Page gutters around a non-sliver body. Content stretches — there is no
/// max-width.
class ContentConstraints extends StatelessWidget {
  const ContentConstraints({
    super.key,
    required this.child,
    this.padding,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding ?? context.zylvaniPagePaddingH,
      child: child,
    );
  }
}
