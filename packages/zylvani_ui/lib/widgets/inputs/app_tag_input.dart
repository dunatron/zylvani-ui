import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// Multi-tag input where typing + Enter or comma creates removable Warm
/// Obsidian pill tags and Backspace on an empty input removes the last tag.
class AppTagInput extends StatefulWidget {
  const AppTagInput({
    super.key,
    required this.tags,
    required this.onChanged,
    this.label,
    this.hint = 'Add tag and press Enter...',
    this.helperText,
    this.maxTags,
    this.enabled = true,
    this.semanticsIdentifier,
  });

  final List<String> tags;
  final ValueChanged<List<String>> onChanged;
  final String? label;
  final String hint;
  final String? helperText;
  final int? maxTags;
  final bool enabled;
  final String? semanticsIdentifier;

  @override
  State<AppTagInput> createState() => _AppTagInputState();
}

class _AppTagInputState extends State<AppTagInput> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  final FocusNode _keyListenerFocus = FocusNode(skipTraversal: true);
  bool _hovered = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocus);
  }

  void _onFocus() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocus);
    _focusNode.dispose();
    _keyListenerFocus.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _commit(String raw) {
    final clean = raw.trim();
    if (clean.isEmpty) return;
    if (widget.maxTags != null && widget.tags.length >= widget.maxTags!) return;
    if (widget.tags.any((t) => t.toLowerCase() == clean.toLowerCase())) {
      _controller.clear();
      return;
    }
    widget.onChanged([...widget.tags, clean]);
    _controller.clear();
  }

  void _removeAt(int index) {
    final next = [...widget.tags]..removeAt(index);
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final input = theme.input;
    final isDark = theme.brightness == Brightness.dark;
    final reducedMotion = zylvaniReduceMotionOf(context);
    final duration = reducedMotion
        ? Duration.zero
        : ZylvaniPrimitiveMotion.fast;

    final focused = _focusNode.hasFocus;
    final atLimit =
        widget.maxTags != null && widget.tags.length >= widget.maxTags!;

    final borderColor = focused
        ? input.focusedBorderColor
        : _hovered && widget.enabled
        ? colors.borderStrong
        : input.borderColor;

    final pillBg = Color.alphaBlend(
      colors.text.withValues(alpha: isDark ? 0.12 : 0.09),
      colors.surface,
    );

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
          child: GestureDetector(
            onTap: widget.enabled ? _focusNode.requestFocus : null,
            child: AnimatedContainer(
              duration: duration,
              curve: ZylvaniPrimitiveMotion.emphasizedCurve,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: widget.enabled ? input.fillColor : colors.muted,
                borderRadius: BorderRadius.circular(input.radius),
                border: Border.all(
                  color: borderColor,
                  width: focused ? 1.5 : input.borderWidth,
                ),
              ),
              child: LayoutBuilder(
                builder: (context, tagConstraints) => Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (var i = 0; i < widget.tags.length; i++)
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: tagConstraints.maxWidth,
                        ),
                        child: Container(
                          padding: const EdgeInsets.only(
                            left: 10,
                            right: 6,
                            top: 4,
                            bottom: 4,
                          ),
                          decoration: BoxDecoration(
                            color: pillBg,
                            borderRadius: BorderRadius.circular(
                              theme.radii.full,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  widget.tags[i],
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: type.caption.copyWith(
                                    color: colors.text,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              if (widget.enabled) ...[
                                const SizedBox(width: 4),
                                GestureDetector(
                                  onTap: () => _removeAt(i),
                                  child: Semantics(
                                    button: true,
                                    label: 'Remove ${widget.tags[i]}',
                                    child: Icon(
                                      Icons.close_rounded,
                                      size: 14,
                                      color: colors.textMuted,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    if (widget.enabled && !atLimit)
                      IntrinsicWidth(
                        stepWidth: 40,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minWidth: tagConstraints.maxWidth.isFinite
                                ? math.min(120, tagConstraints.maxWidth)
                                : 120,
                          ),
                          child: KeyboardListener(
                            focusNode: _keyListenerFocus,
                            onKeyEvent: (event) {
                              if (event is KeyDownEvent &&
                                  event.logicalKey ==
                                      LogicalKeyboardKey.backspace &&
                                  _controller.text.isEmpty &&
                                  widget.tags.isNotEmpty) {
                                _removeAt(widget.tags.length - 1);
                              }
                            },
                            child: ZylvaniTestSemantics(
                              identifier: widget.semanticsIdentifier,
                              label: widget.label ?? widget.hint,
                              child: TextField(
                                controller: _controller,
                                focusNode: _focusNode,
                                style: type.body.copyWith(color: colors.text),
                                onChanged: (v) {
                                  if (v.endsWith(',')) {
                                    _commit(v.substring(0, v.length - 1));
                                  }
                                },
                                onSubmitted: (v) {
                                  _commit(v);
                                  _focusNode.requestFocus();
                                },
                                decoration: InputDecoration(
                                  isDense: true,
                                  filled: false,
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  hintText: widget.tags.isEmpty
                                      ? widget.hint
                                      : 'Add...',
                                  hintStyle: type.body.copyWith(
                                    color: colors.textSubtle,
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    vertical: 4,
                                    horizontal: 2,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (widget.helperText != null) ...[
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
