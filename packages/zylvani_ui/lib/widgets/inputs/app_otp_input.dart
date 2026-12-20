import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// Segmented N-digit Warm Obsidian verification code input with auto-advance,
/// Backspace jump-back, full-code paste distribution, smooth 180ms active
/// cell highlights, and error state.
class AppOtpInput extends StatefulWidget {
  const AppOtpInput({
    super.key,
    this.length = 6,
    this.initialValue = '',
    this.onChanged,
    this.onCompleted,
    this.label,
    this.errorText,
    this.enabled = true,
    this.obscureText = false,
    this.semanticsIdentifier,
  }) : assert(length >= 2 && length <= 10);

  final int length;
  final String initialValue;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onCompleted;
  final String? label;
  final String? errorText;
  final bool enabled;
  final bool obscureText;
  final String? semanticsIdentifier;

  @override
  State<AppOtpInput> createState() => _AppOtpInputState();
}

class _AppOtpInputState extends State<AppOtpInput> {
  late List<TextEditingController> _controllers;
  late List<FocusNode> _focusNodes;
  int? _focusedIndex;
  bool _suppressNotify = false;

  @override
  void initState() {
    super.initState();
    _initFields();
  }

  void _initFields() {
    final clean = widget.initialValue.replaceAll(RegExp(r'\s+'), '');
    _controllers = List.generate(widget.length, (i) {
      final char = i < clean.length ? clean[i] : '';
      return TextEditingController(text: char);
    });
    _focusNodes = List.generate(widget.length, (i) {
      final node = FocusNode(
        onKeyEvent: (_, event) => _handleCellKey(i, event),
      );
      node.addListener(() {
        if (node.hasFocus && _focusedIndex != i) {
          setState(() => _focusedIndex = i);
        } else if (!node.hasFocus && _focusedIndex == i) {
          setState(() => _focusedIndex = null);
        }
      });
      return node;
    });
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  String get _currentValue => _controllers.map((c) => c.text).join();

  void _notify() {
    if (_suppressNotify) return;
    final val = _currentValue;
    widget.onChanged?.call(val);
    if (val.length == widget.length) {
      widget.onCompleted?.call(val);
    }
  }

  KeyEventResult _handleCellKey(int index, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.backspace &&
        _controllers[index].text.isEmpty &&
        index > 0) {
      _controllers[index - 1].clear();
      _focusNodes[index - 1].requestFocus();
      _notify();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowLeft && index > 0) {
      _focusNodes[index - 1].requestFocus();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowRight &&
        index < widget.length - 1) {
      _focusNodes[index + 1].requestFocus();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _handleTextChanged(int index, String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[^0-9A-Za-z]'), '');
    if (cleaned.isEmpty) {
      _notify();
      return;
    }

    if (cleaned.length > 1) {
      // Paste or multi-character input: distribute across cells from index.
      _suppressNotify = true;
      var cursor = index;
      for (var i = 0; i < cleaned.length && cursor < widget.length; i++) {
        _controllers[cursor].text = cleaned[i];
        _controllers[cursor].selection = const TextSelection.collapsed(
          offset: 1,
        );
        cursor++;
      }
      _suppressNotify = false;
      final nextFocus = cursor < widget.length ? cursor : widget.length - 1;
      _focusNodes[nextFocus].requestFocus();
      _notify();
      return;
    }

    // Single character typed
    _controllers[index].text = cleaned;
    _controllers[index].selection = const TextSelection.collapsed(offset: 1);
    if (index < widget.length - 1) {
      _focusNodes[index + 1].requestFocus();
    }
    _notify();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;
    final duration = zylvaniReduceMotionOf(context)
        ? Duration.zero
        : ZylvaniPrimitiveMotion.fast;

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-otp-input',
      label: widget.label ?? 'Verification code',
      container: true,
      explicitChildNodes: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.label != null) ...[
            Text(
              widget.label!,
              style: type.caption.copyWith(
                color: colors.textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
          ],
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < widget.length; i++)
                _buildCell(
                  index: i,
                  colors: colors,
                  type: type,
                  hasError: hasError,
                  duration: duration,
                ),
            ],
          ),
          if (hasError) ...[
            const SizedBox(height: 8),
            Text(
              widget.errorText!,
              style: type.caption.copyWith(color: colors.error),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCell({
    required int index,
    required ZylvaniSemanticColors colors,
    required ZylvaniTypography type,
    required bool hasError,
    required Duration duration,
  }) {
    final focused = _focusedIndex == index;
    final filled = _controllers[index].text.isNotEmpty;

    final borderColor = hasError
        ? colors.error
        : (focused
              ? colors.accent
              : (filled ? colors.borderStrong : colors.borderSubtle));
    final fillColor = focused ? colors.raised : colors.surface;

    return ZylvaniTestSemantics(
      identifier:
          '${widget.semanticsIdentifier ?? 'app-otp-input'}-cell-$index',
      label: 'Digit ${index + 1}',
      child: AnimatedContainer(
        duration: duration,
        curve: ZylvaniPrimitiveMotion.emphasizedCurve,
        width: 44,
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: fillColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: borderColor,
            width: focused || hasError ? 1.5 : 1.0,
          ),
        ),
        child: TextField(
          controller: _controllers[index],
          focusNode: _focusNodes[index],
          enabled: widget.enabled,
          obscureText: widget.obscureText,
          textAlign: TextAlign.center,
          keyboardType: TextInputType.number,
          textInputAction: index < widget.length - 1
              ? TextInputAction.next
              : TextInputAction.done,
          cursorColor: colors.accent,
          style: type.heading.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.w500,
            color: colors.text,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
          decoration: const InputDecoration(
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
            counterText: '',
            contentPadding: EdgeInsets.zero,
          ),
          onChanged: (v) => _handleTextChanged(index, v),
        ),
      ),
    );
  }
}
