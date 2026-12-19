import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../foundation/zylvani_layout_size.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/zylvani_tokens.dart';
import '../layout/zylvani_hit_area.dart';
import '../layout/zylvani_layout.dart';
import 'app_button_variant.dart';
import 'keyboard_focus_ring.dart';

/// Themed button with primary / secondary / ghost / danger / AI variants.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.size = AppButtonSize.md,
    this.icon,
    this.iconWidget,
    this.expanded = false,
    this.loading = false,
    this.forcedStates,
    this.onSplit,
    this.semanticLabel,
    this.splitSemanticLabel = 'More options',
    this.focusNode,
    this.minHeight,

    /// Stable walk locator on web (`flt-semantics-identifier`), e.g.
    /// `auth-sign-in-submit`.
    this.semanticsIdentifier,
  }) : assert(icon == null || iconWidget == null);

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final AppButtonSize size;
  final IconData? icon;
  final Widget? iconWidget;
  final bool expanded;
  final bool loading;
  final Set<WidgetState>? forcedStates;

  /// Opens the joined chevron. The pair shares one outer radius.
  final VoidCallback? onSplit;

  /// What a screen reader says for the main part; defaults to [label].
  final String? semanticLabel;

  /// What a screen reader says for the split chevron.
  final String splitSemanticLabel;

  final FocusNode? focusNode;

  /// When set, used instead of the size's usual height.
  /// Prefer [AppButtonSize.compact] (rowCompact / 36) over a 36px
  /// [minHeight] override for toolbar rows.
  final double? minHeight;

  /// Playwright / accessibility walk id (kebab-case), e.g.
  /// `auth-sign-in-submit`.
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final spacing = context.zylvaniSpacing;
    final typography = context.zylvaniTypography;
    final forced = forcedStates ?? const <WidgetState>{};
    final minHeight = this.minHeight ?? _minHeight(context, spacing);
    final outer = radii.smAll;

    Widget face({
      required VoidCallback? tap,
      required bool chevron,
      required String spoken,
    }) {
      return _ButtonFace(
        label: chevron ? '' : label,
        spoken: spoken,
        onPressed: tap,
        variant: variant,
        size: size,
        icon: chevron ? AppIcons.expandMore : icon,
        iconWidget: chevron ? null : iconWidget,
        expanded: expanded && !chevron,
        loading: chevron ? false : loading,
        forced: forced,
        minHeight: minHeight,
        colors: colors,
        radii: radii,
        spacing: spacing,
        typography: typography,
        square: onSplit != null,
        iconOnly: chevron,
        focusNode: chevron ? null : focusNode,
        semanticsIdentifier: chevron ? null : semanticsIdentifier,
      );
    }

    final main = face(
      tap: loading ? null : onPressed,
      chevron: false,
      spoken: loading ? 'Loading' : (semanticLabel ?? label),
    );
    if (onSplit == null) return main;

    final divider = switch (variant) {
      AppButtonVariant.primary ||
      AppButtonVariant.danger => colors.fgOnAccent.withValues(alpha: 0.35),
      AppButtonVariant.secondary ||
      AppButtonVariant.ghost ||
      AppButtonVariant.dangerQuiet ||
      AppButtonVariant.ai => colors.border,
    };
    return ClipRRect(
      borderRadius: outer,
      child: IntrinsicHeight(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            main,
            ColoredBox(color: divider, child: const SizedBox(width: 1)),
            face(
              tap: onSplit,
              chevron: true,
              spoken: splitSemanticLabel,
            ),
          ],
        ),
      ),
    );
  }

  double _minHeight(BuildContext context, ZylvaniSpacing spacing) {
    final control = switch (size) {
      AppButtonSize.sm => ZylvaniControlSize.sm,
      AppButtonSize.md => ZylvaniControlSize.md,
      AppButtonSize.compact => ZylvaniControlSize.compact,
      AppButtonSize.lg => ZylvaniControlSize.lg,
    };
    final visual = switch (size) {
      AppButtonSize.sm => spacing.controlSm,
      AppButtonSize.md => spacing.controlMd,
      AppButtonSize.compact => spacing.rowCompact,
      AppButtonSize.lg => spacing.controlLg,
    };
    final touch = context.zylvaniTouchInput;
    final height = touch
        ? context.zylvaniWindowLayout.controlHeight(control)
        : visual;
    if (context.zylvaniWindowLayout.isCompact &&
        height < kZylvaniCompactHitArea) {
      return kZylvaniCompactHitArea;
    }
    return height;
  }
}

