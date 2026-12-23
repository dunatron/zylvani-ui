import 'package:flutter/material.dart';

import '../../theme/tokens/measure.dart';
import '../feedback/app_help_content.dart';
import '../shell/shell_phone_scope.dart';
import 'app_scaffold.dart';
import 'dashboard_scroll.dart';
import 'page_action.dart';
import 'page_header.dart';
import 'page_header_back.dart';
import 'sliver_extensions.dart';
import 'zylvani_form.dart';
import 'zylvani_layout.dart';

/// One feature-page shell: header, divider, optional tabs, optional filter
/// bar, optional stats, body slivers, one scroll ([DashboardPage]).
///
/// The header scrolls away; [tabs] and [filters] pin together at the top
/// of the page (one [PinnedHeaderSliver]). Nothing in [slivers] may be
/// another vertical scroll.
///
/// With [fill] the page does not scroll at all: the header and tabs stay put
/// and [fill] gets the rest of the height (a list | detail workspace whose
/// panes own their scroll).
///
/// Performance Overview is the reference. The divider always sits under the
/// header so Releases and Settings match. Pages stretch with the body
/// column — the shell never centres or caps a page.
class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    required this.title,
    this.subtitle,
    this.subtitleWidget,
    this.subtitleTooltip,
    this.preTitle,
    this.meta,
    this.help,
    this.helpContent,
    this.back,
    this.actions = const [],
    this.actionAlign = PageActionAlign.start,
    this.compact = false,
    this.keepTitle = false,
    this.compactTitle = false,
    this.titleMaxLines,
    this.tabs,
    this.filters,
    this.stats,
    this.slivers = const [],
    this.body,
    this.fill,
    this.footer,
    this.padding,
    this.controller,
    this.resetScrollWhen,
    this.pinChrome = false,
    this.constrain = true,
    this.form = false,
    this.scaffold = true,
    this.showAppBar = false,
    this.inlineMeta,
    this.inlineMetaWidth = 0,
    this.titleMinWidth = ZylvaniMeasure.titleMin,
    this.trailing,
    this.trailingWidth = 0,
    this.mountShellScopeBar = true,
  });

  final String title;
  final String? subtitle;
  final Widget? subtitleWidget;
  final String? subtitleTooltip;
  final Widget? preTitle;
  final Widget? meta;
  final String? help;
  final AppHelpContent? helpContent;
  final PageHeaderBack? back;
  final List<PageAction> actions;
  final PageActionAlign actionAlign;
  final bool compact;
  final bool keepTitle;
  final bool compactTitle;
  final int? titleMaxLines;

  /// In-page tabs under the header divider (Performance, Analytics, …).
  final Widget? tabs;

  /// List filter bar (search, facets, sort). Pins under [tabs] while the
  /// header scrolls away. Include its refresh line so it pins too.
  final Widget? filters;

  /// Keys on the pinned tab strip and filter bar, for pinning tests.
  static const tabsKey = ValueKey('app-page-pinned-tabs');
  static const filtersKey = ValueKey('app-page-pinned-filters');

  /// Equal stat cards under the tabs, when they are not data-gated.
  final Widget? stats;

  /// Body slivers under the chrome. Prefer lazy builders for lists.
  final List<Widget> slivers;

  /// Phone fallback for a workspace that keeps a page scroll (Heatmaps
  /// below 720): fills what is left of the viewport. Prefer [fill].
  final Widget? body;

  /// A fixed frame instead of a scroll ([DashboardWorkspace]): header, tabs
  /// and stats stay put and this widget gets the remaining height. It must
  /// be [DashboardPane]s (or a split of them); each owns its scroll.
  /// [slivers] and [body] must be empty; never nest this in another scroll.
  final Widget? fill;

  final Widget? footer;
  final EdgeInsetsGeometry? padding;

  /// A scroll position the page state owns (Logs tail / paging). Most pages
  /// leave this null and reach the scroll with [DashboardScrollScope].
  final ScrollController? controller;

  /// When this changes the page opens at the top again.
  final Object? resetScrollWhen;

  /// Pin the header with the tab strip (Billing keeps Manage billing on
  /// screen). Everywhere else the header scrolls away and only tabs and
  /// filters pin.
  final bool pinChrome;

  final bool constrain;
  final bool form;

  /// When false, skip [AppScaffold] (nested settings already sit in one).
  final bool scaffold;
  final bool showAppBar;

  final Widget? inlineMeta;
  final double inlineMetaWidth;
  final double titleMinWidth;
  final Widget? trailing;
  final double trailingWidth;

  /// When true on phone widths, pins the org [ShellPhoneScope.scopeBarOf] row
  /// under the header. Pages that embed [ScopeBar] should pass false.
  final bool mountShellScopeBar;

  static const shellScopeBarKey = ValueKey('app-page-shell-scope-bar');

  @override
  Widget build(BuildContext context) {
    final header = PageHeader(
      title: title,
      subtitle: subtitle,
      subtitleWidget: subtitleWidget,
      subtitleTooltip: subtitleTooltip,
      preTitle: preTitle,
      meta: meta,
      help: help,
      helpContent: helpContent,
      back: back,
      actions: actions,
      actionAlign: actionAlign,
      compact: compact,
      keepTitle: keepTitle,
      compactTitle: compactTitle,
      titleMaxLines: titleMaxLines,
      inlineMeta: inlineMeta,
      inlineMetaWidth: inlineMetaWidth,
      titleMinWidth: titleMinWidth,
      trailing: trailing,
      trailingWidth: trailingWidth,
    );

    final tabStrip = tabs == null
        ? null
        : Padding(
            key: AppPage.tabsKey,
            padding: const EdgeInsets.only(bottom: ZylvaniSpace.md),
            child: tabs!,
          );
    final filterBar = filters == null
        ? null
        : KeyedSubtree(key: AppPage.filtersKey, child: filters!);
    final layout = context.zylvaniLayout;
    final shellScopeBar = mountShellScopeBar && layout.preferPhoneLayout
        ? ShellPhoneScope.scopeBarOf(context)
        : null;
    final shellScopeRow = shellScopeBar == null
        ? null
        : KeyedSubtree(key: AppPage.shellScopeBarKey, child: shellScopeBar);
    if (fill != null) {
      assert(slivers.isEmpty && body == null, 'fill replaces slivers/body');
      final pinned =
          tabStrip == null &&
              stats == null &&
              filterBar == null &&
              shellScopeRow == null
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ?shellScopeRow,
                ?tabStrip,
                ?filterBar,
                ?stats,
              ],
            );
      final frame = DashboardWorkspace(
        header: header,
        pinned: pinned,
        body: fill!,
        footer: footer,
        padding: constrain ? padding : EdgeInsets.zero,
      );
      if (!scaffold) return frame;
      return AppScaffold(showAppBar: showAppBar, body: frame);
    }

    final pinnedRows = [
      if (pinChrome) header,
      ?shellScopeRow,
      ?tabStrip,
      ?filterBar,
    ];
    Widget page = DashboardPage(
      pinnedScrollDivider: filterBar != null,
      header: pinChrome ? const SizedBox.shrink() : header,
      pinned: pinnedRows.isEmpty
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: pinnedRows,
            ),
      slivers: [
        if (stats != null) stats!.asSliver,
        ...slivers,
        if (body != null)
          SliverFillRemaining(hasScrollBody: true, child: body!),
      ],
      padding: constrain ? padding : EdgeInsets.zero,
      resetWhen: resetScrollWhen,
      controller: controller,
    );
    if (form) page = ZylvaniForm(child: page);
    final scroll = footer == null
        ? page
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: page),
              footer!,
            ],
          );

    if (!scaffold) return scroll;
    return AppScaffold(showAppBar: showAppBar, body: scroll);
  }
}
