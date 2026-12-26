/// Canonical width breakpoints for Zylvani applications.
///
/// Page gutters and shell chrome (sidebar, rail, bottom bar) apply these
/// to the window. Pane density (tables, charts, splits) applies them to
/// the body column.
///
/// Canonical layout stops:
/// - compact: `width < compactMax` (720 px) — phone top bar, bottom bar, More sheet
/// - medium: `compactMax <= width < expandedMin` (720–1279 px) — 56 px icon rail
/// - split: `width >= splitMin` (1024 px) — list/detail split becomes available
/// - expanded: `expandedMin <= width < largeMin` (1280–1439 px) — 240 px labelled sidebar
/// - large: `width >= largeMin` (1440 px) — full density, generous gutters
abstract final class ZylvaniBreakpoints {
  /// Legacy phone-only navigation cut (600 px) retained for older widgets.
  ///
  /// New layouts and [AppShell] use [compactMax] (720 px) as the single
  /// compact boundary.
  static const double navigationPhoneMax = 600;

  /// Upper bound for compact layout (exclusive). Below 720 px is compact.
  static const double compactMax = 720;

  /// Window width where list/detail splits become available (1024 px).
  static const double splitMin = 1024;

  /// Below this window width the context submenu starts collapsed.
  /// A user toggle wins.
  static const double submenuOpenMin = 1100;

  /// Lower bound for expanded layout (inclusive). Labelled sidebar starts here.
  static const double expandedMin = 1280;

  /// Lower bound for large desktop layout (inclusive).
  static const double largeMin = 1440;

  /// Whether [width] is in the compact (phone) class (`< 720`).
  static bool isCompact(double width) => width < compactMax;

  /// Whether [width] is in the medium (tablet / small laptop) class (`720..1279`).
  static bool isMedium(double width) =>
      width >= compactMax && width < expandedMin;

  /// Whether [width] supports side-by-side master/detail splits (`>= 1024`).
  static bool isSplit(double width) => width >= splitMin;

  /// Whether [width] is in the expanded or large desktop class (`>= 1280`).
  static bool isExpanded(double width) => width >= expandedMin;

  /// Whether [width] is in the large desktop class (`>= 1440`).
  static bool isLarge(double width) => width >= largeMin;
}
