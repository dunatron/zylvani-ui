import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../buttons/app_icon_button.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../overlays/key_cap.dart';
import 'zylvani_layout.dart';
import '../overlays/app_tooltip.dart';

/// Dense top chrome with leading slot, optional search trigger, and trailing actions.
class AppTopBar extends StatelessWidget {
  const AppTopBar({
    super.key,
    this.leading,
    this.leadingActions,
    this.actions,
    this.onSearchTap,
    this.searchHint = 'Search or jump to…',
    this.height,
  });

  final Widget? leading;

  /// Trailing cluster that sits before search. The environment switcher
  /// belongs here so the order is environment, search, then [actions].
  final List<Widget>? leadingActions;
  final List<Widget>? actions;
  final VoidCallback? onSearchTap;
  final String searchHint;

  /// Null uses the window size class (56 compact/medium, 48 expanded/large).
  final double? height;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final window = context.zylvaniWindowLayout;
    final compact = window.isCompact;
    final barHeight = height ?? window.topBarHeight;

    return Container(
      height: barHeight,
      decoration: BoxDecoration(
        color: colors.bgSidebar,
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      padding: EdgeInsets.only(left: spacing.s4, right: spacing.s3),
      child: Row(
        children: [
          if (leading != null) Expanded(child: leading!),
          if (leading == null) const Spacer(),
          if (leadingActions != null && leadingActions!.isNotEmpty) ...[
            _ActionRow(gap: spacing.s2, children: leadingActions!),
            SizedBox(width: spacing.s2),
          ],
          if (onSearchTap != null) ...[
            if (compact)
              AppIconButton(
                key: const ValueKey('shell-search'),
                icon: AppIcons.search,
                size: 18,
                onPressed: onSearchTap,
                tooltip: searchHint,
              )
            else
              _SearchTrigger(
                key: const ValueKey('shell-search'),
                hint: searchHint,
                onTap: onSearchTap!,
              ),
            SizedBox(width: spacing.s2),
          ],
          if (actions != null && actions!.isNotEmpty)
            _ActionRow(gap: spacing.s2, children: actions!),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({required this.children, required this.gap});

  final List<Widget> children;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) SizedBox(width: gap),
          children[i],
        ],
      ],
    );
  }
}

class _SearchTrigger extends StatelessWidget {
  const _SearchTrigger({super.key, required this.hint, required this.onTap});

  final String hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final type = context.zylvaniTypography;
    final shortcut = switch (defaultTargetPlatform) {
      TargetPlatform.macOS || TargetPlatform.iOS => 'Command K',
      TargetPlatform.android ||
      TargetPlatform.fuchsia ||
      TargetPlatform.linux ||
      TargetPlatform.windows => 'Ctrl K',
    };

    return AppTooltip(
      message: '$hint ($shortcut)',
      child: Material(
        color: colors.bgSurface,
        borderRadius: radii.smAll,
        child: InkWell(
          onTap: onTap,
          borderRadius: radii.smAll,
          child: Container(
            width: 210,
            height: 30,
            padding: const EdgeInsets.only(left: 12, right: 8),
            decoration: BoxDecoration(
              borderRadius: radii.smAll,
              border: Border.all(color: colors.border),
            ),
            child: Row(
              children: [
                Icon(AppIcons.search, size: 16, color: colors.fgSubtle),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    hint,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: type.labelSm.copyWith(
                      color: colors.fgSubtle,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                KeyCap(
                  parts: [KeyCap.modifierPart(), const KeyCapPart.text('K')],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
