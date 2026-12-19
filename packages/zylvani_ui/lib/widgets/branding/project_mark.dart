import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';

/// Square project initial used in breadcrumbs, the sidebar picker, and the rail.
class ProjectMark extends StatelessWidget {
  const ProjectMark({
    super.key,
    required this.label,
    this.size = 16,
  });

  final String label;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final trimmed = label.trim();
    final letter = trimmed.isEmpty ? '?' : trimmed[0].toUpperCase();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.accent,
        borderRadius: BorderRadius.circular(size * 0.25),
      ),
      child: Text(
        letter,
        style: TextStyle(
          color: colors.fgOnAccent,
          fontSize: size * 0.56,
          fontWeight: FontWeight.w700,
          height: 1,
        ),
      ),
    );
  }
}
