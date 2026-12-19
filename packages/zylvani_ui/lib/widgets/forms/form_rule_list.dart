import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../buttons/app_button.dart';
import '../buttons/app_button_variant.dart';
import 'form_models.dart';
import 'form_rule_row.dart';

/// List of [FormRuleRow] assertions with a ghost Add assertion control.
class FormRuleList extends StatelessWidget {
  const FormRuleList({
    super.key,
    required this.rows,
    required this.fieldOptions,
    required this.operatorOptions,
    this.onAdd,
    this.onRemove,
    this.onFieldChanged,
    this.onOperatorChanged,
    this.onValueChanged,
    this.enabled = true,
    this.addLabel = 'Add assertion',
  });

  final List<FormRuleRowModel> rows;
  final List<FormOption> fieldOptions;
  final List<FormOption> operatorOptions;

  final VoidCallback? onAdd;

  /// Called with the removed row [FormRuleRowModel.id].
  final ValueChanged<String>? onRemove;

  final void Function(String id, String field)? onFieldChanged;
  final void Function(String id, String operator)? onOperatorChanged;
  final void Function(String id, String value)? onValueChanged;

  final bool enabled;
  final String addLabel;

  @override
  Widget build(BuildContext context) {
    final spacing = context.zylvaniSpacing;
    final interactive = enabled;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) SizedBox(height: spacing.s2),
          FormRuleRow(
            key: ValueKey(rows[i].id),
            row: rows[i],
            fieldOptions: fieldOptions,
            operatorOptions: operatorOptions,
            enabled: interactive,
            onFieldChanged: onFieldChanged == null
                ? null
                : (field) => onFieldChanged!(rows[i].id, field),
            onOperatorChanged: onOperatorChanged == null
                ? null
                : (op) => onOperatorChanged!(rows[i].id, op),
            onValueChanged: onValueChanged == null
                ? null
                : (value) => onValueChanged!(rows[i].id, value),
            onRemove: onRemove == null
                ? null
                : () => onRemove!(rows[i].id),
          ),
        ],
        if (rows.isNotEmpty) SizedBox(height: spacing.s2),
        AppButton(
          label: addLabel,
          variant: AppButtonVariant.ghost,
          size: AppButtonSize.sm,
          icon: AppIcons.add,
          onPressed: interactive ? onAdd : null,
        ),
      ],
    );
  }
}
