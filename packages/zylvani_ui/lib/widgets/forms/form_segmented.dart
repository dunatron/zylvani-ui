import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/tokens/breakpoints.dart';
import '../inputs/app_segmented_control.dart';
import 'form_field_frame.dart';
import 'form_models.dart';

/// Full-width segmented control for form kits (Interval, Condition, …).
///
/// Composes [AppSegmentedControl] with [AppSegmentedControl.expanded] true.
/// Below [ZylvaniBreakpoints.navigationPhoneMax] each segment is at least
/// [ZylvaniSpacing.hitTarget] tall. Catalogue demos pass [forcedStates].
class FormSegmented extends StatelessWidget {
  const FormSegmented({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.label = '',
    this.enabled = true,
    this.forcedStates,
  });

  final List<FormOption> options;

  /// Selected option [FormOption.id].
  final String value;

  final ValueChanged<String>? onChanged;

  /// Optional stacked label (e.g. Interval, Condition).
  final String label;

  final bool enabled;

  /// Catalogue-only: hovered, focused, selected, disabled.
  final Set<WidgetState>? forcedStates;

  @override
  Widget build(BuildContext context) {
    final spacing = context.zylvaniSpacing;
    final forced = forcedStates ?? const <WidgetState>{};
    final phone = MediaQuery.sizeOf(context).width <
        ZylvaniBreakpoints.navigationPhoneMax;
    final disabled =
        !enabled ||
        onChanged == null ||
        forced.contains(WidgetState.disabled);

    final control = AppSegmentedControl<String>(
      options: [
        for (final option in options)
          AppSegmentedOption(
            value: option.id,
            label: option.label,
            enabled: option.enabled && !disabled,
          ),
      ],
      selected: value,
      onChanged: disabled ? null : onChanged,
      expanded: true,
      label: label.isEmpty ? null : label,
      minHeight: phone ? spacing.hitTarget : spacing.controlMd,
      forcedStates: forced.isEmpty ? null : forced,
    );

    if (label.isEmpty) return control;

    return FormFieldFrame(
      label: label,
      enabled: enabled,
      forcedStates: forced.isEmpty ? null : forced,
      child: control,
    );
  }
}
