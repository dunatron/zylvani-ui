import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/tokens/breakpoints.dart';
import '../layout/app_breadcrumbs.dart';
import 'shell_bottom_nav.dart';
import 'shell_more_sheet.dart';
import 'shell_nav_models.dart';
import 'shell_org_banner.dart';
import 'shell_phone_top_bar.dart';
import 'shell_rail.dart';
import 'shell_submenu.dart';
import 'shell_top_bar.dart';
import 'submenu_org_switcher.dart';

/// Style-guide shell chrome composition for mock-like demos at 1440 / 1024 / 390.
///
/// Switches layout from [LayoutBuilder] width (or [width]):
/// - below [ZylvaniBreakpoints.navigationPhoneMax]: phone top, banners,
///   content, bottom nav (optional More sheet overlay)
/// - below [ZylvaniBreakpoints.submenuOpenMin]: rail + main (submenu closed,
///   top bar [ShellTopBar.compactActions])
/// - at or above [ZylvaniBreakpoints.submenuOpenMin]: rail + submenu + main
///
/// Parent must give a bounded height (or pass [height]). Content does not
/// scroll — use a placeholder or fill with [Expanded]-friendly children.
class ShellFrame extends StatelessWidget {
  const ShellFrame({
    super.key,
    this.width,
    this.height,
    this.railPrimary = const [],
    this.railBottom = const [],
    this.phoneBottom,
    this.submenuTitle = 'Home',
    this.submenuItems,
    this.submenuSections = const [],
    this.submenuSavedHeading,
    this.submenuSavedItems = const [],
    this.submenuSavedLoading = false,
    this.planName = 'Pro',
    this.usagePercent = 61,
    this.orgName = 'Zylvani',
    this.orgMarkLabel = 'A',
    this.avatarInitials = 'Z',
    this.breadcrumbs,
    this.phoneTitle = 'Overview',
    this.scopeBar,
    this.banners = const [],
    this.content,
    this.submenuOpen,
    this.showMoreSheet = false,
    this.moreItems,
    this.notificationsUnread = true,
    this.onRailSelect,
    this.onSubmenuSelect,
    this.onPhoneSelect,
    this.onMoreSelect,
    this.onPanelToggle,
    this.onJumpTap,
    this.onAskTap,
    this.onNotificationsTap,
    this.onAvatarTap,
    this.onOrgSwitch,
    this.onBillingTap,
    this.onHome,
    this.onPhoneBack,
    this.onMoreDismiss,
  });

  /// Demo viewport width. Null measures the parent with [LayoutBuilder].
  final double? width;

  /// Demo viewport height. Null fills the parent's max height.
  final double? height;

  final List<ShellNavItem> railPrimary;
  final List<ShellNavItem> railBottom;

  /// Phone bottom bar (Home · Issues · Explore · On-call · More).
  final List<ShellNavItem>? phoneBottom;

  final String submenuTitle;
  final List<ShellNavItem>? submenuItems;
  final List<ShellNavSection> submenuSections;
  final String? submenuSavedHeading;
  final List<ShellNavItem> submenuSavedItems;
  final bool submenuSavedLoading;

  final String? planName;
  final int? usagePercent;

  /// Fixture org name (Acme).
  final String orgName;

  /// Org mark letter for [SubmenuOrgSwitcher].
  final String orgMarkLabel;

  /// Avatar initials (RO).
  final String avatarInitials;

  /// Desktop top-bar trail. Defaults to `Acme / Overview`.
  final List<AppBreadcrumbItem>? breadcrumbs;

  /// Phone top-bar title.
  final String phoneTitle;

  /// Optional scope row under [ShellTopBar] (projects · env · range).
  final Widget? scopeBar;

  /// Org banners between the top bar (and optional scope) and content.
  final List<ShellOrgBanner> banners;

  /// Main column body. Null paints a non-scrolling muted placeholder.
  final Widget? content;

  /// Overrides auto open (`width >= submenuOpenMin`).
  final bool? submenuOpen;

  /// When true on phone, stacks [ShellMoreSheet] over content.
  final bool showMoreSheet;

  /// More-sheet destinations. Defaults to Insights · Monitors · Boards ·
  /// Projects · Settings.
  final List<ShellNavItem>? moreItems;

  final bool notificationsUnread;

  final ValueChanged<String>? onRailSelect;
  final ValueChanged<String>? onSubmenuSelect;
  final ValueChanged<String>? onPhoneSelect;
  final ValueChanged<String>? onMoreSelect;
  final VoidCallback? onPanelToggle;
  final VoidCallback? onJumpTap;
  final VoidCallback? onAskTap;
  final VoidCallback? onNotificationsTap;
  final VoidCallback? onAvatarTap;
  final VoidCallback? onOrgSwitch;
  final VoidCallback? onBillingTap;
  final VoidCallback? onHome;
  final VoidCallback? onPhoneBack;
  final VoidCallback? onMoreDismiss;

  /// Default Home submenu rows (IA §2).
  static const defaultSubmenuItems = <ShellNavItem>[
    ShellNavItem(
      id: 'overview',
      label: 'Overview',
      icon: AppIcons.appsOutlined,
      selected: true,
    ),
    ShellNavItem(
      id: 'for-you',
      label: 'For you',
      icon: AppIcons.boltOutlined,
    ),
    ShellNavItem(
      id: 'recently-viewed',
      label: 'Recently viewed',
      icon: AppIcons.schedule,
    ),
  ];

