import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../../foundation/zylvani_reduce_motion.dart';
import '../overlays/app_tooltip.dart';

/// Single toggle option inside [AppToggleButtonGroup].
@immutable
class AppToggleOption<T> {
  const AppToggleOption({
    required this.value,
    this.label,
    this.icon,
    this.tooltip,
    this.enabled = true,
    this.semanticsIdentifier,
  }) : assert(label != null || icon != null);

  final T value;
  final String? label;
  final IconData? icon;
  final String? tooltip;
  final bool enabled;
  final String? semanticsIdentifier;
}

/// Multi-select or single-select Warm Obsidian pill toolbar with smooth
/// token-driven tonal fills, roving Arrow / Home / End keyboard navigation,
/// true `:focus-visible` ring suppression on mouse click, and locked
/// `FontWeight.w500` labels so layout width never jumps.
class AppToggleButtonGroup<T> extends StatefulWidget {
  const AppToggleButtonGroup({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.multiSelect = true,
    this.allowEmpty = true,
    this.semanticsIdentifier,
  });

  final List<AppToggleOption<T>> options;
  final Set<T> selected;
  final ValueChanged<Set<T>> onChanged;
  final bool multiSelect;
  final bool allowEmpty;
  final String? semanticsIdentifier;

  @override
  State<AppToggleButtonGroup<T>> createState() =>
      _AppToggleButtonGroupState<T>();
}

class _AppToggleButtonGroupState<T> extends State<AppToggleButtonGroup<T>> {
  final List<FocusNode> _nodes = <FocusNode>[];

  @override
  void initState() {
    super.initState();
    _syncNodes();
  }

  @override
  void didUpdateWidget(covariant AppToggleButtonGroup<T> oldWidget) {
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

  void _toggle(T value) {
    final next = Set<T>.from(widget.selected);
    if (widget.multiSelect) {
      if (next.contains(value)) {
        if (widget.allowEmpty || next.length > 1) {
          next.remove(value);
        }
      } else {
        next.add(value);
      }
    } else {
      if (next.contains(value)) {
        if (widget.allowEmpty) next.clear();
      } else {
        next
          ..clear()
          ..add(value);
      }
    }
    widget.onChanged(next);
  }

  void _moveFocus(int fromIndex, int delta) {
    final enabledIndices = <int>[
      for (var i = 0; i < widget.options.length; i++)
        if (widget.options[i].enabled) i,
    ];
    if (enabledIndices.isEmpty) return;
    final pos = enabledIndices.indexOf(fromIndex);
    final nextPos = pos < 0
        ? 0
        : (pos + delta + enabledIndices.length) % enabledIndices.length;
    _nodes[enabledIndices[nextPos]].requestFocus();
  }

  void _jumpEdge({required bool toEnd}) {
    final enabledIndices = <int>[
      for (var i = 0; i < widget.options.length; i++)
        if (widget.options[i].enabled) i,
    ];
    if (enabledIndices.isEmpty) return;
    _nodes[toEnd ? enabledIndices.last : enabledIndices.first].requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final isDark = theme.brightness == Brightness.dark;

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-toggle-button-group',
      label: 'Toggle group',
      container: true,
      explicitChildNodes: true,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.pill),
          border: Border.all(
            color: isDark ? Colors.transparent : colors.borderSubtle,
          ),
        ),
        child: Wrap(
          spacing: 3,
          runSpacing: 3,
          children: [
            for (var i = 0; i < widget.options.length; i++)
              _TogglePill<T>(
                option: widget.options[i],
                focusNode: _nodes[i],
                selected: widget.selected.contains(widget.options[i].value),
                onTap: () => _toggle(widget.options[i].value),
                onMoveDelta: (delta) => _moveFocus(i, delta),
                onJumpFirst: () => _jumpEdge(toEnd: false),
                onJumpLast: () => _jumpEdge(toEnd: true),
              ),
          ],
        ),
      ),
    );
  }
}

class _TogglePill<T> extends StatefulWidget {
  const _TogglePill({
    required this.option,
    required this.focusNode,
    required this.selected,
    required this.onTap,
    required this.onMoveDelta,
    required this.onJumpFirst,
    required this.onJumpLast,
  });

