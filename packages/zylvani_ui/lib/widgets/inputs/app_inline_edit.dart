import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../buttons/zylvani_interactive_surface.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// Click-to-edit / Enter-to-edit inline text field with subtle hover pill,
/// pencil affordance, validation, async save spinner, and zero layout jitter.
class AppInlineEdit extends StatefulWidget {
  const AppInlineEdit({
    super.key,
    required this.value,
    required this.onSave,
    this.placeholder = 'Click to edit…',
    this.validator,
    this.style,
    this.enabled = true,
    this.selectAllOnEdit = true,
    this.maxLength,
    this.semanticsIdentifier,
  });

  final String value;
  final FutureOr<void> Function(String newValue) onSave;
  final String placeholder;
  final String? Function(String value)? validator;
  final TextStyle? style;
  final bool enabled;
  final bool selectAllOnEdit;
  final int? maxLength;
  final String? semanticsIdentifier;

  @override
  State<AppInlineEdit> createState() => _AppInlineEditState();
}

class _AppInlineEditState extends State<AppInlineEdit> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _displayFocusNode = FocusNode(
    debugLabel: 'AppInlineEditDisplay',
  );
  final FocusNode _inputFocusNode = FocusNode(debugLabel: 'AppInlineEditInput');

  bool _editing = false;
  bool _saving = false;
  bool _hovered = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _controller.text = widget.value;
    _inputFocusNode.addListener(_handleInputFocusChange);
  }

  @override
  void didUpdateWidget(covariant AppInlineEdit oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_editing && oldWidget.value != widget.value) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _inputFocusNode.removeListener(_handleInputFocusChange);
    _controller.dispose();
    _displayFocusNode.dispose();
    _inputFocusNode.dispose();
    super.dispose();
  }

  void _handleInputFocusChange() {
    if (!_inputFocusNode.hasFocus && _editing && !_saving) {
      _commit();
    }
  }

  void _beginEdit() {
    if (!widget.enabled || _saving || _editing) return;
    _controller.text = widget.value;
    setState(() {
      _editing = true;
      _errorText = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _inputFocusNode.requestFocus();
      if (widget.selectAllOnEdit) {
        _controller.selection = TextSelection(
          baseOffset: 0,
          extentOffset: _controller.text.length,
        );
      }
    });
  }

  void _cancel() {
    if (!_editing || _saving) return;
    _controller.text = widget.value;
    setState(() {
      _editing = false;
      _errorText = null;
    });
    _displayFocusNode.requestFocus();
  }

  Future<void> _commit() async {
    if (!_editing || _saving) return;
    final next = _controller.text.trim();
    final err = widget.validator?.call(next);
    if (err != null) {
      setState(() => _errorText = err);
      _inputFocusNode.requestFocus();
      return;
    }
    if (next == widget.value) {
      setState(() {
        _editing = false;
        _errorText = null;
      });
      return;
    }
    setState(() {
      _saving = true;
      _errorText = null;
    });
    try {
      await widget.onSave(next);
      if (!mounted) return;
      setState(() {
        _saving = false;
        _editing = false;
      });
      _displayFocusNode.requestFocus();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorText = e.toString();
      });
    }
  }

  KeyEventResult _handleInputKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      _cancel();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.enter) {
      _commit();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final reduceMotion = zylvaniReduceMotionOf(context);
    final duration = reduceMotion ? Duration.zero : ZylvaniPrimitiveMotion.fast;
    final effectiveStyle = (widget.style ?? type.body).copyWith(
      color: widget.value.isEmpty ? colors.textSubtle : colors.text,
    );

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier,
      label: widget.value.isEmpty ? widget.placeholder : widget.value,
      value: widget.value,
      enabled: widget.enabled,
      container: true,
      explicitChildNodes: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_editing)
            Focus(
              onKeyEvent: _handleInputKey,
              child: KeyboardFocusRing(
                radius: BorderRadius.circular(ZylvaniPrimitiveRadius.sm),
                child: AnimatedContainer(
                  duration: duration,
                  curve: ZylvaniPrimitiveMotion.standardCurve,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(
                      ZylvaniPrimitiveRadius.sm,
                    ),
                    border: Border.all(
                      color: _errorText != null
                          ? colors.error
                          : colors.borderStrong,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          focusNode: _inputFocusNode,
                          enabled: !_saving,
                          maxLength: widget.maxLength,
                          style: (widget.style ?? type.body).copyWith(
                            color: colors.text,
                          ),
                          decoration: InputDecoration(
                            isDense: true,
                            counterText: '',
                            hintText: widget.placeholder,
                            hintStyle: (widget.style ?? type.body).copyWith(
                              color: colors.textSubtle,
                            ),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (_saving)
                        SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.8,
                            color: colors.accent,
                          ),
                        )
                      else ...[
                        ZylvaniInteractiveSurface(
                          onTap: _commit,
                          borderWidth: 0,
                          borderRadius: BorderRadius.circular(
                            ZylvaniPrimitiveRadius.xs,
                          ),
                          restingColor: Colors.transparent,
                          hoverColor: colors.hoverOverlay,
                          padding: const EdgeInsets.all(3),
                          semanticLabel: 'Save',
                          child: Icon(
                            Icons.check_rounded,
                            size: 15,
                            color: colors.success,
                          ),
                        ),
                        const SizedBox(width: 2),
                        ZylvaniInteractiveSurface(
                          onTap: _cancel,
                          borderWidth: 0,
                          borderRadius: BorderRadius.circular(
                            ZylvaniPrimitiveRadius.xs,
                          ),
                          restingColor: Colors.transparent,
                          hoverColor: colors.hoverOverlay,
                          padding: const EdgeInsets.all(3),
                          semanticLabel: 'Cancel',
                          child: Icon(
                            Icons.close_rounded,
                            size: 15,
                            color: colors.textMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            )
          else
            ZylvaniInteractiveSurface(
              focusNode: _displayFocusNode,
              enabled: widget.enabled,
              onTap: _beginEdit,
              onHoverChanged: (v) => setState(() => _hovered = v),
              pressScale: 1.0,
              borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.sm),
              restingColor: Colors.transparent,
              hoverColor: colors.hoverOverlay,
              pressedColor: colors.muted,
              restingBorderColor: Colors.transparent,
              hoverBorderColor: colors.borderSubtle,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              semanticLabel: widget.value.isEmpty
                  ? widget.placeholder
                  : widget.value,
              semanticHint: 'Activate to edit inline',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      widget.value.isEmpty ? widget.placeholder : widget.value,
                      style: effectiveStyle,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (widget.enabled) ...[
                    const SizedBox(width: 8),
                    AnimatedOpacity(
                      opacity: _hovered ? 1.0 : 0.45,
                      duration: duration,
                      child: Icon(
                        Icons.edit_outlined,
                        size: 14,
                        color: colors.textMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          if (_errorText != null) ...[
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(left: 10),
              child: Text(
                _errorText!,
                style: type.caption.copyWith(color: colors.error),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
