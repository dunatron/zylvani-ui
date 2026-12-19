/// Width breakpoints.
///
/// Page gutters and shell chrome (sidebar, rail, bottom bar) apply these
/// to the window. Pane density (tables, charts, splits) applies them to
/// the body column.
///
/// The only layout stops:
/// - compact: width < [compactMax] — bottom bar
/// - medium: [compactMax] <= width < [expandedMin] — 56px icon rail
/// - expanded: [expandedMin] <= width < [largeMin] — 240px labelled sidebar
/// - large: width >= [largeMin] — 240px labelled sidebar ([largeMin] is padding)
///
/// [splitMin] is not a size class. It is the window width where a list/detail
/// pair becomes a remembered [HorizontalSplit] (Issue events, Logs row).
abstract final class ZylvaniBreakpoints {
  /// Sentry-style shell phone navigation cut (UX 8 Nov 2026).
  static const double navigationPhoneMax = 600;

  /// Upper bound for compact layout (exclusive).
  static const double compactMax = 720;

  /// Window width where list/detail becomes a remembered split.
  static const double splitMin = 1024;

  /// Below this window width the context submenu starts collapsed (rail +
  /// 220 submenu left ~690 px of content at 1024). A user toggle wins.
  static const double submenuOpenMin = 1100;

  /// Lower bound for expanded layout (inclusive). Labelled sidebar starts here.
  static const double expandedMin = 1280;

  /// Lower bound for large layout (inclusive). Padding only.
  static const double largeMin = 1440;
}
