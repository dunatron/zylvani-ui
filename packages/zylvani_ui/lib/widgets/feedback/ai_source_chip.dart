import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_typography.dart';

/// A cited source under an AI answer: events, a replay, or a file.
class AiSourceChip extends StatelessWidget {
  const AiSourceChip({
    super.key,
    required this.icon,
    required this.label,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final child = DecoratedBox(
      decoration: BoxDecoration(
        color: colors.bgMuted,
        borderRadius: radii.xsAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: SizedBox(
          height: 20,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 12, color: colors.fgMuted),
              const SizedBox(width: 4),
              Text(
                label,
                style: context.zylvaniTypography.monoSm.copyWith(
                  color: colors.fgMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (onTap == null) return child;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(onTap: onTap, child: child),
    );
  }
}
