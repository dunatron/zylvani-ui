import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/keyboard_focus_ring.dart';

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

/// Warm Obsidian radio option group with smooth 180ms hover surfaces, animated
/// inner dot, optional subtitles, keyboard navigation, and true
/// `:focus-visible` focus ring.
class AppRadioList<T> extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;

    return ZylvaniTestSemantics(
      identifier: semanticsIdentifier,
      label: label ?? 'Radio group',
      container: true,
      explicitChildNodes: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (label != null) ...[
            Text(
              label!,
              style: type.labelSm.copyWith(
                color: colors.textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
          ],
          for (var i = 0; i < options.length; i++) ...[
            if (i > 0) const SizedBox(height: 4),
            _RadioRow<T>(
              option: options[i],
              selected: options[i].value == value,
              enabled: enabled && options[i].enabled && onChanged != null,
              onTap: () => onChanged?.call(options[i].value),
              semanticsIdentifier: semanticsIdentifier != null
                  ? '$semanticsIdentifier-$i'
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
    required this.selected,
    required this.enabled,
    required this.onTap,
    this.semanticsIdentifier,
  });

  final AppRadioOption<T> option;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;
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
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final duration =
        reducedMotion ? Duration.zero : const Duration(milliseconds: 180);

    final hoverBg = colors.text.withValues(alpha: isDark ? 0.05 : 0.04);
    final selectedBg = colors.text.withValues(alpha: isDark ? 0.07 : 0.05);

    final bg = widget.selected
        ? selectedBg
        : _hovered && widget.enabled
            ? hoverBg
            : Colors.transparent;

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier,
      label: widget.option.label,
      checked: widget.selected,
      enabled: widget.enabled,
      child: KeyboardFocusRing(
        radius: BorderRadius.circular(theme.radii.md),
        child: Focus(
          canRequestFocus: widget.enabled,
          onKeyEvent: (_, event) {
            if (event is KeyDownEvent &&
                (event.logicalKey == LogicalKeyboardKey.space ||
                    event.logicalKey == LogicalKeyboardKey.enter)) {
              widget.onTap();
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
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(theme.radii.md),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    AnimatedContainer(
                      duration: duration,
                      curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: !widget.enabled
                              ? colors.border
                              : widget.selected
                                  ? colors.accent
                                  : _hovered
                                      ? colors.textMuted
                                      : colors.borderStrong,
                          width: widget.selected ? 2 : 1.5,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: AnimatedScale(
                        scale: widget.selected ? 1.0 : 0.0,
                        duration: duration,
                        curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: widget.enabled
                                ? colors.accent
                                : colors.textSubtle,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.option.label,
                            style: type.labelSm.copyWith(
                              color: widget.enabled
                                  ? colors.text
                                  : colors.textSubtle,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (widget.option.subtitle != null)
                            Text(
                              widget.option.subtitle!,
                              style: type.caption.copyWith(
                                color: colors.textMuted,
                              ),
                            ),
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
    );
  }
}
