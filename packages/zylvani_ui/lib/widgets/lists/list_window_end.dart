import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/tokens/measure.dart';
import 'list_copy.dart';

/// Footer after a loaded list window. Does not grow an empty tail.
///
/// Always outside the card, after the last row: [ZylvaniSpace.md] above, a
/// muted caption on the page gutter (same inset as the `Showing x of y`
/// caption, so no horizontal padding of its own).
class ListWindowEnd extends StatelessWidget {
  const ListWindowEnd({super.key, this.label = ListCopy.endOfWindow});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    return Padding(
      padding: const EdgeInsets.only(
        top: ZylvaniSpace.md,
        bottom: ZylvaniSpace.md,
      ),
      child: Text(
        label,
        style: context.zylvaniTypography.caption.copyWith(
          color: colors.fgMuted,
        ),
      ),
    );
  }
}
