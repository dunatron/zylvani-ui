import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_typography.dart';

/// Key and value shown as one quiet chip. Values stay verbatim.
class TagChip extends StatelessWidget {
  const TagChip({
    super.key,
    required this.labelKey,
    required this.value,
  });

  final String labelKey;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final type = context.zylvaniTypography;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.bgMuted,
        borderRadius: context.zylvaniRadii.xsAll,
        border: Border.all(color: colors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: SizedBox(
          height: 20,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                labelKey,
                style: type.caption.copyWith(color: colors.fgSubtle),
              ),
              const SizedBox(width: 4),
              Text(
                value,
                style: type.monoSm.copyWith(color: colors.fg),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
