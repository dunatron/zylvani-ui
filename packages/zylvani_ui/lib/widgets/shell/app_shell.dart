import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/app_icons.dart';
import '../../foundation/zylvani_layout_size.dart';
import '../../foundation/zylvani_reduce_motion.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/tokens/breakpoints.dart';
import '../branding/zylvani_logo.dart';
import '../buttons/app_link.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../overlays/app_kbd.dart';
import '../overlays/app_tooltip.dart';

/// Navigation destination inside [AppShell].
///
/// When [href] is non-empty, [AppShell] wraps the control in [AppLink] so web
/// users get real `<a>` hover URL previews and Cmd/Ctrl/middle/right-click
/// new-tab support while plain clicks invoke [AppShell.onSelectItem].
@immutable
class AppShellNavItem {
  const AppShellNavItem({
    required this.id,
    required this.label,
    required this.icon,
    this.selectedIcon,
    this.href,
    this.selected = false,
    this.badgeDot = false,
    this.count,
    this.enabled = true,
    this.disabledReason,
    this.onHover,
    this.semanticsIdentifier,
  });

  final String id;
  final String label;
  final IconData icon;
  final IconData? selectedIcon;

  /// Optional destination path or URL for [AppLink].
  final String? href;

  final bool selected;
  final bool badgeDot;

  /// Optional trailing count badge. Hidden when null or `<= 0`.
  final int? count;

  final bool enabled;
  final String? disabledReason;

  /// Optional callback fired when the item is hovered or focused (useful for
  /// prefetching deferred feature modules).
  final VoidCallback? onHover;

  final String? semanticsIdentifier;
}

/// Logical section of [AppShellNavItem]s rendered in the labelled sidebar and
/// phone More sheet.
@immutable
class AppShellNavSection {
  const AppShellNavSection({
    required this.items,
    this.heading,
  });

  final String? heading;
  final List<AppShellNavItem> items;
}

