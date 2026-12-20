import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/tokens/motion.dart';
import '../buttons/app_icon_button.dart';
import '../data/count_badge.dart';
import '../typography/app_text.dart';
import '../overlays/app_tooltip.dart';

/// Navigation item for [AppSidebar].
class AppSidebarItem {
  const AppSidebarItem({
    required this.id,
    required this.label,
    required this.onTap,
    this.icon,
    this.iconBuilder,
    this.selected = false,
    this.badgeCount,
    this.children,
    this.section,
  }) : assert(icon != null || iconBuilder != null);

  final String id;
  final IconData? icon;
  final Widget Function(Color color, double size)? iconBuilder;
  final String label;
  final VoidCallback onTap;
  final bool selected;
  final int? badgeCount;
  final List<AppSidebarItem>? children;

  /// Group label rendered once above this item when it differs from the
  /// previous item. Hidden while the sidebar is collapsed.
  final String? section;

  bool get hasChildren => children != null && children!.isNotEmpty;

  bool get childSelected =>
      children?.any((child) => child.selected || child.childSelected) ?? false;

  Widget buildIcon(Color color, double size) {
    if (iconBuilder != null) return iconBuilder!(color, size);
    return Icon(icon, size: size, color: color);
  }
}

/// Persistent left nav chrome with collapse, nested groups, and a footer slot.
class AppSidebar extends StatefulWidget {
  const AppSidebar({
    super.key,
    required this.items,
    this.header,
    this.leadingPinned,
    this.footer,
    this.collapsed = false,
    this.onToggleCollapse,
    this.expandedWidth = 240,
    this.collapsedWidth = 56,
  });

  final List<AppSidebarItem> items;
  final Widget? header;

  /// Stays above the fold, between [header] and the scrolling list.
  final Widget? leadingPinned;
  final Widget? footer;
  final bool collapsed;
  final VoidCallback? onToggleCollapse;
  final double expandedWidth;
  final double collapsedWidth;

  @override
  State<AppSidebar> createState() => _AppSidebarState();
}

class _AppSidebarState extends State<AppSidebar> {
  final _expandedGroups = <String>{};

  @override
  void initState() {
    super.initState();
    _syncExpandedFromSelection(widget.items);
  }

  @override
  void didUpdateWidget(AppSidebar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncExpandedFromSelection(widget.items);
  }

  void _syncExpandedFromSelection(List<AppSidebarItem> items) {
    for (final item in items) {
      if (item.hasChildren && (item.selected || item.childSelected)) {
        _expandedGroups.add(item.id);
      }
    }
  }

  List<Widget> _withSections(List<AppSidebarItem> items) {
    final children = <Widget>[];
    String? previousSection;
    for (final item in items) {
      final section = item.section;
      if (!widget.collapsed && section != null && section != previousSection) {
        children.add(_SidebarSectionLabel(label: section));
      }
      if (section != null) previousSection = section;
      children.add(_buildItem(item, depth: 0));
    }
    return children;
  }

  Widget _footerBar(ZylvaniColors colors) {
    final collapse = widget.onToggleCollapse == null
        ? null
        : widget.collapsed
        ? AppIconButton(
            key: const ValueKey('sidebar-collapse'),
            icon: AppIcons.chevronRight,
            tooltip: 'Expand',
            onPressed: widget.onToggleCollapse,
          )
        : _CollapseRow(onPressed: widget.onToggleCollapse!);
    final footer = widget.footer;
    if (footer == null && collapse == null) return const SizedBox.shrink();

    final bar = widget.collapsed
        ? SizedBox(
            width: double.infinity,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ?footer,
                ?collapse,
              ],
            ),
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ?footer,
              ?collapse,
            ],
          );

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
        child: bar,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final width = widget.collapsed
        ? widget.collapsedWidth
        : widget.expandedWidth;

    return Semantics(
      container: true,
      explicitChildNodes: true,
      role: SemanticsRole.navigation,
      label: 'Sidebar navigation',
      child: AnimatedContainer(
        duration: ZylvaniMotionTokens.normal,
        curve: ZylvaniMotionTokens.easeInOut,
        width: width,
        child: Container(
          decoration: BoxDecoration(
            color: colors.bgSurface,
            border: Border(right: BorderSide(color: colors.border)),
          ),
          clipBehavior: Clip.hardEdge,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.header != null) widget.header!,
              if (widget.leadingPinned != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                  child: widget.leadingPinned!,
                ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                  children: _withSections(widget.items),
                ),
              ),
              _footerBar(colors),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildItem(AppSidebarItem item, {required int depth}) {
    final collapsed = widget.collapsed;
    final groupOpen = !collapsed && _expandedGroups.contains(item.id);
    final selected = item.selected || (collapsed && item.childSelected);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SidebarRow(
          key: ValueKey(item.id),
          item: item,
          collapsed: collapsed,
          selected: selected,
          depth: depth,
          groupOpen: item.hasChildren ? groupOpen : null,
          onTap: item.onTap,
          onToggleGroup: item.hasChildren && !collapsed
              ? () => setState(() {
                  if (_expandedGroups.contains(item.id)) {
                    _expandedGroups.remove(item.id);
                  } else {
                    _expandedGroups.add(item.id);
                  }
                })
              : null,
        ),
        if (groupOpen)
          for (final child in item.children!)
            _buildItem(child, depth: depth + 1),
      ],
    );
  }
}

