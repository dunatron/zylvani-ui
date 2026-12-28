import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../theme/tokens/measure.dart';

/// Typed option for [AppDropdownField.options].
///
/// The generated menu item renders [label] on a single line with
/// [TextOverflow.ellipsis], so long labels never overflow the field or the
/// menu on narrow viewports or at large text scales.
class AppDropdownOption<T> {
  const AppDropdownOption({
    required this.value,
    required this.label,
    this.enabled = true,
  });

  final T value;
  final String label;
  final bool enabled;
}

/// Responsive dropdown form and filter-bar field built on
/// [DropdownButtonFormField].
///
/// [isExpanded] defaults to `true`, so the selected label and hint fill the
/// available width and truncate with an ellipsis instead of causing a
/// `RenderFlex` overflow in compact filter rows or narrow (320 px / 390 px)
/// viewports. Plain [Text] children of [items] are given single-line ellipsis
/// automatically; use [AppDropdownField.options] for typed options.
///
/// Colours, borders, focus ring, and the menu surface come from the active
/// [ZylvaniTheme], with full light and dark parity.
class AppDropdownField<T> extends StatelessWidget {
  const AppDropdownField({
    super.key,
    required this.items,
    this.value,
    this.onChanged,
    this.label,
    this.hint,
    this.prefixIcon,
    this.validator,
    this.onSaved,
    this.helperText,
    this.errorText,
    this.enabled = true,
    this.dense = false,
    this.isExpanded = true,
    this.semanticLabel,
    this.semanticsIdentifier,
    this.focusNode,
    this.autovalidateMode,
    this.menuMaxHeight,
  });

  /// Builds the field from typed [AppDropdownOption]s.
  AppDropdownField.options({
    super.key,
    required List<AppDropdownOption<T>> options,
    this.value,
    this.onChanged,
    this.label,
    this.hint,
    this.prefixIcon,
    this.validator,
    this.onSaved,
    this.helperText,
    this.errorText,
    this.enabled = true,
    this.dense = false,
    this.isExpanded = true,
    this.semanticLabel,
    this.semanticsIdentifier,
    this.focusNode,
    this.autovalidateMode,
    this.menuMaxHeight,
  }) : items = [
         for (final option in options)
           DropdownMenuItem<T>(
             value: option.value,
             enabled: option.enabled,
             child: Text(
               option.label,
               maxLines: 1,
               softWrap: false,
               overflow: TextOverflow.ellipsis,
             ),
           ),
       ];

  /// Menu entries. Plain [Text] children are ellipsized on one line.
  final List<DropdownMenuItem<T>> items;

  /// Currently selected value. Ignored when it matches no item (or more than
  /// one), in which case [hint] is shown instead of throwing.
  final T? value;

  /// Called with the newly selected value. When null, or when [enabled] is
  /// false, the field is disabled.
  final ValueChanged<T?>? onChanged;

  /// Optional label rendered above the field.
  final String? label;

  /// Placeholder shown when nothing is selected.
  final String? hint;
  final Widget? prefixIcon;
  final FormFieldValidator<T>? validator;
  final FormFieldSetter<T>? onSaved;
  final String? helperText;

  /// Explicit error text. Overrides validator output while non-null.
  final String? errorText;
  final bool enabled;

  /// Compact height and padding for filter bars and toolbars.
  final bool dense;

  /// Whether the field fills its parent's width. Defaults to `true`.
  ///
  /// When the parent gives a bounded width the field always fills it, even if
  /// this is `false`, because [DropdownButton] otherwise sizes itself to its
  /// widest item and overflows narrow parents. `false` only shrink-wraps the
  /// widest item when the parent width is unbounded.
  final bool isExpanded;

  /// Accessible name. Defaults to [label] or [hint].
  final String? semanticLabel;

  /// Stable walk locator, e.g. `projects-status-filter`.
  final String? semanticsIdentifier;
  final FocusNode? focusNode;
  final AutovalidateMode? autovalidateMode;
  final double? menuMaxHeight;

  /// Width used when the field sits in an unbounded slot (for example a
  /// horizontal scroll view or a non-flex [Row] child) and [isExpanded] is
  /// true.
  static const double unboundedWidth = ZylvaniMeasure.range;

