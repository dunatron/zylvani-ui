import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/zylvani_tokens.dart';
import '../../theme/tokens/measure.dart';
import '../branding/ai_mark.dart';
import '../buttons/app_button.dart';
import '../buttons/app_button_variant.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../layout/app_breadcrumbs.dart';
import '../layout/zylvani_layout.dart';
import '../overlays/key_cap.dart';
import 'shell_a11y.dart';
import '../overlays/app_tooltip.dart';

/// V2 shell top chrome: breadcrumbs, jump field, Ask Zylvani, bell, avatar.
///
/// Height is always [ZylvaniMeasure.topBar] (48). Leave [AppTopBar] for live
/// pages until the shell migrates.
class ShellTopBar extends StatelessWidget {
  const ShellTopBar({
    super.key,
    required this.breadcrumbs,
    this.onJumpTap,
    this.jumpHint = 'Search or jump to…',
    this.onAskTap,
    this.askLabel,
    this.askIcon,
    this.onNotificationsTap,
    this.notificationsUnread = false,
    this.avatarInitials = 'RO',
    this.onAvatarTap,
    this.onPanelToggle,
    this.compactActions = false,
    this.forcedStates,
    this.forcedStatesTarget,
    this.jumpSemanticsIdentifier,
    this.askSemanticsIdentifier,
    this.notificationsSemanticsIdentifier,
    this.avatarSemanticsIdentifier,
    this.panelToggleSemanticsIdentifier,
  });

  /// Trail shown on the leading side (`Org / Section / Page`).
  final List<AppBreadcrumbItem> breadcrumbs;

  /// Opens the command palette / jump UI.
  final VoidCallback? onJumpTap;

  /// Placeholder in the jump trigger.
  final String jumpHint;

  /// Opens the AI assistant.
  final VoidCallback? onAskTap;

  /// Optional label, tooltip, and semantics label for the assistant control.
  /// Defaults to `'Ask Zylvani'` when omitted.
  final String? askLabel;

  /// Optional icon widget for the assistant control.
  /// Defaults to [AiMark] when omitted.
  final Widget? askIcon;

  /// Opens notifications.
  final VoidCallback? onNotificationsTap;

  /// When true, paints an accent unread dot on the bell.
  final bool notificationsUnread;

  /// Avatar face (fixture: `RO`).
  final String avatarInitials;

  /// Opens the account menu.
  final VoidCallback? onAvatarTap;

  /// Optional submenu panel toggle (1024 / collapsed submenu).
  final VoidCallback? onPanelToggle;

  /// 1024 layout: jump shrinks to [jumpFieldCompact]; panel toggle shows when
  /// [onPanelToggle] is set.
  final bool compactActions;

  /// Catalogue-only states (hover, focused, disabled, pressed).
  final Set<WidgetState>? forcedStates;

  /// Which control receives [forcedStates]: `panel`, `jump`, `ask`, `bell`,
  /// or `avatar`. Defaults to `jump`.
  final String? forcedStatesTarget;

  final String? jumpSemanticsIdentifier;
  final String? askSemanticsIdentifier;
  final String? notificationsSemanticsIdentifier;
  final String? avatarSemanticsIdentifier;
  final String? panelToggleSemanticsIdentifier;

  /// Bar height token.
  static const height = ZylvaniMeasure.topBar;

  /// Jump field width when [compactActions] is false.
  static const jumpFieldWidth = ZylvaniMeasure.jumpField;

  /// Jump field width when the submenu is collapsed (mock 1024).
  static const jumpFieldCompact = 180.0;

  static const _avatarSize = 28.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final target = forcedStatesTarget ?? 'jump';
    final jumpWidth = compactActions ? jumpFieldCompact : jumpFieldWidth;
    final showPanel = compactActions && onPanelToggle != null;
    final jumpId =
        jumpSemanticsIdentifier ?? shellTopBarJumpSemanticsIdentifier;
    final askId = askSemanticsIdentifier ?? shellTopBarAskSemanticsIdentifier;
    final bellId =
        notificationsSemanticsIdentifier ??
        shellTopBarNotificationsSemanticsIdentifier;
    final avatarId =
        avatarSemanticsIdentifier ?? shellTopBarAvatarSemanticsIdentifier;
    final panelId =
        panelToggleSemanticsIdentifier ??
        shellTopBarPanelToggleSemanticsIdentifier;

