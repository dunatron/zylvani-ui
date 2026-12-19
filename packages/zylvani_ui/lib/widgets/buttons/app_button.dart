import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/app_icons.dart';
import '../../foundation/zylvani_layout_size.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_theme_data.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../layout/zylvani_hit_area.dart';
import '../layout/zylvani_layout.dart';
import 'app_button_variant.dart';
import 'keyboard_focus_ring.dart';

/// Themed button with primary / secondary / ghost / danger / AI variants,
/// distinct resting/hover/pressed/focus/disabled states, and smooth
/// token-driven transitions.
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
  final double? minHeight;

  /// Playwright / accessibility walk id (kebab-case), e.g.
  /// `auth-sign-in-submit`.
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final zTheme = ZylvaniTheme.of(context);
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final spacing = context.zylvaniSpacing;
    final typography = context.zylvaniTypography;
    final forced = forcedStates ?? const <WidgetState>{};
    final minHeight = this.minHeight ?? _minHeight(context, spacing, zTheme);
    final outer = BorderRadius.circular(zTheme.button.radius);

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

  double _minHeight(
    BuildContext context,
    ZylvaniSpacing spacing,
    ZylvaniThemeData zTheme,
  ) {
    final control = switch (size) {
      AppButtonSize.sm => ZylvaniControlSize.sm,
      AppButtonSize.md => ZylvaniControlSize.md,
      AppButtonSize.compact => ZylvaniControlSize.compact,
      AppButtonSize.lg => ZylvaniControlSize.lg,
    };
    final visual = switch (size) {
      AppButtonSize.sm => zTheme.button.heightSm,
      AppButtonSize.md => zTheme.button.heightMd,
      AppButtonSize.compact => spacing.rowCompact,
      AppButtonSize.lg => zTheme.button.heightLg,
    };
    final touch = context.zylvaniTouchInput;
    final height = touch
        ? math.max(visual, context.zylvaniWindowLayout.controlHeight(control))
        : visual;
    if (context.zylvaniWindowLayout.isCompact &&
        height < kZylvaniCompactHitArea) {
      return kZylvaniCompactHitArea;
    }
    return height;
  }
}

class _ButtonFace extends StatefulWidget {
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
  State<_ButtonFace> createState() => _ButtonFaceState();
}

class _ButtonFaceState extends State<_ButtonFace> {
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;

