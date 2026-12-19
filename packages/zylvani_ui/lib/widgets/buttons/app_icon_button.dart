import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../layout/zylvani_layout.dart';
import 'keyboard_focus_ring.dart';

/// Icon-only button with 44px minimum tap target.
class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    this.icon,
    this.iconWidget,
    required this.onPressed,
    required this.tooltip,
    this.size = 16,
    this.color,
    this.outlined = false,
    this.forcedStates,
    this.semanticsLabel,

    /// Stable walk locator, e.g. `issues-toolbar-more`.
    this.semanticsIdentifier,
  }) : assert(icon != null || iconWidget != null);

  final IconData? icon;
  final Widget? iconWidget;
  final VoidCallback? onPressed;
  final String tooltip;
  final double size;
  final Color? color;

  /// Bordered surface, used for the page More button.
  final bool outlined;

  /// Catalogue-only states (hover, focused, disabled).
  final Set<WidgetState>? forcedStates;

  /// Screen-reader label; defaults to [tooltip]. Icon-only buttons always
  /// announce a name (Explain at phone, UX prod 82ee285c).
  final String? semanticsLabel;

  /// Playwright walk id (kebab-case).
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final forced = forcedStates ?? const <WidgetState>{};
    final enabled = onPressed != null && !forced.contains(WidgetState.disabled);
    final hovered = forced.contains(WidgetState.hovered) && enabled;
    final showFocus = forced.contains(WidgetState.focused);
    final fg = color ?? (enabled ? colors.fgMuted : colors.fgSubtle);
    final target = context.zylvaniWindowLayout.minTouchTarget;
    final visual = outlined
        ? (context.zylvaniWindowLayout.touchFirst ? 44.0 : 32.0)
        : 32.0;
    // Hover fill on Material color — never foregroundDecoration.
    final fill = hovered ? colors.stateHover : Colors.transparent;
    final button = Material(
      color: fill,
      borderRadius: radii.smAll,
      child: InkWell(
        onTap: enabled ? onPressed : null,
        borderRadius: radii.smAll,
        hoverColor: context.zylvaniHoverEnabled ? null : Colors.transparent,
        focusColor: Colors.transparent,
        child: SizedBox(
          width: target,
          height: target,
          child: Center(
            child: DecoratedBox(
              decoration: outlined
                  ? BoxDecoration(
                      color: colors.bgSurface,
                      borderRadius: radii.smAll,
                      border: Border.all(color: colors.border),
                    )
                  : const BoxDecoration(),
              child: SizedBox(
                width: visual,
                height: visual,
                child: Center(
                  child: iconWidget != null
                      ? IconTheme(
                          data: IconThemeData(color: fg, size: size),
                          child: iconWidget!,
                        )
                      : Icon(
                          icon,
                          size: size,
                          color: fg,
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticsLabel ?? tooltip,
      identifier: semanticsIdentifier,
      child: Tooltip(
        message: tooltip,
        excludeFromSemantics: true,
        child: KeyboardFocusRing(
          radius: radii.smAll,
          forced: showFocus,
          child: button,
        ),
      ),
    );
  }
}