  static Widget _ellipsize(Widget child) {
    if (child is Text) {
      if (child.maxLines == 1 && child.overflow == TextOverflow.ellipsis) {
        return child;
      }
      final data = child.data;
      if (data != null) {
        return Text(
          data,
          style: child.style,
          textAlign: child.textAlign,
          textDirection: child.textDirection,
          locale: child.locale,
          textScaler: child.textScaler,
          semanticsLabel: child.semanticsLabel,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
        );
      }
      final span = child.textSpan;
      if (span != null) {
        return Text.rich(
          span,
          style: child.style,
          textAlign: child.textAlign,
          textDirection: child.textDirection,
          locale: child.locale,
          textScaler: child.textScaler,
          semanticsLabel: child.semanticsLabel,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
        );
      }
    }
    return child;
  }

  String? _selectedLabel() {
    for (final item in items) {
      if (item.value == value) {
        final child = item.child;
        if (child is Text) return child.data ?? child.textSpan?.toPlainText();
        return null;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bounded = constraints.hasBoundedWidth;
        final field = _build(context, expand: bounded || isExpanded);
        if (isExpanded && !bounded) {
          return SizedBox(width: unboundedWidth, child: field);
        }
        return field;
      },
    );
  }

  Widget _build(BuildContext context, {required bool expand}) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final input = theme.input;
    final interactive = enabled && onChanged != null;

    final normalized = <DropdownMenuItem<T>>[
      for (final item in items)
        DropdownMenuItem<T>(
          key: item.key,
          value: item.value,
          enabled: item.enabled,
          alignment: item.alignment,
          onTap: item.onTap,
          child: _ellipsize(item.child),
        ),
    ];
    final matches = value == null
        ? 0
        : normalized.where((item) => item.value == value).length;
    final effectiveValue = matches == 1 ? value : null;

    final radius = BorderRadius.circular(input.radius);
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: color, width: width),
        );

    final textStyle = (dense ? type.labelSm : type.body).copyWith(
      color: interactive ? colors.text : colors.textSubtle,
    );
    final verticalPadding = dense ? ZylvaniSpace.xs : 10.0;

    final decoration = InputDecoration(
      isDense: true,
      filled: true,
      fillColor: interactive
          ? input.fillColor
          : Color.alphaBlend(
              colors.text.withValues(alpha: 0.03),
              input.fillColor,
            ),
      prefixIcon: prefixIcon,
      prefixIconColor: interactive ? colors.textMuted : colors.textSubtle,
      helperText: helperText,
      helperStyle: type.caption.copyWith(color: colors.textMuted),
      helperMaxLines: 3,
      errorText: errorText,
      errorStyle: type.caption.copyWith(color: colors.error),
      errorMaxLines: 3,
      contentPadding: EdgeInsets.symmetric(
        horizontal: dense ? ZylvaniSpace.sm : input.paddingX,
        vertical: verticalPadding,
      ),
      border: border(input.borderColor, input.borderWidth),
      enabledBorder: border(input.borderColor, input.borderWidth),
      focusedBorder: border(input.focusedBorderColor, 1.5),
      errorBorder: border(input.errorBorderColor),
      focusedErrorBorder: border(input.errorBorderColor, 1.5),
      disabledBorder: border(colors.borderSubtle, input.borderWidth),
    );

    final hintText = hint;
    final hintWidget = hintText == null
        ? null
        : Text(
            hintText,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            style: textStyle.copyWith(color: colors.textSubtle),
          );

    final field = DropdownButtonFormField<T>(
      items: normalized,
      initialValue: effectiveValue,
      onChanged: interactive ? onChanged : null,
      validator: validator,
      onSaved: onSaved,
      autovalidateMode: autovalidateMode,
      focusNode: focusNode,
      isExpanded: expand,
      isDense: true,
      menuMaxHeight: menuMaxHeight,
      style: textStyle,
      decoration: decoration,
      hint: hintWidget,
      disabledHint: hintWidget,
      icon: const Icon(Icons.keyboard_arrow_down_rounded),
      iconSize: dense ? 18 : 22,
      iconEnabledColor: colors.textMuted,
      iconDisabledColor: colors.textSubtle,
      dropdownColor: colors.raised,
      borderRadius: radius,
      focusColor: colors.hoverOverlay,
      elevation: 4,
      selectedItemBuilder: expand
          ? (context) => [
              for (final item in normalized)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: _ellipsize(item.child),
                ),
            ]
          : null,
    );

    final spokenName = semanticLabel ?? label;
    final Widget result = ZylvaniTestSemantics(
      identifier: semanticsIdentifier,
      label: spokenName,
      value: semanticLabel != null ? _selectedLabel() : null,
      enabled: interactive,
      child: field,
    );

    if (label == null) return result;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label!,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: type.labelSm.copyWith(
            color: colors.textMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
        SizedBox(height: dense ? ZylvaniSpace.xxs : 6),
        result,
      ],
    );
  }
}
