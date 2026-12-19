import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/tokens/measure.dart';
import '../feedback/app_help_content.dart';
import '../feedback/app_help_tip.dart';
import 'breakable_page_title.dart';
import 'page_action.dart';
import 'page_action_bar.dart';
import 'page_header_back.dart';
import '../shell/shell_a11y.dart';
import 'zylvani_layout.dart';
import 'v_gap.dart';

/// Page name already drawn in the compact top bar.
///
/// A [PageHeader] whose [PageHeader.title] equals [label] omits that title on
/// compact so the screen does not say it twice. A different title, such as an
/// issue's error, stays in the page. When [topLevel] is set, [PageHeader.keepTitle]
/// cannot force a second H1 — every sidebar / bar destination has one header.
class ZylvaniChromeTitle extends InheritedWidget {
  const ZylvaniChromeTitle({
    super.key,
    required this.label,
    this.topLevel = false,
    required super.child,
  });

  final String label;

  /// The current route is a sidebar, rail or bottom-bar destination.
  final bool topLevel;

  static ZylvaniChromeTitle? maybeWidgetOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<ZylvaniChromeTitle>();
  }

  static String? maybeOf(BuildContext context) => maybeWidgetOf(context)?.label;

  @override
  bool updateShouldNotify(ZylvaniChromeTitle oldWidget) =>
      label != oldWidget.label || topLevel != oldWidget.topLevel;
}

/// Page title with an optional [PageActionBar].
///
/// On tablet and desktop the title and actions share one row when the title
/// fits on a single line beside the bar. Phone widths stack unless [keepTitle]
/// is set. Titles that do not fit stack the bar under the title. The bar
/// itself never wraps; leftovers go to More.
///
/// Horizontal inset is owned by page scroll gutters —
/// this widget only applies vertical padding.
class PageHeader extends StatelessWidget {
  const PageHeader({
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
    this.inlineMeta,
    this.inlineMetaWidth = 0,
    this.titleMinWidth = ZylvaniMeasure.titleMin,
    this.trailing,
    this.trailingWidth = 0,
  });

  final String title;
  final String? subtitle;
  final Widget? subtitleWidget;

  /// Full timestamp (or other detail) on the subtitle. Overview uses the
  /// zoned "as of" instant.
  final String? subtitleTooltip;

  /// Chips or ids that sit above the H1 (issue detail id line).
  final Widget? preTitle;

  /// Badges, an id chip, and times under the subtitle.
  final Widget? meta;
  final String? help;
  final AppHelpContent? helpContent;
  final PageHeaderBack? back;
  final List<PageAction> actions;
  final PageActionAlign actionAlign;
  final bool compact;

  /// Keep the page title on compact even when the top bar already shows it.
  ///
  /// Drill-ins use this (issue detail, a trace). A top-level destination
  /// still drops the matching H1 — [ZylvaniChromeTitle.topLevel] wins.
  final bool keepTitle;

  /// Use [ZylvaniTypography.metricSm] for the title (issue detail on phone).
  final bool compactTitle;

  /// Overrides the default title line cap when set (issue detail phone: 3).
  final int? titleMaxLines;

  /// Status pills / id on the title row (desktop header band).
  final Widget? inlineMeta;

  /// Measured width of [inlineMeta]. Issue detail passes the TextPainter
  /// + AppBadge chrome width so a folded Open ▾ is not under-reserved
  /// as [ZylvaniMeasure.issueMeta].
  final double inlineMetaWidth;

  /// Title-text floor used when packing actions — a minimum, not a
  /// fixed width. Pills are reserved beside this, not inside it.
  /// Issue detail passes [ZylvaniMeasure.titleIssue].
  final double titleMinWidth;

  /// Pager or other trailing control after the action bar.
  final Widget? trailing;

  /// Measured width of [trailing]. Counted once, beside the action
  /// budget — not inside the title floor.
  final double trailingWidth;

