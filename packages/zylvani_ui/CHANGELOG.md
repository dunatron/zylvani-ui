# Changelog

## 0.22.2

- **`AuthSplitLayout` brand and content slots:** Added optional `brandLogo`, `brandMark`, `headline`, `features` (`AuthSplitFeature` rows), `featureContent`, `sample` / `illustration`, and `footer` (String or Widget) slots. The built-in headline, supporting copy, feature rows, sample issue row, and footer are no longer rendered by default; omitted copy is left out. The default Zylvani logo and mark are used only when no custom brand is passed and `showLogo` is true. The wide brand panel content now scales down with `FittedBox(fit: BoxFit.scaleDown)` so short panels do not overflow. `tagline` still works as a headline override.
- **`AppSwitch` label wrapping:** Long labels wrap onto more lines when the available width is bounded, and keep their compact intrinsic width when unconstrained.
- **Snackbar theme:** `ZylvaniMaterialTheme` (via `ZylvaniThemeData.toMaterialTheme`) now sets a `snackBarTheme` that matches `showZylvaniToast`: floating, inverse background and text, accent action colour, small token radius, and subtle elevation.

## 0.22.1

- **Configurable shell brand and assistant slots:** Added optional `brandMark` and `brandLabel` parameters to `ShellRail` and `ShellPhoneTopBar`, and optional `askLabel` and `askIcon` parameters to `ShellTopBar` and `ShellPhoneTopBar`, preserving existing Zylvani defaults when omitted.

## 0.22.0

- **Explorer & workbench layouts:** Added `AppExplorerLayout` (responsive 3-region sliver explorer with collapsible facet rail, single scroll surface on narrow viewports, docked detail panel on desktop >=1280px, and scrim-backed bottom sheet on phone <720px) and `AppWorkbenchLayout` (resizable `AppSplitPane` editor/results split with toolbar, optional side inspector panel, and single-pane tab switcher on compact viewports), exported from both `zylvani_ui.dart` and `telemetry.dart`.
- **Media timeline:** Added `AppMediaTimeline`, `AppMediaTimelineMarker`, `AppMediaTimelineMarkerKind`, and `AppMediaTimelineRange` to `zylvani_ui.dart` with typed marker pins, hover timestamp preview, buffered/highlight ranges, and pointer/keyboard scrubbing.
- **Flow diagram & check-in strip:** Added `AppFlowDiagram` (`AppFlowNode`, `AppFlowLink`) multi-step Sankey/node-link diagram and `AppCheckInStrip` (`AppCheckInCell`, `AppCheckInStatus`) discrete heartbeat/check-in status strip to `package:zylvani_ui/telemetry.dart`.
- **Mobile filter chrome & overlay back scope:** Added `AppCollapsibleFilterBar` (desktop-expanded, mobile-collapsible pill with active count badge, exported from `zylvani_ui.dart` and `telemetry.dart`) and `AppOverlayBackScope` (`AppOverlayBackController`, `AppOverlayBackEntry`, `AppOverlayBackRegistration`) for LIFO Back/Escape dismissal of nested overlays.

## 0.21.0

- **Multi-brand theme override:** Added `ZylvaniAccentOverride` and optional `accentOverride` support on `ZylvaniThemeConfig` and `ZylvaniThemeData` (`monoDark`, `monoLight`, `preset`, and `copyWith`) so external applications can supply custom dark/light brand accents while preserving Monochrome Obsidian and Precision Light surfaces.
- **Geo choropleth map:** Added `AppGeoMap`, `AppGeoGeometry`, and `AppGeoCountry` to `package:zylvani_ui/telemetry.dart` with bundled simplified Natural Earth 110m world geometry (`assets/geo/world-110m.json`), interactive hover/tap tooltips, continuous color-scale legend, and standardized loading/empty/error states.
- **Time-range picker & brush:** Added `AppTimeRangePicker`, `AppTimeRangeBrush`, and `AppTimeRangePreset` to `package:zylvani_ui/telemetry.dart`, bound to `ZylvaniTimeDomainController` or standalone callbacks, with configurable presets, custom range trigger, and drag-to-select brush bar.
- **KPI metric tile:** Added `AppMetricTile`, `AppMetricTrend`, and `AppMetricPolarity` to `lib/widgets/dataviz/` (exported from both `zylvani_ui.dart` and `telemetry.dart`) with formatted value/unit, semantic delta pills, inline `AppSparkline`, freshness badge, skeleton loading state, and tap callback.

## 0.20.0

- Added `AppExternalLink` for outbound links with hover, focus, and external affordances.
- Added `AppIdChip` for identifiers with one-click copy.
- Prepared the package for publishing on pub.dev (license, README, changelog, and repository metadata).

## 0.19.0

- Added `AppServiceMap`, `AppGanttChart`, `AppPipelineGraph`, `AppAudioWaveform`, `AppMonthCalendar`, and `AppInfiniteList`.

## 0.18.0

- Added shared chart loading, empty, and error states, `AppProgressRing`, and `AppConnectionBanner`.
- Moved hardcoded animation durations and curves onto motion tokens.
