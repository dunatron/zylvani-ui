import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import 'keyboard_focus_ring.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// Reusable interactive surface primitive that unifies hover, press,
/// keyboard focus-visible, selected, and disabled states with smooth
/// token-driven transitions and zero Material inkwell floods.
///
/// Designed for interactive cards, list rows, filter pills, nav items,
/// and clickable tiles. Respects [zylvaniReduceMotionOf].
class ZylvaniInteractiveSurface extends StatefulWidget {
  const ZylvaniInteractiveSurface({
    super.key,
    required this.child,
    this.onTap,
    this.enabled = true,
    this.selected = false,
    this.borderRadius,
    this.padding,
    this.restingColor,
    this.hoverColor,
    this.pressedColor,
    this.selectedColor,
    this.disabledColor,
    this.restingBorderColor,
    this.hoverBorderColor,
    this.pressedBorderColor,
    this.selectedBorderColor,
    this.disabledBorderColor,
    this.borderWidth = 1.0,
    this.showTopHighlight = false,
    this.pressScale = 0.985,
    this.shadows,
    this.hoverShadows,
    this.cursor,
    this.disabledCursor = SystemMouseCursors.basic,
    this.focusNode,
    this.autofocus = false,
    this.forcedStates,
    this.semanticLabel,
    this.semanticHint,
    this.semanticValue,
    this.semanticButton = true,
    this.semanticToggled,
    this.semanticChecked,
    this.semanticsIdentifier,
    this.onHoverChanged,
    this.duration = ZylvaniPrimitiveMotion.fast,
    this.curve = ZylvaniPrimitiveMotion.emphasizedCurve,
  });

  final Widget child;
  final VoidCallback? onTap;
  final bool enabled;
  final bool selected;
  final BorderRadius? borderRadius;
  final EdgeInsetsGeometry? padding;

  final Color? restingColor;
  final Color? hoverColor;
  final Color? pressedColor;
  final Color? selectedColor;
  final Color? disabledColor;

  final Color? restingBorderColor;
  final Color? hoverBorderColor;
  final Color? pressedBorderColor;
  final Color? selectedBorderColor;
  final Color? disabledBorderColor;

  final double borderWidth;

  /// Paints a subtle 1px dark-mode top inner highlight from
  /// [ZylvaniElevation.topHighlight] for raised/floating surfaces.
  final bool showTopHighlight;

  /// Subtle tactile scale on pointer down (1.0 disables scaling).
  final double pressScale;

  final List<BoxShadow>? shadows;
  final List<BoxShadow>? hoverShadows;

  final MouseCursor? cursor;
  final MouseCursor disabledCursor;
  final FocusNode? focusNode;
  final bool autofocus;

  /// Deterministic state overrides for design-system state matrices & tests.
  final Set<WidgetState>? forcedStates;

  final String? semanticLabel;
  final String? semanticHint;
  final String? semanticValue;
  final bool semanticButton;
  final bool? semanticToggled;
  final bool? semanticChecked;
  final String? semanticsIdentifier;
  final ValueChanged<bool>? onHoverChanged;

  /// Transition duration for background, border, and shadow changes.
  final Duration duration;

  /// Transition curve for background, border, and shadow changes.
  final Curve curve;

  @override
  State<ZylvaniInteractiveSurface> createState() =>
      _ZylvaniInteractiveSurfaceState();
}

class _ZylvaniInteractiveSurfaceState extends State<ZylvaniInteractiveSurface> {
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;

  bool get _isEnabled {
    final forced = widget.forcedStates ?? const <WidgetState>{};
    if (forced.contains(WidgetState.disabled)) return false;
    return widget.enabled && widget.onTap != null;
  }

