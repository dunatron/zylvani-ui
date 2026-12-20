import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../layout/zylvani_layout.dart';
import 'keyboard_focus_ring.dart';
import '../overlays/app_tooltip.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// Icon-only button with 44px minimum tap target, distinct hover/pressed/focus
/// states, and smooth token-driven transitions.
class AppIconButton extends StatefulWidget {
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

  /// Catalogue-only states (hover, pressed, focused, disabled).
  final Set<WidgetState>? forcedStates;

  /// Screen-reader label; defaults to [tooltip].
  final String? semanticsLabel;

  /// Playwright walk id (kebab-case).
  final String? semanticsIdentifier;

  @override
  State<AppIconButton> createState() => _AppIconButtonState();
}

class _AppIconButtonState extends State<AppIconButton> {
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final zTheme = ZylvaniTheme.of(context);
    final sem = zTheme.colors;
    final colors = context.zylvaniColors;
    final reducedMotion = zylvaniReduceMotionOf(context);
    final forced = widget.forcedStates ?? const <WidgetState>{};

    final enabled =
        widget.onPressed != null && !forced.contains(WidgetState.disabled);
    final hovered =
        enabled && (_hovered || forced.contains(WidgetState.hovered));
    final pressed =
        enabled && (_pressed || forced.contains(WidgetState.pressed));
    final forcedFocus = forced.contains(WidgetState.focused);

    final fg =
        widget.color ??
        (!enabled
            ? colors.fgSubtle
            : (hovered || pressed ? colors.fg : colors.fgMuted));
    final target = context.zylvaniWindowLayout.minTouchTarget;
    final visual = widget.outlined
        ? (context.zylvaniWindowLayout.touchFirst ? 44.0 : 32.0)
        : 32.0;
    final radius = BorderRadius.circular(zTheme.button.radius);
    final duration = reducedMotion
        ? Duration.zero
        : ZylvaniPrimitiveMotion.fast;

    final Color fill;
    if (!enabled) {
      fill = widget.outlined ? colors.bgMuted : Colors.transparent;
    } else if (pressed) {
      fill = Color.alphaBlend(sem.hoverOverlay, sem.raised);
    } else if (hovered) {
      fill = sem.hoverOverlay;
    } else {
      fill = Colors.transparent;
    }

    final Color? borderColor = widget.outlined
        ? (!enabled
              ? colors.border
              : pressed
              ? sem.focusRingAlpha
              : hovered
              ? sem.borderStrong
              : sem.ringInteractive)
        : null;

    final visualBox = AnimatedScale(
      scale: (pressed && !reducedMotion) ? 0.94 : 1.0,
      duration: duration,
      curve: ZylvaniPrimitiveMotion.emphasizedCurve,
      child: AnimatedContainer(
        duration: duration,
        curve: ZylvaniPrimitiveMotion.emphasizedCurve,
        width: visual,
        height: visual,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: radius,
          border: borderColor == null ? null : Border.all(color: borderColor),
        ),
        child: Center(
          child: widget.iconWidget != null
              ? IconTheme(
                  data: IconThemeData(color: fg, size: widget.size),
                  child: widget.iconWidget!,
                )
              : Icon(widget.icon, size: widget.size, color: fg),
        ),
      ),
    );

    final interactive = FocusableActionDetector(
      enabled: enabled,
      onShowHoverHighlight: (v) {
        if (_hovered != v) setState(() => _hovered = v);
      },
      onFocusChange: (v) {
        if (_focused != v) setState(() => _focused = v);
      },
      mouseCursor: enabled
          ? SystemMouseCursors.click
          : SystemMouseCursors.forbidden,
      shortcuts: const <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
      },
      actions: <Type, Action<Intent>>{
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            if (enabled) widget.onPressed?.call();
            return null;
          },
        ),
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? widget.onPressed : null,
        onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
        onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
        child: SizedBox(
          width: target,
          height: target,
          child: Center(
            child: KeyboardFocusRing(
              radius: radius,
              forced: forcedFocus,
              focused: _focused && enabled,
              child: visualBox,
            ),
          ),
        ),
      ),
    );

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticsLabel ?? widget.tooltip,
      identifier: widget.semanticsIdentifier,
      child: AppTooltip(message: widget.tooltip, child: interactive),
    );
  }
}
