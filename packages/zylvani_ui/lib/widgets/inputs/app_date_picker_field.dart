import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// Date input trigger that opens a Warm Obsidian themed date picker dialog
/// and displays the selected date with an optional clear action.
class AppDatePickerField extends StatefulWidget {
  const AppDatePickerField({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.placeholder = 'Select date',
    this.firstDate,
    this.lastDate,
    this.clearable = true,
    this.enabled = true,
    this.semanticsIdentifier,
  });

  final DateTime? value;
  final ValueChanged<DateTime?>? onChanged;
  final String? label;
  final String placeholder;
  final DateTime? firstDate;
  final DateTime? lastDate;
  final bool clearable;
  final bool enabled;
  final String? semanticsIdentifier;

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static String formatDate(DateTime date) {
    return '${_months[date.month - 1]} ${date.day}, ${date.year}';
  }

  @override
  State<AppDatePickerField> createState() => _AppDatePickerFieldState();
}

class _AppDatePickerFieldState extends State<AppDatePickerField> {
  bool _hovered = false;

  Future<void> _pick() async {
    if (!widget.enabled || widget.onChanged == null) return;
    final theme = ZylvaniTheme.of(context);
    final now = DateTime.now();
    final initial = widget.value ?? now;
    final first = widget.firstDate ?? DateTime(now.year - 10);
    final last = widget.lastDate ?? DateTime(now.year + 10);

    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(first)
          ? first
          : (initial.isAfter(last) ? last : initial),
      firstDate: first,
      lastDate: last,
      builder: (ctx, child) {
        return Theme(
          data: theme.toMaterialTheme(),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (picked != null) {
      widget.onChanged?.call(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final input = theme.input;
    final reducedMotion = zylvaniReduceMotionOf(context);
    final duration = reducedMotion
        ? Duration.zero
        : ZylvaniPrimitiveMotion.fast;
    final interactive = widget.enabled && widget.onChanged != null;

    final formatted = widget.value != null
        ? AppDatePickerField.formatDate(widget.value!)
        : null;

    final borderColor = _hovered && interactive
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
        ZylvaniTestSemantics(
          identifier: widget.semanticsIdentifier,
          label: widget.label ?? widget.placeholder,
          value: formatted ?? widget.placeholder,
          button: true,
          enabled: interactive,
          child: KeyboardFocusRing(
            radius: BorderRadius.circular(input.radius),
            child: Focus(
              canRequestFocus: interactive,
              onKeyEvent: (_, event) {
                if (event is KeyDownEvent &&
                    (event.logicalKey == LogicalKeyboardKey.enter ||
                        event.logicalKey == LogicalKeyboardKey.space)) {
                  _pick();
                  return KeyEventResult.handled;
                }
                return KeyEventResult.ignored;
              },
              child: MouseRegion(
                cursor: interactive
                    ? SystemMouseCursors.click
                    : SystemMouseCursors.basic,
                onEnter: (_) => setState(() => _hovered = true),
                onExit: (_) => setState(() => _hovered = false),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: interactive ? _pick : null,
                  child: AnimatedContainer(
                    duration: duration,
                    curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: interactive ? input.fillColor : colors.muted,
                      borderRadius: BorderRadius.circular(input.radius),
                      border: Border.all(
                        color: borderColor,
                        width: input.borderWidth,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.calendar_today_rounded,
                          size: 16,
                          color: colors.textMuted,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            formatted ?? widget.placeholder,
                            style: type.body.copyWith(
                              color: formatted != null
                                  ? colors.text
                                  : colors.textSubtle,
                              fontWeight: FontWeight.w500,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        if (widget.clearable &&
                            widget.value != null &&
                            interactive)
                          GestureDetector(
                            onTap: () => widget.onChanged?.call(null),
                            child: Semantics(
                              button: true,
                              label: 'Clear date',
                              child: Icon(
                                Icons.close_rounded,
                                size: 16,
                                color: colors.textMuted,
                              ),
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
      ],
    );
  }
}