  void _setHovered(bool value) {
    if (_hovered == value) return;
    setState(() => _hovered = value);
    widget.onHoverChanged?.call(value);
  }

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  void _activate() {
    if (!_isEnabled) return;
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final radii = theme.radii;
    final reducedMotion = zylvaniReduceMotionOf(context);
    final forced = widget.forcedStates ?? const <WidgetState>{};

    final enabled = _isEnabled;
    final selected = widget.selected || forced.contains(WidgetState.selected);
    final hovered =
        enabled && (_hovered || forced.contains(WidgetState.hovered));
    final pressed =
        enabled && (_pressed || forced.contains(WidgetState.pressed));
    final showForcedFocus = forced.contains(WidgetState.focused);

    final radius = widget.borderRadius ?? BorderRadius.circular(radii.md);

    final defaultRestingBg = colors.surface;
    final defaultHoverBg = colors.raised;
    final defaultPressedBg = Color.alphaBlend(
      colors.accent.withValues(
        alpha: theme.brightness == Brightness.dark ? 0.08 : 0.06,
      ),
      colors.raised,
    );
    final defaultSelectedBg = colors.raised;
    final defaultDisabledBg = colors.muted;

    final Color bg;
    if (!enabled) {
      bg = widget.disabledColor ?? defaultDisabledBg;
    } else if (pressed) {
      bg = widget.pressedColor ?? defaultPressedBg;
    } else if (selected && hovered) {
      bg = Color.alphaBlend(
        colors.text.withValues(
          alpha: theme.brightness == Brightness.dark ? 0.04 : 0.03,
        ),
        widget.selectedColor ?? defaultSelectedBg,
      );
    } else if (selected) {
      bg = widget.selectedColor ?? defaultSelectedBg;
    } else if (hovered) {
      bg = widget.hoverColor ?? defaultHoverBg;
    } else {
      bg = widget.restingColor ?? defaultRestingBg;
    }

    final Color borderColor;
    if (!enabled) {
      borderColor = widget.disabledBorderColor ?? colors.border;
    } else if (pressed) {
      borderColor =
          widget.pressedBorderColor ??
          (selected ? colors.accent : colors.borderStrong);
    } else if (selected) {
      borderColor = widget.selectedBorderColor ?? colors.accent;
    } else if (hovered) {
      borderColor = widget.hoverBorderColor ?? colors.borderStrong;
    } else {
      borderColor = widget.restingBorderColor ?? colors.border;
    }

    final duration = reducedMotion ? Duration.zero : widget.duration;
    final scale = (pressed && !reducedMotion) ? widget.pressScale : 1.0;

    final activeShadows = (hovered && widget.hoverShadows != null)
        ? widget.hoverShadows
        : widget.shadows;

    Widget content = AnimatedContainer(
      duration: duration,
      curve: widget.curve,
      padding: widget.padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: radius,
        border: widget.borderWidth > 0
            ? Border.all(color: borderColor, width: widget.borderWidth)
            : null,
        boxShadow: activeShadows,
      ),
      foregroundDecoration:
          widget.showTopHighlight &&
              theme.brightness == Brightness.dark &&
              enabled
          ? BoxDecoration(
              borderRadius: radius,
              border: Border(
                top: BorderSide(color: theme.elevation.topHighlight, width: 1),
              ),
            )
          : null,
      child: widget.child,
    );

    if (widget.pressScale != 1.0) {
      content = AnimatedScale(
        scale: scale,
        duration: reducedMotion ? Duration.zero : theme.motion.fast,
        curve: widget.curve,
        child: content,
      );
    }

    final interactive = FocusableActionDetector(
      enabled: enabled,
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      onShowHoverHighlight: _setHovered,
      onFocusChange: (v) {
        if (_focused != v) setState(() => _focused = v);
      },
      mouseCursor: enabled
          ? (widget.cursor ?? SystemMouseCursors.click)
          : widget.disabledCursor,
      shortcuts: const <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
      },
      actions: <Type, Action<Intent>>{
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            _activate();
            return null;
          },
        ),
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? _activate : null,
        onTapDown: enabled ? (_) => _setPressed(true) : null,
        onTapUp: enabled ? (_) => _setPressed(false) : null,
        onTapCancel: enabled ? () => _setPressed(false) : null,
        child: KeyboardFocusRing(
          radius: radius,
          forced: showForcedFocus,
          focused: _focused && enabled,
          child: content,
        ),
      ),
    );

    if (widget.semanticLabel != null ||
        widget.semanticButton ||
        widget.semanticsIdentifier != null ||
        widget.semanticToggled != null ||
        widget.semanticChecked != null) {
      return ZylvaniTestSemantics(
        identifier: widget.semanticsIdentifier,
        label: widget.semanticLabel,
        hint: widget.semanticHint,
        value: widget.semanticValue,
        button: widget.semanticButton,
        enabled: enabled,
        selected: selected,
        toggled: widget.semanticToggled,
        checked: widget.semanticChecked,
        child: interactive,
      );
    }
    return interactive;
  }
}
