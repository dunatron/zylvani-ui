import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../layout/zylvani_layout.dart';

@Deprecated('Use AppFilterBar instead; will be removed in v1.0.0.')
class FilterBar extends StatelessWidget {
  const FilterBar({
    super.key,
    required this.children,
    this.trailing,
  });

  final List<Widget> children;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final spacing = context.zylvaniSpacing;
    final colors = context.zylvaniColors;
    final stack = context.zylvaniLayout.preferPhoneLayout;

    final chips = Wrap(
      spacing: spacing.s2,
      runSpacing: spacing.s2,
      children: children,
    );

    return Container(
      padding: EdgeInsets.symmetric(vertical: spacing.s3),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: stack
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (trailing != null) ...[
                  trailing!,
                  SizedBox(height: spacing.s2),
                ],
                chips,
              ],
            )
          : Row(
              children: [
                Expanded(child: chips),
                ?trailing,
              ],
            ),
    );
  }
}
