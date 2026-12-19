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

/// Left-aligned error pattern for new work. Prefer over [ErrorState].
///
/// [dangerFg] icon, title (no full stop), body (up to 3 lines within
/// [ZylvaniMeasure.readingWidth]), a secondary "Try again" [AppButton],
/// and an optional ghost. Actions use [AppButtonSize.md]; height is
/// [ZylvaniSpacing.controlMd] from width 600, else [ZylvaniSpacing.hitTarget].
/// Catalogue [forcedStates] are n/a — paint button states on the nested
/// actions.
class AppErrorState extends StatelessWidget {
  const AppErrorState({
    super.key,
    required this.title,
    required this.body,
    this.onRetry,
    this.ghostLabel,
    this.onGhost,
    this.icon = AppIcons.errorOutline,
    this.actionSemanticsIdentifier,
    this.ghostActionSemanticsIdentifier,
    this.semanticsIdentifier,
  });

  final String title;

  /// Supporting copy; writers keep it to one sentence (up to 3 lines).
  final String body;

  /// Secondary "Try again" action.
  final VoidCallback? onRetry;

  final String? ghostLabel;
  final VoidCallback? onGhost;

  final IconData icon;

  /// Walk id for the secondary Try again button ([onRetry]).
  final String? actionSemanticsIdentifier;

  final String? ghostActionSemanticsIdentifier;

  /// Container id flows wait on, e.g. `issues-error`.
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final width = MediaQuery.sizeOf(context).width;
    final desktop = width >= ZylvaniBreakpoints.navigationPhoneMax;
    final actionHeight = desktop ? spacing.controlMd : spacing.hitTarget;

    final hasLeadingAction = onRetry != null;
    final actions = <Widget>[
      if (onRetry != null)
        AppButton(
          label: 'Try again',
          onPressed: onRetry,
          variant: AppButtonVariant.secondary,
          size: AppButtonSize.md,
          minHeight: actionHeight,
          semanticsIdentifier: actionSemanticsIdentifier,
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

    return Semantics(
      // Async result: announced when it appears. No alert/status role here,
      // because Flutter rejects a role together with liveRegion.
      container: true,
      liveRegion: true,
      identifier: semanticsIdentifier,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: spacing.s8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: ZylvaniSpace.xxl, color: colors.dangerFg),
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
      ),
    );
  }
}
