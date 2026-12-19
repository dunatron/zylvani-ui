import 'package:flutter/widgets.dart';

import '../../foundation/zylvani_layout_size.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/zylvani_tokens.dart';
import '../../theme/tokens/measure.dart';

/// Resolved adaptive layout for a measured width.
///
/// Page gutters and shell chrome use the window. Pane density uses the
/// body column. Prefer [context.zylvaniLayout] over raw [MediaQuery]
/// width checks. Metrics follow Design System v2.1 §2.7.
class ZylvaniLayout {
  const ZylvaniLayout({required this.size, required this.width});

  final ZylvaniLayoutSize size;

  /// Width this size class was resolved from.
  ///
  /// Live during the build that published it. Dependents are not rebuilt for
  /// width changes that stay inside the same size class (sidebar animation).
  /// Widgets that need the live box measure it with [LayoutBuilder].
  final double width;

  bool get isCompact => size.isCompact;
  bool get isMedium => size.isMedium;
  bool get isExpanded => size.isExpanded;
  bool get isLarge => size.isLarge;

  bool get isMobile => size.isMobile;
  bool get isTablet => size.isTablet;
  bool get isDesktop => size.isDesktop;

  /// Desktop width. The shell sidebar reads this on [ZylvaniLayout.windowOf].
  bool get usePersistentSidebar => size.usePersistentSidebar;
  bool get useRail => size.useRail;
  bool get useBottomBar => size.useBottomBar;
  bool get preferCompactChrome => size.preferCompactChrome;
  bool get preferPhoneLayout => size.preferPhoneLayout;

  ZylvaniNavKind get nav => switch (size) {
    ZylvaniLayoutSize.compact => ZylvaniNavKind.bottomBar,
    ZylvaniLayoutSize.medium => ZylvaniNavKind.rail,
    ZylvaniLayoutSize.expanded ||
    ZylvaniLayoutSize.large => ZylvaniNavKind.sidebar,
  };

  int get columns => switch (size) {
    ZylvaniLayoutSize.compact => 4,
    ZylvaniLayoutSize.medium => 8,
    ZylvaniLayoutSize.expanded || ZylvaniLayoutSize.large => 12,
  };

  double get columnGutter => isDesktop ? 24 : 16;

  /// Page gutter. Owned by the scroll view; do not stack a second one.
  /// [ZylvaniSpace.pageGutter] (16) at every breakpoint.
  double get padding => ZylvaniSpace.pageGutter;

  /// Alias of [padding]. Prefer [padding].
  double get margin => padding;

  double get navWidth => switch (size) {
    ZylvaniLayoutSize.compact => 0,
    ZylvaniLayoutSize.medium => 56,
    ZylvaniLayoutSize.expanded || ZylvaniLayoutSize.large => 240,
  };

  double get navCollapsedWidth => 56;

  /// 48 from 720 (desktop density). Phone keeps 56.
  double get topBarHeight => isCompact ? 56 : 48;

  /// Bottom bar height before the bottom safe-area inset.
  double get bottomBarHeight => isCompact ? 64 : 0;

  /// Touch sizes only on genuinely small screens. 720+ is pointer density.
  bool get touchFirst => isCompact;

  ZylvaniDetailRail get detailRail => switch (size) {
    ZylvaniLayoutSize.compact => ZylvaniDetailRail.collapsible,
    ZylvaniLayoutSize.medium ||
    ZylvaniLayoutSize.expanded ||
    ZylvaniLayoutSize.large => ZylvaniDetailRail.side,
  };

  /// Attention / detail column. 300 from 720, 340 from 1440.
  double get detailRailWidth => switch (size) {
    ZylvaniLayoutSize.large => 340,
    ZylvaniLayoutSize.compact => 0,
    ZylvaniLayoutSize.medium || ZylvaniLayoutSize.expanded => 300,
  };

  ZylvaniTableMode get table => switch (size) {
    ZylvaniLayoutSize.compact => ZylvaniTableMode.cards,
    ZylvaniLayoutSize.medium => ZylvaniTableMode.reducedColumns,
    ZylvaniLayoutSize.expanded ||
    ZylvaniLayoutSize.large => ZylvaniTableMode.full,
  };

  bool get filtersInSheet => !isDesktop;

  ZylvaniPaginationMode get pagination =>
      isDesktop ? ZylvaniPaginationMode.pages : ZylvaniPaginationMode.loadMore;

