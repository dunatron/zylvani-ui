import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/zylvani_tokens.dart';
import '../../theme/tokens/breakpoints.dart';
import '../../theme/tokens/measure.dart';
import '../buttons/app_button.dart';
import '../buttons/app_button_variant.dart';

/// Editor / create-form actions: Cancel + primary Create/Save.
///
/// Header placement (≥ [ZylvaniBreakpoints.navigationPhoneMax]) is a plain
/// button row for page headers. Below that width the bar is sticky at the
/// bottom with raised chrome. API is Cancel + primary — not
/// [SaveChangesBar]'s Discard / Save changes pair.
class FormActionBar extends StatelessWidget {
  const FormActionBar({
    super.key,
    required this.primaryLabel,
    required this.onPrimary,
    required this.onCancel,
    this.cancelLabel = 'Cancel',
    this.status = FormActionBarStatus.dirty,
    this.dirtyMessage,
    this.savedMessage = 'Saved',
    this.errorMessage,
    this.placement = FormActionBarPlacement.auto,
    this.forcedStates,
  });

  /// Primary action label (`Create monitor`, `Save`, …).
  final String primaryLabel;

  final VoidCallback? onPrimary;
  final VoidCallback? onCancel;

  final String cancelLabel;

  /// dirty / saving / saved / error drive enablement, loading, and status copy.
  final FormActionBarStatus status;

  /// Optional sticky-bar copy while [status] is [FormActionBarStatus.dirty].
  final String? dirtyMessage;

  final String savedMessage;

  /// Sticky-bar copy while [status] is [FormActionBarStatus.error].
  final String? errorMessage;

  final FormActionBarPlacement placement;

  /// Catalogue-only states forwarded to the primary [AppButton].
  final Set<WidgetState>? forcedStates;

  @override
  Widget build(BuildContext context) {
    final phone =
        MediaQuery.sizeOf(context).width <
        ZylvaniBreakpoints.navigationPhoneMax;
    final sticky = switch (placement) {
      FormActionBarPlacement.sticky => true,
      FormActionBarPlacement.header => false,
      FormActionBarPlacement.auto => phone,
    };

    final saving = status == FormActionBarStatus.saving;
    final saved = status == FormActionBarStatus.saved;
    final errored = status == FormActionBarStatus.error;

    final cancelEnabled =
        !saving && onCancel != null && status != FormActionBarStatus.saved;
    final primaryEnabled = switch (status) {
      FormActionBarStatus.dirty ||
      FormActionBarStatus.error => onPrimary != null,
      FormActionBarStatus.saving => true,
      FormActionBarStatus.saved => false,
    };

    final buttons = Row(
      mainAxisSize: sticky ? MainAxisSize.max : MainAxisSize.min,
      children: [
        AppButton(
          label: cancelLabel,
          variant: AppButtonVariant.ghost,
          onPressed: cancelEnabled ? onCancel : null,
        ),
        SizedBox(width: context.zylvaniSpacing.s2),
        if (sticky)
          Expanded(
            child: AppButton(
              label: primaryLabel,
              onPressed: primaryEnabled ? onPrimary : null,
              loading: saving,
              expanded: true,
              forcedStates: forcedStates,
            ),
          )
        else
          AppButton(
            label: primaryLabel,
            onPressed: primaryEnabled ? onPrimary : null,
            loading: saving,
            forcedStates: forcedStates,
          ),
      ],
    );

    if (!sticky) {
      return buttons;
    }

    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final typography = context.zylvaniTypography;
    final radii = context.zylvaniRadii;

    final String? message = switch (status) {
      FormActionBarStatus.dirty => dirtyMessage,
      FormActionBarStatus.saving => 'Saving…',
      FormActionBarStatus.saved => savedMessage,
      FormActionBarStatus.error => errorMessage ?? 'Could not save',
    };
    final messageColor = errored
        ? colors.dangerFg
        : (saved ? colors.fgMuted : colors.fg);

    return Material(
      color: colors.bgRaised,
      borderRadius: radii.smAll,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: spacing.s4,
          vertical: spacing.s3,
        ),
        decoration: BoxDecoration(
          borderRadius: radii.smAll,
          border: Border.all(color: colors.border),
          boxShadow: context.zylvaniElevation.e2,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (message != null && message.isNotEmpty) ...[
              Text(
                message,
                style: typography.body.copyWith(color: messageColor),
              ),
              const SizedBox(height: ZylvaniSpace.xs),
            ],
            buttons,
          ],
        ),
      ),
    );
  }
}

/// Editor action lifecycle for [FormActionBar].
enum FormActionBarStatus { dirty, saving, saved, error }

/// Where [FormActionBar] paints its chrome.
enum FormActionBarPlacement {
  /// Sticky below [ZylvaniBreakpoints.navigationPhoneMax], header otherwise.
  auto,

  /// Plain Cancel + primary row (page header).
  header,

  /// Raised sticky bottom chrome with optional status copy.
  sticky,
}
