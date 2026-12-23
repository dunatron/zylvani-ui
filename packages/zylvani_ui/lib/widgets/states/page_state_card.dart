import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/tokens/breakpoints.dart';
import '../../theme/tokens/measure.dart';
import '../buttons/app_button.dart';
import '../buttons/app_button_variant.dart';
import '../layout/v_gap.dart';
import '../typography/app_text.dart';
import 'feedback_models.dart';

/// Page-level empty / filtered / error / permission-denied archetype.
///
/// Mirrors [AppEmptyState] / [AppErrorState] anatomy with the mock icon tile
/// (40×40 [ZylvaniColors.bgMuted], [ZylvaniRadii.md], [dangerFg] on error).
/// Title has no full stop; body wraps within [ZylvaniMeasure.readingWidth].
/// At most one primary or secondary plus one ghost [AppButton]. Phone actions
/// use [ZylvaniSpacing.hitTarget] (44). Permission denied stays left-aligned.
///
/// Catalogue demos pass [forcedStates] / [forcedStatesTarget] / [loading] /
/// [disabledReason] onto the nested actions.
class PageStateCard extends StatelessWidget {
  const PageStateCard({
    super.key,
    required this.kind,
    required this.title,
    required this.body,
    this.icon,
    this.primaryLabel,
    this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
    this.ghostLabel,
    this.onGhost,
    this.loading = false,
    this.forcedStates,
    this.forcedStatesTarget,
    this.disabledReason,
  }) : assert(
         primaryLabel == null || secondaryLabel == null,
         'Use at most one of primary or secondary',
       );

  final PageStateKind kind;

  /// Title without a trailing full stop.
  final String title;

  /// Supporting copy; writers keep it to one sentence (up to 3 lines).
  final String body;

  /// Overrides the kind default glyph inside the icon tile.
  final IconData? icon;

  final String? primaryLabel;
  final VoidCallback? onPrimary;

  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  final String? ghostLabel;
  final VoidCallback? onGhost;

  /// Loading spinner on the leading action (primary, else secondary).
  final bool loading;

  /// Catalogue-only states painted on [forcedStatesTarget].
  final Set<WidgetState>? forcedStates;

  /// Which action receives [forcedStates]: `primary`, `secondary`, or `ghost`.
  /// Defaults to the leading action when set.
  final String? forcedStatesTarget;

  /// Tooltip when the targeted action is disabled.
  final String? disabledReason;

  IconData get _resolvedIcon {
    if (icon != null) return icon!;
    return switch (kind) {
      PageStateKind.empty => AppIcons.descriptionOutlined,
      PageStateKind.filtered => AppIcons.filterAltOutlined,
      PageStateKind.error => AppIcons.errorOutline,
      PageStateKind.permissionDenied => AppIcons.lockOutline,
    };
  }

  String get _defaultTarget {
    if (primaryLabel != null) return 'primary';
    if (secondaryLabel != null) return 'secondary';
    return 'ghost';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final radii = context.zylvaniRadii;
    final width = MediaQuery.sizeOf(context).width;
    final desktop = width >= ZylvaniBreakpoints.navigationPhoneMax;
    final actionHeight = desktop ? spacing.controlMd : spacing.hitTarget;
    final target = forcedStatesTarget ?? _defaultTarget;
    final tileSize = spacing.controlLg;
    final iconColor =
        kind == PageStateKind.error ? colors.dangerFg : colors.fgMuted;

    final hasLeadingAction =
        primaryLabel != null || secondaryLabel != null;

    Widget action({
      required String label,
      required AppButtonVariant variant,
      required VoidCallback? onPressed,
      required String id,
      bool actionLoading = false,
    }) {
      final forced = id == target ? forcedStates : null;
      final forcedSet = forced ?? const <WidgetState>{};
      final disabled = forcedSet.contains(WidgetState.disabled) ||
          (onPressed == null && !actionLoading);
      Widget button = AppButton(
        label: label,
        onPressed: disabled ? null : onPressed,
        variant: variant,
        size: AppButtonSize.md,
        minHeight: actionHeight,
        loading: actionLoading,
        forcedStates: forced,
      );
      if (disabled &&
          id == target &&
          disabledReason != null &&
          disabledReason!.isNotEmpty) {
        button = Tooltip(message: disabledReason!, child: button);
      }
      return button;
    }

    final actions = <Widget>[
      if (primaryLabel != null)
        action(
          label: primaryLabel!,
          variant: AppButtonVariant.primary,
          onPressed: onPrimary,
          id: 'primary',
          actionLoading: loading,
        ),
      if (secondaryLabel != null)
        action(
          label: secondaryLabel!,
          variant: AppButtonVariant.secondary,
          onPressed: onSecondary,
          id: 'secondary',
          actionLoading: loading && primaryLabel == null,
        ),
      if (ghostLabel != null)
        Transform.translate(
          offset: Offset(hasLeadingAction ? 0 : -spacing.s4, 0),
          child: action(
            label: ghostLabel!,
            variant: AppButtonVariant.ghost,
            onPressed: onGhost,
            id: 'ghost',
          ),
        ),
    ];

    return Padding(
      padding: EdgeInsets.symmetric(vertical: spacing.s8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: tileSize,
            height: tileSize,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.bgMuted,
                borderRadius: radii.mdAll,
              ),
              child: Center(
                child: Icon(
                  _resolvedIcon,
                  size: 20,
                  color: iconColor,
                ),
              ),
            ),
          ),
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
  }
}
