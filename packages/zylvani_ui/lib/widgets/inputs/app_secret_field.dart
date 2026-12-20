import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/zylvani_interactive_surface.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// Masked secret input/display field with Reveal/Hide eye toggle, zero-width-jump
/// Copy button, optional `onGenerate` key generator trigger, and an optional
/// live strength meter bar (`Weak` / `Fair` / `Good` / `Strong`).
class AppSecretField extends StatefulWidget {
  const AppSecretField({
    super.key,
    this.controller,
    this.initialValue = '',
    this.label,
    this.placeholder = 'Enter secret or API key',
    this.readOnly = false,
    this.showStrengthMeter = false,
    this.onChanged,
    this.onGenerate,
    this.onCopied,
    this.semanticsIdentifier,
  });

  final TextEditingController? controller;
  final String initialValue;
  final String? label;
  final String placeholder;
  final bool readOnly;
  final bool showStrengthMeter;
  final ValueChanged<String>? onChanged;
  final String Function()? onGenerate;
  final VoidCallback? onCopied;
  final String? semanticsIdentifier;

  /// Evaluates secret strength from 1 (Weak) to 4 (Strong).
  static int evaluateStrength(String value) {
    if (value.isEmpty) return 0;
    int score = 0;
    if (value.length >= 8) score++;
    if (value.length >= 16) score++;
    final hasMixed =
        RegExp(r'[a-z]').hasMatch(value) && RegExp(r'[A-Z]').hasMatch(value);
    final hasDigit = RegExp(r'[0-9]').hasMatch(value);
    final hasSymbol = RegExp(r'[^a-zA-Z0-9]').hasMatch(value);
    if (hasMixed || (hasDigit && value.length >= 10)) score++;
    if (hasSymbol || (value.length >= 24 && hasDigit)) score++;
    return score.clamp(1, 4);
  }

  @override
  State<AppSecretField> createState() => _AppSecretFieldState();
}

class _AppSecretFieldState extends State<AppSecretField> {
  TextEditingController? _internalController;
  bool _revealed = false;
  bool _copied = false;
  Timer? _resetTimer;

  TextEditingController get _controller =>
      widget.controller ?? _internalController!;

  @override
  void initState() {
    super.initState();
    if (widget.controller == null) {
      _internalController = TextEditingController(text: widget.initialValue);
    }
    _controller.addListener(_onTextUpdated);
  }

  @override
  void dispose() {
    _resetTimer?.cancel();
    _controller.removeListener(_onTextUpdated);
    _internalController?.dispose();
    super.dispose();
  }

  void _onTextUpdated() {
    if (mounted) setState(() {});
  }

  Future<void> _copySecret() async {
    await Clipboard.setData(ClipboardData(text: _controller.text));
    widget.onCopied?.call();
    if (!mounted) return;
    setState(() => _copied = true);
    _resetTimer?.cancel();
    _resetTimer = Timer(ZylvaniPrimitiveMotion.slow * 5, () {
      if (mounted) setState(() => _copied = false);
    });
  }

  void _generateSecret() {
    if (widget.onGenerate == null) return;
    final generated = widget.onGenerate!();
    _controller.text = generated;
    _controller.selection = TextSelection.collapsed(offset: generated.length);
    widget.onChanged?.call(generated);
  }

