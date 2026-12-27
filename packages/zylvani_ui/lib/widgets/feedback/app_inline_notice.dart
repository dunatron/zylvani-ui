import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/tokens/breakpoints.dart';
import '../../theme/tokens/measure.dart';
import '../buttons/app_button.dart';
import '../buttons/app_button_variant.dart';
import '../layout/v_gap.dart';
import '../typography/app_text.dart';
import '../overlays/app_tooltip.dart';

/// Info or warning notice in the content column (no card, no soft fill).
///
/// Anatomy: 16 px icon top-aligned to the first text line, body in
/// [ZylvaniColors.fg], at most one ghost action. From width 600 the action
/// trails as ghost [AppButtonSize.sm], centred on the first line. Below 600
/// it stacks under the text as ghost [AppButtonSize.md] (44 hit) with its
/// label aligned to the text's left edge (offset by the button's horizontal
/// padding).
///
/// An optional [title] sits above the message in `bodyStrong` (Settings
/// pass: billing, SSO and GitHub notices name the state, then explain it).
enum AppInlineNoticeTone { info, warning }

class AppInlineNotice extends StatelessWidget {
  const AppInlineNotice({
    super.key,
    required this.message,
    this.title,
    this.tone = AppInlineNoticeTone.info,
    this.actionLabel,
    this.onAction,
    this.icon,
    this.focusNode,
    this.forcedStates,
    this.disabledReason,
  });

  final String message;

  /// Short state line above [message], `bodyStrong` in `fg`.
  final String? title;
  final AppInlineNoticeTone tone;
  final String? actionLabel;
  final VoidCallback? onAction;
  final IconData? icon;
  final FocusNode? focusNode;

  /// Catalogue-only states painted on the ghost action.
  final Set<WidgetState>? forcedStates;

  /// Shown when the action is disabled; explains why.
  final String? disabledReason;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final typography = context.zylvaniTypography;
    final width = MediaQuery.sizeOf(context).width;
    final desktop = width >= ZylvaniBreakpoints.navigationPhoneMax;
    final forced = forcedStates ?? const <WidgetState>{};

    final iconData =
        icon ??
        switch (tone) {
          AppInlineNoticeTone.info => AppIcons.infoOutline,
          AppInlineNoticeTone.warning => AppIcons.warningAmberOutlined,
        };
    final iconColor = switch (tone) {
      AppInlineNoticeTone.info => colors.accent,
      AppInlineNoticeTone.warning => colors.warningFg,
    };

    final bodyStyle = typography.body.copyWith(color: colors.fg);
    final firstLineHeight =
        (bodyStyle.fontSize ?? 14) * (bodyStyle.height ?? 1.0);

    final hasAction = actionLabel != null;
    final disabled = !hasAction
        ? false
        : forced.contains(WidgetState.disabled) || onAction == null;
    final actionSize = desktop ? AppButtonSize.sm : AppButtonSize.md;
    final actionHeight = desktop ? spacing.controlSm : spacing.hitTarget;
    // Ghost md pad (phone stack label-align).
    final ghostPad = spacing.s4;

    Widget? action;
    if (hasAction) {
      Widget button = AppButton(
        label: actionLabel!,
        onPressed: disabled ? null : onAction,
        variant: AppButtonVariant.ghost,
        size: actionSize,
        minHeight: actionHeight,
        focusNode: focusNode,
        forcedStates: forcedStates,
      );
      if (disabled && disabledReason != null && disabledReason!.isNotEmpty) {
        button = AppTooltip(message: disabledReason!, child: button);
      }
      action = button;
    }

    final noticeIcon = Icon(iconData, size: ZylvaniSpace.md, color: iconColor);

    final messageText = AppText.body(
      message,
      color: colors.fg,
      textAlign: TextAlign.start,
    );
    final body = title == null || title!.isEmpty
        ? messageText
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              AppText.bodyStrong(title!, color: colors.fg),
              SizedBox(height: spacing.s1),
              messageText,
            ],
          );

    if (desktop) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          noticeIcon,
          SizedBox(width: spacing.s2),
          Expanded(child: body),
          if (action != null) ...[
            SizedBox(width: spacing.s3),
            Transform.translate(
              offset: Offset(0, (firstLineHeight - actionHeight) / 2),
              child: action,
            ),
          ],
        ],
      );
    }

    // Phone: stack the ghost under the text. Indent to the text's left
    // edge, then offset left by the button's horizontal pad so the label
    // (not the box) lines up with the body.
    final textIndent = ZylvaniSpace.md + spacing.s2;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            noticeIcon,
            SizedBox(width: spacing.s2),
            Expanded(child: body),
          ],
        ),
        if (action != null) ...[
          VGap(spacing.s2),
          Padding(
            padding: EdgeInsets.only(left: textIndent),
            child: Transform.translate(
              offset: Offset(-ghostPad, 0),
              child: action,
            ),
          ),
        ],
      ],
    );
  }
}
