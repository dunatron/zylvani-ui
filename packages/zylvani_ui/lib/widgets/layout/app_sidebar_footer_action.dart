import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../buttons/app_icon_button.dart';
import '../typography/app_text.dart';

/// Quiet row for [AppSidebar.footer]. Matches nav-item padding so the icon
/// lines up with the list above it.
class AppSidebarFooterAction extends StatelessWidget {
  const AppSidebarFooterAction({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.collapsed = false,
    this.selected = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final bool collapsed;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final fg = selected ? colors.fg : colors.fgMuted;
    if (collapsed) {
      return AppIconButton(
        icon: icon,
        tooltip: label,
        onPressed: onPressed,
      );
    }

    final spacing = context.zylvaniSpacing;
    final radii = context.zylvaniRadii;

    return Material(
      color: selected ? colors.stateSelected : Colors.transparent,
      borderRadius: radii.smAll,
      child: InkWell(
        onTap: onPressed,
        borderRadius: radii.smAll,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radii.smAll,
            ),
            child: Padding(
              padding: EdgeInsets.only(
                left: spacing.s3,
                right: spacing.s2,
                top: spacing.s2,
                bottom: spacing.s2,
              ),
              child: Row(
                children: [
                  Icon(icon, size: 18, color: fg),
                  SizedBox(width: spacing.s3),
                  Expanded(
                    child: AppText.body(
                      label,
                      color: fg,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
