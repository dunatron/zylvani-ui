import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/keyboard_focus_ring.dart';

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

/// Multi-select or single-select Warm Obsidian pill toolbar with smooth 180ms
/// tonal fills, true `:focus-visible` ring suppression on mouse click, and
/// locked `FontWeight.w500` labels so layout width never jumps.
class AppToggleButtonGroup<T> extends StatelessWidget {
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

  void _toggle(T value) {
    final next = Set<T>.from(selected);
    if (multiSelect) {
      if (next.contains(value)) {
        if (allowEmpty || next.length > 1) {
          next.remove(value);
        }
      } else {
        next.add(value);
      }
    } else {
      if (next.contains(value)) {
        if (allowEmpty) next.clear();
      } else {
        next
          ..clear()
          ..add(value);
      }
    }
    onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final isDark = theme.brightness == Brightness.dark;

    return ZylvaniTestSemantics(
      identifier: semanticsIdentifier ?? 'app-toggle-button-group',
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
            for (final opt in options)
              _TogglePill<T>(
                option: opt,
                selected: selected.contains(opt.value),
                onTap: () => _toggle(opt.value),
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
    required this.selected,
    required this.onTap,
  });

  final AppToggleOption<T> option;
  final bool selected;
  final VoidCallback onTap;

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
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 180);

    final bg = !enabled
        ? Colors.transparent
        : (widget.selected
              ? colors.raised
              : (_hovered ? colors.hoverOverlay : Colors.transparent));
    final fg = !enabled
        ? colors.textSubtle
        : (widget.selected
              ? colors.text
              : (_hovered ? colors.text : colors.textMuted));

    Widget pill = ZylvaniTestSemantics(
      identifier: widget.option.semanticsIdentifier,
      label: widget.option.label ?? widget.option.tooltip ?? 'Toggle option',
      button: true,
      selected: widget.selected,
      enabled: enabled,
      child: FocusableActionDetector(
        enabled: enabled,
        mouseCursor: enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.forbidden,
        onShowHoverHighlight: (v) {
          if (_hovered != v) setState(() => _hovered = v);
        },
        onShowFocusHighlight: (v) {
          if (_focused != v) setState(() => _focused = v);
        },
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              if (enabled) widget.onTap();
              return null;
            },
          ),
        },
        child: KeyboardFocusRing(
          radius: BorderRadius.circular(ZylvaniPrimitiveRadius.pill),
          focused: _focused,
          child: GestureDetector(
            onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
            onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
            onTapCancel: enabled
                ? () => setState(() => _pressed = false)
                : null,
            onTap: enabled ? widget.onTap : null,
            child: AnimatedScale(
              scale: _pressed ? 0.97 : 1.0,
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 100),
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
      pill = Tooltip(message: widget.option.tooltip!, child: pill);
    }
    return pill;
  }
}
