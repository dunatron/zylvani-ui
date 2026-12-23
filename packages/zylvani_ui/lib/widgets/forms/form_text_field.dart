import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/zylvani_tokens.dart';
import '../../theme/tokens/breakpoints.dart';
import '../../theme/tokens/measure.dart';
import '../inputs/app_text_field.dart';
import '../typography/mono_text.dart';
import 'form_field_frame.dart';

/// Form kit text field: [FormFieldFrame] chrome around [AppTextField].
///
/// Supports mono value style, unit suffix, masked reveal, multiline, counter,
/// and catalogue [forcedStates] (hover / focus / error / disabled). Empty
/// resting border is [ZylvaniColors.borderControl]; filled uses [ZylvaniColors.border].
/// Single-line height is [ZylvaniSpacing.controlMd], or [ZylvaniSpacing.hitTarget]
/// below 600. No Material ripples.
class FormTextField extends StatefulWidget {
  const FormTextField({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.helpText,
    this.errorText,
    this.required = false,
    this.enabled = true,
    this.readOnly = false,
    this.loading = false,
    this.mono = false,
    this.obscureText = false,
    this.unitSuffix,
    this.prefix,
    this.prefixIcon,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.onChanged,
    this.onSubmitted,
    this.disabledTooltip,
    this.trailing,
    this.forcedStates,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,

    /// Stable walk locator forwarded to [AppTextField], e.g. `settings-api-key`.
    this.semanticsIdentifier,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;

  /// Helper under the control. Masked fields default to
  /// [FormFixture.maskedHelper] when this is null.
  final String? helpText;
  final String? errorText;
  final bool required;
  final bool enabled;
  final bool readOnly;

  /// Validating / async check in progress (slug availability, etc.).
  final bool loading;

  /// Use mono type for the value (URLs, headers, queries).
  final bool mono;

  /// Secret field: starts masked with a Reveal control.
  final bool obscureText;

  /// Trailing unit (`%`, `ms`, `min`) in mono.
  final String? unitSuffix;

  final String? prefix;
  final Widget? prefixIcon;
  final int? maxLines;
  final int? minLines;

  /// When set, shows an `n / max` counter under the control.
  final int? maxLength;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  /// Why the field is disabled (catalogue and live).
  final String? disabledTooltip;
  final Widget? trailing;

  /// Catalogue-only: [WidgetState.hovered], [WidgetState.focused],
  /// [WidgetState.error], [WidgetState.disabled].
  final Set<WidgetState>? forcedStates;

  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;

  /// Playwright walk id (kebab-case).
  final String? semanticsIdentifier;

  @override
  State<FormTextField> createState() => _FormTextFieldState();
}

class _FormTextFieldState extends State<FormTextField> {
  TextEditingController? _owned;
  var _revealed = false;

  TextEditingController get _controller => widget.controller ?? _owned!;

  bool get _obscured => widget.obscureText && !_revealed;

  @override
  void initState() {
    super.initState();
    if (widget.controller == null) {
      _owned = TextEditingController();
    }
    _controller.addListener(_onText);
  }

  @override
  void didUpdateWidget(FormTextField old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller?.removeListener(_onText);
      if (widget.controller != null) {
        if (_owned != null) {
          _owned!.removeListener(_onText);
          _owned!.dispose();
          _owned = null;
        }
        widget.controller!.addListener(_onText);
      } else if (_owned == null) {
        _owned = TextEditingController(text: old.controller?.text);
        _owned!.addListener(_onText);
      }
    }
    if (old.obscureText && !widget.obscureText) {
      _revealed = false;
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onText);
    _owned?.dispose();
    super.dispose();
  }

  void _onText() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final spacing = context.zylvaniSpacing;
    final typography = context.zylvaniTypography;
    final theme = Theme.of(context);
    final forced = widget.forcedStates ?? const <WidgetState>{};

    final disabled = !widget.enabled || forced.contains(WidgetState.disabled);
    final showError =
        widget.errorText != null || forced.contains(WidgetState.error);
    final isEmpty = _controller.text.isEmpty;
    final phone =
        MediaQuery.sizeOf(context).width <
        ZylvaniBreakpoints.navigationPhoneMax;

    final help = widget.helpText;

    // AppTextField asserts height == null when obscureText.
    final singleLine = (widget.maxLines ?? 1) == 1;
    final height = singleLine && !_obscured
        ? (phone ? spacing.hitTarget : spacing.controlMd)
        : null;

    final fieldForced = <WidgetState>{
      ...forced,
      if (showError) WidgetState.error,
      if (disabled) WidgetState.disabled,
    };

    OutlineInputBorder side(Color color) => OutlineInputBorder(
      borderRadius: radii.smAll,
      borderSide: BorderSide(color: color),
    );

    final resting = showError
        ? colors.danger
        : isEmpty
        ? colors.borderControl
        : colors.border;

    final extensions = Map<Object, ThemeExtension<dynamic>>.from(
      theme.extensions,
    );
    if (widget.mono) {
      final monoStyles = typography.styles.copyWith(body: typography.mono);
      extensions[ZylvaniTypography] = ZylvaniTypography(styles: monoStyles);
      extensions[ZylvaniTextStyles] = monoStyles;
    }

    final decoration = theme.inputDecorationTheme.copyWith(
      border: side(resting),
      enabledBorder: side(resting),
      focusedBorder: side(colors.focusRing),
      errorBorder: side(colors.danger),
      focusedErrorBorder: side(colors.danger),
      disabledBorder: side(colors.border),
      // FormFieldFrame owns the visible error line.
      errorStyle: const TextStyle(height: 0, fontSize: 0),
    );

    final suffix = _buildSuffix(colors);

    Widget field = Theme(
      data: theme.copyWith(
        splashFactory: NoSplash.splashFactory,
        inputDecorationTheme: decoration,
        extensions: extensions.values,
      ),
      child: AppTextField(
        controller: _controller,
        semanticsIdentifier: widget.semanticsIdentifier,
        semanticsLabel: widget.label,
        hint: widget.hint,
        // Empty string keeps error chrome on the input without a second message.
        errorText: showError ? '' : null,
        obscureText: _obscured,
        enabled: widget.enabled,
        readOnly: widget.readOnly,
        maxLines: widget.obscureText ? 1 : widget.maxLines,
        minLines: widget.obscureText ? null : widget.minLines,
        prefixText: widget.prefix,
        prefixIcon: widget.prefixIcon,
        suffixIcon: suffix,
        suffixIconConstraints: suffix == null
            ? null
            : const BoxConstraints(minWidth: 0, minHeight: 0),
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        keyboardType: widget.keyboardType,
        textInputAction: widget.textInputAction,
        autofillHints: widget.autofillHints,
        height: height,
        forcedStates: fieldForced.isEmpty ? null : fieldForced,
        stackedLabel: true,
      ),
    );

    if (widget.maxLength != null) {
      final count = _controller.text.characters.length;
      field = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          field,
          const SizedBox(height: ZylvaniSpace.xxs),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              '$count / ${widget.maxLength}',
              style: typography.caption.copyWith(
                color: disabled ? colors.fgDisabled : colors.fgMuted,
              ),
            ),
          ),
        ],
      );
    }

    Widget framed = FormFieldFrame(
      label: widget.label,
      required: widget.required,
      helpText: help,
      errorText: widget.errorText,
      trailing: widget.trailing,
      enabled: widget.enabled,
      forcedStates: forced.isEmpty ? null : forced,
      labelOnControl: true,
      child: field,
    );

    if (disabled && widget.disabledTooltip != null) {
      framed = Tooltip(
        message: widget.disabledTooltip!,
        child: framed,
      );
    }

    return framed;
  }

  Widget? _buildSuffix(ZylvaniColors colors) {
    final parts = <Widget>[];

    if (widget.loading) {
      parts.add(
        Padding(
          padding: const EdgeInsets.only(right: ZylvaniSpace.xs),
          child: SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: colors.fgMuted,
            ),
          ),
        ),
      );
    }

    if (widget.unitSuffix != null) {
      parts.add(
        Padding(
          padding: const EdgeInsets.only(right: ZylvaniSpace.xs),
          child: MonoText(
            widget.unitSuffix!,
            small: true,
            color: colors.fgMuted,
          ),
        ),
      );
    }

    if (widget.obscureText) {
      parts.add(
        Padding(
          padding: const EdgeInsets.only(right: ZylvaniSpace.xs),
          child: _RevealToggle(
            identifier: widget.semanticsIdentifier == null
                ? null
                : '${widget.semanticsIdentifier!}-reveal',
            revealed: _revealed,
            onPressed: () => setState(() => _revealed = !_revealed),
          ),
        ),
      );
    }

    if (parts.isEmpty) return null;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: parts,
    );
  }
}

class _RevealToggle extends StatelessWidget {
  const _RevealToggle({
    required this.revealed,
    required this.onPressed,
    this.identifier,
  });

  final String? identifier;
  final bool revealed;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final typography = context.zylvaniTypography;
    final label = revealed ? 'Hide' : 'Reveal';
    return Semantics(
      button: true,
      label: label,
      identifier: identifier,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: ZylvaniSpace.xxs,
              vertical: ZylvaniSpace.xxs,
            ),
            child: ExcludeSemantics(
              child: Text(
                label,
                style: typography.label.copyWith(color: colors.accentFg),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
