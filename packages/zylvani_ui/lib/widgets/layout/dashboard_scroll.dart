import 'package:flutter/material.dart';

import 'sliver_pinned_bar.dart';
import 'zylvani_layout.dart';

// Dashboard scroll primitives. Every dashboard surface is one of two
// archetypes, so wheel and trackpad always move exactly one thing:
//
//   DashboardPage      - a document page with ONE vertical scroll owner.
//                        Header scrolls away, tabs or filters can pin,
//                        the body is slivers.
//   DashboardWorkspace - a frame that never scrolls. Header and tabs stay
//                        put; the body is 1-3 full-height DashboardPanes,
//                        each the only scroll inside it.
//
// Nothing inside either may be another vertical scrollable (a CodeBlock or
// stack-trace box expands in place instead). Never size anything from the
// window height. test/guards/scroll_surface_guard_test.dart enforces both.

/// Lets descendants reach the scroll that owns them (scroll to top, reveal
/// a lazy row) without holding a controller.
class DashboardScrollScope extends InheritedWidget {
  const DashboardScrollScope({
    super.key,
    required this.controller,
    required super.child,
  });

  final ScrollController controller;

  static ScrollController? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<DashboardScrollScope>()
      ?.controller;

  @override
  bool updateShouldNotify(DashboardScrollScope old) =>
      old.controller != controller;
}

/// Owns one [ScrollController] for the widget's lifetime and disposes it.
/// [resetWhen] changes jump back to the top before the next paint.
mixin _OwnedScroll<T extends StatefulWidget> on State<T> {
  final _owned = ScrollController();

  /// A controller the parent owns (tail mode, paging); never disposed here.
  ScrollController? get external => null;

  ScrollController get controller => external ?? _owned;

  Object? get resetWhen;

  void resetIfChanged(Object? previous) {
    if (previous != resetWhen && controller.hasClients) controller.jumpTo(0);
  }

  @override
  void dispose() {
    _owned.dispose();
    super.dispose();
  }

  Widget scrollView(
    BuildContext context,
    List<Widget> slivers, {
    Key? key,
    bool shrinkWrap = false,
  }) {
    return DashboardScrollScope(
      controller: controller,
      child: Scrollbar(
        controller: controller,
        child: CustomScrollView(
          key: key,
          controller: controller,
          primary: false,
          shrinkWrap: shrinkWrap,
          // The Scrollbar above is the only one; stop the desktop scroll
          // behavior painting a second.
          scrollBehavior: ScrollConfiguration.of(context)
              .copyWith(scrollbars: false),
          slivers: slivers,
        ),
      ),
    );
  }
}

/// Archetype A: a document page with one vertical scroll.
///
/// [header] scrolls away, [pinned] (tabs, filters) pins at the top, then
/// [slivers]. Use lazy slivers ([PagedSliverList], `SliverList.builder`)
/// for long lists; never put a box `ListView` or another vertical scroll
/// view inside.
class DashboardPage extends StatefulWidget {
  const DashboardPage({
    super.key,
    required this.header,
    this.pinned,
    required this.slivers,
    this.padding,
    this.resetWhen,
    this.controller,
    this.pinnedScrollDivider = false,
  });

  static const scrollKey = ValueKey<String>('dashboard-page-scroll');

  final Widget header;
  final Widget? pinned;

  /// Subtle compact filter boundary only while content scrolls underneath.
  final bool pinnedScrollDivider;
  final List<Widget> slivers;

  /// Page gutters; defaults to the window's horizontal page padding.
  final EdgeInsetsGeometry? padding;

  /// When this changes the page opens at the top again.
  final Object? resetWhen;

  /// A controller the parent owns (Logs below 1024 follows the tail and
  /// pages with it); the page uses it and leaves disposing it to the parent.
  final ScrollController? controller;

  @override
  State<DashboardPage> createState() => DashboardPageState();
}

class DashboardPageState extends State<DashboardPage>
    with _OwnedScroll<DashboardPage> {
  @override
  Object? get resetWhen => widget.resetWhen;

  @override
  ScrollController? get external => widget.controller;

  @override
  void didUpdateWidget(DashboardPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    resetIfChanged(oldWidget.resetWhen);
  }

  @override
  Widget build(BuildContext context) {
    return scrollView(context, key: DashboardPage.scrollKey, [
      SliverPadding(
        padding: widget.padding ?? context.zylvaniPagePaddingH,
        sliver: SliverMainAxisGroup(
          slivers: [
            SliverToBoxAdapter(child: widget.header),
            if (widget.pinned != null)
              SliverPinnedBar(
                scrollDivider:
                    widget.pinnedScrollDivider &&
                    context.zylvaniLayout.preferPhoneLayout,
                child: widget.pinned!,
              ),
            ...widget.slivers,
          ],
        ),
      ),
    ]);
  }
}

/// Archetype B: a frame that never scrolls.
///
/// [header] and [pinned] stay put; [body] gets the remaining height and
/// must be panes: one [DashboardPane], or a split (`HorizontalSplit`,
/// a `Row`) of 2-3 of them. The frame itself has no scroll to hand a wheel
/// to, so the page never moves under the pointer.
class DashboardWorkspace extends StatelessWidget {
  const DashboardWorkspace({
    super.key,
    required this.header,
    this.pinned,
    required this.body,
    this.footer,
    this.padding,
  });

  final Widget header;
  final Widget? pinned;
  final Widget body;
  final Widget? footer;

