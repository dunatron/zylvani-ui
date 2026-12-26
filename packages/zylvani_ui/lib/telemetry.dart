/// Telemetry & Observability primitives for Zylvani UI.
///
/// Kept in a dedicated barrel (`package:zylvani_ui/telemetry.dart`) so apps
/// that only need core design-system widgets do not pay bundle or API overhead
/// for time-series engines, histograms, distributed traces, heatmaps, query
/// bars, code workbenches, stack-trace viewers, status strips, on-call
/// schedules, and product analytics charts.
library;

export 'widgets/telemetry/app_code_editor.dart';
export 'widgets/telemetry/app_facet_rail.dart';
export 'widgets/telemetry/app_flame_graph.dart';
export 'widgets/telemetry/app_funnel_chart.dart';
export 'widgets/telemetry/app_heatmap.dart';
export 'widgets/telemetry/app_histogram.dart';
export 'widgets/telemetry/app_pattern_list.dart';
export 'widgets/telemetry/app_query_bar.dart';
export 'widgets/telemetry/app_retention_grid.dart';
export 'widgets/telemetry/app_schedule_grid.dart';
export 'widgets/telemetry/app_service_map.dart';
export 'widgets/telemetry/app_span_waterfall.dart';
export 'widgets/telemetry/app_stack_trace.dart';
export 'widgets/telemetry/app_status_strip.dart';
export 'widgets/telemetry/app_time_series_chart.dart';
export 'widgets/telemetry/app_trace_minimap.dart';
export 'widgets/telemetry/app_triage_shortcuts.dart';
export 'widgets/telemetry/lttb_downsample.dart';
export 'widgets/telemetry/time_domain_controller.dart';
export 'widgets/dataviz/app_metric_tile.dart';
export 'widgets/telemetry/app_geo_map.dart';
export 'widgets/telemetry/app_time_range_picker.dart';
export 'widgets/filters/app_collapsible_filter_bar.dart';
export 'widgets/layout/app_explorer_layout.dart';
export 'widgets/layout/app_workbench_layout.dart';
export 'widgets/telemetry/app_check_in_strip.dart';
export 'widgets/telemetry/app_flow_diagram.dart';
export 'widgets/telemetry/app_session_replay_player.dart';