  void _trigger() {
    if (widget.loading || widget.onPressed == null) return;
    if (widget.forced.contains(WidgetState.disabled)) return;
    widget.onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final zTheme = ZylvaniTheme.of(context);
    final sem = zTheme.colors;
    final colors = widget.colors;
    final spacing = widget.spacing;
    final typography = widget.typography;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final isDark = zTheme.brightness == Brightness.dark;

    final isLoading = widget.loading;
    final disabled =
        widget.forced.contains(WidgetState.disabled) ||
        (widget.onPressed == null && !isLoading);
    final enabled = !disabled && !isLoading;
    final hovered =
        enabled && (_hovered || widget.forced.contains(WidgetState.hovered));
    final pressed =
        enabled && (_pressed || widget.forced.contains(WidgetState.pressed));
    final forcedFocus = widget.forced.contains(WidgetState.focused);

    // Distinct resting -> hover -> pressed -> disabled surface & border tones
    // for every variant.
    final (Color bg, Color fg, Color? border) = switch (widget.variant) {
      AppButtonVariant.primary => (
        disabled
            ? colors.bgMuted
            : pressed
                ? Color.alphaBlend(
                    colors.fgInverse.withValues(alpha: isDark ? 0.14 : 0.12),
                    colors.bgInverseHover,
                  )
                : hovered
                    ? colors.bgInverseHover
                    : colors.bgInverse,
        disabled ? colors.fgDisabled : colors.fgInverse,
        null,
      ),
      AppButtonVariant.secondary => (
        disabled
            ? colors.bgMuted
            : pressed
                ? Color.alphaBlend(
                    sem.hoverOverlay,
                    sem.raised,
                  )
                : hovered
                    ? sem.hoverOverlay
                    : Colors.transparent,
        disabled ? colors.fgDisabled : colors.fg,
        disabled
            ? colors.border
            : pressed
                ? sem.focusRingAlpha
                : hovered
                    ? sem.borderStrong
                    : sem.ringInteractive,
      ),
      AppButtonVariant.ghost => (
        disabled
            ? Colors.transparent
            : pressed
                ? Color.alphaBlend(sem.text.withValues(alpha: isDark ? 0.12 : 0.08), colors.stateHover)
                : hovered
                    ? colors.stateHover
                    : Colors.transparent,
        disabled
            ? colors.fgDisabled
            : (hovered || pressed ? colors.fg : colors.fgMuted),
        null,
      ),
      AppButtonVariant.danger => (
        disabled
            ? colors.bgMuted
            : pressed
                ? Color.alphaBlend(
                    (isDark ? sem.bg : sem.text).withValues(alpha: 0.18),
                    colors.danger,
                  )
                : hovered
                    ? Color.alphaBlend(
                        (isDark ? sem.text : sem.bg).withValues(alpha: isDark ? 0.10 : 0.08),
                        colors.danger,
                      )
                    : colors.danger,
        disabled ? colors.fgDisabled : colors.fgOnAccent,
        null,
      ),
      AppButtonVariant.dangerQuiet => (
        disabled
            ? colors.bgSurface
            : pressed
                ? Color.alphaBlend(
                    colors.danger.withValues(alpha: 0.14),
                    colors.dangerSoft,
                  )
                : hovered
                    ? colors.dangerSoft
                    : colors.bgSurface,
        disabled ? colors.fgDisabled : colors.dangerFg,
        disabled
            ? colors.border
            : (hovered || pressed ? colors.danger : colors.dangerBorder),
      ),
      AppButtonVariant.ai => (
        disabled
            ? colors.bgMuted
            : pressed
                ? Color.alphaBlend(
                    colors.ai.withValues(alpha: 0.14),
                    sem.raised,
                  )
                : hovered
                    ? sem.raised
                    : colors.bgSurface,
        disabled ? colors.fgDisabled : colors.fg,
        disabled ? colors.border : (hovered || pressed ? colors.ai : colors.border),
      ),
    };

    final densityPadX = zTheme.button.paddingX;
    final padding = widget.iconOnly
        ? EdgeInsets.zero
        : switch (widget.size) {
            AppButtonSize.sm => EdgeInsets.symmetric(
              horizontal: math.max(16.0, (densityPadX * 0.8).roundToDouble()),
            ),
            AppButtonSize.md || AppButtonSize.compact => EdgeInsets.symmetric(
              horizontal: widget.label.isEmpty ? spacing.s2 : math.max(20.0, densityPadX),
            ),
            AppButtonSize.lg => EdgeInsets.symmetric(
              horizontal: math.max(24.0, (densityPadX * 1.2).roundToDouble()),
            ),
          };

    final textStyle = typography.buttonLabel(
      switch (widget.size) {
        AppButtonSize.sm => typography.labelSm,
        AppButtonSize.md || AppButtonSize.compact => typography.bodyStrong,
        AppButtonSize.lg => typography.title,
      },
      color: fg,
    ).copyWith(fontWeight: FontWeight.w500, letterSpacing: -0.2);

    final iconSize = switch (widget.size) {
      AppButtonSize.sm => 14.0,
      AppButtonSize.md || AppButtonSize.compact => 16.0,
      AppButtonSize.lg => 18.0,
    };
    final iconColor = widget.variant == AppButtonVariant.ai && !disabled
        ? colors.ai
        : fg;

    final child = Row(
      mainAxisSize: widget.expanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLoading &&
            (widget.iconWidget != null ||
                widget.icon != null ||
                widget.label.isEmpty))
          Padding(
            padding: EdgeInsets.only(
              right: widget.label.isEmpty ? 0 : spacing.s2,
            ),
            child: SizedBox(
              width: iconSize,
              height: iconSize,
              child: CircularProgressIndicator(strokeWidth: 2, color: fg),
            ),
          )
        else if (widget.iconWidget != null) ...[
          SizedBox(
            width: iconSize,
            height: iconSize,
            child: IconTheme(
              data: IconThemeData(color: iconColor, size: iconSize),
              child: Center(child: widget.iconWidget),
            ),
          ),
          if (widget.label.isNotEmpty) SizedBox(width: spacing.s2),
        ] else if (widget.icon != null) ...[
          Icon(widget.icon, size: iconSize, color: iconColor),
          if (widget.label.isNotEmpty) SizedBox(width: spacing.s2),
        ],
        if (widget.label.isNotEmpty)
          Flexible(
            child: ExcludeSemantics(
              excluding: widget.spoken.isNotEmpty,
              child: AnimatedDefaultTextStyle(
                duration: reducedMotion ? Duration.zero : ZylvaniPrimitiveMotion.fast,
                curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                style: textStyle,
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
      ],
    );

    final barLoading =
        isLoading &&
        widget.iconWidget == null &&
        widget.icon == null &&
        widget.label.isNotEmpty;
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

    final radius = widget.square
        ? BorderRadius.zero
        : BorderRadius.circular(zTheme.button.radius);
    final duration = reducedMotion ? Duration.zero : ZylvaniPrimitiveMotion.fast;
    final scale = (pressed && !reducedMotion && !widget.square) ? 0.985 : 1.0;

    final faceSurface = AnimatedScale(
      scale: scale,
      duration: duration,
      curve: ZylvaniPrimitiveMotion.emphasizedCurve,
      child: AnimatedContainer(
        duration: duration,
        curve: ZylvaniPrimitiveMotion.emphasizedCurve,
        constraints: BoxConstraints(
          minHeight: widget.minHeight,
          minWidth: widget.iconOnly ? widget.minHeight : 0,
        ),
        padding: padding,
        alignment: widget.expanded || widget.iconOnly ? Alignment.center : null,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: radius,
          border: border == null ? null : Border.all(color: border),
        ),
        foregroundDecoration:
            isDark &&
                    !disabled &&
                    (widget.variant == AppButtonVariant.secondary ||
                        widget.variant == AppButtonVariant.ai)
                ? BoxDecoration(
                    borderRadius: radius,
                    border: Border(
                      top: BorderSide(
                        color: zTheme.elevation.topHighlight,
                        width: 1,
                      ),
                    ),
                  )
                : null,
        child: content,
      ),
    );

    final interactive = FocusableActionDetector(
      enabled: enabled,
      focusNode: widget.focusNode,
      onShowHoverHighlight: (v) {
        if (_hovered != v) setState(() => _hovered = v);
      },
      onFocusChange: (v) {
        if (_focused != v) setState(() => _focused = v);
      },
      mouseCursor: enabled
          ? SystemMouseCursors.click
          : (isLoading
              ? SystemMouseCursors.progress
              : SystemMouseCursors.forbidden),
      shortcuts: const <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
      },
      actions: <Type, Action<Intent>>{
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            _trigger();
            return null;
          },
        ),
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? _trigger : null,
        onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
        onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
        child: KeyboardFocusRing(
          radius: radius,
          forced: forcedFocus,
          focused: _focused && enabled,
          child: faceSurface,
        ),
      ),
    );

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.spoken,
      identifier: widget.semanticsIdentifier,
      liveRegion: isLoading,
      child: interactive,
    );
  }
}