  static const Key inlineKey = Key('page-header-inline');
  static const Key stackedKey = Key('page-header-stacked');

  /// Width of [AppHelpTip] including its leading inset.
  static const double helpWidth = 24;

  @override
  Widget build(BuildContext context) {
    final typography = context.zylvaniTypography;
    final spacing = context.zylvaniSpacing;
    final colors = context.zylvaniColors;
    final phone = context.zylvaniLayout.preferPhoneLayout;
    final vPad = compact || !phone ? spacing.s2 : spacing.s3;
    final titleStyle = compactTitle
        ? typography.metricSm
        : compact
        ? context.zylvaniTextAdaptive.title
        : context.zylvaniTextAdaptive.headline;
    Widget? resolvedSubtitle =
        subtitleWidget ??
        (subtitle == null
            ? null
            : Text(
                subtitle!,
                style: (phone ? typography.caption : typography.body).copyWith(
                  color: phone ? colors.fgSubtle : colors.fgMuted,
                ),
              ));
    final tooltip = subtitleTooltip?.trim();
    if (resolvedSubtitle != null && tooltip != null && tooltip.isNotEmpty) {
      resolvedSubtitle = Tooltip(message: tooltip, child: resolvedSubtitle);
    }
    final helpTip = AppHelpContent.resolve(
      help: help,
      helpContent: helpContent,
    );
    final chrome = ZylvaniChromeTitle.maybeWidgetOf(context);
    final hideTitle =
        phone &&
        chrome != null &&
        chrome.label == title &&
        (chrome.topLevel || !keepTitle);

    return Padding(
      // The rule is always the header's bottom edge. Space below it belongs
      // to the page, so Releases and Settings match Performance.
      padding: EdgeInsets.only(bottom: vPad),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: colors.border),
          ),
        ),
        child: Padding(
          // Inner bottom pad keeps header actions (Manage billing) above
          // the rule. Space below the rule is the outer [bottom] pad.
          padding: EdgeInsets.only(top: vPad, bottom: vPad),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final maxWidth = constraints.maxWidth;
              final gap = spacing.s4;
              // Caller-measured (Issue pills via TextPainter + AppBadge
              // chrome). A dry-layout of [inlineMeta] during this
              // LayoutBuilder unmounts the tree. Fall back to
              // [ZylvaniMeasure.issueMeta] only when the caller omitted
              // a width.
              final reservedPills = inlineMeta == null
                  ? 0.0
                  : (inlineMetaWidth > 0
                        ? inlineMetaWidth
                        : ZylvaniMeasure.issueMeta);
              final pillReserve = inlineMeta == null
                  ? 0.0
                  : reservedPills + spacing.s2;
              // Title floor is the title TEXT ([titleMinWidth]), not
              // title+pills. Pills are reserved beside that floor.
              // The pager is a sibling — count it once at
              // [trailingWidth], not inside the floor and again as
              // trailing.
              final titleFloor = phone ? 0.0 : titleMinWidth;
              final pagerReserve = trailing == null || trailingWidth <= 0
                  ? 0.0
                  : trailingWidth + spacing.s2;
              // Leftover after the title-text floor, pills, and pager
              // (once). Overflow unpinned first; pinned stay labelled
              // unless that bar would drop the title TEXT below the
              // floor.
              final actionMax = actions.isEmpty || !maxWidth.isFinite
                  ? 0.0
                  : (maxWidth - titleFloor - pillReserve - gap - pagerReserve)
                        .clamp(
                          0.0,
                          maxWidth,
                        );
              final labelledBar = actions.isEmpty
                  ? 0.0
                  : packedPageActionBarWidth(
                      context,
                      actions,
                      maxWidth: actionMax,
                    ).ceilToDouble();
              final collapsePinned =
                  !phone &&
                  titleMinWidth > 0 &&
                  actions.isNotEmpty &&
                  labelledBar > actionMax + 0.5;
              final resolvedActions = collapsePinned
                  ? [
                      for (final action in actions)
                        action.pinned &&
                                !action.keepLabel &&
                                (action.icon != null ||
                                    action.iconWidget != null)
                            ? action.copyWith(display: PageActionDisplay.icon)
                            : action,
                    ]
                  : actions;
              // Slot is the packed actions' measured width, not the
              // leftover. Rounding slack lives in the packer (0.5), not
              // as visible space. Actions sit flush right.
              final barWidth = resolvedActions.isEmpty
                  ? 0.0
                  : packedPageActionBarWidth(
                      context,
                      resolvedActions,
                      maxWidth: actionMax,
                    ).ceilToDouble();
              final titleWidth = _singleLineWidth(
                context,
                breakablePageTitle(title),
                titleStyle,
              );
              final titleBlockWidth =
                  titleWidth + (helpTip == null ? 0 : helpWidth);
              // Desktop stays one band: the packer overflows into More.
              // The action bar never wraps — actions plus the pager are
              // one row, vertically centred. Phone stacks when the
              // title and bar cannot share a line.
              final inline =
                  !hideTitle &&
                  (!phone || keepTitle) &&
                  actions.isNotEmpty &&
                  maxWidth.isFinite &&
                  (phone
                      ? titleBlockWidth + gap + barWidth <= maxWidth + 0.5
                      : true);

              final Widget titleWidget = _TitleBlock(
                title: title,
                titleStyle: titleStyle,
                maxLines: _titleMaxLines(inline: inline),
                helpTip: helpTip,
                preTitle: preTitle,
                subtitle: resolvedSubtitle,
                meta: inline ? null : meta,
              );
              final Widget? titleBlock = hideTitle
                  ? (helpTip == null && resolvedSubtitle == null
                        ? null
                        : _ChromeTitleRemainder(
                            helpTip: helpTip,
                            subtitle: resolvedSubtitle,
                          ))
                  : titleWidget;
              final actionBar = resolvedActions.isEmpty
                  ? null
                  : PageActionBar(
                      key: const Key('page-header-action-bar'),
                      actions: resolvedActions,
                      align: inline ? PageActionAlign.end : actionAlign,
                    );

              final headerBody = inline && actionBar != null
                  ? Row(
                      key: inlineKey,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              if (inlineMeta == null)
                                Expanded(child: titleWidget)
                              else ...[
                                Flexible(child: titleWidget),
                                SizedBox(width: spacing.s2),
                                inlineMeta!,
                              ],
                            ],
                          ),
                        ),
                        SizedBox(width: gap),
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: actionMax > 0 ? actionMax : maxWidth,
                          ),
                          child: actionBar,
                        ),
                        if (trailing != null) ...[
                          SizedBox(width: spacing.s2),
                          trailing!,
                        ],
                      ],
                    )
                  : hideTitle
                  ? Column(
                      key: stackedKey,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      // Phone with the title in the top bar: subtitle
                      // first, then the actions (range) below it, like
                      // every Explore list.
                      children: [
                        if (helpTip != null)
                          Row(children: [AppHelpTip.fromContent(helpTip)]),
                        if (resolvedSubtitle != null) ...[
                          if (helpTip != null) VGap.sm(),
                          resolvedSubtitle,
                        ],
                        if (actionBar != null) ...[
                          if (helpTip != null || resolvedSubtitle != null)
                            SizedBox(
                              height: compact ? spacing.s2 : spacing.s3,
                            ),
                          actionBar,
                        ],
                        if (meta != null) ...[
                          VGap.sm(),
                          meta!,
                        ],
                      ],
                    )
                  : Column(
                      key: stackedKey,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ?titleBlock,
                        if (actionBar != null) ...[
                          if (titleBlock != null)
                            SizedBox(
                              height: compact ? spacing.s2 : spacing.s3,
                            ),
                          actionBar,
                        ],
                      ],
                    );

              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (back != null) ...[
                    Align(
                      alignment: Alignment.centerLeft,
                      child: back,
                    ),
                    SizedBox(height: spacing.s2),
                  ],
                  headerBody,
                  if (inline && meta != null) ...[
                    SizedBox(height: spacing.s2),
                    meta!,
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  int _titleMaxLines({required bool inline}) {
    if (titleMaxLines != null) return titleMaxLines!;
    if (!inline) return compact ? 2 : 4;
    if (compact) return 2;
    return 1;
  }
}