    return LayoutBuilder(
      builder: (context, constraints) {
        final iconOnlyAsk = constraints.maxWidth < 600;
        return Container(
          height: height,
          decoration: BoxDecoration(
            color: colors.bgCanvas,
            border: Border(bottom: BorderSide(color: colors.border)),
          ),
          padding: EdgeInsets.symmetric(horizontal: spacing.s4),
          child: Row(
            children: [
              if (showPanel) ...[
                _IconFace(
                  key: const ValueKey('shell-top-bar-panel'),
                  icon: AppIcons.viewSidebarOutlined,
                  tooltip: 'Open menu',
                  onPressed: onPanelToggle,
                  forcedStates: target == 'panel' ? forcedStates : null,
                  semanticsIdentifier: panelId,
                ),
                SizedBox(width: spacing.s3),
              ],
              if (!iconOnlyAsk) ...[
                Expanded(
                  child: AppBreadcrumbs(items: breadcrumbs),
                ),
                SizedBox(width: spacing.s3),
              ],
              if (onJumpTap != null) ...[
                if (iconOnlyAsk)
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, inner) {
                        return _JumpField(
                          key: const ValueKey('shell-top-bar-jump'),
                          hint: jumpHint,
                          width: inner.maxWidth,
                          onTap: onJumpTap!,
                          forcedStates: target == 'jump' ? forcedStates : null,
                          semanticsIdentifier: jumpId,
                        );
                      },
                    ),
                  )
                else
                  _JumpField(
                    key: const ValueKey('shell-top-bar-jump'),
                    hint: jumpHint,
                    width: jumpWidth,
                    onTap: onJumpTap!,
                    forcedStates: target == 'jump' ? forcedStates : null,
                    semanticsIdentifier: jumpId,
                  ),
                SizedBox(width: spacing.s3),
              ],
              if (onAskTap != null) ...[
                if (iconOnlyAsk)
                  _AskIconButton(
                    key: const ValueKey('shell-top-bar-ask'),
                    label: askLabel ?? 'Ask Zylvani',
                    icon: askIcon ?? AiMark(size: 16, color: colors.ai),
                    onPressed: onAskTap,
                    forcedStates: target == 'ask' ? forcedStates : null,
                    semanticsIdentifier: askId,
                  )
                else
                  AppButton(
                    key: const ValueKey('shell-top-bar-ask'),
                    label: askLabel ?? 'Ask Zylvani',
                    onPressed: onAskTap,
                    variant: AppButtonVariant.ghost,
                    size: AppButtonSize.sm,
                    iconWidget: askIcon ?? AiMark(size: 16, color: colors.ai),
                    forcedStates: target == 'ask' ? forcedStates : null,
                    semanticsIdentifier: askId,
                  ),
                SizedBox(width: spacing.s2),
              ],
              if (onNotificationsTap != null) ...[
                _BellButton(
                  key: const ValueKey('shell-top-bar-bell'),
                  unread: notificationsUnread,
                  onPressed: onNotificationsTap,
                  forcedStates: target == 'bell' ? forcedStates : null,
                  semanticsIdentifier: bellId,
                ),
                SizedBox(width: spacing.s2),
              ],
              _AvatarButton(
                key: const ValueKey('shell-top-bar-avatar'),
                initials: avatarInitials,
                onPressed: onAvatarTap,
                forcedStates: target == 'avatar' ? forcedStates : null,
                semanticsIdentifier: avatarId,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _JumpField extends StatelessWidget {
  const _JumpField({
    super.key,
    required this.hint,
    required this.width,
    required this.onTap,
    this.forcedStates,
    this.semanticsIdentifier,
  });

  final String hint;
  final double width;
  final VoidCallback onTap;
  final Set<WidgetState>? forcedStates;
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final spacing = context.zylvaniSpacing;
    final type = context.zylvaniTypography;
    final forced = forcedStates ?? const <WidgetState>{};
    final disabled = forced.contains(WidgetState.disabled);
    final hovered = forced.contains(WidgetState.hovered) && !disabled;
    final pressed = forced.contains(WidgetState.pressed) && !disabled;
    final showFocus = forced.contains(WidgetState.focused);
    final shortcut = switch (defaultTargetPlatform) {
      TargetPlatform.macOS || TargetPlatform.iOS => 'Command K',
      TargetPlatform.android ||
      TargetPlatform.fuchsia ||
      TargetPlatform.linux ||
      TargetPlatform.windows => 'Ctrl K',
    };

    final Color fill;
    if (disabled) {
      fill = colors.bgMuted;
    } else if (pressed) {
      fill = colors.statePressed;
    } else if (hovered) {
      fill = colors.stateHover;
    } else {
      fill = colors.bgSurface;
    }

    final face = Material(
      color: fill,
      borderRadius: radii.smAll,
      child: InkWell(
        onTap: disabled ? null : onTap,
        borderRadius: radii.smAll,
        splashFactory: NoSplash.splashFactory,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        focusColor: Colors.transparent,
        hoverColor: context.zylvaniHoverEnabled ? null : Colors.transparent,
        overlayColor: disabled
            ? const WidgetStatePropertyAll(Colors.transparent)
            : ZylvaniStates.overlay(colors),
        child: Container(
          width: width,
          height: spacing.controlSm,
          padding: EdgeInsets.only(left: spacing.s2, right: spacing.s1),
          decoration: BoxDecoration(
            borderRadius: radii.smAll,
            border: Border.all(color: colors.border),
          ),
          child: Row(
            children: [
              Icon(
                AppIcons.search,
                size: 14,
                color: disabled ? colors.fgDisabled : colors.fgSubtle,
              ),
              SizedBox(width: spacing.s2),
              Expanded(
                child: Text(
                  hint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: type.labelSm.copyWith(
                    color: disabled ? colors.fgDisabled : colors.fgSubtle,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
              SizedBox(width: spacing.s2),
              Opacity(
                opacity: disabled ? 0.5 : 1,
                child: KeyCap(
                  parts: [KeyCap.modifierPart(), const KeyCapPart.text('K')],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return AppTooltip(
      message: '$hint ($shortcut)',
      child: Semantics(
        button: true,
        enabled: !disabled,
        label: hint,
        identifier: semanticsIdentifier,
        child: KeyboardFocusRing(
          radius: radii.smAll,
          forced: showFocus,
          child: face,
        ),
      ),
    );
  }
}

class _AskIconButton extends StatelessWidget {
  const _AskIconButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.forcedStates,
    this.semanticsIdentifier,
  });

  final String label;
  final Widget icon;
  final VoidCallback? onPressed;
  final Set<WidgetState>? forcedStates;
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final forced = forcedStates ?? const <WidgetState>{};
    final disabled = onPressed == null || forced.contains(WidgetState.disabled);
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
          width: ZylvaniMeasure.hitTarget,
          height: ZylvaniMeasure.hitTarget,
          child: Center(child: icon),
        ),
      ),
    );

    return AppTooltip(
      message: label,
      child: Semantics(
        button: true,
        enabled: !disabled,
        label: label,
        identifier: semanticsIdentifier,
        child: KeyboardFocusRing(
          radius: radii.smAll,
          forced: showFocus,
          child: face,
        ),
      ),
    );
  }
}

class _IconFace extends StatelessWidget {
  const _IconFace({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.forcedStates,
    this.semanticsIdentifier,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Set<WidgetState>? forcedStates;
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final spacing = context.zylvaniSpacing;
    final forced = forcedStates ?? const <WidgetState>{};
    final disabled = onPressed == null || forced.contains(WidgetState.disabled);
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

    final box = Material(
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
            icon,
            size: 18,
            color: disabled ? colors.fgDisabled : colors.fgMuted,
          ),
        ),
      ),
    );

    return AppTooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        enabled: !disabled,
        label: tooltip,
        identifier: semanticsIdentifier,
        child: KeyboardFocusRing(
          radius: radii.smAll,
          forced: showFocus,
          child: box,
        ),
      ),
    );
  }
}

class _BellButton extends StatelessWidget {
  const _BellButton({
    super.key,
    required this.unread,
    required this.onPressed,
    this.forcedStates,
    this.semanticsIdentifier,
  });

  final bool unread;
  final VoidCallback? onPressed;
  final Set<WidgetState>? forcedStates;
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final spacing = context.zylvaniSpacing;
    final forced = forcedStates ?? const <WidgetState>{};
    final disabled = onPressed == null || forced.contains(WidgetState.disabled);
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

    final face = Stack(
      clipBehavior: Clip.none,
      children: [
        SizedBox(
          width: spacing.controlMd,
          height: spacing.controlMd,
          child: Icon(
            AppIcons.notificationsOutlined,
            size: 18,
            color: disabled ? colors.fgDisabled : colors.fgMuted,
          ),
        ),
        if (unread)
          Positioned(
            top: spacing.s1 + 1,
            right: spacing.s1,
            child: Container(
              key: const ValueKey('shell-top-bar-bell-dot'),
              width: ZylvaniMeasure.railDot,
              height: ZylvaniMeasure.railDot,
              decoration: BoxDecoration(
                color: colors.accent,
                shape: BoxShape.circle,
              ),
            ),
          ),
      ],
    );

    final box = Material(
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
        child: face,
      ),
    );

    return AppTooltip(
      message: 'Notifications',
      child: Semantics(
        button: true,
        enabled: !disabled,
        label: unread ? 'Notifications, unread' : 'Notifications',
        identifier: semanticsIdentifier,
        child: KeyboardFocusRing(
          radius: radii.smAll,
          forced: showFocus,
          child: box,
        ),
      ),
    );
  }
}

class _AvatarButton extends StatelessWidget {
  const _AvatarButton({
    super.key,
    required this.initials,
    required this.onPressed,
    this.forcedStates,
    this.semanticsIdentifier,
  });

