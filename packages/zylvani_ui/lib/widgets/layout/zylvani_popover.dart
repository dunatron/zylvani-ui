import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/zylvani_tokens.dart';

/// The standard popover (#328): 1px border token, md radius, bgRaised and
/// the shared e2 shadow, with the Material menu shadow off.
///
/// The theme's `menuTheme` / `popupMenuTheme` / `dropdownMenuTheme` already
/// give every menu the border, radius and the e2 shadow mapped onto Material
/// elevation ([zylvaniMenuShadow]), so no menu can grow the heavy M3 shadow
/// back. A [MenuAnchor] that draws its own surface passes
/// [zylvaniPopoverMenuStyle] (Material shadow off) and wraps its children in
/// a [ZylvaniPopoverPanel], which paints e2 exactly.
const zylvaniPopoverMenuStyle = MenuStyle(
  backgroundColor: WidgetStatePropertyAll<Color>(Colors.transparent),
  surfaceTintColor: WidgetStatePropertyAll<Color>(Colors.transparent),
  shadowColor: WidgetStatePropertyAll<Color>(Colors.transparent),
  elevation: WidgetStatePropertyAll<double>(0),
  padding: WidgetStatePropertyAll<EdgeInsetsGeometry>(EdgeInsets.zero),
  side: WidgetStatePropertyAll<BorderSide>(BorderSide.none),
  shape: WidgetStatePropertyAll<OutlinedBorder>(RoundedRectangleBorder()),
);

/// The popover surface for [zylvaniPopoverMenuStyle] menus.
class ZylvaniPopoverPanel extends StatelessWidget {
  const ZylvaniPopoverPanel({
    super.key,
    required this.child,
    this.padding,
    this.maxWidth,
    this.shadowRoom = true,
  });

  final Widget child;

  /// Inside the border. Defaults to a menu's s1 vertical inset.
  final EdgeInsetsGeometry? padding;
  final double? maxWidth;

  /// Pads the panel so its e2 shadow fits inside a menu overlay. Off for a
  /// popover that sits in its own positioned overlay (a follower or Stack).
  final bool shadowRoom;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final spacing = context.zylvaniSpacing;
    Widget panel = DecoratedBox(
      key: const ValueKey('zylvani-popover'),
      decoration: BoxDecoration(
        color: colors.bgRaised,
        borderRadius: radii.mdAll,
        border: Border.all(color: colors.border),
        boxShadow: context.zylvaniElevation.e2,
      ),
      child: ClipRRect(
        borderRadius: radii.mdAll,
        child: Material(
          type: MaterialType.transparency,
          child: Padding(
            padding: padding ?? EdgeInsets.symmetric(vertical: spacing.s1),
            child: child,
          ),
        ),
      ),
    );
    if (maxWidth != null) {
      panel = ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth!),
        child: panel,
      );
    }
    if (!shadowRoom) return panel;
    // Room for the shadow inside the menu overlay.
    return Padding(
      padding: EdgeInsets.fromLTRB(
        spacing.s2,
        spacing.s1,
        spacing.s2,
        spacing.s3,
      ),
      child: panel,
    );
  }
}
