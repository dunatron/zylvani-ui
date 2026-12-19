import '../theme/tokens/breakpoints.dart';

/// Size class for a measured width.
///
/// Page gutters and shell chrome measure the window. Pane density measures
/// the body column. Thresholds: compact < 720, medium 720–1279, expanded
/// 1280–1439, large ≥ 1440.
enum ZylvaniLayoutSize {
  /// Width below [ZylvaniBreakpoints.compactMax].
  compact,

  /// [ZylvaniBreakpoints.compactMax] up to expanded.
  medium,

  /// [ZylvaniBreakpoints.expandedMin] up to large.
  expanded,

  /// Width at or above [ZylvaniBreakpoints.largeMin].
  large;

  /// Resolve from [width] of the box being laid out.
  static ZylvaniLayoutSize fromWidth(double width) {
    if (width >= ZylvaniBreakpoints.largeMin) return ZylvaniLayoutSize.large;
    if (width >= ZylvaniBreakpoints.expandedMin) {
      return ZylvaniLayoutSize.expanded;
    }
    if (width >= ZylvaniBreakpoints.compactMax) return ZylvaniLayoutSize.medium;
    return ZylvaniLayoutSize.compact;
  }

  bool get isCompact => this == ZylvaniLayoutSize.compact;
  bool get isMedium => this == ZylvaniLayoutSize.medium;
  bool get isExpanded => this == ZylvaniLayoutSize.expanded;
  bool get isLarge => this == ZylvaniLayoutSize.large;

  bool atLeast(ZylvaniLayoutSize other) => index >= other.index;
  bool below(ZylvaniLayoutSize other) => index < other.index;

  /// Compact. Prefer [isCompact].
  bool get isMobile => isCompact;

  /// Medium. Prefer [isMedium].
  bool get isTablet => isMedium;

  /// Expanded or large: pointer-first layouts with the labelled sidebar.
  bool get isDesktop => index >= ZylvaniLayoutSize.expanded.index;

  /// Persistent sidebar (expanded and large). Medium uses a rail.
  bool get usePersistentSidebar => isDesktop;

  /// Medium navigation rail.
  bool get useRail => isMedium;

  /// Compact bottom bar.
  bool get useBottomBar => isCompact;

  /// Stacked headers, icon search, denser filters (compact and medium).
  bool get preferCompactChrome => !isDesktop;

  /// Phone patterns: bottom nav, stacked list rows, table to cards.
  bool get preferPhoneLayout => isCompact;
}

/// How primary navigation is presented.
enum ZylvaniNavKind { bottomBar, rail, sidebar }

/// Issue detail rail placement.
enum ZylvaniDetailRail { collapsible, stacked, side }

/// Data table density for the size class.
enum ZylvaniTableMode { cards, reducedColumns, full }

/// Pager style.
enum ZylvaniPaginationMode { loadMore, pages }

/// Overlay presentation.
enum ZylvaniOverlayMode { fullscreen, bottomSheet, centered, side }

/// Control height scale.
enum ZylvaniControlSize { sm, md, lg, compact }
