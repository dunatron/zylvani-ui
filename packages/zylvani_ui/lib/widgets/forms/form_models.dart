import 'package:flutter/foundation.dart';

/// One selectable row for selects, checkboxes, and segmented labels.
@immutable
class FormOption {
  const FormOption({
    required this.id,
    required this.label,
    this.enabled = true,
    this.disabledReason,
  });

  final String id;
  final String label;
  final bool enabled;

  /// Tooltip when [enabled] is false.
  final String? disabledReason;
}

/// Radio card for monitor type / routing groups (title + caption).
@immutable
class FormRadioCardOption {
  const FormRadioCardOption({
    required this.id,
    required this.title,
    required this.caption,
    this.trailingHint,
  });

  final String id;
  final String title;
  final String caption;

  /// Optional inline control label (e.g. escalation policy name).
  final String? trailingHint;
}

/// One assertion / rule row: field, operator, value.
@immutable
class FormRuleRowModel {
  const FormRuleRowModel({
    required this.id,
    required this.field,
    required this.operator,
    required this.value,
    this.errorText,
  });

  final String id;
  final String field;
  final String operator;
  final String value;
  final String? errorText;
}
