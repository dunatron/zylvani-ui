# Changelog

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
