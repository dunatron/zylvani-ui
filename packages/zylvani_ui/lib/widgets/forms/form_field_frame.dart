import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/tokens/measure.dart';

/// Label chrome around a form control: required mark, help, error, trailing.
///
/// Label sits above the control with [ZylvaniSpace.xs]. Catalogue demos pass
/// [forcedStates] for help / error / disabled; live pages use [helpText],
/// [errorText], and [enabled].
class FormFieldFrame extends StatelessWidget {
  const FormFieldFrame({
    super.key,
    required this.label,
    required this.child,
    this.required = false,
    this.helpText,
    this.errorText,
    this.trailing,
    this.enabled = true,
    this.forcedStates,
    this.labelOnControl = false,
  });

  /// True when [child] already carries [label] as its own semantics name
  /// (FormTextField passes it to the field). Then the frame adds no
  /// Semantics(label:) wrapper, which would land on a separate parent node.
  final bool labelOnControl;

  final String label;
  final Widget child;

  /// When true, paints a danger `*` after [label].
  final bool required;

  /// Muted helper under the control (hidden while an error is shown).
  final String? helpText;

  /// Danger error line with icon under the control.
  final String? errorText;

  /// Optional control on the label row (e.g. a tip or action).
  final Widget? trailing;

  final bool enabled;

  /// Catalogue-only states: [WidgetState.error], [WidgetState.disabled].
  /// Help is forced by passing [helpText] (and no error).
  final Set<WidgetState>? forcedStates;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final typography = context.zylvaniTypography;
    final forced = forcedStates ?? const <WidgetState>{};

    final disabled = !enabled || forced.contains(WidgetState.disabled);
    final showError = errorText != null || forced.contains(WidgetState.error);
    final resolvedError =
        errorText ?? (forced.contains(WidgetState.error) ? 'Required' : null);
    // Help chrome is driven by [helpText] (catalogue "help" column passes it).
    final showHelp = !showError && helpText != null;

    final labelColor = disabled ? colors.fgDisabled : colors.fg;
    final labelStyle = typography.labelSm.copyWith(color: labelColor);

    final labelRow = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Flexible(
          child: ExcludeSemantics(
            child: Text.rich(
              TextSpan(
                text: label,
                style: labelStyle,
                children: [
                  if (required)
                    TextSpan(
                      text: ' *',
                      style: labelStyle.copyWith(color: colors.dangerFg),
                    ),
                ],
              ),
            ),
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: ZylvaniSpace.xxs),
          trailing!,
        ],
      ],
    );

    Widget control = labelOnControl
        ? child
        : Semantics(
            label: label,
            child: child,
          );
    if (disabled) {
      control = Opacity(
        opacity: 0.56,
        child: IgnorePointer(child: control),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label.isNotEmpty || trailing != null) ...[
          labelRow,
          const SizedBox(height: ZylvaniSpace.xs),
        ],
        control,
        if (showHelp && helpText != null) ...[
          const SizedBox(height: ZylvaniSpace.xxs),
          Text(
            helpText!,
            style: typography.caption.copyWith(
              color: disabled ? colors.fgDisabled : colors.fgSubtle,
            ),
          ),
        ],
        if (showError && resolvedError != null) ...[
          const SizedBox(height: ZylvaniSpace.xxs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                AppIcons.errorOutline,
                size: 14,
                color: colors.dangerFg,
              ),
              const SizedBox(width: ZylvaniSpace.xxs),
              Expanded(
                child: Text(
                  resolvedError,
                  style: typography.caption.copyWith(color: colors.dangerFg),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