class _ButtonFace extends StatelessWidget {
  const _ButtonFace({
    required this.label,
    required this.spoken,
    required this.onPressed,
    required this.variant,
    required this.size,
    required this.icon,
    required this.iconWidget,
    required this.expanded,
    required this.loading,
    required this.forced,
    required this.minHeight,
    required this.colors,
    required this.radii,
    required this.spacing,
    required this.typography,
    required this.square,
    required this.iconOnly,
    this.focusNode,
    this.semanticsIdentifier,
  });

  final String label;
  final String spoken;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final AppButtonSize size;
  final IconData? icon;
  final Widget? iconWidget;
  final bool expanded;
  final bool loading;
  final Set<WidgetState> forced;
  final double minHeight;
  final ZylvaniColors colors;
  final ZylvaniRadii radii;
  final ZylvaniSpacing spacing;
  final ZylvaniTypography typography;
  final bool square;
  final bool iconOnly;
  final FocusNode? focusNode;
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final isLoading = loading;
    final disabled =
        forced.contains(WidgetState.disabled) ||
        (onPressed == null && !isLoading);
    final enabled = !disabled;
    final hovered = forced.contains(WidgetState.hovered);
    final pressed = forced.contains(WidgetState.pressed);
    final showFocus = forced.contains(WidgetState.focused);

    final (bg, fg, border) = switch (variant) {
      AppButtonVariant.primary => (
        enabled
            ? (hovered || pressed ? colors.bgInverseHover : colors.bgInverse)
            : colors.bgMuted,
        enabled ? colors.fgInverse : colors.fgDisabled,
        null as Color?,
      ),
      AppButtonVariant.secondary => (
        colors.bgSurface,
        enabled ? colors.fg : colors.fgDisabled,
        enabled ? colors.borderStrong : colors.border,
      ),
      AppButtonVariant.ghost => (
        Colors.transparent,
        enabled ? colors.fg : colors.fgDisabled,
        null,
      ),
      AppButtonVariant.danger => (
        enabled ? colors.danger : colors.bgMuted,
        enabled ? colors.fgOnAccent : colors.fgDisabled,
        null,
      ),
      AppButtonVariant.dangerQuiet => (
        colors.bgSurface,
        enabled ? colors.dangerFg : colors.fgDisabled,
        enabled ? colors.dangerBorder : colors.border,
      ),
      AppButtonVariant.ai => (
        enabled ? colors.bgSurface : colors.bgMuted,
        enabled ? colors.fg : colors.fgDisabled,
        colors.border,
      ),
    };

    // Horizontal pad only. Vertical pad + a token-height maxHeight
    // clipped descenders on outlined faces (border painted on the
    // 32px box, 8+8 pad left 16px for a 20px line). minHeight is the
    // token floor; the label is centred in that box with its full
    // line height.
    final padding = iconOnly
        ? EdgeInsets.zero
        : switch (size) {
            AppButtonSize.sm => EdgeInsets.symmetric(
              horizontal: spacing.s3,
            ),
            AppButtonSize.md || AppButtonSize.compact => EdgeInsets.symmetric(
              horizontal: label.isEmpty ? spacing.s2 : spacing.s4,
            ),
            AppButtonSize.lg => EdgeInsets.symmetric(
              horizontal: spacing.s6,
            ),
          };

    final textStyle = typography.buttonLabel(
      switch (size) {
        AppButtonSize.sm => typography.labelSm,
        AppButtonSize.md || AppButtonSize.compact => typography.bodyStrong,
        AppButtonSize.lg => typography.title,
      },
      color: fg,
    );

    final iconSize = switch (size) {
      AppButtonSize.sm => 14.0,
      AppButtonSize.md || AppButtonSize.compact => 16.0,
      AppButtonSize.lg => 18.0,
    };
    final iconColor = variant == AppButtonVariant.ai && enabled
        ? colors.ai
        : fg;

