import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/app_icon_button.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// Password input with Warm Obsidian surface, smooth 180ms hover/focus border
/// transitions, an animated visibility toggle, and an optional 4-step password
/// strength indicator.
class AppPasswordField extends StatefulWidget {
  const AppPasswordField({
    super.key,
    this.controller,
    this.label,
    this.hint,
    this.helperText,
    this.errorText,
    this.enabled = true,
    this.showStrengthIndicator = false,
    this.onChanged,
    this.onSubmitted,
    this.autofillHints = const [AutofillHints.password],
    this.semanticsIdentifier,
  });

  final TextEditingController? controller;
  final String? label;
  final String? hint;
  final String? helperText;
  final String? errorText;
  final bool enabled;
  final bool showStrengthIndicator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final Iterable<String>? autofillHints;
  final String? semanticsIdentifier;

  @override
  State<AppPasswordField> createState() => _AppPasswordFieldState();
}

class _AppPasswordFieldState extends State<AppPasswordField> {
  late TextEditingController _controller;
  bool _ownsController = false;
  bool _obscure = true;
  bool _hovered = false;
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    if (widget.controller != null) {
      _controller = widget.controller!;
    } else {
      _controller = TextEditingController();
      _ownsController = true;
    }
    _focusNode.addListener(_onFocusChange);
    _controller.addListener(_onTextChange);
  }

  @override
  void didUpdateWidget(covariant AppPasswordField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _controller.removeListener(_onTextChange);
      if (_ownsController) {
        _controller.dispose();
        _ownsController = false;
      }
      if (widget.controller != null) {
        _controller = widget.controller!;
      } else {
        _controller = TextEditingController();
        _ownsController = true;
      }
      _controller.addListener(_onTextChange);
    }
  }

  void _onFocusChange() {
    if (mounted) setState(() {});
  }

  void _onTextChange() {
    if (widget.showStrengthIndicator && mounted) setState(() {});
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    _controller.removeListener(_onTextChange);
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  int _strengthScore(String value) {
    if (value.isEmpty) return 0;
    var score = 0;
    if (value.length >= 8) score++;
    if (RegExp(r'[A-Z]').hasMatch(value) && RegExp(r'[a-z]').hasMatch(value)) {
      score++;
    }
    if (RegExp(r'[0-9]').hasMatch(value)) score++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(value) && value.length >= 12) {
      score++;
    }
    return score.clamp(1, 4);
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final input = theme.input;
    final reducedMotion = zylvaniReduceMotionOf(context);
    final duration = reducedMotion
        ? Duration.zero
        : ZylvaniPrimitiveMotion.fast;

    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;
    final focused = _focusNode.hasFocus;

    final borderColor = hasError
        ? input.errorBorderColor
        : focused
        ? input.focusedBorderColor
        : _hovered && widget.enabled
        ? colors.borderStrong
        : input.borderColor;

    final score = widget.showStrengthIndicator
        ? _strengthScore(_controller.text)
        : 0;
    final (strengthLabel, strengthColor) = switch (score) {
      1 => ('Weak', colors.error),
      2 => ('Fair', colors.warn),
      3 => ('Good', colors.info),
      4 => ('Strong', colors.success),
      _ => ('', colors.border),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null) ...[
          Text(
            widget.label!,
            style: type.labelSm.copyWith(
              color: colors.textMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
        ],
        MouseRegion(
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: AnimatedContainer(
            duration: duration,
            curve: ZylvaniPrimitiveMotion.emphasizedCurve,
            decoration: BoxDecoration(
              color: widget.enabled ? input.fillColor : colors.muted,
              borderRadius: BorderRadius.circular(input.radius),
              border: Border.all(
                color: borderColor,
                width: focused ? 1.5 : input.borderWidth,
              ),
            ),
            padding: const EdgeInsets.only(left: 12, right: 4),
            child: Row(
              children: [
                Expanded(
                  child: ZylvaniTestSemantics(
                    identifier: widget.semanticsIdentifier,
                    label: widget.label ?? widget.hint ?? 'Password',
                    child: TextField(
                      controller: _controller,
                      focusNode: _focusNode,
                      enabled: widget.enabled,
                      obscureText: _obscure,
                      autofillHints: widget.autofillHints,
                      onChanged: widget.onChanged,
                      onSubmitted: widget.onSubmitted,
                      style: type.body.copyWith(color: colors.text),
                      decoration: InputDecoration(
                        isDense: true,
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                        hintText: widget.hint,
                        hintStyle: type.body.copyWith(color: colors.textSubtle),
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 10,
                        ),
                      ),
                    ),
                  ),
                ),
                AppIconButton(
                  icon: _obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  tooltip: _obscure ? 'Show password' : 'Hide password',
                  semanticsIdentifier: widget.semanticsIdentifier != null
                      ? '${widget.semanticsIdentifier}-toggle'
                      : null,
                  onPressed: widget.enabled
                      ? () => setState(() => _obscure = !_obscure)
                      : null,
                ),
              ],
            ),
          ),
        ),
        if (widget.showStrengthIndicator) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              for (var i = 1; i <= 4; i++) ...[
                if (i > 1) const SizedBox(width: 4),
                Expanded(
                  child: AnimatedContainer(
                    duration: duration,
                    curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                    height: 4,
                    decoration: BoxDecoration(
                      color: i <= score ? strengthColor : colors.raised,
                      borderRadius: BorderRadius.circular(theme.radii.full),
                    ),
                  ),
                ),
              ],
              if (strengthLabel.isNotEmpty) ...[
                const SizedBox(width: 8),
                Text(
                  strengthLabel,
                  style: type.caption.copyWith(
                    color: strengthColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ],
          ),
        ],
        if (hasError) ...[
          const SizedBox(height: 4),
          Text(
            widget.errorText!,
            style: type.caption.copyWith(color: colors.error),
          ),
        ] else if (widget.helperText != null) ...[
          const SizedBox(height: 4),
          Text(
            widget.helperText!,
            style: type.caption.copyWith(color: colors.textMuted),
          ),
        ],
      ],
    );
  }
}
