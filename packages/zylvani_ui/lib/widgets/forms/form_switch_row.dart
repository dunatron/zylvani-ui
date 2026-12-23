import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/tokens/breakpoints.dart';
import '../inputs/app_switch.dart';

/// Title + description with a trailing [AppSwitch].
///
/// Below [ZylvaniBreakpoints.navigationPhoneMax] the switch hit area is at
/// least [ZylvaniSpacing.hitTarget] (44). Catalogue demos pass [forcedStates].
class FormSwitchRow extends StatelessWidget {
  const FormSwitchRow({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.description,
    this.enabled = true,
    this.disabledTooltip,
    this.forcedStates,
    this.semanticsIdentifier,
  });

  final String title;
  final String? description;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final bool enabled;
  final String? disabledTooltip;
  final Set<WidgetState>? forcedStates;

  /// Stable walk locator on the switch node.
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final typography = context.zylvaniTypography;
    final forced = forcedStates ?? const <WidgetState>{};
    final phone =
        MediaQuery.sizeOf(context).width <
        ZylvaniBreakpoints.navigationPhoneMax;

    final disabled =
        !enabled || onChanged == null || forced.contains(WidgetState.disabled);
    final on = forced.contains(WidgetState.selected) ? true : value;

    final titleColor = disabled ? colors.fgDisabled : colors.fg;
    final descriptionColor = disabled ? colors.fgDisabled : colors.fgMuted;

    final text = Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: typography.bodyStrong.copyWith(color: titleColor),
          ),
          if (description != null) ...[
            SizedBox(height: spacing.s1),
            Text(
              description!,
              style: typography.caption.copyWith(color: descriptionColor),
            ),
          ],
        ],
      ),
    );

    Widget toggle = AppSwitch(
      semanticsIdentifier: semanticsIdentifier,
      semanticsLabel: description == null ? title : '$title. $description',
      value: on,
      onChanged: disabled ? null : onChanged,
      forcedStates: forced.isEmpty ? null : forced,
    );
    if (phone) {
      toggle = SizedBox(
        height: spacing.hitTarget,
        child: Align(
          alignment: Alignment.centerRight,
          child: toggle,
        ),
      );
    }

    Widget row = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // The name is on the switch node, so the visible text is not read twice.
        Expanded(child: ExcludeSemantics(child: text.child)),
        SizedBox(width: spacing.s3),
        toggle,
      ],
    );

    if (disabled && disabledTooltip != null) {
      row = Tooltip(message: disabledTooltip!, child: row);
    }

    return row;
  }
}
