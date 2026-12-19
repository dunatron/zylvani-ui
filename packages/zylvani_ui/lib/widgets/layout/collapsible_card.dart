import 'package:flutter/material.dart';
import '../../src/theme/zylvani_tokens.g.dart';

import '../../foundation/app_icons.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../typography/app_text.dart';
import 'h_gap.dart';
import 'zylvani_layout.dart';

/// A card that stays closed on a title and status line, and opens to [child].
///
/// Use it for a list of settings where each item has a one-line summary and
/// a longer form inside. [trailing] is typically a status badge.
class CollapsibleCard extends StatefulWidget {
  const CollapsibleCard({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.trailing,
    this.initiallyExpanded = false,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;
  final bool initiallyExpanded;

  @override
  State<CollapsibleCard> createState() => _CollapsibleCardState();
}

class _CollapsibleCardState extends State<CollapsibleCard> {
  late bool _open = widget.initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final spacing = context.zylvaniSpacing;

    return Material(
      color: colors.bgSurface,
      borderRadius: radii.mdAll,
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: radii.mdAll,
          border: Border.all(
            color: _open ? colors.borderStrong : colors.border,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              button: true,
              expanded: _open,
              child: InkWell(
                onTap: () => setState(() => _open = !_open),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: ZylvaniLayout.windowOf(context).listRowHeight,
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: spacing.s4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.title,
                                style: context.zylvaniTypography.bodyStrong,
                              ),
                              if (widget.subtitle != null) ...[
                                SizedBox(height: spacing.s0_5),
                                AppText.labelSm(
                                  widget.subtitle!,
                                  color: colors.fgMuted,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (widget.trailing != null) ...[
                          HGap.md(),
                          widget.trailing!,
                        ],
                        HGap.sm(),
                        AnimatedRotation(
                          turns: _open ? 0.5 : 0,
                          duration: ZylvaniPrimitiveMotion.fast,
                          curve: Curves.easeOutCubic,
                          child: Icon(
                            AppIcons.expandMore,
                            size: 20,
                            color: colors.fgMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            AnimatedSize(
              duration: ZylvaniPrimitiveMotion.fast,
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: _open
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Divider(height: 1, color: colors.border),
                        Padding(
                          padding: EdgeInsets.all(spacing.s4),
                          child: widget.child,
                        ),
                      ],
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }
}
