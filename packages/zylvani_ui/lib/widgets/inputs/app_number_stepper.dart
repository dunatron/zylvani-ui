import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/keyboard_focus_ring.dart';

/// Inline numeric stepper with pill `-` and `+` buttons, tabular-numeral
/// readout, min/max/step bounds, disabled boundary states, and tactile press
/// feedback.
class AppNumberStepper extends StatelessWidget {
  const AppNumberStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 100,
    this.step = 1,
    this.label,
    this.prefix,
    this.suffix,
    this.enabled = true,
    this.semanticsIdentifier,
  });

  final int value;
  final ValueChanged<int>? onChanged;
  final int min;
  final int max;
  final int step;
  final String? label;
  final String? prefix;
  final String? suffix;
  final bool enabled;
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final canDec = enabled && onChanged != null && value - step >= min;
    final canInc = enabled && onChanged != null && value + step <= max;
    final formatted = '${prefix ?? ''}$value${suffix ?? ''}';

    return ZylvaniTestSemantics(
      identifier: semanticsIdentifier,
      label: label ?? 'Number stepper',
      value: formatted,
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
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(theme.radii.full),
              border: Border.all(color: colors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _StepperPillButton(
                  icon: Icons.remove_rounded,
                  tooltip: 'Decrease',
                  enabled: canDec,
                  semanticsIdentifier: semanticsIdentifier != null
                      ? '$semanticsIdentifier-dec'
                      : null,
                  onTap: () => onChanged!((value - step).clamp(min, max)),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 52),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      formatted,
                      textAlign: TextAlign.center,
                      style: type.label.copyWith(
                        color: enabled ? colors.text : colors.textSubtle,
                        fontWeight: FontWeight.w500,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
                _StepperPillButton(
                  icon: Icons.add_rounded,
                  tooltip: 'Increase',
                  enabled: canInc,
                  semanticsIdentifier: semanticsIdentifier != null
                      ? '$semanticsIdentifier-inc'
                      : null,
                  onTap: () => onChanged!((value + step).clamp(min, max)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StepperPillButton extends StatefulWidget {
  const _StepperPillButton({
    required this.icon,
    required this.tooltip,
    required this.enabled,
    required this.onTap,
    this.semanticsIdentifier,
  });

  final IconData icon;
  final String tooltip;
  final bool enabled;
  final VoidCallback onTap;
  final String? semanticsIdentifier;

  @override
  State<_StepperPillButton> createState() => _StepperPillButtonState();
}

class _StepperPillButtonState extends State<_StepperPillButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final isDark = theme.brightness == Brightness.dark;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final stateDuration =
        reducedMotion ? Duration.zero : const Duration(milliseconds: 180);
    final pressDuration =
        reducedMotion ? Duration.zero : const Duration(milliseconds: 100);

    final bg = !widget.enabled
        ? Colors.transparent
        : _hovered
            ? colors.text.withValues(alpha: isDark ? 0.10 : 0.08)
            : colors.text.withValues(alpha: isDark ? 0.05 : 0.04);

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier,
      label: widget.tooltip,
      button: true,
      enabled: widget.enabled,
      child: KeyboardFocusRing(
        radius: BorderRadius.circular(theme.radii.full),
        child: Focus(
          canRequestFocus: widget.enabled,
          child: MouseRegion(
            cursor: widget.enabled
                ? SystemMouseCursors.click
                : SystemMouseCursors.basic,
            onEnter: (_) => setState(() => _hovered = true),
            onExit: (_) => setState(() {
              _hovered = false;
              _pressed = false;
            }),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: widget.enabled
                  ? (_) => setState(() => _pressed = true)
                  : null,
              onTapUp: widget.enabled
                  ? (_) => setState(() => _pressed = false)
                  : null,
              onTapCancel: () => setState(() => _pressed = false),
              onTap: widget.enabled ? widget.onTap : null,
              child: AnimatedScale(
                scale: _pressed ? 0.94 : 1.0,
                duration: pressDuration,
                curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                child: AnimatedContainer(
                  duration: stateDuration,
                  curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: bg,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    widget.icon,
                    size: 16,
                    color: widget.enabled ? colors.text : colors.textSubtle,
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