class _SidebarRow extends StatelessWidget {
  const _SidebarRow({
    super.key,
    required this.item,
    required this.collapsed,
    required this.selected,
    required this.depth,
    required this.onTap,
    this.groupOpen,
    this.onToggleGroup,
  });

  final AppSidebarItem item;
  final bool collapsed;
  final bool selected;
  final int depth;
  final VoidCallback onTap;
  final bool? groupOpen;
  final VoidCallback? onToggleGroup;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final radii = context.zylvaniRadii;
    final fg = selected ? colors.fg : colors.fgMuted;
    final bg = selected ? colors.stateSelected : Colors.transparent;
    final indent = collapsed ? 0.0 : depth * spacing.s4;

    final row = Material(
      color: bg,
      borderRadius: radii.smAll,
      child: InkWell(
        onTap: onTap,
        borderRadius: radii.smAll,
        child: AnimatedContainer(
          duration: ZylvaniMotionTokens.fast,
          curve: ZylvaniMotionTokens.easeOut,
          decoration: BoxDecoration(borderRadius: radii.smAll),
          padding: EdgeInsets.only(
            left: spacing.s3 + indent,
            right: spacing.s2,
            top: spacing.s2,
            bottom: spacing.s2,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = collapsed || constraints.maxWidth < 96;
              if (compact) {
                return Center(child: item.buildIcon(fg, 18));
              }
              return Row(
                children: [
                  item.buildIcon(fg, 18),
                  SizedBox(width: spacing.s3),
                  Expanded(
                    child: AppText.body(
                      item.label,
                      color: fg,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (item.badgeCount != null && item.badgeCount! > 0) ...[
                    SizedBox(width: spacing.s2),
                    CountBadge(item.badgeCount!),
                  ],
                  if (onToggleGroup != null)
                    InkWell(
                      onTap: onToggleGroup,
                      borderRadius: radii.smAll,
                      child: Padding(
                        padding: const EdgeInsets.all(2),
                        child: Icon(
                          groupOpen == true
                              ? AppIcons.expandMore
                              : AppIcons.chevronRight,
                          size: 16,
                          color: colors.fgSubtle,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );

    return Padding(
      padding: EdgeInsets.only(bottom: spacing.s1),
      child: collapsed ? AppTooltip(message: item.label, child: row) : row,
    );
  }
}

class _SidebarSectionLabel extends StatelessWidget {
  const _SidebarSectionLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        spacing.s3,
        spacing.s3,
        spacing.s2,
        spacing.s1,
      ),
      child: AppText.labelSm(
        label,
        color: colors.fgSubtle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class _CollapseRow extends StatelessWidget {
  const _CollapseRow({required this.onPressed});

  final VoidCallback onPressed;

  static const _label = 'Collapse sidebar ([)';

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    return Semantics(
      key: const ValueKey('sidebar-collapse'),
      button: true,
      label: _label,
      excludeSemantics: true,
      // The exclusion drops the child InkWell actions; keep tap on the node.
      onTap: onPressed,
      child: AppTooltip(
        message: _label,
        child: InkWell(
          onTap: onPressed,
          borderRadius: context.zylvaniRadii.smAll,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              children: [
                Icon(
                  AppIcons.viewSidebarOutlined,
                  size: 18,
                  color: colors.fgMuted,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AppText.labelSm(
                    'Collapse',
                    color: colors.fgMuted,
                    maxLines: 1,
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: colors.fgMuted, width: 1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    child: Text(
                      '[',
                      style: context.zylvaniTypography.monoSm.copyWith(
                        color: colors.fgMuted,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
