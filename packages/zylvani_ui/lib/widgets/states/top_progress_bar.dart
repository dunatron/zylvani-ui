import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../lists/list_density.dart';

/// 2 px page-level accent refresh line for background reloads.
///
/// Uses [ZylvaniListDensity.refreshLine]. When [visible] is false, shrinks
/// to nothing. Pass [value] for a determinate bar; omit it for indeterminate.
/// Leaves [ListRefreshLine] as the list-header refresh.
class TopProgressBar extends StatelessWidget {
  const TopProgressBar({
    super.key,
    required this.visible,
    this.value,
  });

  final bool visible;

  /// `0.0`–`1.0` for determinate progress; `null` paints indeterminate.
  final double? value;

  @override
  Widget build(BuildContext context) {
    if (!visible) return const SizedBox.shrink();
    return LinearProgressIndicator(
      value: value,
      minHeight: ZylvaniListDensity.refreshLine,
      color: context.zylvaniColors.accent,
      backgroundColor: context.zylvaniColors.accentSoft,
    );
  }
}