  final String initials;
  final VoidCallback? onPressed;
  final Set<WidgetState>? forcedStates;
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final type = context.zylvaniTypography;
    final forced = forcedStates ?? const <WidgetState>{};
    final disabled = onPressed == null || forced.contains(WidgetState.disabled);
    final hovered = forced.contains(WidgetState.hovered) && !disabled;
    final pressed = forced.contains(WidgetState.pressed) && !disabled;
    final showFocus = forced.contains(WidgetState.focused);

    final Color fill;
    if (disabled) {
      fill = colors.bgMuted;
    } else if (pressed) {
      fill = colors.statePressed;
    } else if (hovered) {
      fill = colors.stateHover;
    } else {
      fill = colors.bgEmphasis;
    }

    final avatar = Container(
      width: ShellTopBar._avatarSize,
      height: ShellTopBar._avatarSize,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fill,
        shape: BoxShape.circle,
      ),
      child: Text(
        initials,
        style: type.railLabel.copyWith(
          color: disabled ? colors.fgDisabled : colors.fg,
          fontWeight: FontWeight.w600,
          fontSize: 11,
          height: 1,
        ),
      ),
    );

    final box = Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: disabled ? null : onPressed,
        customBorder: const CircleBorder(),
        splashFactory: NoSplash.splashFactory,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        focusColor: Colors.transparent,
        hoverColor: context.zylvaniHoverEnabled ? null : Colors.transparent,
        overlayColor: disabled
            ? const WidgetStatePropertyAll(Colors.transparent)
            : ZylvaniStates.overlay(colors),
        child: avatar,
      ),
    );

    return AppTooltip(
      message: 'Account',
      child: Semantics(
        button: true,
        enabled: !disabled,
        label: 'Account $initials',
        identifier: semanticsIdentifier,
        child: KeyboardFocusRing(
          radius: radii.fullAll,
          forced: showFocus,
          child: box,
        ),
      ),
    );
  }
}
