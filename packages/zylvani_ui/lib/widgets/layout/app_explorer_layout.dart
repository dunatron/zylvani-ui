import 'package:flutter/material.dart';

import '../../foundation/zylvani_reduce_motion.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../theme/tokens/breakpoints.dart';
import '../overlays/app_overlay_back_scope.dart';

/// Responsive 3-region explorer shell enforcing single-scroll-surface rules.
///
/// Regions:
/// 1. Optional collapsible [facetRail] (docked on wide viewports
///    `>= facetRailBreakpoint`, scrim-backed slide-over drawer below it).
/// 2. Primary sliver scroll surface ([CustomScrollView] hosting [header],
///    [filterBar], and [slivers]) — strictly one vertical scroll owner on
///    narrow viewports (`< 720px`).
/// 3. Optional [detail] inspector:
///    - Desktop (`>= desktopDetailBreakpoint`, default 1280px): docked right
///      side panel with its own independent scroll surface.
///    - Medium (`compactBreakpoint <= width < desktopDetailBreakpoint`):
///      scrim-backed right overlay drawer so the page never fights for drags.
///    - Compact/Phone (`< compactBreakpoint`, default 720px): scrim-backed
///      modal bottom sheet — never dual independent panes.
///
/// Automatically integrates with any enclosing [AppOverlayBackScope] so Back
/// and Escape dismiss open detail or narrow facet overlays before popping.
class AppExplorerLayout extends StatefulWidget {
  /// Creates a responsive explorer layout.
  const AppExplorerLayout({
    super.key,
    required this.slivers,
    this.header,
    this.filterBar,
    this.facetRail,
    this.facetRailTitle = 'Facets',
    this.facetRailWidth = 260,
    this.facetRailOpen,
    this.onFacetRailOpenChanged,
    this.detail,
    this.detailTitle,
    this.detailWidth = 440,
    this.onCloseDetail,
    this.scrollController,
    this.physics,
    this.contentPadding,
    this.compactBreakpoint = ZylvaniBreakpoints.compactMax,
    this.facetRailBreakpoint = ZylvaniBreakpoints.splitMin,
    this.desktopDetailBreakpoint = ZylvaniBreakpoints.expandedMin,
    this.overlayBackIdPrefix = 'app-explorer',
    this.semanticsIdentifier,
  });

  /// Main body slivers rendered inside the single primary [CustomScrollView].
  final List<Widget> slivers;

  /// Optional page header rendered at the top of the primary scroll view.
  final Widget? header;

  /// Optional filter bar rendered below [header] inside the primary scroll view.
  final Widget? filterBar;

  /// Optional collapsible facet/filter sidebar.
  final Widget? facetRail;

  /// Header label shown for [facetRail] when rendered as a narrow overlay.
  final String facetRailTitle;

  /// Width of [facetRail] when docked or shown as an overlay drawer.
  final double facetRailWidth;

  /// Controlled open state for [facetRail]. When null, defaults to open on
  /// viewports `>= facetRailBreakpoint` and closed on narrower viewports.
  final bool? facetRailOpen;

  /// Called when the user toggles or dismisses [facetRail].
  final ValueChanged<bool>? onFacetRailOpenChanged;

  /// Optional active detail view. Non-null opens the detail drawer/sheet.
  final Widget? detail;

  /// Optional title rendered in the detail drawer/sheet header.
  final String? detailTitle;

  /// Width of the docked/overlay [detail] panel on medium and desktop widths.
  final double detailWidth;

  /// Called when the user closes [detail] via close button, scrim tap, or Back/Esc.
  final VoidCallback? onCloseDetail;

  /// Optional scroll controller for the primary [CustomScrollView].
  final ScrollController? scrollController;

  /// Optional scroll physics for the primary [CustomScrollView].
  final ScrollPhysics? physics;

  /// Optional padding applied around [header] and [filterBar].
  final EdgeInsetsGeometry? contentPadding;

  /// Breakpoint below which [detail] renders as a bottom sheet (default 720px).
  final double compactBreakpoint;

  /// Breakpoint at or above which [facetRail] docks inline (default 1024px).
  final double facetRailBreakpoint;

