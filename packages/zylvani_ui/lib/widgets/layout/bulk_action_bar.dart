import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../buttons/app_icon_button.dart';

/// Inverse bar for a multi-select on a list.
class BulkActionBar extends StatelessWidget {
  const BulkActionBar({
    super.key,
    required this.count,
    this.onResolve,
    this.onAssign,
    this.onIgnore,
    this.onMerge,
    this.onClear,
    this.semanticsIdentifierPrefix,
    this.resolveSemanticsIdentifier,
    this.assignSemanticsIdentifier,
    this.archiveSemanticsIdentifier,
    this.mergeSemanticsIdentifier,
    this.clearSemanticsIdentifier,
  });

  final int count;
  final VoidCallback? onResolve;
  final VoidCallback? onAssign;
  final VoidCallback? onIgnore;
  final VoidCallback? onMerge;
  final VoidCallback? onClear;

  /// When set, per-action ids default to `$prefix-resolve`, `$prefix-assign`,
  /// `$prefix-archive`, `$prefix-merge`, and `$prefix-clear` unless overridden.
  final String? semanticsIdentifierPrefix;

  final String? resolveSemanticsIdentifier;
  final String? assignSemanticsIdentifier;
  final String? archiveSemanticsIdentifier;
  final String? mergeSemanticsIdentifier;
  final String? clearSemanticsIdentifier;

  String? _id(String? explicit, String suffix) {
    if (explicit != null) return explicit;
    final prefix = semanticsIdentifierPrefix;
    if (prefix == null) return null;
    return '$prefix-$suffix';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final fg = colors.fgInverse;
    return Material(
      color: colors.bgInverse,
      borderRadius: context.zylvaniRadii.mdAll,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                '$count selected',
                style: context.zylvaniTypography.label.copyWith(color: fg),
              ),
            ),
            _Action(
              label: 'Resolve',
              icon: AppIcons.check,
              color: fg,
              onPressed: onResolve,
              semanticsIdentifier: _id(resolveSemanticsIdentifier, 'resolve'),
            ),
            _Action(
              label: 'Assign',
              icon: AppIcons.personAddOutlined,
              color: fg,
              onPressed: onAssign,
              semanticsIdentifier: _id(assignSemanticsIdentifier, 'assign'),
            ),
            _Action(
              label: 'Archive',
              icon: AppIcons.blockOutlined,
              color: fg,
              onPressed: onIgnore,
              semanticsIdentifier: _id(archiveSemanticsIdentifier, 'archive'),
            ),
            _Action(
              label: 'Merge',
              icon: AppIcons.layersOutlined,
              color: fg,
              onPressed: onMerge,
              semanticsIdentifier: _id(mergeSemanticsIdentifier, 'merge'),
            ),
            AppIconButton(
              icon: AppIcons.close,
              tooltip: 'Clear selection',
              color: fg,
              onPressed: onClear,
              semanticsIdentifier: _id(clearSemanticsIdentifier, 'clear'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.label,
    required this.icon,
    required this.color,
    required this.onPressed,
    this.semanticsIdentifier,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback? onPressed;
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final paint = onPressed == null ? color.withValues(alpha: 0.4) : color;
    final face = InkWell(
      onTap: onPressed,
      borderRadius: context.zylvaniRadii.smAll,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: paint),
            const SizedBox(width: 4),
            Text(
              label,
              style: context.zylvaniTypography.label.copyWith(color: paint),
            ),
          ],
        ),
      ),
    );
    final id = semanticsIdentifier;
    if (id == null) return face;
    return Semantics(
      button: true,
      label: label,
      identifier: id,
      enabled: onPressed != null,
      onTap: onPressed,
      child: ExcludeSemantics(child: face),
    );
  }
}