  /// Page gutters; defaults to the window's horizontal page padding.
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding ?? context.zylvaniPagePaddingH,
      child: Column(
        key: const ValueKey('dashboard-workspace'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          ?pinned,
          Expanded(child: body),
          ?footer,
        ],
      ),
    );
  }
}

/// One full-height pane in a [DashboardWorkspace] with its own scroll.
///
/// The only place an independent vertical scroll is allowed. [toolbar]
/// pins at the top of the pane (title, count, filter). [resetWhen] (the
/// selected id) opens the pane at the top when it changes. Reach the
/// controller through [DashboardScrollScope] or a
/// `GlobalKey<DashboardPaneState>`. Pass [controller] when the parent must
/// own the position (a live tail that follows the newest row, paging); the
/// pane then uses it and leaves disposing it to the parent.
class DashboardPane extends StatefulWidget {
  const DashboardPane({
    super.key,
    this.toolbar,
    required this.slivers,
    this.resetWhen,
    this.controller,
    this.shrinkWrap = false,
  });

  /// Content-sized bounded overlays; ordinary workspace panes stay full-height.
  final bool shrinkWrap;
  final Widget? toolbar;
  final List<Widget> slivers;
  final Object? resetWhen;
  final ScrollController? controller;

  @override
  State<DashboardPane> createState() => DashboardPaneState();
}

class DashboardPaneState extends State<DashboardPane>
    with _OwnedScroll<DashboardPane> {
  @override
  Object? get resetWhen => widget.resetWhen;

  @override
  ScrollController? get external => widget.controller;

  ScrollController get scrollController => controller;

  @override
  void didUpdateWidget(DashboardPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    resetIfChanged(oldWidget.resetWhen);
  }

  @override
  Widget build(BuildContext context) {
    return scrollView(context, [
      if (widget.toolbar != null) SliverPinnedBar(child: widget.toolbar!),
      ...widget.slivers,
    ], shrinkWrap: widget.shrinkWrap);
  }
}

/// Lazy rows plus a lazy tail that loads the next page.
///
/// The tail is built only when it comes within the viewport plus the cache
/// extent, so building it is the "near the end" signal: it calls
/// [onLoadMore] once per page. [tail] stays visible as the manual fallback
/// (keyboard, errors). Set [autoLoad] false to only show [tail].
class PagedSliverList<T> extends StatelessWidget {
  const PagedSliverList({
    super.key,
    required this.items,
    required this.itemBuilder,
    required this.hasMore,
    required this.loading,
    required this.onLoadMore,
    required this.tail,
    this.itemExtent,
    this.autoLoad = true,
  });

  final List<T> items;
  final Widget Function(BuildContext context, T item, int index) itemBuilder;
  final bool hasMore;
  final bool loading;
  final VoidCallback onLoadMore;
  final Widget tail;
  final double? itemExtent;
  final bool autoLoad;

  @override
  Widget build(BuildContext context) {
    final count = items.length + (hasMore ? 1 : 0);
    Widget row(BuildContext context, int index) {
      if (index < items.length) {
        return itemBuilder(context, items[index], index);
      }
      return _LoadMoreTail(
        // A new tail per page: it fires again only while the end is near.
        key: ValueKey('paged-sliver-tail-${items.length}'),
        auto: autoLoad,
        loading: loading,
        onLoadMore: onLoadMore,
        child: tail,
      );
    }

    final extent = itemExtent;
    return extent == null
        ? SliverList.builder(itemCount: count, itemBuilder: row)
        : SliverFixedExtentList.builder(
            itemExtent: extent,
            itemCount: count,
            itemBuilder: row,
          );
  }
}

class _LoadMoreTail extends StatefulWidget {
  const _LoadMoreTail({
    super.key,
    required this.auto,
    required this.loading,
    required this.onLoadMore,
    required this.child,
  });

  final bool auto;
  final bool loading;
  final VoidCallback onLoadMore;
  final Widget child;

  @override
  State<_LoadMoreTail> createState() => _LoadMoreTailState();
}

class _LoadMoreTailState extends State<_LoadMoreTail> {
  @override
  void initState() {
    super.initState();
    if (!widget.auto) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !widget.loading) widget.onLoadMore();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      key: const ValueKey('paged-sliver-tail'),
      alignment: Alignment.centerLeft,
      child: widget.child,
    );
  }
}

/// The one scroll of a modal sheet, dialog or popover body that sizes to its
/// content (a sheet that is only as tall as its menu, say).
///
/// Overlays sit above the page, so this is never nested in a page or pane
/// scroll. Use it only as the direct body of a sheet, dialog or popover;
/// anything inside it must not scroll vertically again.
class OverlayScrollBody extends StatefulWidget {
  const OverlayScrollBody({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  State<OverlayScrollBody> createState() => _OverlayScrollBodyState();
}

class _OverlayScrollBodyState extends State<OverlayScrollBody>
    with _OwnedScroll<OverlayScrollBody> {
  @override
  Object? get resetWhen => null;

  @override
  Widget build(BuildContext context) {
    final behavior = ScrollConfiguration.of(context);
    return DashboardScrollScope(
      controller: controller,
      child: Scrollbar(
        controller: controller,
        // Only the Scrollbar above paints; descendants get the app's
        // behaviour back.
        child: ScrollConfiguration(
          behavior: behavior.copyWith(scrollbars: false),
          child: SingleChildScrollView(
            controller: controller,
            primary: false,
            padding: widget.padding,
            child: ScrollConfiguration(
              behavior: behavior,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}