  /// Breakpoint at or above which [detail] docks inline (default 1280px).
  final double desktopDetailBreakpoint;

  /// Prefix used when registering open overlays with [AppOverlayBackScope].
  final String overlayBackIdPrefix;

  /// Optional accessibility/test identifier.
  final String? semanticsIdentifier;

  @override
  State<AppExplorerLayout> createState() => _AppExplorerLayoutState();
}

class _AppExplorerLayoutState extends State<AppExplorerLayout> {
  bool? _localFacetOpen;

  bool _isFacetOpen(bool wide) {
    if (widget.facetRail == null) return false;
    return widget.facetRailOpen ?? _localFacetOpen ?? wide;
  }

  void _setFacetOpen(bool open) {
    if (widget.facetRailOpen == null) {
      setState(() => _localFacetOpen = open);
    }
    widget.onFacetRailOpenChanged?.call(open);
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final spacing = theme.spacing;
    final radii = theme.radii;
    final typography = theme.typography;
    final reduceMotion = zylvaniReduceMotionOf(context);
    final animDuration = reduceMotion ? Duration.zero : theme.motion.fast;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isCompact = width < widget.compactBreakpoint;
        final isWideFacets = width >= widget.facetRailBreakpoint;
        final isDesktopDetail = width >= widget.desktopDetailBreakpoint;

        final facetOpen = _isFacetOpen(isWideFacets);
        final hasDetail = widget.detail != null;

        final topPadding = widget.contentPadding ??
            EdgeInsets.symmetric(
              horizontal: isCompact
                  ? spacing.gutterMobile
                  : (isDesktopDetail
                        ? spacing.gutterDesktop
                        : spacing.gutterTablet),
              vertical: spacing.s3,
            );

        final mainScroll = CustomScrollView(
          controller: widget.scrollController,
          physics: widget.physics,
          slivers: [
            if (widget.header != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: topPadding,
                  child: widget.header,
                ),
              ),
            if (widget.filterBar != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    topPadding.resolve(Directionality.of(context)).left,
                    widget.header == null ? spacing.s3 : 0,
                    topPadding.resolve(Directionality.of(context)).right,
                    spacing.s3,
                  ),
                  child: widget.filterBar,
                ),
              ),
            ...widget.slivers,
          ],
        );

        final dockedBody = Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.facetRail != null && isWideFacets && facetOpen)
              Container(
                key: const ValueKey('app_explorer_docked_facets'),
                width: widget.facetRailWidth,
                decoration: BoxDecoration(
                  color: colors.surface,
                  border: Border(right: BorderSide(color: colors.border)),
                ),
                child: widget.facetRail,
              ),
            Expanded(child: mainScroll),
            if (hasDetail && isDesktopDetail)
              Container(
                key: const ValueKey('app_explorer_docked_detail'),
                width: widget.detailWidth,
                decoration: BoxDecoration(
                  color: colors.surface,
                  border: Border(left: BorderSide(color: colors.border)),
                ),
                child: _ExplorerDetailFrame(
                  title: widget.detailTitle,
                  onClose: widget.onCloseDetail,
                  child: widget.detail!,
                ),
              ),
          ],
        );

        final showOverlayFacets =
            widget.facetRail != null && !isWideFacets && facetOpen;
        final showOverlayDetailDrawer =
            hasDetail && !isDesktopDetail && !isCompact;
        final showCompactDetailSheet = hasDetail && isCompact;

        Widget root = Stack(
          children: [
            Positioned.fill(child: dockedBody),

            // Scrim-backed left facet drawer on medium/compact viewports.
            if (showOverlayFacets) ...[
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _setFacetOpen(false),
                  child: ColoredBox(
                    color: colors.scrim.withValues(alpha: 0.56),
                  ),
                ),
              ),
              Positioned(
                top: 0,
                bottom: 0,
                left: 0,
                width: widget.facetRailWidth.clamp(220.0, width * 0.85),
                child: Material(
                  key: const ValueKey('app_explorer_overlay_facets'),
                  color: colors.surface,
                  elevation: 8,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: spacing.s4,
                          vertical: spacing.s3,
                        ),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: colors.border),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                widget.facetRailTitle,
                                style: typography.bodyStrong.copyWith(
                                  color: colors.text,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Close',
                              onPressed: () => _setFacetOpen(false),
                              icon: Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: colors.textMuted,
                              ),
                              visualDensity: VisualDensity.compact,
                            ),
                          ],
                        ),
                      ),
                      Expanded(child: widget.facetRail!),
                    ],
                  ),
                ),
              ),
            ],

            // Scrim-backed right detail drawer on medium viewports (720..1279).
            if (showOverlayDetailDrawer) ...[
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onCloseDetail,
                  child: ColoredBox(
                    color: colors.scrim.withValues(alpha: 0.56),
                  ),
                ),
              ),
              Positioned(
                top: 0,
                bottom: 0,
                right: 0,
                width: widget.detailWidth.clamp(320.0, width * 0.85),
                child: Material(
                  key: const ValueKey('app_explorer_overlay_detail'),
                  color: colors.surface,
                  elevation: 8,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border(left: BorderSide(color: colors.border)),
                    ),
                    child: _ExplorerDetailFrame(
                      title: widget.detailTitle,
                      onClose: widget.onCloseDetail,
                      child: widget.detail!,
                    ),
                  ),
                ),
              ),
            ],

            // Scrim-backed modal bottom sheet on compact/phone viewports (<720).
            if (showCompactDetailSheet) ...[
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onCloseDetail,
                  child: ColoredBox(
                    color: colors.scrim.withValues(alpha: 0.6),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: AnimatedContainer(
                  key: const ValueKey('app_explorer_bottom_sheet_detail'),
                  duration: animDuration,
                  curve: theme.motion.standard,
                  constraints: BoxConstraints(
                    maxHeight: constraints.maxHeight.isFinite
                        ? constraints.maxHeight * 0.88
                        : 640,
                    minHeight: 200,
                  ),
                  width: width,
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(radii.lg),
                    ),
                    border: Border(top: BorderSide(color: colors.borderStrong)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: EdgeInsets.only(top: spacing.s2),
                        child: Container(
                          width: 36,
                          height: 4,
                          decoration: BoxDecoration(
                            color: colors.borderStrong,
                            borderRadius: BorderRadius.circular(radii.full),
                          ),
                        ),
                      ),
                      Flexible(
                        child: _ExplorerDetailFrame(
                          title: widget.detailTitle,
                          onClose: widget.onCloseDetail,
                          child: widget.detail!,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        );

        // Register overlays with AppOverlayBackScope (LIFO: detail above facets).
        root = AppOverlayBackRegistration(
          id: '${widget.overlayBackIdPrefix}:facets',
          isOpen: showOverlayFacets,
          onDismiss: () => _setFacetOpen(false),
          debugLabel: 'Explorer facet drawer',
          child: AppOverlayBackRegistration(
            id: '${widget.overlayBackIdPrefix}:detail',
            isOpen: hasDetail && widget.onCloseDetail != null,
            onDismiss: () => widget.onCloseDetail?.call(),
            debugLabel: 'Explorer detail overlay',
            child: root,
          ),
        );

        if (widget.semanticsIdentifier != null) {
          root = Semantics(
            identifier: widget.semanticsIdentifier,
            container: true,
            child: root,
          );
        }

        return root;
      },
    );
  }
}

class _ExplorerDetailFrame extends StatelessWidget {
  const _ExplorerDetailFrame({
    required this.child,
    this.title,
    this.onClose,
  });

  final String? title;
  final VoidCallback? onClose;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final spacing = theme.spacing;
    final typography = theme.typography;

    if (title == null && onClose == null) {
      return child;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: spacing.s4,
            vertical: spacing.s2 + 2,
          ),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: colors.border)),
          ),
          child: Row(
            children: [
              if (title != null)
                Expanded(
                  child: Text(
                    title!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typography.bodyStrong.copyWith(color: colors.text),
                  ),
                )
              else
                const Spacer(),
              if (onClose != null)
                IconButton(
                  tooltip: 'Close',
                  onPressed: onClose,
                  icon: Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: colors.textMuted,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
        ),
        Expanded(child: child),
      ],
    );
  }
}
