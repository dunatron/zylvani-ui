import 'package:flutter/services.dart';

/// What a numeric [AppTextField] accepts.
enum AppNumberInput {
  /// Digits only. A decimal point is dropped.
  integer,

  /// Digits and a single decimal point.
  decimal,
}

/// Keeps a numeric field to digits, and a single decimal point when [kind]
/// is [AppNumberInput.decimal].
///
/// Letters and other characters are removed, including from a paste. A leading
/// minus is kept only when [signed] is true. Empty text is allowed so a field
/// can be cleared.
class AppNumberInputFormatter extends TextInputFormatter {
  const AppNumberInputFormatter(this.kind, {this.signed = false});

  final AppNumberInput kind;
  final bool signed;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final offset = newValue.selection.isValid
        ? newValue.selection.extentOffset
        : newValue.text.length;
    return _filter(
      newValue.text,
      offset,
      decimal: kind == AppNumberInput.decimal,
      signed: signed,
    );
  }
}

/// The number kind implied by a numeric keyboard, or null for text keyboards.
AppNumberInput? appNumberInputForKeyboard(TextInputType? type) {
  final decimal = type?.decimal;
  if (decimal == null) return null;
  return decimal ? AppNumberInput.decimal : AppNumberInput.integer;
}

TextEditingValue _filter(
  String text,
  int offset, {
  required bool decimal,
  required bool signed,
}) {
  final out = StringBuffer();
  var newOffset = 0;
  var seenDot = false;
  final limit = offset.clamp(0, text.length);
  for (var i = 0; i < text.length; i++) {
    final ch = text[i];
    final keep = switch (ch) {
      '-' when signed && out.isEmpty => true,
      '.' when decimal && !seenDot => true,
      _ when _isDigit(ch) => true,
      _ => false, // open-switch: character is an open string
    };
    if (!keep) continue;
    if (ch == '.') seenDot = true;
    out.write(ch);
    if (i < limit) newOffset++;
  }
  final filtered = out.toString();
  return TextEditingValue(
    text: filtered,
    selection: TextSelection.collapsed(
      offset: newOffset.clamp(0, filtered.length),
    ),
  );
}

bool _isDigit(String ch) {
  if (ch.length != 1) return false;
  final code = ch.codeUnitAt(0);
  return code >= 48 && code <= 57;
}