  (String label, Color color) _strengthMeta(
    int score,
    ZylvaniSemanticColors colors,
  ) {
    switch (score) {
      case 0:
        return ('Empty', colors.textSubtle);
      case 1:
        return ('Weak', colors.error);
      case 2:
        return ('Fair', colors.warn);
      case 3:
        return ('Good', colors.info);
      default:
        return ('Strong', colors.success);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final duration = zylvaniReduceMotionOf(context)
        ? Duration.zero
        : ZylvaniPrimitiveMotion.fast;
    final score = AppSecretField.evaluateStrength(_controller.text);
    final (strengthLabel, strengthColor) = _strengthMeta(score, colors);

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-secret-field',
      label: widget.label ?? 'Secret field',
      container: true,
      explicitChildNodes: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.label != null) ...[
            Text(
              widget.label!,
              style: type.labelSm.copyWith(color: colors.textMuted),
            ),
            const SizedBox(height: 6),
          ],
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: ZylvaniPrimitiveSpace.s3,
              vertical: ZylvaniPrimitiveSpace.s2,
            ),
            decoration: BoxDecoration(
              color: colors.bg,
              borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.md),
              border: Border.all(color: colors.border),
            ),
            child: Wrap(
              spacing: ZylvaniPrimitiveSpace.s2,
              runSpacing: ZylvaniPrimitiveSpace.s2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 160),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.key_rounded,
                        size: 16,
                        color: colors.textMuted,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          readOnly: widget.readOnly,
                          obscureText: !_revealed,
                          onChanged: widget.onChanged,
                          style: type.mono.copyWith(
                            color: colors.text,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                          decoration: InputDecoration(
                            isDense: true,
                            border: InputBorder.none,
                            hintText: widget.placeholder,
                            hintStyle: type.mono.copyWith(
                              color: colors.textSubtle,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 6,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    // Reveal / Hide toggle (zero-width-jump)
                    ZylvaniInteractiveSurface(
                      semanticsIdentifier: 'secret-toggle-reveal',
                      semanticLabel: _revealed
                          ? 'Hide secret'
                          : 'Reveal secret',
                      semanticToggled: _revealed,
                      onTap: () => setState(() => _revealed = !_revealed),
                      duration: duration,
                      borderRadius: BorderRadius.circular(
                        ZylvaniPrimitiveRadius.pill,
                      ),
                      restingColor: colors.surface,
                      hoverColor: colors.hoverOverlay,
                      restingBorderColor: colors.borderSubtle,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          ExcludeSemantics(
                            child: Opacity(
                              opacity: 0,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const SizedBox(width: 14),
                                  const SizedBox(width: 5),
                                  Text('Reveal', style: type.labelSm),
                                ],
                              ),
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _revealed
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                size: 14,
                                color: colors.textMuted,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                _revealed ? 'Hide' : 'Reveal',
                                style: type.labelSm.copyWith(
                                  color: colors.text,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    // Zero-width-jump Copy button
                    ZylvaniInteractiveSurface(
                      semanticsIdentifier: 'secret-copy-btn',
                      semanticLabel: _copied ? 'Secret copied' : 'Copy secret',
                      onTap: _copySecret,
                      duration: duration,
                      borderRadius: BorderRadius.circular(
                        ZylvaniPrimitiveRadius.pill,
                      ),
                      restingColor: _copied ? colors.successBg : colors.surface,
                      hoverColor: _copied
                          ? colors.successBg
                          : colors.hoverOverlay,
                      restingBorderColor: _copied
                          ? colors.success.withValues(alpha: 0.4)
                          : colors.borderSubtle,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          ExcludeSemantics(
                            child: Opacity(
                              opacity: 0,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const SizedBox(width: 14),
                                  const SizedBox(width: 5),
                                  Text('Copied', style: type.labelSm),
                                ],
                              ),
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _copied
                                    ? Icons.check_rounded
                                    : Icons.copy_rounded,
                                size: 14,
                                color: _copied
                                    ? colors.success
                                    : colors.textMuted,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                _copied ? 'Copied' : 'Copy',
                                style: type.labelSm.copyWith(
                                  color: _copied ? colors.success : colors.text,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (widget.onGenerate != null)
                      ZylvaniInteractiveSurface(
                        semanticsIdentifier: 'secret-generate-btn',
                        semanticLabel: 'Generate new secret',
                        onTap: _generateSecret,
                        duration: duration,
                        borderRadius: BorderRadius.circular(
                          ZylvaniPrimitiveRadius.pill,
                        ),
                        restingColor: colors.surface,
                        hoverColor: colors.hoverOverlay,
                        restingBorderColor: colors.borderSubtle,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.auto_awesome_rounded,
                                size: 14,
                                color: colors.accent,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                'Generate',
                                style: type.labelSm.copyWith(
                                  color: colors.text,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (widget.showStrengthMeter) ...[
            const SizedBox(height: ZylvaniPrimitiveSpace.s2),
            Row(
              children: [
                for (int i = 1; i <= 4; i++) ...[
                  if (i > 1) const SizedBox(width: 4),
                  Expanded(
                    child: AnimatedContainer(
                      duration: duration,
                      height: 4,
                      decoration: BoxDecoration(
                        color: i <= score ? strengthColor : colors.borderSubtle,
                        borderRadius: BorderRadius.circular(
                          ZylvaniPrimitiveRadius.pill,
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 10),
                Text(
                  strengthLabel,
                  style: type.labelSm.copyWith(color: strengthColor),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
