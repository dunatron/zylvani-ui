import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// Option item for [AppRadioList].
class AppRadioOption<T> {
  const AppRadioOption({
    required this.value,
    required this.label,
    this.subtitle,
    this.enabled = true,
  });

  final T value;
  final String label;
  final String? subtitle;
  final bool enabled;
}

/// Warm Obsidian radio option group with smooth token-driven hover surfaces,
/// animated inner dot, optional subtitles, roving Arrow / Home / End keyboard
/// navigation, and true `:focus-visible` focus ring.
class AppRadioList<T> extends StatefulWidget {
  const AppRadioList({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.label,
    this.enabled = true,
    this.semanticsIdentifier,
  });

  final List<AppRadioOption<T>> options;
  final T? value;
  final ValueChanged<T>? onChanged;
  final String? label;
  final bool enabled;
  final String? semanticsIdentifier;

  @override
  State<AppRadioList<T>> createState() => _AppRadioListState<T>();
}

class _AppRadioListState<T> extends State<AppRadioList<T>> {
  final List<FocusNode> _nodes = <FocusNode>[];

  @override
  void initState() {
    super.initState();
    _syncNodes();
  }

  @override
  void didUpdateWidget(covariant AppRadioList<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.options.length != widget.options.length) {
      _syncNodes();
    }
  }

  void _syncNodes() {
    while (_nodes.length < widget.options.length) {
      _nodes.add(FocusNode());
    }
    while (_nodes.length > widget.options.length) {
      _nodes.removeLast().dispose();
    }
  }

  @override
  void dispose() {
    for (final n in _nodes) {
      n.dispose();
    }
    super.dispose();
  }

  void _moveFocusAndSelect(int fromIndex, int delta) {
    if (!widget.enabled || widget.onChanged == null) return;
    final enabledIndices = <int>[
      for (var i = 0; i < widget.options.length; i++)
        if (widget.options[i].enabled) i,
    ];
    if (enabledIndices.isEmpty) return;
    final pos = enabledIndices.indexOf(fromIndex);
    final nextPos = pos < 0
        ? 0
        : (pos + delta + enabledIndices.length) % enabledIndices.length;
    final target = enabledIndices[nextPos];
    _nodes[target].requestFocus();
    widget.onChanged?.call(widget.options[target].value);
  }

  void _jumpToEdge({required bool toEnd}) {
    if (!widget.enabled || widget.onChanged == null) return;
    final enabledIndices = <int>[
      for (var i = 0; i < widget.options.length; i++)
        if (widget.options[i].enabled) i,
    ];
    if (enabledIndices.isEmpty) return;
    final target = toEnd ? enabledIndices.last : enabledIndices.first;
    _nodes[target].requestFocus();
    widget.onChanged?.call(widget.options[target].value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier,
      label: widget.label ?? 'Radio group',
      container: true,
      explicitChildNodes: true,
      child: Column(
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
          for (var i = 0; i < widget.options.length; i++) ...[
            if (i > 0) const SizedBox(height: 4),
            _RadioRow<T>(
              option: widget.options[i],
              focusNode: _nodes[i],
              selected: widget.options[i].value == widget.value,
              enabled:
                  widget.enabled &&
                  widget.options[i].enabled &&
                  widget.onChanged != null,
              onTap: () => widget.onChanged?.call(widget.options[i].value),
              onMoveDelta: (delta) => _moveFocusAndSelect(i, delta),
              onJumpFirst: () => _jumpToEdge(toEnd: false),
              onJumpLast: () => _jumpToEdge(toEnd: true),
              semanticsIdentifier: widget.semanticsIdentifier != null
                  ? '${widget.semanticsIdentifier}-$i'
                  : null,
            ),
          ],
        ],
      ),
    );
  }
}

class _RadioRow<T> extends StatefulWidget {
  const _RadioRow({
    required this.option,
    required this.focusNode,
    required this.selected,
    required this.enabled,
    required this.onTap,
    required this.onMoveDelta,
    required this.onJumpFirst,
    required this.onJumpLast,
    this.semanticsIdentifier,
  });

