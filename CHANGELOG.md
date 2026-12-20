# Changelog

All notable changes to Zylvani UI are documented here.

## 0.19.0

Service maps, schedule graphs, audio waveforms, month calendars, and virtualized infinite lists.

### Added
- `AppServiceMap` for service nodes and directed calls, with hover and keyboard readouts.
- `AppGanttChart` and `AppPipelineGraph` for scheduled tasks and pipeline stages.
- `AppAudioWaveform` for amplitude samples, playhead seek, and hover readouts.
- `AppMonthCalendar` with a fixed six-week grid, day selection, and month navigation.
- `AppInfiniteList`, a builder-based virtualized list with loading-more, end, empty, and error states.
- Loading, empty, and error surfaces on these widgets keep the ready outer size.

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
- Service maps, Gantt/pipeline graphs, audio waveforms, month calendars, and virtualized infinite lists ship in 0.19.0.
