import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../layout/zylvani_layout.dart';
import 'inline_alert_tone.dart';

enum InlineAlertLayout { standard, compact }

@Deprecated('Use AppBanner or AppInlineNotice instead; will be removed in v1.0.0.')
class InlineAlert extends StatelessWidget {
  const InlineAlert({
    super.key,
    required this.message,
    this.tone = InlineAlertTone.info,
    this.title,
    this.action,
    this.layout = InlineAlertLayout.standard,
  });

  final String message;
  final InlineAlertTone tone;
  final String? title;
  final Widget? action;
  final InlineAlertLayout layout;

  @override
  Widget build(BuildContext context) {
    if (layout == InlineAlertLayout.compact) {
      return _buildCompact(context);
    }
    return _buildStandard(context);
  }

  Widget _buildCompact(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final typography = context.zylvaniTypography;
    final spacing = context.zylvaniSpacing;

    final (bg, fg, border, icon) = _toneStyles(colors, tone);

    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (title != null)
          Text(
            title!,
            style: typography.bodyStrong.copyWith(color: fg),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        Text(
          message,
          style: typography.body.copyWith(
            color: title != null ? colors.fg : fg,
          ),
          maxLines: 2,
          overflow: title != null ? TextOverflow.clip : TextOverflow.ellipsis,
        ),
      ],
    );

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: spacing.s3,
        vertical: spacing.s2,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: radii.mdAll,
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: fg),
          SizedBox(width: spacing.s2),
          Expanded(child: copy),
          if (action != null) ...[
            SizedBox(width: spacing.s2),
            action!,
          ],
        ],
      ),
    );
  }

  Widget _buildStandard(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final typography = context.zylvaniTypography;
    final spacing = context.zylvaniSpacing;
    final phone = context.zylvaniLayout.preferPhoneLayout;

    final (bg, fg, border, icon) = _toneStyles(colors, tone);

    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null)
          Text(title!, style: typography.bodyStrong.copyWith(color: fg)),
        Text(
          message,
          style: typography.body.copyWith(
            color: title != null ? colors.fg : fg,
          ),
        ),
      ],
    );

    final body = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: fg),
        SizedBox(width: spacing.s2),
        Expanded(child: copy),
        if (action != null && !phone) ...[
          SizedBox(width: spacing.s3),
          action!,
        ],
      ],
    );

    return Container(
      padding: EdgeInsets.all(spacing.s3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: radii.mdAll,
        border: Border.all(color: border),
      ),
      child: action != null && phone
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                body,
                SizedBox(height: spacing.s3),
                action!,
              ],
            )
          : body,
    );
  }

  (Color bg, Color fg, Color border, IconData icon) _toneStyles(
    ZylvaniColors colors,
    InlineAlertTone tone,
  ) {
    return switch (tone) {
      InlineAlertTone.info => (
        colors.accentSoft,
        colors.accent,
        colors.accent.withValues(alpha: 0.35),
        AppIcons.infoOutline,
      ),
      InlineAlertTone.success => (
        colors.success.withValues(alpha: 0.12),
        colors.successFg,
        colors.success.withValues(alpha: 0.35),
        AppIcons.checkCircleOutline,
      ),
      InlineAlertTone.warning => (
        colors.warning.withValues(alpha: 0.12),
        colors.warningFg,
        colors.warning.withValues(alpha: 0.35),
        AppIcons.warningAmberOutlined,
      ),
      InlineAlertTone.danger => (
        colors.danger.withValues(alpha: 0.12),
        colors.dangerFg,
        colors.danger.withValues(alpha: 0.35),
        AppIcons.errorOutline,
      ),
    };
  }
}