/// Help and subtitle kept when the compact top bar already shows the title.
class _ChromeTitleRemainder extends StatelessWidget {
  const _ChromeTitleRemainder({required this.helpTip, required this.subtitle});

  final AppHelpContent? helpTip;
  final Widget? subtitle;

  @override
  Widget build(BuildContext context) {
    if (helpTip == null && subtitle == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (helpTip != null)
          Align(
            alignment: Alignment.centerLeft,
            child: AppHelpTip.fromContent(helpTip!),
          ),
        if (subtitle != null) ...[
          if (helpTip != null) VGap.sm(),
          subtitle!,
        ],
      ],
    );
  }
}

class _TitleBlock extends StatelessWidget {
  const _TitleBlock({
    required this.title,
    required this.titleStyle,
    required this.maxLines,
    required this.helpTip,
    required this.preTitle,
    required this.subtitle,
    required this.meta,
  });

  final String title;
  final TextStyle titleStyle;
  final int maxLines;
  final AppHelpContent? helpTip;
  final Widget? preTitle;
  final Widget? subtitle;
  final Widget? meta;

  @override
  Widget build(BuildContext context) {
    final headingFocus = ZylvaniShellA11yScope.maybeOf(context)
        ?.pageHeadingFocus;
    final titleText = breakablePageTitle(title);
    Widget titleWidget = Text(
      titleText,
      key: const Key('page-header-title'),
      style: titleStyle,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
    );
    if (headingFocus != null) {
      titleWidget = Focus(
        focusNode: headingFocus,
        skipTraversal: true,
        child: Semantics(
          header: true,
          label: titleText,
          excludeSemantics: true,
          child: titleWidget,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (preTitle != null) ...[
          preTitle!,
          VGap.sm(),
        ],
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Flexible(child: titleWidget),
            if (helpTip != null) AppHelpTip.fromContent(helpTip!),
          ],
        ),
        if (subtitle != null) ...[
          VGap.sm(),
          subtitle!,
        ],
        if (meta != null) ...[
          VGap.sm(),
          meta!,
        ],
      ],
    );
  }
}

