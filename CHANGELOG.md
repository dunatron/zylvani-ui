# Changelog

All notable changes to Zylvani UI are documented here.

## 0.18.0

Polish pass for chart async states, motion tokens, and a few missing primitives used by Desk, Build, Media, and Vault.

### Added
- Shared `AppChartStateView` loading, empty, and error surfaces for data-viz and telemetry charts.
- `loading`, `error`, `onRetry`, `emptyTitle`, and `emptyBody` on bar, area, donut, sparkline, segmented bar, activity timeline, time series, histogram, heatmap, duration histogram, flame graph, span waterfall, trace minimap, funnel, retention, status strip, schedule grid, and pattern list.
- `AppProgressRing` for determinate and indeterminate circular progress.
- `AppConnectionBanner` for live, reconnecting, offline, and stale links.
- `zylvaniReduceMotionOf`, which honours both `MediaQuery.disableAnimations` and accessible navigation.

### Changed
- Chart hover and keyboard readouts stay on the floating `ChartHoverOverlay`. Loading, empty, and error keep the ready chart's outer size, including legend, header, axis labels, and footer, so surrounding layout does not shift.
- Hardcoded animation durations and curves now read `ZylvaniMotion` / `ZylvaniPrimitiveMotion` tokens. Sidebar, section, scroll-row, grouped select, dialogs, drawers, sliver chrome, tooltips, Material button themes, and loaders follow the same tokens.
- `WidgetFrame` loading and error bodies reuse `AppSkeleton` and `AppErrorState`.
- Showcase demos cover chart states, progress rings, and the connection banner.

### Deferred
- Service maps, Gantt/pipeline graphs, audio waveforms, month calendars, and virtualized infinite lists stay out of this release so the chart-state and motion work can land as one coherent polish.
