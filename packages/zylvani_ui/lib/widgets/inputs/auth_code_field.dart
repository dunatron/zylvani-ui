import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/app_icons.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../layout/zylvani_layout.dart';
import 'app_text_field.dart';

/// Authenticator or recovery code field: digits-only 6-cap (or a recovery
/// code), a clear button, and auto-submit when the sixth digit lands.
class AuthCodeField extends StatefulWidget {
  const AuthCodeField({
    super.key,
    this.textFieldKey,
    this.clearKey,
    this.controller,
    required this.recovery,
    this.enabled = true,
    this.autofocus = false,
    this.label,
    this.stackedLabel = false,
    this.labelStyle = AppFieldLabelStyle.standard,
    this.maxWidth,
    this.onChanged,
    this.onComplete,
  });

  final Key? textFieldKey;
  final Key? clearKey;
  final TextEditingController? controller;
  final bool recovery;
  final bool enabled;
  final bool autofocus;
  final String? label;
  final bool stackedLabel;
  final AppFieldLabelStyle labelStyle;
  final double? maxWidth;
  final ValueChanged<String>? onChanged;

  /// Called once when six totp digits land, or when the user submits a
  /// recovery code from the keyboard. Not called again for the same value
  /// until the field changes.
  final VoidCallback? onComplete;

  @override
  State<AuthCodeField> createState() => _AuthCodeFieldState();
}

class _AuthCodeFieldState extends State<AuthCodeField> {
  TextEditingController? _owned;
  String? _autoSubmitted;

  TextEditingController get _controller =>
      widget.controller ?? (_owned ??= TextEditingController());

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onText);
  }

  @override
  void didUpdateWidget(AuthCodeField old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      (old.controller ?? _owned)?.removeListener(_onText);
      if (widget.controller != null) {
        _owned?.dispose();
        _owned = null;
      }
      _controller.addListener(_onText);
      _autoSubmitted = null;
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onText);
    _owned?.dispose();
    super.dispose();
  }

  void _onText() {
    if (_controller.text.length < 6) _autoSubmitted = null;
    if (mounted) setState(() {});
  }

  void _changed(String value) {
    widget.onChanged?.call(value);
    if (!widget.enabled || widget.recovery || widget.onComplete == null) {
      return;
    }
    if (value.length == 6 && value != _autoSubmitted) {
      _autoSubmitted = value;
      widget.onComplete!();
    }
  }

  void _clear() {
    _controller.clear();
    _autoSubmitted = null;
    widget.onChanged?.call('');
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final text = _controller.text;
    final recovery = widget.recovery;
    void submit() {
      if (widget.enabled) widget.onComplete?.call();
    }

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.enter): submit,
        const SingleActivator(LogicalKeyboardKey.numpadEnter): submit,
      },
      child: AppTextField(
        textFieldKey: widget.textFieldKey,
        controller: _controller,
        label:
            widget.label ?? (recovery ? 'Recovery code' : 'Authenticator code'),
        stackedLabel: widget.stackedLabel,
        labelStyle: widget.labelStyle,
        enabled: widget.enabled,
        autofocus: widget.autofocus,
        refocusOnEnable: true,
        maxWidth:
            widget.maxWidth ?? (context.zylvaniLayout.isCompact ? null : 240),
        keyboardType: recovery ? TextInputType.text : TextInputType.number,
        textInputAction: TextInputAction.done,
        autofillHints: recovery ? null : const [AutofillHints.oneTimeCode],
        inputFormatters: recovery
            ? [
                FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9\- ]')),
                LengthLimitingTextInputFormatter(24),
              ]
            : [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
        onChanged: _changed,
        onSubmitted: (_) => submit(),
        suffixIconConstraints: BoxConstraints(
          minWidth: 0,
          minHeight: spacing.s8,
        ),
        suffixIcon: text.isEmpty
            ? null
            : IconButton(
                key: widget.clearKey ?? const ValueKey('auth-code-clear'),
                tooltip: 'Clear',
                visualDensity: VisualDensity.compact,
                onPressed: widget.enabled ? _clear : null,
                icon: Icon(AppIcons.close, size: 16, color: colors.fgMuted),
              ),
      ),
    );
  }
}
