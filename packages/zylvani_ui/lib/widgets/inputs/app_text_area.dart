import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';

/// Multi-line Warm Obsidian text area with label, helper/error text, live
/// tabular character counter, and smooth 180ms hover/focus border transitions.
class AppTextArea extends StatefulWidget {
  const AppTextArea({
    super.key,
    this.controller,
    this.label,
    this.hint,
    this.helperText,
    this.errorText,
    this.minLines = 3,
    this.maxLines = 6,
    this.maxLength,
    this.enabled = true,
    this.onChanged,
    this.semanticsIdentifier,
  });

  final TextEditingController? controller;
  final String? label;
  final String? hint;
  final String? helperText;
  final String? errorText;
  final int minLines;
  final int maxLines;
  final int? maxLength;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final String? semanticsIdentifier;

  @override
  State<AppTextArea> createState() => _AppTextAreaState();
}

class _AppTextAreaState extends State<AppTextArea> {
  late TextEditingController _controller;
  bool _ownsController = false;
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
    _focusNode.addListener(_onChanged);
    _controller.addListener(_onChanged);
  }

  @override
  void didUpdateWidget(covariant AppTextArea oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _controller.removeListener(_onChanged);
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
      _controller.addListener(_onChanged);
    }
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onChanged);
    _focusNode.dispose();
    _controller.removeListener(_onChanged);
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final input = theme.input;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final duration =
        reducedMotion ? Duration.zero : const Duration(milliseconds: 180);

    final count = _controller.text.length;
    final overLimit = widget.maxLength != null && count > widget.maxLength!;
    final hasError =
        overLimit || (widget.errorText != null && widget.errorText!.isNotEmpty);
    final focused = _focusNode.hasFocus;

    final borderColor = hasError
        ? input.errorBorderColor
        : focused
            ? input.focusedBorderColor
            : _hovered && widget.enabled
                ? colors.borderStrong
                : input.borderColor;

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
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: ZylvaniTestSemantics(
              identifier: widget.semanticsIdentifier,
              label: widget.label ?? widget.hint ?? 'Text area',
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                enabled: widget.enabled,
                minLines: widget.minLines,
                maxLines: widget.maxLines,
                onChanged: widget.onChanged,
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
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
          ),
        ),
        if (widget.errorText != null ||
            widget.helperText != null ||
            widget.maxLength != null) ...[
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: widget.errorText != null && widget.errorText!.isNotEmpty
                    ? Text(
                        widget.errorText!,
                        style: type.caption.copyWith(color: colors.error),
                      )
                    : widget.helperText != null
                        ? Text(
                            widget.helperText!,
                            style: type.caption.copyWith(
                              color: colors.textMuted,
                            ),
                          )
                        : const SizedBox.shrink(),
              ),
              if (widget.maxLength != null)
                Text(
                  '$count / ${widget.maxLength}',
                  style: type.caption.copyWith(
                    color: overLimit ? colors.error : colors.textSubtle,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
