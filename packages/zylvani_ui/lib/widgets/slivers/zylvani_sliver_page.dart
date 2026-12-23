import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../theme/tokens/breakpoints.dart';

/// Single [CustomScrollView] root for a Zylvani sliver page.
///
/// Enforces the one-scroll-owner rule: every content pane owns a single
/// vertical scroll surface with desktop scrollbar, max-width centering,
/// responsive gutters from [ZylvaniTheme], optional pinned header and filter
/// bar slivers, optional pull-to-refresh, and an optional fixed [footer].
class ZylvaniSliverPage extends StatefulWidget {
  const ZylvaniSliverPage({
    super.key,
    required this.slivers,
    this.header,
    this.filterBar,
    this.footer,
    this.controller,
    this.physics,
    this.maxWidth = 1280,
    this.horizontalGutter,
    this.topPadding = 0,
    this.bottomPadding = 32,
    this.backgroundColor,
    this.showScrollbar = true,
    this.onRefresh,
    this.scrollBehavior,
    this.semanticsIdentifier,
  });

  /// Main content slivers rendered inside the centered page column.
  final List<Widget> slivers;

  /// Optional page header sliver (typically [ZylvaniSliverHeader]).
  /// Rendered full-bleed across the viewport so its background and bottom
  /// scroll border span edge to edge.
  final Widget? header;

  /// Optional pinned filter bar sliver (typically [ZylvaniSliverFilterBar]).
  /// Rendered full-bleed beneath [header].
  final Widget? filterBar;

  /// Optional pinned footer rendered below the scroll view (e.g. pagination or
  /// save bar).
  final Widget? footer;

  /// Optional external [ScrollController]. When null, the page creates and
  /// disposes its own controller.
  final ScrollController? controller;

  final ScrollPhysics? physics;

  /// Maximum width of the centered content column. Set to null for full-bleed.
  final double? maxWidth;

  /// Optional explicit horizontal gutter. Defaults to
  /// [ZylvaniThemeConfig.gutterScale] on desktop and 16px on compact widths.
  final double? horizontalGutter;

  /// Top padding inserted above [slivers] (below [header] / [filterBar]).
  final double topPadding;

  /// Bottom padding inserted after [slivers].
  final double bottomPadding;

  /// Optional surface override. Defaults to [ZylvaniSemanticColors.bg].
  final Color? backgroundColor;

  /// Whether to attach a desktop-friendly [Scrollbar].
  final bool showScrollbar;

  /// Optional pull-to-refresh handler.
  final RefreshCallback? onRefresh;

  final ScrollBehavior? scrollBehavior;

  /// Stable automation locator for Maestro / Marionette.
  final String? semanticsIdentifier;

  @override
  State<ZylvaniSliverPage> createState() => _ZylvaniSliverPageState();
}

class _ZylvaniSliverPageState extends State<ZylvaniSliverPage> {
  ScrollController? _ownedController;

  ScrollController get _controller =>
      widget.controller ?? (_ownedController ??= ScrollController());

  @override
  void didUpdateWidget(covariant ZylvaniSliverPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller == null && widget.controller != null) {
      _ownedController?.dispose();
      _ownedController = null;
    }
  }

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final bg = widget.backgroundColor ?? theme.colors.bg;

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier,
      container: widget.semanticsIdentifier != null,
      explicitChildNodes: true,
      child: ColoredBox(
        color: bg,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final compact = width < ZylvaniBreakpoints.compactMax;
            final baseGutter =
                widget.horizontalGutter ??
                (compact ? 16.0 : theme.config.gutterScale.value);

            double padX = baseGutter;
            if (widget.maxWidth != null &&
                width > widget.maxWidth! + baseGutter * 2) {
              padX = math.max(baseGutter, (width - widget.maxWidth!) / 2);
            }

            final contentSlivers = <Widget>[
              if (widget.header != null) widget.header!,
              if (widget.filterBar != null) widget.filterBar!,
              if (widget.topPadding > 0)
                SliverPadding(
                  padding: EdgeInsets.only(top: widget.topPadding),
                  sliver: const SliverToBoxAdapter(child: SizedBox.shrink()),
                ),
              for (final sliver in widget.slivers)
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: padX),
                  sliver: sliver,
                ),
              if (widget.bottomPadding > 0)
                SliverToBoxAdapter(
                  child: SizedBox(height: widget.bottomPadding),
                ),
            ];

            Widget scrollView = CustomScrollView(
              controller: _controller,
              physics:
                  widget.physics ??
                  (widget.onRefresh != null
                      ? const AlwaysScrollableScrollPhysics()
                      : null),
              scrollBehavior: widget.scrollBehavior,
              slivers: contentSlivers,
            );

            if (widget.onRefresh != null) {
              scrollView = RefreshIndicator(
                onRefresh: widget.onRefresh!,
                color: theme.colors.accent,
                backgroundColor: theme.colors.surface,
                child: scrollView,
              );
            }

            if (widget.showScrollbar) {
              scrollView = Scrollbar(
                controller: _controller,
                interactive: true,
                child: scrollView,
              );
            }

            if (widget.footer == null) {
              return scrollView;
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: scrollView),
                widget.footer!,
              ],
            );
          },
        ),
      ),
    );
  }
}
