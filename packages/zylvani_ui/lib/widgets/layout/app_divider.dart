import 'package:flutter/material.dart';

import '../../src/theme/zylvani_theme.dart';

/// Label placement along a horizontal [AppDivider].
enum AppDividerLabelAlignment { start, center, end }

/// Warm Obsidian hairline divider supporting horizontal and vertical axes as
/// well as optional inline labels (e.g. "OR", "Today").
class AppDivider extends StatelessWidget {
  const AppDivider({
    super.key,
    this.axis = Axis.horizontal,
    this.label,
    this.labelAlignment = AppDividerLabelAlignment.center,
    this.thickness = 1.0,
    this.spacing = 12.0,
    this.indent = 0.0,
    this.endIndent = 0.0,
    this.color,
  });

  final Axis axis;
  final String? label;
  final AppDividerLabelAlignment labelAlignment;
  final double thickness;
  final double spacing;
  final double indent;
  final double endIndent;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final lineColor = color ?? colors.borderSubtle;

    if (axis == Axis.vertical) {
      return Padding(
        padding: EdgeInsets.only(top: indent, bottom: endIndent),
        child: SizedBox(
          width: thickness,
          child: ColoredBox(color: lineColor),
        ),
      );
    }

    if (label == null || label!.isEmpty) {
      return Padding(
        padding: EdgeInsets.only(left: indent, right: endIndent),
        child: SizedBox(
          height: thickness,
          child: ColoredBox(color: lineColor),
        ),
      );
    }

    // Flexible so a long label shrinks (and ellipsizes) instead of pushing the
    // divider row past its width on narrow layouts or at large text sizes.
    final labelWidget = Flexible(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: spacing),
        child: Text(
          label!,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.typography.caption.copyWith(
            color: colors.textSubtle,
            letterSpacing: 0.4,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );

    final line = SizedBox(
      height: thickness,
      child: ColoredBox(color: lineColor),
    );

    return Padding(
      padding: EdgeInsets.only(left: indent, right: endIndent),
      child: Row(
        children: switch (labelAlignment) {
          AppDividerLabelAlignment.start => [
            SizedBox(width: theme.spacing.s3, child: line),
            labelWidget,
            Expanded(child: line),
          ],
          AppDividerLabelAlignment.center => [
            Expanded(child: line),
            labelWidget,
            Expanded(child: line),
          ],
          AppDividerLabelAlignment.end => [
            Expanded(child: line),
            labelWidget,
            SizedBox(width: theme.spacing.s3, child: line),
          ],
        },
      ),
    );
  }
}
