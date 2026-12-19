import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../buttons/keyboard_focus_ring.dart';

class AppCheckbox extends StatelessWidget {
  const AppCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.forcedStates,
    this.flushLeading = false,

    /// Stable walk locator, e.g. `signup-consent-checkbox`.
    this.semanticsIdentifier,
  });

  static const _hitSize = 44.0;
  static const _boxKey = ValueKey<String>('app-checkbox-box');

  // Material [Checkbox] centres an 18px glyph in its layout box (shrink-wrap
  // 40px − horizontal density 16px). Nudge left so the painted box starts at
  // the leading edge of the 44×44 slot; hit target stays the full slot.
  static const _materialCheckboxGlyph = 18.0;
  static const _shrinkWrapBase = 40.0; // kMinInteractiveDimension − 8
  static const _flushHorizontalDensity = -16.0; // VisualDensity(horizontal: −4)
  static const _flushLayoutWidth = _shrinkWrapBase + _flushHorizontalDensity;
  static const _flushLeadingNudge =
      -(_flushLayoutWidth / 2 - _materialCheckboxGlyph / 2);

  final bool value;
  final ValueChanged<bool?>? onChanged;
  final String? label;

  /// Catalogue-only states (hover, focused, disabled, selected).
  final Set<WidgetState>? forcedStates;

  /// When true, the painted checkbox sits flush to the leading edge of the
  /// 44×44 hit slot (e.g. signup consent beside text fields). Hit area unchanged.
  final bool flushLeading;

  /// Playwright walk id (kebab-case).
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final typography = context.zylvaniTypography;
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final forced = forcedStates ?? const <WidgetState>{};
    final disabled = onChanged == null || forced.contains(WidgetState.disabled);
    final selected = forced.contains(WidgetState.selected) ? true : value;
    final hovered = forced.contains(WidgetState.hovered) && !disabled;
    final showFocus = forced.contains(WidgetState.focused);

    Widget box = Checkbox(
      value: selected,
      onChanged: disabled ? null : onChanged,
      materialTapTargetSize: flushLeading
          ? MaterialTapTargetSize.shrinkWrap
          : null,
      visualDensity: flushLeading
          ? const VisualDensity(horizontal: -4, vertical: -4)
          : null,
    );
    if (flushLeading) {
      box = Transform.translate(
        offset: const Offset(_flushLeadingNudge, 0),
        child: box,
      );
      box = KeyedSubtree(key: _boxKey, child: box);
    }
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
    final id = semanticsIdentifier;
    if (id != null || label != null) {
      // One node: the Checkbox's own (checked state and tap) plus id and name.
      box = Semantics(identifier: id, label: label, child: box);
    }

    return InkWell(
      onTap: disabled ? null : () => onChanged!(!selected),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: _hitSize,
            height: _hitSize,
            child: flushLeading
                ? Align(alignment: Alignment.centerLeft, child: box)
                : box,
          ),
          // Flexible so a long label wraps on a phone instead of overflowing.
          if (label != null)
            Flexible(
              child: ExcludeSemantics(
                child: Text(label!, style: typography.body),
              ),
            ),
        ],
      ),
    );
  }
}
