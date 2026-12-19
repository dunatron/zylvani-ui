import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import 'list_density.dart';

/// 2px progress line under the header while previous rows stay on a refresh.
class ListRefreshLine extends StatelessWidget {
  const ListRefreshLine({super.key, required this.visible});

  final bool visible;

  @override
  Widget build(BuildContext context) {
    if (!visible) return const SizedBox.shrink();
    return LinearProgressIndicator(
      minHeight: ZylvaniListDensity.refreshLine,
      color: context.zylvaniColors.accent,
      backgroundColor: context.zylvaniColors.accentSoft,
    );
  }
}