  final AppRadioOption<T> option;
  final FocusNode focusNode;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;
  final ValueChanged<int> onMoveDelta;
  final VoidCallback onJumpFirst;
  final VoidCallback onJumpLast;
  final String? semanticsIdentifier;

  @override
  State<_RadioRow<T>> createState() => _RadioRowState<T>();
}

class _RadioRowState<T> extends State<_RadioRow<T>> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final isDark = theme.brightness == Brightness.dark;
    final reducedMotion = zylvaniReduceMotionOf(context);
    final duration = reducedMotion
        ? Duration.zero
        : ZylvaniPrimitiveMotion.fast;

    final hoverBg = colors.text.withValues(alpha: isDark ? 0.05 : 0.04);
    final selectedBg = colors.text.withValues(alpha: isDark ? 0.07 : 0.05);

    final bg = widget.selected
        ? selectedBg
        : _hovered && widget.enabled
        ? hoverBg
        : Colors.transparent;

    return Semantics(
      inMutuallyExclusiveGroup: true,
      child: ZylvaniTestSemantics(
        identifier: widget.semanticsIdentifier,
        label: widget.option.label,
        checked: widget.selected,
        selected: widget.selected,
        enabled: widget.enabled,
        child: KeyboardFocusRing(
          radius: BorderRadius.circular(theme.radii.md),
          child: Focus(
            focusNode: widget.focusNode,
            canRequestFocus: widget.enabled,
            onKeyEvent: (_, event) {
              if (!widget.enabled ||
                  (event is! KeyDownEvent && event is! KeyRepeatEvent)) {
                return KeyEventResult.ignored;
              }
              final key = event.logicalKey;
              if (key == LogicalKeyboardKey.space ||
                  key == LogicalKeyboardKey.enter) {
                widget.onTap();
                return KeyEventResult.handled;
              }
              if (key == LogicalKeyboardKey.arrowDown ||
                  key == LogicalKeyboardKey.arrowRight) {
                widget.onMoveDelta(1);
                return KeyEventResult.handled;
              }
              if (key == LogicalKeyboardKey.arrowUp ||
                  key == LogicalKeyboardKey.arrowLeft) {
                widget.onMoveDelta(-1);
                return KeyEventResult.handled;
              }
              if (key == LogicalKeyboardKey.home) {
                widget.onJumpFirst();
                return KeyEventResult.handled;
              }
              if (key == LogicalKeyboardKey.end) {
                widget.onJumpLast();
                return KeyEventResult.handled;
              }
              return KeyEventResult.ignored;
            },
            child: MouseRegion(
              cursor: widget.enabled
                  ? SystemMouseCursors.click
                  : SystemMouseCursors.basic,
              onEnter: (_) => setState(() => _hovered = true),
              onExit: (_) => setState(() => _hovered = false),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: widget.enabled ? widget.onTap : null,
                child: AnimatedContainer(
                  duration: duration,
                  curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(theme.radii.md),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: AnimatedContainer(
                          duration: duration,
                          curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: widget.selected
                                ? colors.accent
                                : Colors.transparent,
                            border: Border.all(
                              color: !widget.enabled
                                  ? colors.borderSubtle
                                  : widget.selected
                                  ? colors.accent
                                  : (_hovered
                                        ? colors.borderStrong
                                        : colors.border),
                              width: 1.5,
                            ),
                          ),
                          child: Center(
                            child: AnimatedScale(
                              scale: widget.selected ? 1.0 : 0.0,
                              duration: duration,
                              curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                              child: Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: colors.accentInk,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.option.label,
                              style: type.body.copyWith(
                                color: widget.enabled
                                    ? colors.text
                                    : colors.textSubtle,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            if (widget.option.subtitle != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                widget.option.subtitle!,
                                style: type.caption.copyWith(
                                  color: colors.textMuted,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