  ZylvaniOverlayMode get formDialog =>
      isCompact ? ZylvaniOverlayMode.fullscreen : ZylvaniOverlayMode.centered;

  ZylvaniOverlayMode get pickerOverlay =>
      isDesktop ? ZylvaniOverlayMode.centered : ZylvaniOverlayMode.bottomSheet;

  ZylvaniOverlayMode get drawer =>
      width < 720 ? ZylvaniOverlayMode.fullscreen : ZylvaniOverlayMode.side;

  bool get tabsScrollable => !isDesktop;

  int get chartXTicks => switch (size) {
    ZylvaniLayoutSize.compact => 3,
    ZylvaniLayoutSize.medium => 5,
    ZylvaniLayoutSize.expanded => 6,
    ZylvaniLayoutSize.large => 8,
  };

  int get chartYTicks => switch (size) {
    ZylvaniLayoutSize.compact => 3,
    ZylvaniLayoutSize.medium => 4,
    ZylvaniLayoutSize.expanded || ZylvaniLayoutSize.large => 5,
  };

  bool get chartScrolls => isCompact;

  /// 48 on the phone. Desktop icon buttons are 32.
  double get minTouchTarget => touchFirst ? 48 : 32;

  /// Issues and related-event rows. Compact 48 · desktop 40.
  double get listRowHeight => isCompact ? 48 : 40;

  /// Logs / traces table rows. Compact 48 · desktop 32.
  double get tableRowHeight => isCompact ? 48 : 32;

  double controlHeight(ZylvaniControlSize control, {bool? touch}) {
    final t = touch ?? touchFirst;
    return switch (control) {
      ZylvaniControlSize.sm => t ? 36 : 28,
      ZylvaniControlSize.md => t ? 44 : 32,
      ZylvaniControlSize.lg => t ? 48 : 40,
      ZylvaniControlSize.compact => 36,
    };
  }

  double columnWidth(double available) =>
      (available - columnGutter * (columns - 1)) / columns;

  static ZylvaniLayout fromWidth(double width) {
    return ZylvaniLayout(
      size: ZylvaniLayoutSize.fromWidth(width),
      width: width,
    );
  }

  /// Page layout for [context].
  ///
  /// The nearest [ZylvaniLayoutScope] wins. The shell publishes one from the
  /// body column beside the sidebar. With no scope, this is the window, so
  /// tests and screens outside the shell keep working.
  static ZylvaniLayout of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<ZylvaniLayoutScope>();
    if (scope != null) return scope.layout;
    return windowOf(context);
  }

  /// Shell chrome. Always the window, including under a content scope.
  static ZylvaniLayout windowOf(BuildContext context) {
    return fromWidth(MediaQuery.sizeOf(context).width);
  }
}

/// Publishes a [ZylvaniLayout] resolved from a width.
///
/// Descendants that call [ZylvaniLayout.of] see this instead of the window.
/// Notifies only when the size class changes.
class ZylvaniLayoutScope extends InheritedWidget {
  const ZylvaniLayoutScope({
    super.key,
    required this.layout,
    required super.child,
  });

  final ZylvaniLayout layout;

  @override
  bool updateShouldNotify(ZylvaniLayoutScope oldWidget) {
    return layout.size != oldWidget.layout.size;
  }
}

/// Measures [child]'s max width and publishes it as [ZylvaniLayout].
///
/// Place this on a pane whose children should break on that pane, not on the
/// window. The shell uses one around the column beside the sidebar.
class ZylvaniContentLayout extends StatelessWidget {
  const ZylvaniContentLayout({super.key, required this.child});

  final Widget child;

  /// Widths below this are a first-frame pass, not a real column.
  static const double minResolvedWidth = 8;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        if (!width.isFinite || width < minResolvedWidth) return child;
        return ZylvaniLayoutScope(
          layout: ZylvaniLayout.fromWidth(width),
          child: child,
        );
      },
    );
  }
}

/// Convenience accessors for adaptive layout and page gutters.
extension ZylvaniLayoutContextX on BuildContext {
  /// Body column when inside [ZylvaniContentLayout], otherwise the window.
  ZylvaniLayout get zylvaniLayout => ZylvaniLayout.of(this);

