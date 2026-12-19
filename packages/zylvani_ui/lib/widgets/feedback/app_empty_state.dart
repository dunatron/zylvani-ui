import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/tokens/breakpoints.dart';
import '../../theme/tokens/measure.dart';
import '../buttons/app_button.dart';
import '../buttons/app_button_variant.dart';
import '../layout/v_gap.dart';
import '../typography/app_text.dart';

/// Left-aligned empty pattern for new work. Prefer over [EmptyState].
///
/// Icon, title (no full stop), body (up to 3 lines within
/// [ZylvaniMeasure.readingWidth]), and at most one primary or secondary
/// plus one ghost [AppButton]. Actions use [AppButtonSize.md]; height is
/// [ZylvaniSpacing.controlMd] from width 600, else [ZylvaniSpacing.hitTarget].
/// Catalogue [forcedStates] are n/a — paint button states on the nested
/// actions.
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
    this.primaryActionSemanticsIdentifier,
    this.secondaryActionSemanticsIdentifier,
    this.ghostActionSemanticsIdentifier,
    this.semanticsIdentifier,
  }) : assert(
         primaryLabel == null || secondaryLabel == null,
         'Use at most one of primary or secondary',
       );

  final String title;

  /// Supporting copy; writers keep it to one sentence (up to 3 lines).
  final String body;

  final IconData icon;

  final String? primaryLabel;
  final VoidCallback? onPrimary;

  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  final String? ghostLabel;
  final VoidCallback? onGhost;

  final String? primaryActionSemanticsIdentifier;
  final String? secondaryActionSemanticsIdentifier;
  final String? ghostActionSemanticsIdentifier;

  /// Walk id for informational empty states with no actions.
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final width = MediaQuery.sizeOf(context).width;
    final desktop = width >= ZylvaniBreakpoints.navigationPhoneMax;
    final actionHeight = desktop ? spacing.controlMd : spacing.hitTarget;

    final hasLeadingAction = primaryLabel != null || secondaryLabel != null;
    final actions = <Widget>[
      if (primaryLabel != null)
        AppButton(
          label: primaryLabel!,
          onPressed: onPrimary,
          size: AppButtonSize.md,
          minHeight: actionHeight,
          semanticsIdentifier: primaryActionSemanticsIdentifier,
        ),
      if (secondaryLabel != null)
        AppButton(
          label: secondaryLabel!,
          onPressed: onSecondary,
          variant: AppButtonVariant.secondary,
          size: AppButtonSize.md,
          minHeight: actionHeight,
          semanticsIdentifier: secondaryActionSemanticsIdentifier,
        ),
      if (ghostLabel != null)
        // Ghost label (not box) aligns with body text: offset by md pad.
        Transform.translate(
          offset: Offset(hasLeadingAction ? 0 : -spacing.s4, 0),
          child: AppButton(
            label: ghostLabel!,
            onPressed: onGhost,
            variant: AppButtonVariant.ghost,
            size: AppButtonSize.md,
            minHeight: actionHeight,
            semanticsIdentifier: ghostActionSemanticsIdentifier,
          ),
        ),
    ];

    final content = Padding(
      padding: EdgeInsets.symmetric(vertical: spacing.s8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: ZylvaniSpace.xxl, color: colors.fgSubtle),
          VGap.lg(),
          AppText.title(title, textAlign: TextAlign.start),
          VGap.sm(),
          ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: ZylvaniMeasure.readingWidth,
            ),
            child: AppText.body(
              body,
              color: colors.fgMuted,
              textAlign: TextAlign.start,
              maxLines: 3,
              overflow: TextOverflow.visible,
            ),
          ),
          if (actions.isNotEmpty) ...[
            VGap.lg(),
            Wrap(
              spacing: spacing.s2,
              runSpacing: spacing.s2,
              alignment: WrapAlignment.start,
              children: actions,
            ),
          ],
        ],
      ),
    );
    if (semanticsIdentifier == null) return content;
    return Semantics(
      container: true,
      identifier: semanticsIdentifier,
      child: content,
    );
  }
}
