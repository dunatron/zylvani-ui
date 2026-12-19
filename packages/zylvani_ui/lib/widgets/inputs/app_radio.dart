import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../buttons/keyboard_focus_ring.dart';

/// Groups [AppRadio] options so arrow keys move the selection.
class AppRadioGroup<T> extends StatelessWidget {
  const AppRadioGroup({
    super.key,
    required this.groupValue,
    required this.onChanged,
    required this.children,
  });

  final T? groupValue;
  final ValueChanged<T>? onChanged;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return RadioGroup<T>(
      groupValue: groupValue,
      onChanged: (next) {
        if (next != null) onChanged?.call(next);
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }
}

/// One option inside an [AppRadioGroup].
class AppRadio<T> extends StatelessWidget {
  const AppRadio({
    super.key,
    required this.value,
    this.label,
    this.enabled = true,
    this.forcedStates,
  });

  final T value;
  final String? label;
  final bool enabled;

  /// Catalogue-only states (hover, focused, disabled, selected).
  /// Selected is painted by matching [AppRadioGroup.groupValue]; pass
  /// [WidgetState.selected] so demos can tag the cell.
  final Set<WidgetState>? forcedStates;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final forced = forcedStates ?? const <WidgetState>{};
    final isEnabled =
        enabled && !forced.contains(WidgetState.disabled);
    final hovered = forced.contains(WidgetState.hovered) && isEnabled;
    final showFocus = forced.contains(WidgetState.focused);

    Widget box = Radio<T>(value: value, enabled: isEnabled);
    if (hovered) {
      box = DecoratedBox(
        decoration: BoxDecoration(
          color: colors.stateHover,
          borderRadius: radii.smAll,
        ),
        child: box,
      );
    }
    box = KeyboardFocusRing(
      radius: radii.smAll,
      forced: showFocus,
      child: box,
    );

    return InkWell(
      onTap: isEnabled
          ? () => RadioGroup.maybeOf<T>(context)?.onChanged(value)
          : null,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(width: 44, height: 44, child: box),
          if (label != null)
            Text(label!, style: context.zylvaniTypography.body),
        ],
      ),
    );
  }
}