/// Canonical responsive SaaS application shell using [ZylvaniBreakpoints]:
///
/// - **Compact (`< 720 px`):** phone top bar, banners, single content slot,
///   bottom navigation bar, and dismissible More sheet.
/// - **Medium (`720–1279 px`):** 56 px icon rail, top context bar, banners,
///   and content slot.
/// - **Expanded / Large (`>= 1280 px`):** collapsible 240 px labelled sidebar
///   (toggles to 56 px rail), optional [submenu], top context bar, banners, and
///   content slot.
class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.child,
    this.sections = const <AppShellNavSection>[],
    this.primaryItems = const <AppShellNavItem>[],
    this.footerItems = const <AppShellNavItem>[],
    this.bottomNavItems,
    this.moreItems,
    this.onSelectItem,
    this.brandMark,
    this.brandLabel = 'Zylvani',
    this.brandHref,
    this.onBrandTap,
    this.sidebarHeader,
    this.sidebarFooter,
    this.submenu,
    this.topBar,
    this.topBarLeading,
    this.contextControls = const <Widget>[],
    this.trailingActions = const <Widget>[],
    this.onCommandPaletteTap,
    this.commandPaletteHint = 'Search or jump to…',
    this.phoneTopBar,
    this.phoneTitle,
    this.banners = const <Widget>[],
    this.sidebarCollapsed,
    this.onSidebarCollapsedChanged,
    this.showMoreSheet,
    this.onMoreSheetChanged,
    this.viewportWidth,
    this.semanticsIdentifier,
  });

  /// Main page content rendered inside the shell body.
  final Widget child;

  /// Grouped primary navigation sections for the sidebar and More sheet.
  final List<AppShellNavSection> sections;

  /// Flat primary navigation items (used when [sections] is empty).
  final List<AppShellNavItem> primaryItems;

  /// Secondary footer navigation items pinned at the bottom of the sidebar/rail
  /// (e.g. Settings, Help) and included in the phone More sheet.
  final List<AppShellNavItem> footerItems;

  /// Explicit phone bottom-bar items. When omitted, [AppShell] uses up to 4
  /// primary items and appends a More button when additional items exist.
  final List<AppShellNavItem>? bottomNavItems;

  /// Explicit phone More-sheet items. When omitted, includes overflow primary
  /// items plus [footerItems].
  final List<AppShellNavItem>? moreItems;

  /// Called when any navigation item is activated by plain click / tap.
  final ValueChanged<AppShellNavItem>? onSelectItem;

  /// Optional custom brand mark widget. Defaults to [ZylvaniMark].
  final Widget? brandMark;

  /// Brand label shown in the expanded sidebar header and default phone bar.
  final String brandLabel;

  /// Optional href for the brand header (wrapped in [AppLink] when set).
  final String? brandHref;

  /// Called when the brand header is tapped.
  final VoidCallback? onBrandTap;

  /// Optional widget rendered below the brand row in the expanded sidebar
  /// (for example an organization switcher).
  final Widget? sidebarHeader;

  /// Optional widget pinned above [footerItems] in the expanded sidebar.
  final Widget? sidebarFooter;

  /// Optional secondary submenu column beside the rail/sidebar on desktop.
  final Widget? submenu;

  /// Full custom replacement for the desktop/tablet top context bar.
  final Widget? topBar;

  /// Leading widget inside the built-in top context bar (e.g. breadcrumbs).
  final Widget? topBarLeading;

  /// Context controls inside the built-in top bar (e.g. project/env/range).
  final List<Widget> contextControls;

  /// Trailing action widgets inside the built-in top bar (e.g. theme, profile).
  final List<Widget> trailingActions;

  /// When non-null, renders a `⌘K` command-palette trigger in the top bar.
  final VoidCallback? onCommandPaletteTap;

  /// Placeholder text on the command-palette trigger button.
  final String commandPaletteHint;

  /// Full custom replacement for the compact phone top bar.
  final Widget? phoneTopBar;

  /// Title shown in the default compact phone top bar.
  final String? phoneTitle;

  /// Optional banner widgets stacked between the top bar and [child].
  final List<Widget> banners;

  /// Controlled desktop sidebar collapse state. When null, managed internally.
  final bool? sidebarCollapsed;

  /// Called when the user toggles the desktop sidebar collapse button.
  final ValueChanged<bool>? onSidebarCollapsedChanged;

  /// Controlled phone More-sheet open state. When null, managed internally.
  final bool? showMoreSheet;

  /// Called when the phone More sheet opens or closes.
  final ValueChanged<bool>? onMoreSheetChanged;

  /// Optional width override for deterministic tests. Measures parent when null.
  final double? viewportWidth;

  final String? semanticsIdentifier;

  static const double sidebarWidth = 240;
  static const double railWidth = 56;
  static const double topBarHeight = 48;
  static const double bottomNavHeight = 56;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  bool _internalCollapsed = false;
  bool _internalMoreOpen = false;

  bool get _isCollapsed => widget.sidebarCollapsed ?? _internalCollapsed;
  bool get _isMoreOpen => widget.showMoreSheet ?? _internalMoreOpen;

  void _setCollapsed(bool next) {
    if (widget.sidebarCollapsed == null) {
      setState(() => _internalCollapsed = next);
    }
    widget.onSidebarCollapsedChanged?.call(next);
  }

  void _setMoreOpen(bool next) {
    if (widget.showMoreSheet == null) {
      setState(() => _internalMoreOpen = next);
    }
    widget.onMoreSheetChanged?.call(next);
  }

  List<AppShellNavSection> get _effectiveSections {
    if (widget.sections.isNotEmpty) return widget.sections;
    if (widget.primaryItems.isEmpty) return const <AppShellNavSection>[];
    return <AppShellNavSection>[AppShellNavSection(items: widget.primaryItems)];
  }

  List<AppShellNavItem> get _allPrimaryItems => <AppShellNavItem>[
    for (final section in _effectiveSections) ...section.items,
  ];

  void _handleItemTap(AppShellNavItem item) {
    if (!item.enabled) return;
    if (_isMoreOpen) {
      _setMoreOpen(false);
    }
    widget.onSelectItem?.call(item);
  }

  Widget _buildBrandWidget(BuildContext context, {required bool showLabel}) {
    final colors = context.zylvaniColors;
    final typography = context.zylvaniTypography;
    final mark = widget.brandMark ?? const ZylvaniMark(size: 20);

    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        if (showLabel) ...[
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              widget.brandLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: typography.label.copyWith(
                color: colors.fg,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ],
    );

    if (widget.brandHref != null && widget.brandHref!.trim().isNotEmpty) {
      return AppLink(
        href: widget.brandHref!,
        onFollow: widget.onBrandTap,
        semanticLabel: widget.brandLabel,
        semanticsIdentifier: 'app-shell-brand',
        child: content,
      );
    }
    if (widget.onBrandTap != null) {
      return MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onBrandTap,
          child: content,
        ),
      );
    }
    return content;
  }

  Widget _buildDesktopTopBar(BuildContext context, ZylvaniLayoutSize size) {
    if (widget.topBar != null) return widget.topBar!;

    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final radii = context.zylvaniRadii;
    final typography = context.zylvaniTypography;
    final isMedium = size.isMedium;

    return Container(
      height: AppShell.topBarHeight,
      padding: EdgeInsets.symmetric(horizontal: spacing.s4),
      decoration: BoxDecoration(
        color: colors.bgCanvas,
        border: Border(bottom: BorderSide(color: colors.borderSubtle)),
      ),
      child: Row(
        children: [
          if (widget.topBarLeading != null)
            Flexible(fit: FlexFit.loose, child: widget.topBarLeading!),
          if (widget.contextControls.isNotEmpty) ...[
            if (widget.topBarLeading != null) SizedBox(width: spacing.s3),
            for (var i = 0; i < widget.contextControls.length; i++) ...[
              if (i > 0) SizedBox(width: spacing.s2),
              widget.contextControls[i],
            ],
          ],
          const Spacer(),
          if (widget.onCommandPaletteTap != null) ...[
            _ShellCommandTrigger(
              hint: widget.commandPaletteHint,
              compact: isMedium,
              onTap: widget.onCommandPaletteTap!,
              colors: colors,
              radii: radii,
              typography: typography,
            ),
            if (widget.trailingActions.isNotEmpty) SizedBox(width: spacing.s2),
          ],
          for (var i = 0; i < widget.trailingActions.length; i++) ...[
            if (i > 0) SizedBox(width: spacing.s2),
            widget.trailingActions[i],
          ],
        ],
      ),
    );
  }

  Widget _buildPhoneTopBar(BuildContext context) {
    if (widget.phoneTopBar != null) return widget.phoneTopBar!;

    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final typography = context.zylvaniTypography;

    return Container(
      height: AppShell.topBarHeight,
      padding: EdgeInsets.symmetric(horizontal: spacing.s3),
      decoration: BoxDecoration(
        color: colors.bgCanvas,
        border: Border(bottom: BorderSide(color: colors.borderSubtle)),
      ),
      child: Row(
        children: [
          _buildBrandWidget(context, showLabel: widget.phoneTitle == null),
          if (widget.phoneTitle != null) ...[
            SizedBox(width: spacing.s2),
            Expanded(
              child: Text(
                widget.phoneTitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.label.copyWith(
                  color: colors.fg,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ] else
            const Spacer(),
          if (widget.onCommandPaletteTap != null)
            IconButton(
              tooltip: widget.commandPaletteHint,
              onPressed: widget.onCommandPaletteTap,
              icon: Icon(AppIcons.search, size: 18, color: colors.fgMuted),
            ),
          for (final action in widget.trailingActions) action,
        ],
      ),
    );
  }

  Widget _buildSidebarOrRail(BuildContext context, {required bool expanded}) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final typography = context.zylvaniTypography;
    final duration = zylvaniReduceMotionOf(context)
        ? Duration.zero
        : ZylvaniPrimitiveMotion.fast;
    final sections = _effectiveSections;

    return AnimatedContainer(
      duration: duration,
      curve: ZylvaniPrimitiveMotion.emphasizedCurve,
      width: expanded ? AppShell.sidebarWidth : AppShell.railWidth,
      decoration: BoxDecoration(
        color: colors.bgRaised,
        border: Border(right: BorderSide(color: colors.borderSubtle)),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final showLabels = expanded && box.maxWidth >= 140;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Brand + collapse toggle header
          SizedBox(
            height: AppShell.topBarHeight,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: showLabels ? spacing.s3 : 0,
              ),
              child: showLabels
                  ? Row(
                      children: [
                        Expanded(
                          child: _buildBrandWidget(context, showLabel: true),
                        ),
                        AppTooltip(
                          message: 'Collapse sidebar',
                          child: _RailIconButton(
                            icon: AppIcons.chevronLeft,
                            semanticLabel: 'Collapse sidebar',
                            semanticsIdentifier: 'app-shell-collapse-sidebar',
                            onTap: () => _setCollapsed(true),
                          ),
                        ),
                      ],
                    )
                  : Center(
                      child: _buildBrandWidget(context, showLabel: false),
                    ),
            ),
          ),
          Divider(height: 1, color: colors.borderSubtle),
          if (showLabels && widget.sidebarHeader != null) ...[
            Padding(
              padding: EdgeInsets.fromLTRB(
                spacing.s3,
                spacing.s3,
                spacing.s3,
                spacing.s1,
              ),
              child: widget.sidebarHeader!,
            ),
          ],
          // Primary nav list
          Expanded(
            child: ListView(
              padding: EdgeInsets.symmetric(
                horizontal: showLabels ? spacing.s2 : spacing.s1,
                vertical: spacing.s2,
              ),
              children: [
                for (var s = 0; s < sections.length; s++) ...[
                  if (showLabels &&
                      sections[s].heading != null &&
                      sections[s].heading!.isNotEmpty)
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        spacing.s2,
                        s == 0 ? spacing.s1 : spacing.s4,
                        spacing.s2,
                        spacing.s1,
                      ),
                      child: Text(
                        sections[s].heading!.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: typography.caption.copyWith(
                          color: colors.fgSubtle,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.6,
                          fontSize: 10.5,
                        ),
                      ),
                    )
                  else if (!showLabels && s > 0)
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: spacing.s2,
                        vertical: spacing.s2,
                      ),
                      child: Divider(height: 1, color: colors.borderSubtle),
                    ),
                  for (final item in sections[s].items)
                    _ShellNavTile(
                      item: item,
                      expanded: showLabels,
                      onTap: () => _handleItemTap(item),
                    ),
                ],
              ],
            ),
          ),
          if (showLabels && widget.sidebarFooter != null)
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: spacing.s3,
                vertical: spacing.s2,
              ),
              child: widget.sidebarFooter!,
            ),
          if (widget.footerItems.isNotEmpty || !showLabels) ...[
            Divider(height: 1, color: colors.borderSubtle),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: showLabels ? spacing.s2 : spacing.s1,
                vertical: spacing.s2,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final item in widget.footerItems)
                    _ShellNavTile(
                      item: item,
                      expanded: showLabels,
                      onTap: () => _handleItemTap(item),
                    ),
                  if (!showLabels && _isCollapsed)
                    Padding(
                      padding: EdgeInsets.only(top: spacing.s1),
                      child: Center(
                        child: AppTooltip(
                          message: 'Expand sidebar',
                          child: _RailIconButton(
                            icon: AppIcons.chevronRight,
                            semanticLabel: 'Expand sidebar',
                            semanticsIdentifier: 'app-shell-expand-sidebar',
                            onTap: () => _setCollapsed(false),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
          );
        },
      ),
    );
  }

  Widget _buildPhoneBottomNav(
    BuildContext context,
    List<AppShellNavItem> barItems,
    bool hasMore,
  ) {
    final colors = context.zylvaniColors;
    final typography = context.zylvaniTypography;

    return Container(
      height: AppShell.bottomNavHeight,
      decoration: BoxDecoration(
        color: colors.bgRaised,
        border: Border(top: BorderSide(color: colors.borderSubtle)),
      ),
      child: Row(
        children: [
          for (final item in barItems)
            Expanded(
              child: _PhoneBottomNavButton(
                item: item,
                onTap: () => _handleItemTap(item),
              ),
            ),
          if (hasMore)
            Expanded(
              child: Semantics(
                button: true,
                selected: _isMoreOpen,
                label: 'More',
                identifier: 'app-shell-more-button',
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _setMoreOpen(!_isMoreOpen),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          AppIcons.moreHoriz,
                          size: 20,
                          color: _isMoreOpen ? colors.accentFg : colors.fgMuted,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'More',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typography.caption.copyWith(
                            fontSize: 11,
                            color: _isMoreOpen
                                ? colors.accentFg
                                : colors.fgMuted,
                            fontWeight: _isMoreOpen
                                ? FontWeight.w600
                                : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMoreSheetOverlay(
    BuildContext context,
    List<AppShellNavItem> items,
  ) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final radii = context.zylvaniRadii;
    final typography = context.zylvaniTypography;

    return Focus(
      autofocus: true,
      onKeyEvent: (_, event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.escape) {
          _setMoreOpen(false);
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _setMoreOpen(false),
              child: ColoredBox(color: colors.scrim),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              constraints: const BoxConstraints(maxHeight: 420),
              decoration: BoxDecoration(
                color: colors.bgRaised,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(radii.lg),
                ),
                border: Border(
                  top: BorderSide(color: colors.borderSubtle),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      spacing.s4,
                      spacing.s3,
                      spacing.s2,
                      spacing.s2,
                    ),
                    child: Row(
                      children: [
                        Text(
                          'More',
                          style: typography.label.copyWith(
                            color: colors.fg,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          tooltip: 'Close',
                          onPressed: () => _setMoreOpen(false),
                          icon: Icon(
                            AppIcons.close,
                            size: 18,
                            color: colors.fgMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: colors.borderSubtle),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      padding: EdgeInsets.all(spacing.s2),
                      children: [
                        for (final item in items)
                          _ShellNavTile(
                            item: item,
                            expanded: true,
                            onTap: () => _handleItemTap(item),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = widget.viewportWidth ?? constraints.maxWidth;
        final size = ZylvaniLayoutSize.fromWidth(width);

        Widget shell;
        if (size.isCompact) {
          final allPrimary = _allPrimaryItems;
          final barItems =
              widget.bottomNavItems ?? allPrimary.take(4).toList();
          final barIds = barItems.map((e) => e.id).toSet();
          final resolvedMore =
              widget.moreItems ??
              <AppShellNavItem>[
                ...allPrimary.where((i) => !barIds.contains(i.id)),
                ...widget.footerItems.where((i) => !barIds.contains(i.id)),
              ];
          final hasMore = resolvedMore.isNotEmpty;

          shell = ColoredBox(
            color: colors.bgCanvas,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildPhoneTopBar(context),
                for (final banner in widget.banners) banner,
                Expanded(
                  child: Stack(
                    children: [
                      Positioned.fill(child: widget.child),
                      if (_isMoreOpen && hasMore)
                        Positioned.fill(
                          child: _buildMoreSheetOverlay(context, resolvedMore),
                        ),
                    ],
                  ),
                ),
                if (barItems.isNotEmpty || hasMore)
                  _buildPhoneBottomNav(context, barItems, hasMore),
              ],
            ),
          );
        } else {
          final showExpandedSidebar = size.isDesktop && !_isCollapsed;
          shell = ColoredBox(
            color: colors.bgCanvas,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildSidebarOrRail(context, expanded: showExpandedSidebar),
                if (widget.submenu != null) widget.submenu!,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildDesktopTopBar(context, size),
                      for (final banner in widget.banners) banner,
                      Expanded(child: widget.child),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        if (widget.semanticsIdentifier == null) return shell;
        return Semantics(
          container: true,
          identifier: widget.semanticsIdentifier,
          child: shell,
        );
      },
    );
  }
}

class _ShellNavTile extends StatefulWidget {
  const _ShellNavTile({
    required this.item,
    required this.expanded,
    required this.onTap,
  });

  final AppShellNavItem item;
  final bool expanded;
  final VoidCallback onTap;

  @override
  State<_ShellNavTile> createState() => _ShellNavTileState();
}

class _ShellNavTileState extends State<_ShellNavTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final spacing = context.zylvaniSpacing;
    final typography = context.zylvaniTypography;
    final item = widget.item;
    final iconData = item.selected
        ? (item.selectedIcon ?? item.icon)
        : item.icon;
    final fg = !item.enabled
        ? colors.fgSubtle
        : (item.selected
              ? colors.fg
              : (_hovered ? colors.fg : colors.fgMuted));
    final bg = item.selected
        ? colors.accentSoft
        : (_hovered && item.enabled ? colors.stateHover : Colors.transparent);

    Widget tile;
    if (widget.expanded) {
      tile = Container(
        height: 34,
        margin: const EdgeInsets.symmetric(vertical: 1),
        padding: EdgeInsets.symmetric(horizontal: spacing.s2),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: radii.smAll,
        ),
        child: Row(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(iconData, size: 17, color: item.selected ? colors.accentFg : fg),
                if (item.badgeDot)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: colors.accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(width: spacing.s2),
            Expanded(
              child: Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.body.copyWith(
                  fontSize: 13,
                  color: fg,
                  fontWeight: item.selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
            if (item.count != null && item.count! > 0) ...[
              SizedBox(width: spacing.s2),
              Text(
                '${item.count}',
                style: typography.caption.copyWith(
                  color: item.selected ? colors.accentFg : colors.fgSubtle,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ],
        ),
      );
    } else {
      tile = AppTooltip(
        message: item.label,
        child: Container(
          height: 38,
          margin: const EdgeInsets.symmetric(vertical: 2),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: radii.smAll,
          ),
          child: Center(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(iconData, size: 18, color: item.selected ? colors.accentFg : fg),
                if (item.badgeDot)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: colors.accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    final semId = item.semanticsIdentifier ?? 'app-shell-nav-${item.id}';
    final wrapped = item.href != null && item.href!.trim().isNotEmpty
        ? AppLink(
            href: item.href!,
            enabled: item.enabled,
            onFollow: widget.onTap,
            semanticLabel: item.label,
            semanticsIdentifier: semId,
            child: tile,
          )
        : Semantics(
            button: true,
            selected: item.selected,
            enabled: item.enabled,
            label: item.label,
            identifier: semId,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: item.enabled ? widget.onTap : null,
              child: tile,
            ),
          );

    return MouseRegion(
      cursor: item.enabled
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) {
        if (!_hovered) setState(() => _hovered = true);
        if (item.enabled) item.onHover?.call();
      },
      onExit: (_) {
        if (_hovered) setState(() => _hovered = false);
      },
      child: KeyboardFocusRing(
        radius: radii.smAll,
        child: wrapped,
      ),
    );
  }
}

class _PhoneBottomNavButton extends StatelessWidget {
  const _PhoneBottomNavButton({
    required this.item,
    required this.onTap,
  });

  final AppShellNavItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final typography = context.zylvaniTypography;
    final iconData = item.selected
        ? (item.selectedIcon ?? item.icon)
        : item.icon;
    final color = !item.enabled
        ? colors.fgSubtle
        : (item.selected ? colors.accentFg : colors.fgMuted);

    final content = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            Icon(iconData, size: 20, color: color),
            if (item.badgeDot)
              Positioned(
                right: -3,
                top: -2,
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: colors.accent,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          item.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: typography.caption.copyWith(
            fontSize: 11,
            color: color,
            fontWeight: item.selected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ],
    );

    final semId = item.semanticsIdentifier ?? 'app-shell-bottom-${item.id}';
    if (item.href != null && item.href!.trim().isNotEmpty) {
      return AppLink(
        href: item.href!,
        enabled: item.enabled,
        onFollow: onTap,
        semanticLabel: item.label,
        semanticsIdentifier: semId,
        child: content,
      );
    }

    return Semantics(
      button: true,
      selected: item.selected,
      enabled: item.enabled,
      label: item.label,
      identifier: semId,
      child: MouseRegion(
        cursor: item.enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: item.enabled ? onTap : null,
          child: content,
        ),
      ),
    );
  }
}

class _ShellCommandTrigger extends StatelessWidget {
  const _ShellCommandTrigger({
    required this.hint,
    required this.compact,
    required this.onTap,
    required this.colors,
    required this.radii,
    required this.typography,
  });

  final String hint;
  final bool compact;
  final VoidCallback onTap;
  final ZylvaniColors colors;
  final ZylvaniRadii radii;
  final ZylvaniTypography typography;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: hint,
      identifier: 'app-shell-command-trigger',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            height: 30,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: colors.bgRaised,
              borderRadius: radii.smAll,
              border: Border.all(color: colors.borderSubtle),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(AppIcons.search, size: 14, color: colors.fgSubtle),
                if (!compact) ...[
                  const SizedBox(width: 6),
                  Text(
                    hint,
                    style: typography.caption.copyWith(color: colors.fgSubtle),
                  ),
                ],
                const SizedBox(width: 8),
                const AppShortcutHint(keys: ['⌘', 'K']),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RailIconButton extends StatelessWidget {
  const _RailIconButton({
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
    this.semanticsIdentifier,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback onTap;
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    return Semantics(
      button: true,
      label: semanticLabel,
      identifier: semanticsIdentifier,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(borderRadius: radii.smAll),
            child: Center(
              child: Icon(icon, size: 16, color: colors.fgMuted),
            ),
          ),
        ),
      ),
    );
  }
}