double _singleLineWidth(BuildContext context, String text, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: Directionality.of(context),
    maxLines: 1,
  )..layout();
  return painter.width;
}

/// Intrinsic width of a [PageActionBar] after packing into [maxWidth].
double packedPageActionBarWidth(
  BuildContext context,
  List<PageAction> actions, {
  double maxWidth = double.infinity,
}) {
  if (actions.isEmpty) return 0;
  final gap = context.zylvaniSpacing.s2;
  final moreWidth = PageActionBar.moreWidthOf(context);
  final packed = packPageActions(
    actions: actions,
    maxWidth: maxWidth,
    gap: gap,
    moreWidth: moreWidth,
    widthOf: (action) => measurePageActionWidth(context, action),
  );
  var total = 0.0;
  for (var i = 0; i < packed.visible.length; i++) {
    if (i > 0) total += gap;
    total += measurePageActionWidth(context, packed.visible[i]);
  }
  if (packed.overflow.isNotEmpty) {
    if (packed.visible.isNotEmpty) total += gap;
    total += moreWidth;
  }
  return total;
}

/// Intrinsic width when every non-overflow command is visible.
double preferredPageActionBarWidth(
  BuildContext context,
  List<PageAction> actions,
) {
  return packedPageActionBarWidth(context, actions);
}
