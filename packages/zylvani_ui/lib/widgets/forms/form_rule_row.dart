import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/tokens/breakpoints.dart';
import '../../theme/tokens/measure.dart';
import '../buttons/app_icon_button.dart';
import 'form_models.dart';
import 'form_select.dart';
import 'form_text_field.dart';

/// One assertion / rule row: field select, operator select, value, remove.
///
/// Desktop keeps a single row. Below [ZylvaniBreakpoints.navigationPhoneMax]
/// the row stacks into two lines (field + operator, then value + remove).
/// Row [FormRuleRowModel.errorText] paints on the value field.
class FormRuleRow extends StatefulWidget {
  const FormRuleRow({
    super.key,
    required this.row,
    required this.fieldOptions,
    required this.operatorOptions,
    this.onFieldChanged,
    this.onOperatorChanged,
    this.onValueChanged,
    this.onRemove,
    this.enabled = true,
  });

  final FormRuleRowModel row;
  final List<FormOption> fieldOptions;
  final List<FormOption> operatorOptions;

  final ValueChanged<String>? onFieldChanged;
  final ValueChanged<String>? onOperatorChanged;
  final ValueChanged<String>? onValueChanged;
  final VoidCallback? onRemove;

  final bool enabled;

  @override
  State<FormRuleRow> createState() => _FormRuleRowState();
}

class _FormRuleRowState extends State<FormRuleRow> {
  late final TextEditingController _value;

  @override
  void initState() {
    super.initState();
    _value = TextEditingController(text: widget.row.value);
  }

  @override
  void didUpdateWidget(covariant FormRuleRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.row.id != widget.row.id) {
      _value.text = widget.row.value;
      return;
    }
    if (oldWidget.row.value != widget.row.value &&
        _value.text != widget.row.value) {
      _value.text = widget.row.value;
    }
  }

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final spacing = context.zylvaniSpacing;
    final phone =
        MediaQuery.sizeOf(context).width <
        ZylvaniBreakpoints.navigationPhoneMax;
    final interactive = widget.enabled;

    final field = FormSelect(
      options: widget.fieldOptions,
      value: widget.row.field,
      onChanged: interactive ? widget.onFieldChanged : null,
      enabled: interactive,
      // Bare trigger in the assertion row (no stacked label chrome).
      inline: true,
    );

    final operator = FormSelect(
      options: widget.operatorOptions,
      value: widget.row.operator,
      onChanged: interactive ? widget.onOperatorChanged : null,
      enabled: interactive,
      inline: true,
    );

    final value = FormTextField(
      label: '',
      controller: _value,
      mono: true,
      enabled: interactive,
      errorText: widget.row.errorText,
      onChanged: interactive ? widget.onValueChanged : null,
    );

    final remove = AppIconButton(
      icon: AppIcons.close,
      tooltip: 'Remove assertion',
      onPressed: interactive ? widget.onRemove : null,
    );

    if (phone) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(child: field),
              SizedBox(width: spacing.s2),
              operator,
            ],
          ),
          SizedBox(height: spacing.s2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: value),
              remove,
            ],
          ),
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Flexible(flex: 2, child: field),
        SizedBox(width: spacing.s2),
        operator,
        SizedBox(width: spacing.s2),
        Expanded(flex: 3, child: value),
        SizedBox(width: ZylvaniSpace.xxs),
        remove,
      ],
    );
  }
}
