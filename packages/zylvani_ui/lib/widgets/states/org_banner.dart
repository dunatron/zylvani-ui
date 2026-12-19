import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/zylvani_tokens.dart';
import '../../theme/tokens/breakpoints.dart';
import '../buttons/app_button.dart';
import '../buttons/app_button_variant.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../layout/zylvani_layout.dart';
import '../layout/v_gap.dart';
import '../typography/app_text.dart';
import 'feedback_models.dart';

/// Soft-fill org banner between the top bar and page header.
///
/// Multi-tone, multi-action soft fills from [BannerTone]. Desktop trails
/// secondary then ghost [AppButton]s (focus ring via the button). Below 600
/// the actions stack under the copy at [ZylvaniSpacing.hitTarget] (44).
class OrgBanner extends StatelessWidget {
  const OrgBanner({
    super.key,
    required this.tone,
    required this.title,
    this.body,
    this.actions = const [],
    this.onAction,
    this.onDismiss,
    this.forcedStates,
  });

  /// Leading glyph size (matches shell org banner).
  static const double _iconSize = 18;

  final BannerTone tone;
  final String title;
  final String? body;
  final List<PageStateAction> actions;

  /// Invoked with the [PageStateAction.id] of the tapped action.
  final ValueChanged<String>? onAction;
  final VoidCallback? onDismiss;

  /// Catalogue-only states painted on actions and dismiss.
  final Set<WidgetState>? forcedStates;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final typography = context.zylvaniTypography;
    final width = MediaQuery.sizeOf(context).width;
    final desktop = width >= ZylvaniBreakpoints.navigationPhoneMax;
    final forced = forcedStates ?? const <WidgetState>{};

    final (Color bg, Color fg, IconData icon) = switch (tone) {
      BannerTone.info => (
          colors.accentSoft,
          colors.accentFg,
          AppIcons.infoOutline,
        ),
      BannerTone.accent => (
          colors.accentSoft,
          colors.accentFg,
          AppIcons.schedule,
        ),
      BannerTone.warning => (
          colors.warningSoft,
          colors.warningFg,
          AppIcons.warningAmberOutlined,
        ),
      BannerTone.danger => (
          colors.dangerSoft,
          colors.dangerFg,
          AppIcons.errorOutline,
        ),
      BannerTone.success => (
          colors.successSoft,
          colors.successFg,
          AppIcons.checkCircleOutline,
        ),
    };

    final actionHeight = desktop ? spacing.controlSm : spacing.hitTarget;
    final actionSize = desktop ? AppButtonSize.sm : AppButtonSize.md;
    final disabledForced = forced.contains(WidgetState.disabled);

    Widget buildAction(PageStateAction action, {required bool leading}) {
      final disabled = disabledForced || onAction == null;
      return AppButton(
        label: action.label,
        onPressed: disabled ? null : () => onAction!(action.id),
        variant: leading
            ? AppButtonVariant.secondary
            : AppButtonVariant.ghost,
        size: actionSize,
        minHeight: actionHeight,
        forcedStates: forcedStates,
      );
    }

    final actionWidgets = <Widget>[
      for (var i = 0; i < actions.length; i++)
        buildAction(actions[i], leading: i == 0),
    ];

    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        AppText.bodyStrong(title, color: fg),
        if (body != null && body!.isNotEmpty) ...[
          SizedBox(height: spacing.s1),
          Text(
            body!,
            style: typography.caption.copyWith(color: colors.fgMuted),
          ),
        ],
      ],
    );

    final leading = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(top: spacing.s1 / 2),
          child: Icon(icon, size: _iconSize, color: fg),
        ),
        SizedBox(width: spacing.s2),
        Expanded(child: copy),
        if (onDismiss != null) ...[
          SizedBox(width: spacing.s2),
          _DismissFace(
            onPressed: onDismiss,
            tone: fg,
            forcedStates: forcedStates,
          ),
        ],
      ],
    );

    final Widget content;
    if (desktop || actionWidgets.isEmpty) {
      content = Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(child: leading),
          if (actionWidgets.isNotEmpty) ...[
            SizedBox(width: spacing.s3),
            ...[
              for (var i = 0; i < actionWidgets.length; i++) ...[
                if (i > 0) SizedBox(width: spacing.s2),
                actionWidgets[i],
              ],
            ],
          ],
        ],
      );
    } else {
      // Phone: stack actions under the text. Indent to the text's left edge
      // (icon + gap), matching AppInlineNotice alignment.
      final textIndent = _iconSize + spacing.s2;
      content = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          leading,
          VGap(spacing.s2),
          Padding(
            padding: EdgeInsets.only(left: textIndent),
            child: Wrap(
              spacing: spacing.s2,
              runSpacing: spacing.s2,
              children: actionWidgets,
            ),
          ),
        ],
      );
    }

    return ColoredBox(
      color: bg,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: spacing.s4,
          vertical: spacing.s3,
        ),
        child: content,
      ),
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

    return Tooltip(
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