  /// Default phone bottom bar (IA §2 phone).
  static const defaultPhoneBottom = <ShellNavItem>[
    ShellNavItem(
      id: 'home',
      label: 'Home',
      icon: AppIcons.homeOutlined,
      selected: true,
    ),
    ShellNavItem(
      id: 'issues',
      label: 'Issues',
      icon: AppIcons.bugReportOutlined,
    ),
    ShellNavItem(
      id: 'explore',
      label: 'Explore',
      icon: AppIcons.exploreOutlined,
    ),
    ShellNavItem(
      id: 'on-call',
      label: 'On-call',
      icon: AppIcons.campaignOutlined,
      badgeDot: true,
    ),
    ShellNavItem(
      id: 'more',
      label: 'More',
      icon: AppIcons.menu,
    ),
  ];

  /// Default More-sheet destinations (IA §2 phone).
  static const defaultMoreItems = <ShellNavItem>[
    ShellNavItem(
      id: 'insights',
      label: 'Insights',
      icon: AppIcons.insightsOutlined,
    ),
    ShellNavItem(
      id: 'monitors',
      label: 'Monitors',
      icon: AppIcons.monitorHeartOutlined,
    ),
    ShellNavItem(
      id: 'boards',
      label: 'Boards',
      icon: AppIcons.spaceDashboardOutlined,
    ),
    ShellNavItem(
      id: 'projects',
      label: 'Projects',
      icon: AppIcons.folderOutlined,
    ),
    ShellNavItem(
      id: 'settings',
      label: 'Settings',
      icon: AppIcons.settingsOutlined,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final frame = LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final phone = w < ZylvaniBreakpoints.navigationPhoneMax;
        final open = submenuOpen ?? (w >= ZylvaniBreakpoints.submenuOpenMin);

        if (phone) {
          return _phoneChrome(context);
        }
        return _desktopChrome(context, submenuVisible: open);
      },
    );

    Widget child = frame;
    if (width != null || height != null) {
      child = SizedBox(width: width, height: height, child: frame);
    }
    return child;
  }

  Widget _desktopChrome(BuildContext context, {required bool submenuVisible}) {
    final colors = context.zylvaniColors;
    final crumbs = breadcrumbs ??
        [
          AppBreadcrumbItem(label: orgName),
          const AppBreadcrumbItem(label: 'Overview'),
        ];
    final compact = !submenuVisible;

    return ColoredBox(
      color: colors.bgCanvas,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ShellRail(
            primary: railPrimary,
            bottom: railBottom,
            onSelect: onRailSelect ?? (_) {},
            onHome: onHome,
          ),
          if (submenuVisible)
            ShellSubmenu(
              title: submenuTitle,
              header: SubmenuOrgSwitcher(
                name: orgName,
                markLabel: orgMarkLabel,
                onPressed: onOrgSwitch ?? () {},
              ),
              items: submenuItems ?? defaultSubmenuItems,
              sections: submenuSections,
              savedHeading: submenuSavedHeading,
              savedItems: submenuSavedItems,
              savedLoading: submenuSavedLoading,
              planName: planName,
              usagePercent: usagePercent,
              onSelect: onSubmenuSelect ?? (_) {},
              onBillingTap: onBillingTap,
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ShellTopBar(
                  breadcrumbs: crumbs,
                  avatarInitials: avatarInitials,
                  notificationsUnread: notificationsUnread,
                  compactActions: compact,
                  onPanelToggle: compact
                      ? (onPanelToggle ?? () {})
                      : null,
                  onJumpTap: onJumpTap ?? () {},
                  onAskTap: onAskTap ?? () {},
                  onNotificationsTap: onNotificationsTap ?? () {},
                  onAvatarTap: onAvatarTap,
                ),
                ?scopeBar,
                ShellOrgBannerStrip(banners: banners),
                Expanded(child: content ?? _PlaceholderBody()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _phoneChrome(BuildContext context) {
    final colors = context.zylvaniColors;
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ShellPhoneTopBar(
          title: phoneTitle,
          onBack: onPhoneBack,
          onHome: onHome,
          onSearchTap: onJumpTap ?? () {},
          onAskTap: onAskTap ?? () {},
        ),
        ShellOrgBannerStrip(banners: banners),
        Expanded(child: content ?? _PlaceholderBody()),
        ShellBottomNav(
          items: phoneBottom ?? defaultPhoneBottom,
          onSelect: onPhoneSelect ?? (_) {},
        ),
      ],
    );

    return ColoredBox(
      color: colors.bgCanvas,
      child: Stack(
        fit: StackFit.expand,
        children: [
          body,
          if (showMoreSheet)
            ShellMoreSheet(
              items: moreItems ?? defaultMoreItems,
              orgName: orgName,
              orgMarkLabel: orgMarkLabel,
              onSelect: onMoreSelect ?? (_) {},
              onOrgSwitch: onOrgSwitch ?? () {},
              onDismiss: onMoreDismiss,
            ),
        ],
      ),
    );
  }
}

class _PlaceholderBody extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final typography = context.zylvaniTypography;

    return ColoredBox(
      color: colors.bgMuted,
      child: Padding(
        padding: EdgeInsets.all(spacing.s4),
        child: Align(
          alignment: Alignment.topLeft,
          child: Text(
            'Page content',
            style: typography.caption.copyWith(color: colors.fgSubtle),
          ),
        ),
      ),
    );
  }
}
