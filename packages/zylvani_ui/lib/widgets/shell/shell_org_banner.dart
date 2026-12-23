import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/zylvani_tokens.dart';
import '../buttons/app_button.dart';
import '../buttons/app_button_variant.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../layout/zylvani_layout.dart';
import '../overlays/app_tooltip.dart';

/// Org-wide banner tone between the top bar and page header.
enum ShellOrgBannerKind { trial, overQuota, ingestPaused }

/// Soft-fill org banner: message, one action, optional dismiss.
///
/// Tone fills come from [ZylvaniColors] soft tokens (`accentSoft`,
/// `dangerSoft`, `warningSoft`). Sit between the shell top bar and the
/// page header; stack several with [ShellOrgBannerStrip].
class ShellOrgBanner extends StatelessWidget {
  const ShellOrgBanner({
    super.key,
    required this.kind,
    required this.message,
    required this.actionLabel,
    required this.onAction,
    this.onDismiss,
    this.forcedStates,
  });

  final ShellOrgBannerKind kind;
  final String message;
  final String actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onDismiss;

  /// Catalogue-only states painted on the action (and dismiss when set).
  final Set<WidgetState>? forcedStates;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final typography = context.zylvaniTypography;
    final forced = forcedStates ?? const <WidgetState>{};

    final (Color bg, Color fg, IconData icon) = switch (kind) {
      ShellOrgBannerKind.trial => (
          colors.accentSoft,
          colors.accentFg,
          AppIcons.schedule,
        ),
      ShellOrgBannerKind.overQuota => (
          colors.dangerSoft,
          colors.dangerFg,
          AppIcons.errorOutline,
        ),
      ShellOrgBannerKind.ingestPaused => (
          colors.warningSoft,
          colors.warningFg,
          AppIcons.blockOutlined,
        ),
    };

    final disabled =
        forced.contains(WidgetState.disabled) || onAction == null;

    return ColoredBox(
      color: bg,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: spacing.s4,
          vertical: spacing.s2,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: fg),
            SizedBox(width: spacing.s2),
            Expanded(
              child: Text(
                message,
                style: typography.body.copyWith(color: fg),
              ),
            ),
            SizedBox(width: spacing.s3),
            AppButton(
              label: actionLabel,
              onPressed: disabled ? null : onAction,
              variant: AppButtonVariant.ghost,
              size: AppButtonSize.sm,
              minHeight: spacing.controlSm,
              forcedStates: forcedStates,
            ),
            if (onDismiss != null) ...[
              SizedBox(width: spacing.s1),
              _DismissFace(
                onPressed: onDismiss,
                tone: fg,
                forcedStates: forcedStates,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Stacks [ShellOrgBanner]s; empty input shrinks to zero height.
class ShellOrgBannerStrip extends StatelessWidget {
  const ShellOrgBannerStrip({
    super.key,
    this.banners = const [],
  });

  final List<ShellOrgBanner> banners;

  @override
  Widget build(BuildContext context) {
    if (banners.isEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: banners,
    );
  }
}

class _DismissFace extends StatelessWidget {
  const _DismissFace({
    required this.onPressed,
    required this.tone,
    this.forcedStates,
  });

  final VoidCallback? onPressed;
  final Color tone;
  final Set<WidgetState>? forcedStates;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final spacing = context.zylvaniSpacing;
    final forced = forcedStates ?? const <WidgetState>{};
    final disabled =
        onPressed == null || forced.contains(WidgetState.disabled);
    final hovered = forced.contains(WidgetState.hovered) && !disabled;
    final pressed = forced.contains(WidgetState.pressed) && !disabled;
    final showFocus = forced.contains(WidgetState.focused);

    final Color fill;
    if (disabled) {
      fill = Colors.transparent;
    } else if (pressed) {
      fill = colors.statePressed;
    } else if (hovered) {
      fill = colors.stateHover;
    } else {
      fill = Colors.transparent;
    }

    final face = Material(
      color: fill,
      borderRadius: radii.smAll,
      child: InkWell(
        onTap: disabled ? null : onPressed,
        borderRadius: radii.smAll,
        splashFactory: NoSplash.splashFactory,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        focusColor: Colors.transparent,
        hoverColor: context.zylvaniHoverEnabled ? null : Colors.transparent,
        overlayColor: disabled
            ? const WidgetStatePropertyAll(Colors.transparent)
            : ZylvaniStates.overlay(colors),
        child: SizedBox(
          width: spacing.controlMd,
          height: spacing.controlMd,
          child: Icon(
            AppIcons.close,
            size: 16,
            color: disabled ? colors.fgDisabled : tone,
          ),
        ),
      ),
    );

    return AppTooltip(
      message: 'Dismiss',
      child: Semantics(
        button: true,
        enabled: !disabled,
        label: 'Dismiss',
        child: KeyboardFocusRing(
          radius: radii.smAll,
          forced: showFocus,
          child: face,
        ),
      ),
    );
  }
}
