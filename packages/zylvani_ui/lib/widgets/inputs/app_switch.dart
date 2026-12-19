import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../feedback/app_help_tip.dart';

class AppSwitch extends StatelessWidget {
  const AppSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.help,
    this.forcedStates,

    /// Stable walk locator, e.g. `settings-alerts-enabled`.
    this.semanticsIdentifier,
    this.semanticsLabel,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? label;
  final String? help;

  /// Catalogue-only states (hover, focused, disabled, selected).
  final Set<WidgetState>? forcedStates;

  /// Playwright walk id (kebab-case).
  final String? semanticsIdentifier;

  /// Accessible name on the switch node; defaults to [label].
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final typography = context.zylvaniTypography;
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final forced = forcedStates ?? const <WidgetState>{};
    final disabled = onChanged == null || forced.contains(WidgetState.disabled);
    final on = forced.contains(WidgetState.selected) ? true : value;
    final hovered = forced.contains(WidgetState.hovered) && !disabled;
    final showFocus = forced.contains(WidgetState.focused);

    Widget toggle = Switch(
      value: on,
      onChanged: disabled ? null : onChanged,
    );
    if (hovered) {
      toggle = DecoratedBox(
        decoration: BoxDecoration(
          color: colors.stateHover,
          borderRadius: radii.smAll,
        ),
        child: toggle,
      );
    }
    toggle = KeyboardFocusRing(
      radius: radii.smAll,
      forced: showFocus,
      child: toggle,
    );
    final id = semanticsIdentifier;
    final name = semanticsLabel ?? label;
    if (id != null || name != null) {
      // One node: the Switch's own (toggled state and tap) plus id and name.
      toggle = Semantics(identifier: id, label: name, child: toggle);
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) ...[
          ExcludeSemantics(child: Text(label!, style: typography.body)),
          if (help != null) AppHelpTip(message: help!, title: label),
          SizedBox(width: context.zylvaniSpacing.s2),
        ],
        toggle,
      ],
    );
  }
}
