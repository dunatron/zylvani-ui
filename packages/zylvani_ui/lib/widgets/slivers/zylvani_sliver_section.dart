import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../src/theme/zylvani_theme.dart';

/// Grouped sliver section with an optional sticky header and collapsible body.
///
/// Built on [SliverMainAxisGroup] so when [sticky] is true, the header pins
/// within its section and scrolls away naturally as the next section arrives.
class ZylvaniSliverSection extends StatefulWidget {
  const ZylvaniSliverSection({
    super.key,
    required this.title,
    this.subtitle,
    this.count,
    this.badge,
    this.trailing,
    this.sliver,
    this.slivers = const [],
    this.sticky = true,
    this.collapsible = false,
    this.initiallyExpanded = true,
    this.onExpandedChanged,
    this.bottomGap,
  }) : assert(
         sliver != null || slivers.length > 0,
         'Provide either sliver or non-empty slivers',
       );

  final String title;
  final String? subtitle;
  final int? count;
  final Widget? badge;
  final Widget? trailing;

  /// Single body sliver. Use [slivers] for multiple body slivers.
  final Widget? sliver;
  final List<Widget> slivers;

  /// Pins the section header within this [SliverMainAxisGroup].
  final bool sticky;

  /// Allows collapsing/expanding the section body.
  final bool collapsible;
  final bool initiallyExpanded;
  final ValueChanged<bool>? onExpandedChanged;

  /// Vertical gap after the section. Defaults to [ZylvaniSliverTheme.sectionGap].
  final double? bottomGap;

  @override
  State<ZylvaniSliverSection> createState() => _ZylvaniSliverSectionState();
}

class _ZylvaniSliverSectionState extends State<ZylvaniSliverSection> {
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = widget.initiallyExpanded;
  }

  void _toggle() {
    setState(() => _expanded = !_expanded);
    widget.onExpandedChanged?.call(_expanded);
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final radii = theme.radii;
    final gap = widget.bottomGap ?? theme.sliver.sectionGap;

    final headerContent = Material(
      color: theme.colors.bg,
      child: InkWell(
        onTap: widget.collapsible ? _toggle : null,
        borderRadius: BorderRadius.circular(radii.sm),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: colors.border)),
          ),
          child: Row(
            children: [
              if (widget.collapsible) ...[
                AnimatedRotation(
                  turns: _expanded ? 0.25 : 0.0,
                  duration: theme.motion.fast,
                  child: Icon(
                    AppIcons.chevronRight,
                    size: 16,
                    color: colors.textMuted,
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        widget.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: type.label.copyWith(
                          color: colors.text,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (widget.count != null) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: colors.raised,
                          borderRadius: BorderRadius.circular(radii.full),
                          border: Border.all(color: colors.border),
                        ),
                        child: Text(
                          '${widget.count}',
                          style: type.caption.copyWith(
                            color: colors.textMuted,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                    if (widget.badge != null) ...[
                      const SizedBox(width: 8),
                      widget.badge!,
                    ],
                    if (widget.subtitle != null &&
                        widget.subtitle!.isNotEmpty) ...[
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          widget.subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: type.caption.copyWith(color: colors.textMuted),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (widget.trailing != null) ...[
                const SizedBox(width: 12),
                widget.trailing!,
              ],
            ],
          ),
        ),
      ),
    );

    final bodySlivers = <Widget>[
      if (widget.sliver != null) widget.sliver!,
      ...widget.slivers,
    ];

    return SliverMainAxisGroup(
      slivers: [
        if (widget.sticky)
          PinnedHeaderSliver(child: headerContent)
        else
          SliverToBoxAdapter(child: headerContent),
        if (_expanded) ...[
          const SliverToBoxAdapter(child: SizedBox(height: 12)),
          ...bodySlivers,
        ],
        if (gap > 0) SliverToBoxAdapter(child: SizedBox(height: gap)),
      ],
    );
  }
}
