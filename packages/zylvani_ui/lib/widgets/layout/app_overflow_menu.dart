import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../buttons/app_icon_button.dart';
import 'zylvani_popover.dart';

/// One command in [AppOverflowMenu].
class AppOverflowMenuItem {
  const AppOverflowMenuItem({
    required this.label,
    required this.onPressed,
    this.icon,
    this.iconWidget,
    this.danger = false,
    this.group,
    this.semanticsIdentifier,
  }) : assert(icon == null || iconWidget == null);

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Widget? iconWidget;
  final bool danger;
  final String? group;
  final String? semanticsIdentifier;
}

/// Designed More menu for [PageActionBar]. Uses [MenuAnchor], not a raw popup,
/// on the standard popover ([ZylvaniPopoverPanel]).
class AppOverflowMenu extends StatelessWidget {
  const AppOverflowMenu({
    super.key,
    required this.items,
    this.tooltip = 'More',
    this.outlined = true,
    this.triggerSemanticsIdentifier,
  });

  final List<AppOverflowMenuItem> items;
  final String tooltip;
  final String? triggerSemanticsIdentifier;

  /// Bordered surface for page chrome; dashboard tiles use plain icons.
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;

    return MenuAnchor(
      style: zylvaniPopoverMenuStyle,
      builder: (context, controller, child) {
        return AppIconButton(
          icon: AppIcons.moreHoriz,
          tooltip: tooltip,
          outlined: outlined,
          semanticsIdentifier: triggerSemanticsIdentifier,
          onPressed: () {
            if (controller.isOpen) {
              controller.close();
            } else {
              controller.open();
            }
          },
        );
      },
      menuChildren: [
        ZylvaniPopoverPanel(
          child: IntrinsicWidth(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  if (i > 0 &&
                      items[i].group != null &&
                      items[i].group != items[i - 1].group)
                    const Divider(),
                  _MenuRow(
                    item: items[i],
                    colors: colors,
                    spacing: spacing,
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  static Widget? leading(AppOverflowMenuItem item, ZylvaniColors colors) {
    final color = item.danger ? colors.danger : colors.fgMuted;
    if (item.iconWidget != null) {
      return IconTheme(
        data: IconThemeData(color: color, size: 18),
        child: SizedBox(width: 18, height: 18, child: item.iconWidget),
      );
    }
    if (item.icon != null) {
      return Icon(item.icon, size: 18, color: color);
    }
    return null;
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.item,
    required this.colors,
    required this.spacing,
  });

  final AppOverflowMenuItem item;
  final ZylvaniColors colors;
  final ZylvaniSpacing spacing;

  @override
  Widget build(BuildContext context) {
    final id = item.semanticsIdentifier;
    final button = MenuItemButton(
      onPressed: item.onPressed,
      leadingIcon: AppOverflowMenu.leading(item, colors),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: spacing.s1),
        child: Text(
          item.label,
          style: item.danger ? TextStyle(color: colors.danger) : null,
        ),
      ),
    );
    if (id == null) return button;
    return Semantics(
      button: true,
      label: item.label,
      identifier: id,
      onTap: item.onPressed,
      child: ExcludeSemantics(child: button),
    );
  }
}