  final AppToggleOption<T> option;
  final FocusNode focusNode;
  final bool selected;
  final VoidCallback onTap;
  final ValueChanged<int> onMoveDelta;
  final VoidCallback onJumpFirst;
  final VoidCallback onJumpLast;

  @override
  State<_TogglePill<T>> createState() => _TogglePillState<T>();
}

class _TogglePillState<T> extends State<_TogglePill<T>> {
  bool _hovered = false;
  bool _focused = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final enabled = widget.option.enabled;
    final duration = zylvaniReduceMotionOf(context)
        ? Duration.zero
        : ZylvaniPrimitiveMotion.fast;

    final bg = !enabled
        ? Colors.transparent
        : (widget.selected
              ? colors.raised
              : (_hovered ? colors.hoverOverlay : Colors.transparent));

    final fg = !enabled
        ? colors.textSubtle
        : (widget.selected || _hovered ? colors.text : colors.textMuted);

    Widget pill = ZylvaniTestSemantics(
      identifier: widget.option.semanticsIdentifier,
      label: widget.option.label ?? widget.option.tooltip,
      button: true,
      selected: widget.selected,
      toggled: widget.selected,
      enabled: enabled,
      child: FocusableActionDetector(
        enabled: enabled,
        focusNode: widget.focusNode,
        mouseCursor: enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onShowHoverHighlight: (v) {
          if (_hovered != v) setState(() => _hovered = v);
        },
        onShowFocusHighlight: (v) {
          if (_focused != v) setState(() => _focused = v);
        },
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.arrowRight): NextFocusIntent(),
          SingleActivator(LogicalKeyboardKey.arrowDown): NextFocusIntent(),
          SingleActivator(LogicalKeyboardKey.arrowLeft): PreviousFocusIntent(),
          SingleActivator(LogicalKeyboardKey.arrowUp): PreviousFocusIntent(),
          SingleActivator(LogicalKeyboardKey.home): ScrollIntent(
            direction: AxisDirection.left,
          ),
          SingleActivator(LogicalKeyboardKey.end): ScrollIntent(
            direction: AxisDirection.right,
          ),
        },
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              if (enabled) widget.onTap();
              return null;
            },
          ),
          NextFocusIntent: CallbackAction<NextFocusIntent>(
            onInvoke: (_) {
              widget.onMoveDelta(1);
              return null;
            },
          ),
          PreviousFocusIntent: CallbackAction<PreviousFocusIntent>(
            onInvoke: (_) {
              widget.onMoveDelta(-1);
              return null;
            },
          ),
          ScrollIntent: CallbackAction<ScrollIntent>(
            onInvoke: (intent) {
              if (intent.direction == AxisDirection.left) {
                widget.onJumpFirst();
              } else {
                widget.onJumpLast();
              }
              return null;
            },
          ),
        },
        child: KeyboardFocusRing(
          radius: BorderRadius.circular(ZylvaniPrimitiveRadius.pill),
          focused: _focused,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
            onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
            onTapCancel: enabled
                ? () => setState(() => _pressed = false)
                : null,
            onTap: enabled ? widget.onTap : null,
            child: AnimatedScale(
              scale: _pressed ? 0.97 : 1.0,
              duration: zylvaniReduceMotionOf(context)
                  ? Duration.zero
                  : ZylvaniPrimitiveMotion.instant,
              curve: ZylvaniPrimitiveMotion.emphasizedCurve,
              child: AnimatedContainer(
                duration: duration,
                curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                padding: EdgeInsets.symmetric(
                  horizontal: widget.option.label != null ? 12 : 9,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(
                    ZylvaniPrimitiveRadius.pill,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.option.icon != null)
                      Icon(widget.option.icon, size: 15, color: fg),
                    if (widget.option.icon != null &&
                        widget.option.label != null)
                      const SizedBox(width: 6),
                    if (widget.option.label != null)
                      Text(
                        widget.option.label!,
                        style: type.captionStrong.copyWith(
                          color: fg,
                          fontWeight: FontWeight.w500,
                          fontSize: 12.5,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (widget.option.tooltip != null) {
      pill = AppTooltip(message: widget.option.tooltip!, child: pill);
    }
    return pill;
  }
}