  /// Window size. Sidebar, drawer, bottom nav, page gutters, and in-page
  /// nav that duplicates the sidebar use this. Pane density uses
  /// [zylvaniLayout].
  ZylvaniLayout get zylvaniWindowLayout => ZylvaniLayout.windowOf(this);

  /// Horizontal page gutter for constrained scroll bodies.
  ///
  /// Follows the window, not the body column beside the sidebar.
  /// Always [ZylvaniSpace.pageGutter] (16), at every breakpoint.
  /// Children inside [AppPageScrollView] must not re-apply this horizontally.
  double get zylvaniPageGutter => zylvaniWindowLayout.padding;

  /// Horizontal-only page padding ([zylvaniPageGutter] on each side).
  EdgeInsets get zylvaniPagePaddingH =>
      EdgeInsets.symmetric(horizontal: zylvaniPageGutter);

  /// Type scale stepped for the window size class.
  ZylvaniTextStyles get zylvaniTextAdaptive =>
      zylvaniTypography.styles.forSizeClass(zylvaniWindowLayout.size);

  /// Fine pointer is connected, so hover styles may show.
  bool get zylvaniHoverEnabled =>
      WidgetsBinding.instance.mouseTracker.mouseIsConnected;

  /// Touch sizing: compact/medium, unless a fine pointer is connected.
  bool get zylvaniTouchInput =>
      zylvaniWindowLayout.touchFirst && !zylvaniHoverEnabled;

  /// Pick a value per size class. Missing entries fall back to the next smaller class.
  T zylvaniResponsive<T>({
    required T compact,
    T? medium,
    T? expanded,
    T? large,
  }) {
    final size = zylvaniLayout.size;
    return switch (size) {
      ZylvaniLayoutSize.large => large ?? expanded ?? medium ?? compact,
      ZylvaniLayoutSize.expanded => expanded ?? medium ?? compact,
      ZylvaniLayoutSize.medium => medium ?? compact,
      ZylvaniLayoutSize.compact => compact,
    };
  }
}

/// Builds a child from the current [ZylvaniLayoutSize].
///
/// Missing branches fall back to the next smaller size, then [builder].
/// [mobile], [tablet], and [desktop] are aliases for compact, medium, and
/// expanded (desktop also covers large when [large] is omitted).
class AdaptiveBuilder extends StatelessWidget {
  const AdaptiveBuilder({
    super.key,
    this.compact,
    this.medium,
    this.expanded,
    this.large,
    this.mobile,
    this.tablet,
    this.desktop,
    required this.builder,
  });

  final WidgetBuilder? compact;
  final WidgetBuilder? medium;
  final WidgetBuilder? expanded;
  final WidgetBuilder? large;

  /// Alias for [compact].
  final WidgetBuilder? mobile;

  /// Alias for [medium].
  final WidgetBuilder? tablet;

  /// Alias for [expanded], and for [large] when [large] is omitted.
  final WidgetBuilder? desktop;

  /// Default builder used when a size-specific builder is omitted.
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    final compactBuilder = compact ?? mobile;
    final mediumBuilder = medium ?? tablet;
    final expandedBuilder = expanded ?? desktop;
    final largeBuilder = large ?? desktop ?? expandedBuilder;
    final size = context.zylvaniLayout.size;
    final sizeBuilder = switch (size) {
      ZylvaniLayoutSize.compact => compactBuilder,
      ZylvaniLayoutSize.medium => mediumBuilder ?? compactBuilder,
      ZylvaniLayoutSize.expanded =>
        expandedBuilder ?? mediumBuilder ?? compactBuilder,
      ZylvaniLayoutSize.large =>
        largeBuilder ?? expandedBuilder ?? mediumBuilder ?? compactBuilder,
    };
    return (sizeBuilder ?? builder)(context);
  }
}

/// Classifies this widget's own max width, not the window.
///
/// Use inside split panes where the pane can be compact while the window is expanded.
class ZylvaniAdaptiveBuilder extends StatelessWidget {
  const ZylvaniAdaptiveBuilder({super.key, required this.builder});

  final Widget Function(
    BuildContext context,
    ZylvaniLayoutSize size,
    ZylvaniLayout layout,
  )
  builder;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final layout = ZylvaniLayout.fromWidth(
          width.isFinite ? width : MediaQuery.sizeOf(context).width,
        );
        return builder(context, layout.size, layout);
      },
    );
  }
}
