import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/tokens/measure.dart';
import '../buttons/app_button.dart';
import '../buttons/app_button_variant.dart';
import '../inputs/app_checkbox.dart';
import 'form_models.dart';
import '../overlays/app_tooltip.dart';

/// Wrapping row of [AppCheckbox] options with a ghost Select all control.
///
/// Options (e.g. [FormFixture.regions]) come from the caller. Respects
/// [FormOption.enabled] / [FormOption.disabledReason].
class FormCheckboxGroup extends StatelessWidget {
  const FormCheckboxGroup({
    super.key,
    required this.options,
    required this.values,
    required this.onChanged,
    this.enabled = true,
    this.showSelectAll = true,
  });

  final List<FormOption> options;

  /// Selected option ids.
  final Set<String> values;

  final ValueChanged<Set<String>>? onChanged;

  final bool enabled;

  /// Ghost control that selects every enabled option.
  final bool showSelectAll;

  @override
  Widget build(BuildContext context) {
    final spacing = context.zylvaniSpacing;
    final interactive = enabled && onChanged != null;
    final enabledOptions = options
        .where((o) => o.enabled)
        .map((o) => o.id)
        .toSet();
    final allSelected =
        enabledOptions.isNotEmpty && enabledOptions.every(values.contains);

    final boxes = <Widget>[
      for (final option in options)
        _CheckboxItem(
          option: option,
          checked: values.contains(option.id),
          enabled: interactive && option.enabled,
          onChanged: interactive && option.enabled
              ? (checked) {
                  final next = Set<String>.from(values);
                  if (checked == true) {
                    next.add(option.id);
                  } else {
                    next.remove(option.id);
                  }
                  onChanged!(next);
                }
              : null,
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showSelectAll) ...[
          AppButton(
            label: 'Select all',
            variant: AppButtonVariant.ghost,
            size: AppButtonSize.sm,
            onPressed: interactive && !allSelected
                ? () => onChanged!({...values, ...enabledOptions})
                : null,
          ),
          SizedBox(height: ZylvaniSpace.xs),
        ],
        Wrap(spacing: spacing.s3, runSpacing: ZylvaniSpace.xs, children: boxes),
      ],
    );
  }
}

class _CheckboxItem extends StatelessWidget {
  const _CheckboxItem({
    required this.option,
    required this.checked,
    required this.enabled,
    required this.onChanged,
  });

  final FormOption option;
  final bool checked;
  final bool enabled;
  final ValueChanged<bool?>? onChanged;

  @override
  Widget build(BuildContext context) {
    Widget box = AppCheckbox(
      value: checked,
      label: option.label,
      onChanged: onChanged,
      forcedStates: enabled ? null : {WidgetState.disabled},
    );

    final reason = option.disabledReason;
    if (!option.enabled && reason != null && reason.isNotEmpty) {
      box = AppTooltip(message: reason, child: box);
    }

    return box;
  }
}
