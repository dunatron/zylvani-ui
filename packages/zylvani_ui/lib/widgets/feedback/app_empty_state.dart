import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/tokens/breakpoints.dart';
import '../../theme/tokens/measure.dart';
import '../buttons/app_button.dart';
import '../buttons/app_button_variant.dart';
import '../layout/v_gap.dart';
import '../typography/app_text.dart';

/// Canonical Warm Obsidian empty state surface.
///
/// Features an icon badge, headline, concise description (within
/// [ZylvaniMeasure.readingWidth]), primary/secondary/ghost [AppButton]
/// actions, optional [compact] density, [framed] surface card, and
/// [centered] alignment.
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.title,
    required this.body,
    this.icon = AppIcons.inboxOutlined,
    this.primaryLabel,
    this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
    this.ghostLabel,
    this.onGhost,
    this.compact = false,
    this.framed = false,
    this.centered = false,
    this.primaryActionSemanticsIdentifier,
    this.secondaryActionSemanticsIdentifier,
    this.ghostActionSemanticsIdentifier,
    this.semanticsIdentifier,
  });

  final String title;

  /// Supporting copy; writers keep it to one or two sentences. It wraps onto
  /// as many lines as it needs, so the full description stays readable on
  /// narrow viewports and at large text scales.
  final String body;

  final IconData icon;

  final String? primaryLabel;
  final VoidCallback? onPrimary;

  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  final String? ghostLabel;
  final VoidCallback? onGhost;

  final bool compact;
  final bool framed;
  final bool centered;

  final String? primaryActionSemanticsIdentifier;
  final String? secondaryActionSemanticsIdentifier;
  final String? ghostActionSemanticsIdentifier;

  /// Walk id for informational empty states with no actions.
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final theme = ZylvaniTheme.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final desktop = width >= ZylvaniBreakpoints.navigationPhoneMax;
    final actionHeight = compact
        ? spacing.controlSm
        : (desktop ? spacing.controlMd : spacing.hitTarget);

    final hasLeadingAction = primaryLabel != null || secondaryLabel != null;
    final actions = <Widget>[
      if (primaryLabel != null)
        AppButton(
          label: primaryLabel!,
          onPressed: onPrimary,
          size: compact ? AppButtonSize.sm : AppButtonSize.md,
          minHeight: actionHeight,
          semanticsIdentifier: primaryActionSemanticsIdentifier,
        ),
      if (secondaryLabel != null)
        AppButton(
          label: secondaryLabel!,
          onPressed: onSecondary,
          variant: AppButtonVariant.secondary,
          size: compact ? AppButtonSize.sm : AppButtonSize.md,
          minHeight: actionHeight,
          semanticsIdentifier: secondaryActionSemanticsIdentifier,
        ),
      if (ghostLabel != null)
        Transform.translate(
          offset: Offset(
            (hasLeadingAction || centered) ? 0 : -spacing.s4,
            0,
          ),
          child: AppButton(
            label: ghostLabel!,
            onPressed: onGhost,
            variant: AppButtonVariant.ghost,
            size: compact ? AppButtonSize.sm : AppButtonSize.md,
            minHeight: actionHeight,
            semanticsIdentifier: ghostActionSemanticsIdentifier,
          ),
        ),
    ];

    final badgeSize = compact ? 38.0 : 48.0;
    final iconSize = compact ? 18.0 : 22.0;

    Widget content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment:
          centered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        Container(
          width: badgeSize,
          height: badgeSize,
          decoration: BoxDecoration(
            color: theme.colors.raised,
            borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.md),
            border: Border.all(color: theme.colors.border),
          ),
          child: Icon(icon, size: iconSize, color: colors.fgMuted),
        ),
        compact ? VGap.md() : VGap.lg(),
        Semantics(
          header: true,
          child: AppText.title(
            title,
            textAlign: centered ? TextAlign.center : TextAlign.start,
          ),
        ),
        VGap.sm(),
        ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: ZylvaniMeasure.readingWidth,
          ),
          child: AppText.body(
            body,
            color: colors.fgMuted,
            textAlign: centered ? TextAlign.center : TextAlign.start,
          ),
        ),
        if (actions.isNotEmpty) ...[
          compact ? VGap.md() : VGap.lg(),
          Wrap(
            spacing: spacing.s2,
            runSpacing: spacing.s2,
            alignment: centered ? WrapAlignment.center : WrapAlignment.start,
            children: actions,
          ),
        ],
      ],
    );

    if (framed) {
      content = Container(
        width: double.infinity,
        padding: EdgeInsets.all(compact ? spacing.s4 : spacing.s6),
        decoration: BoxDecoration(
          color: theme.colors.surface,
          borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.card),
          border: Border.all(color: theme.colors.borderSubtle),
        ),
        child: content,
      );
    } else {
      content = Padding(
        padding: EdgeInsets.symmetric(
          vertical: compact ? spacing.s4 : spacing.s8,
        ),
        child: content,
      );
    }

    return Semantics(
      container: true,
      explicitChildNodes: true,
      identifier: semanticsIdentifier,
      child: content,
    );
  }
}