    final child = Row(
      mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLoading && (iconWidget != null || icon != null || label.isEmpty))
          Padding(
            padding: EdgeInsets.only(right: label.isEmpty ? 0 : spacing.s2),
            child: SizedBox(
              width: iconSize,
              height: iconSize,
              child: CircularProgressIndicator(strokeWidth: 2, color: fg),
            ),
          )
        else if (iconWidget != null) ...[
          SizedBox(
            width: iconSize,
            height: iconSize,
            child: IconTheme(
              data: IconThemeData(color: iconColor, size: iconSize),
              child: Center(child: iconWidget),
            ),
          ),
          if (label.isNotEmpty) SizedBox(width: spacing.s2),
        ] else if (icon != null) ...[
          Icon(icon, size: iconSize, color: iconColor),
          if (label.isNotEmpty) SizedBox(width: spacing.s2),
        ],
        if (label.isNotEmpty)
          ExcludeSemantics(
            // The outer Semantics label is the spoken name. The visible
            // Text would otherwise double "Edit" / "Discard".
            excluding: spoken.isNotEmpty,
            child: Text(label, style: textStyle),
          ),
      ],
    );
    // v2.2: a loading button keeps its width and label. Without an icon slot
    // to swap, progress runs as a 2px bar along the bottom edge.
    final barLoading =
        isLoading && iconWidget == null && icon == null && label.isNotEmpty;
    final content = barLoading
        ? Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              child,
              Positioned(
                left: 0,
                right: 0,
                bottom: -spacing.s1,
                child: LinearProgressIndicator(
                  minHeight: 2,
                  color: fg,
                  backgroundColor: Colors.transparent,
                ),
              ),
            ],
          )
        : child;

    final fill =
        variant == AppButtonVariant.dangerQuiet &&
            enabled &&
            (hovered || pressed)
        ? colors.dangerSoft
        : bg;
    final radius = square ? BorderRadius.zero : radii.smAll;
    // Focus: ring only ([KeyboardFocusRing]). Never accent / soft fill.
    final overlay = switch (variant) {
      AppButtonVariant.dangerQuiet => WidgetStateProperty.resolveWith((
        states,
      ) {
        if (states.contains(WidgetState.pressed) ||
            states.contains(WidgetState.hovered)) {
          return colors.dangerSoft;
        }
        if (states.contains(WidgetState.focused)) {
          return Colors.transparent;
        }
        return null;
      }),
      // Opaque inverse hover — not ZylvaniStates.overlay (stateHover).
      AppButtonVariant.primary => WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) return null;
        if (states.contains(WidgetState.pressed) ||
            states.contains(WidgetState.hovered)) {
          return colors.bgInverseHover;
        }
        if (states.contains(WidgetState.focused)) {
          return Colors.transparent;
        }
        return null;
      }),
      AppButtonVariant.secondary ||
      AppButtonVariant.ghost ||
      AppButtonVariant.danger ||
      AppButtonVariant.ai => ZylvaniStates.overlay(colors),
    };

    final button = Semantics(
      button: true,
      enabled: enabled && !isLoading,
      label: spoken,
      identifier: semanticsIdentifier,
      // InkWell supplies tap/focus. Do not exclude it — that dropped
      // the button action (Fix chevron, Edit). The visible Text is
      // excluded above when [spoken] is set, so the name is not doubled.
      liveRegion: isLoading,
      child: Material(
        color: fill,
        borderRadius: radius,
        child: InkWell(
          onTap: isLoading || disabled ? null : onPressed,
          focusNode: focusNode,
          borderRadius: radius,
          splashFactory: NoSplash.splashFactory,
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          focusColor: Colors.transparent,
          hoverColor: context.zylvaniHoverEnabled ? null : Colors.transparent,
          overlayColor: overlay,
          child: Container(
            constraints: iconOnly
                ? BoxConstraints.tightFor(
                    width: minHeight,
                    height: minHeight,
                  )
                : BoxConstraints(minHeight: minHeight),
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: radius,
              border: border != null ? Border.all(color: border) : null,
            ),
            child: Align(
              alignment: Alignment.center,
              widthFactor: 1,
              heightFactor: 1,
              child: content,
            ),
          ),
        ),
      ),
    );

    return KeyboardFocusRing(
      radius: radius,
      forced: showFocus,
      child: button,
    );
  }
}
