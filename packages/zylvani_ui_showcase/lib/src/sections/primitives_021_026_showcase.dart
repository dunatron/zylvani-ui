import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:zylvani_ui/telemetry.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

/// Showcase demos for the primitives added in zylvani_ui 0.21.0 – 0.25.0:
/// metric tiles, time-range picker, geo map, explorer and workbench layouts,
/// media timeline, flow diagram, check-in strip, collapsible filter bar,
/// canonical app shell, router-agnostic links, async body, shortcut scope,
/// master-detail, filter bar saved views, code viewer, and session replay.
class Primitives021To026Showcase extends StatefulWidget {
  const Primitives021To026Showcase({super.key});

  @override
  State<Primitives021To026Showcase> createState() =>
      _Primitives021To026ShowcaseState();
}

class _Primitives021To026ShowcaseState
    extends State<Primitives021To026Showcase> {
  static final DateTime _domainEnd = DateTime.utc(2026, 12, 28, 12);
  late final ZylvaniTimeDomainController _timeDomain =
      ZylvaniTimeDomainController(
        domain: DateTimeRange(
          start: _domainEnd.subtract(const Duration(days: 7)),
          end: _domainEnd,
        ),
        initialVisibleDomain: DateTimeRange(
          start: _domainEnd.subtract(const Duration(hours: 24)),
          end: _domainEnd,
        ),
      );
  AppTimeZoneOption _timeZone = AppTimeZoneOption.utc;
  String? _selectedCountry;
  Duration _mediaPosition = const Duration(seconds: 42);
  String _shellItem = 'overview';
  String _asyncState = 'ready';
  String _shortcutStatus = 'Press ? to open the shortcut cheatsheet.';
  String? _selectedMaster = 'build-compiler';
  String _filterQuery = '';
  String _savedView = 'all';
  List<AppFilterChipItem> _filters = const [
    AppFilterChipItem(
      id: 'status',
      label: 'Status',
      operator: AppFilterOperator.equals,
      value: 'Degraded',
    ),
  ];

  @override
  void dispose() {
    _timeDomain.dispose();
    super.dispose();
  }

  Widget _card(BuildContext context, String title, String body, Widget child) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.card),
        border: Border.all(
          color: isDark ? Colors.transparent : colors.borderSubtle,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: type.title.copyWith(color: colors.text)),
          const SizedBox(height: 6),
          Text(body, style: type.body.copyWith(color: colors.textMuted)),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _frame(BuildContext context, double height, Widget child) {
    final colors = ZylvaniTheme.of(context).colors;
    return Container(
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.md),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: child,
    );
  }

  Widget _paneLabel(BuildContext context, String text) {
    final theme = ZylvaniTheme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: theme.typography.label.copyWith(color: theme.colors.textMuted),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Primitives added in 0.21 – 0.25',
          style: type.heading.copyWith(color: colors.text),
        ),
        const SizedBox(height: 8),
        Text(
          'Metric tiles, time ranges, maps, adaptive layouts, the canonical app shell, links, async states, shortcuts, master-detail, saved views, code viewer, and session replay.',
          style: type.body.copyWith(color: colors.textMuted),
        ),
        const SizedBox(height: 16),
        _card(
          context,
          'AppMetricTile (0.21)',
          'KPI tiles with semantic delta pills, inline sparklines, freshness badges, and skeleton loading.',
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 880
                  ? 3
                  : (constraints.maxWidth >= 560 ? 2 : 1);
              const spacing = 14.0;
              final itemWidth =
                  (constraints.maxWidth - spacing * (cols - 1)) / cols;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  SizedBox(
                    width: itemWidth,
                    child: const AppMetricTile(
                      label: 'Requests',
                      value: '1.28',
                      unit: 'M',
                      delta: '+6.1%',
                      trend: AppMetricTrend.up,
                      freshness: 'Live',
                      sparklineValues: [8, 9, 8.5, 10, 11, 10.5, 12, 12.8],
                      semanticsIdentifier: 'showcase-metric-requests',
                    ),
                  ),
                  SizedBox(
                    width: itemWidth,
                    child: const AppMetricTile(
                      label: 'p95 latency',
                      value: '184',
                      unit: 'ms',
                      delta: '-12 ms',
                      trend: AppMetricTrend.down,
                      polarity: AppMetricPolarity.lowerIsBetter,
                      subtitle: 'vs previous 24h',
                      sparklineValues: [220, 214, 205, 210, 198, 190, 184],
                    ),
                  ),
                  SizedBox(
                    width: itemWidth,
                    child: const AppMetricTile(
                      label: 'Error rate',
                      value: '0.18',
                      unit: '%',
                      delta: '+0.04%',
                      trend: AppMetricTrend.up,
                      polarity: AppMetricPolarity.lowerIsBetter,
                      freshness: '2m ago',
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 24),
        _card(
          context,
          'AppTimeRangePicker (0.21, 0.24)',
          'Preset ranges, custom range, timezone selector, and an integrated histogram brush bound to ZylvaniTimeDomainController.',
          AppTimeRangePicker(
            controller: _timeDomain,
            showTimeZone: true,
            timeZone: _timeZone,
            onTimeZoneChanged: (tz) => setState(() => _timeZone = tz),
            showBrush: true,
            brushBucketValues: const [
              4,
              6,
              5,
              8,
              12,
              9,
              7,
              11,
              14,
              10,
              6,
              5,
              9,
              13,
              15,
              12,
              8,
              7,
            ],
            nowBuilder: () => _domainEnd,
            semanticsIdentifier: 'showcase-time-range',
          ),
        ),
        const SizedBox(height: 24),
        _card(
          context,
          'AppGeoMap (0.21)',
          'Choropleth map using the bundled Natural Earth 110m geometry, with hover tooltips and a colour-scale legend.',
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppGeoMap(
                title: 'Sessions by country',
                unitLabel: 'sessions',
                values: const {
                  'US': 12400,
                  'NZ': 3100,
                  'AU': 4200,
                  'DE': 2800,
                  'GB': 3600,
                  'JP': 1900,
                  'BR': 1500,
                  'IN': 5200,
                },
                onSelectCountry: (iso) =>
                    setState(() => _selectedCountry = iso),
                semanticsIdentifier: 'showcase-geo-map',
              ),
              if (_selectedCountry != null) ...[
                const SizedBox(height: 8),
                Text(
                  'Selected country: $_selectedCountry',
                  style: type.caption.copyWith(color: colors.textMuted),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 24),
        _card(
          context,
          'AppMediaTimeline (0.22)',
          'Scrubbable media timeline with buffered ranges, typed markers, hover timestamp preview, and keyboard seeking.',
          AppMediaTimeline(
            duration: const Duration(minutes: 3, seconds: 20),
            position: _mediaPosition,
            buffered: const Duration(minutes: 2),
            markers: const [
              AppMediaTimelineMarker(
                timestamp: Duration(seconds: 25),
                kind: AppMediaTimelineMarkerKind.chapter,
                label: 'Intro',
              ),
              AppMediaTimelineMarker(
                timestamp: Duration(seconds: 95),
                kind: AppMediaTimelineMarkerKind.warning,
                label: 'Dropped frames',
              ),
              AppMediaTimelineMarker(
                timestamp: Duration(seconds: 150),
                kind: AppMediaTimelineMarkerKind.error,
                label: 'Decode error',
              ),
            ],
            onSeek: (p) => setState(() => _mediaPosition = p),
            semanticsIdentifier: 'showcase-media-timeline',
          ),
        ),
        const SizedBox(height: 24),
        _card(
          context,
          'AppCheckInStrip & AppFlowDiagram (0.22)',
          'Heartbeat strip for scheduled jobs and a multi-step flow diagram.',
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppCheckInStrip(
                leadingLabel: '7 days ago',
                trailingLabel: 'Now',
                summaryLabel: 'Nightly export · 96% on time',
                cells: [
                  for (var i = 0; i < 28; i++)
                    AppCheckInCell(
                      status: i == 9
                          ? AppCheckInStatus.missed
                          : (i == 17
                                ? AppCheckInStatus.late
                                : (i == 27
                                      ? AppCheckInStatus.inProgress
                                      : AppCheckInStatus.ok)),
                      label: 'Run ${i + 1}',
                    ),
                ],
                semanticsIdentifier: 'showcase-check-in-strip',
              ),
              const SizedBox(height: 16),
              const AppFlowDiagram(
                height: 240,
                stepLabels: ['Visit', 'Sign up', 'Activate'],
                nodes: [
                  AppFlowNode(id: 'visit', label: 'Visited', step: 0),
                  AppFlowNode(id: 'signup', label: 'Signed up', step: 1),
                  AppFlowNode(id: 'bounce', label: 'Left', step: 1),
                  AppFlowNode(id: 'active', label: 'Activated', step: 2),
                ],
                links: [
                  AppFlowLink(
                    sourceId: 'visit',
                    targetId: 'signup',
                    value: 620,
                  ),
                  AppFlowLink(
                    sourceId: 'visit',
                    targetId: 'bounce',
                    value: 380,
                  ),
                  AppFlowLink(
                    sourceId: 'signup',
                    targetId: 'active',
                    value: 410,
                  ),
                ],
                semanticsIdentifier: 'showcase-flow-diagram',
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        _card(
          context,
          'AppExplorerLayout & AppWorkbenchLayout (0.22)',
          'Responsive explorer with facet rail and detail panel, plus a resizable editor/results workbench.',
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _frame(
                context,
                320,
                AppExplorerLayout(
                  facetRailTitle: 'Facets',
                  facetRail: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final facet in ['Service', 'Region', 'Severity'])
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Text(facet),
                        ),
                    ],
                  ),
                  filterBar: AppCollapsibleFilterBar(
                    activeFilterCount: 1,
                    child: const Text('status:degraded'),
                  ),
                  slivers: [
                    SliverList.builder(
                      itemCount: 12,
                      itemBuilder: (context, i) => Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child: Text('Result ${i + 1}'),
                      ),
                    ),
                  ],
                  semanticsIdentifier: 'showcase-explorer-layout',
                ),
              ),
              const SizedBox(height: 16),
              _frame(
                context,
                280,
                AppWorkbenchLayout(
                  editor: _paneLabel(context, 'Editor / query'),
                  results: _paneLabel(context, 'Results'),
                  sidePanel: _paneLabel(context, 'Inspector'),
                  semanticsIdentifier: 'showcase-workbench-layout',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        _card(
          context,
          'AppShell & AppLink (0.23)',
          'Canonical SaaS shell: labelled sidebar on desktop, icon rail on medium widths, and bottom navigation on phones. Links render real anchors on web.',
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _frame(
                context,
                340,
                AppShell(
                  brandLabel: 'Zylvani',
                  primaryItems: [
                    for (final item in const [
                      ('overview', 'Overview', Icons.dashboard_outlined),
                      ('projects', 'Projects', Icons.folder_outlined),
                      ('settings', 'Settings', Icons.settings_outlined),
                    ])
                      AppShellNavItem(
                        id: item.$1,
                        label: item.$2,
                        icon: item.$3,
                        selected: _shellItem == item.$1,
                      ),
                  ],
                  onSelectItem: (item) => setState(() => _shellItem = item.id),
                  phoneTitle: 'Overview',
                  child: _paneLabel(context, 'Selected: $_shellItem'),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 16,
                runSpacing: 8,
                children: [
                  AppLink(
                    href: 'https://zylvani.com',
                    target: AppLinkTarget.blank,
                    child: Text(
                      'zylvani.com',
                      style: type.label.copyWith(color: colors.accent),
                    ),
                  ),
                  AppLink(
                    href: '/design-system/widgets',
                    onFollow: () => showAppToast(
                      context: context,
                      title: 'Followed in-app link',
                    ),
                    child: Text(
                      'Widgets section',
                      style: type.label.copyWith(color: colors.accent),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        _card(
          context,
          'AppAsyncBody & AppShortcutScope (0.23)',
          'Zero-jank async container with delayed skeletons, empty, and retryable error states; keyboard shortcut scope with cheatsheet.',
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final state in ['ready', 'loading', 'empty', 'error'])
                    AppButton(
                      label: state,
                      size: AppButtonSize.sm,
                      variant: _asyncState == state
                          ? AppButtonVariant.primary
                          : AppButtonVariant.secondary,
                      onPressed: () => setState(() => _asyncState = state),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              AppAsyncBody<List<String>>(
                data: _asyncState == 'ready'
                    ? const ['desk-api', 'build-compiler', 'vault-kms']
                    : (_asyncState == 'empty' ? const [] : null),
                isLoading: _asyncState == 'loading',
                error: _asyncState == 'error' ? 'Gateway timeout' : null,
                onRetry: () => setState(() => _asyncState = 'ready'),
                skeletonBuilder: (context) => const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppSkeleton.line(width: 220, height: 12),
                    SizedBox(height: 8),
                    AppSkeleton.line(width: 180, height: 12),
                  ],
                ),
                builder: (context, data) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [for (final d in data) Text(d)],
                ),
              ),
              const SizedBox(height: 16),
              AppShortcutScope(
                bindings: [
                  AppShortcutBinding(
                    id: 'new',
                    label: 'New project',
                    keys: const ['N'],
                    activator: const SingleActivator(
                      LogicalKeyboardKey.keyN,
                      meta: true,
                    ),
                    onInvoke: () =>
                        setState(() => _shortcutStatus = 'New project'),
                  ),
                ],
                child: Builder(
                  builder: (context) => Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const AppKbd('?'),
                      Text(
                        _shortcutStatus,
                        style: type.caption.copyWith(color: colors.textMuted),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        _card(
          context,
          'AppMasterDetail & AppFilterBar saved views (0.24)',
          'Adaptive list-and-detail layout with a resizable divider, and filter chips with typed operators plus saved views.',
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppFilterBar(
                searchQuery: _filterQuery,
                onSearchChanged: (q) => setState(() => _filterQuery = q),
                activeFilters: _filters,
                onRemoveFilter: (f) => setState(
                  () => _filters = _filters.where((x) => x.id != f.id).toList(),
                ),
                onClearAll: () => setState(() => _filters = const []),
                savedViews: const [
                  AppSavedView(id: 'all', label: 'All services', count: 24),
                  AppSavedView(id: 'degraded', label: 'Degraded', count: 3),
                ],
                activeSavedViewId: _savedView,
                onSavedViewSelected: (v) => setState(() => _savedView = v.id),
                semanticsIdentifier: 'showcase-filter-saved-views',
              ),
              const SizedBox(height: 12),
              _frame(
                context,
                300,
                AppMasterDetail(
                  resizable: true,
                  hasDetail: _selectedMaster != null,
                  onCloseDetail: () => setState(() => _selectedMaster = null),
                  detailTitle: _selectedMaster,
                  master: Material(
                    type: MaterialType.transparency,
                    child: ListView(
                      children: [
                        for (final name in const [
                          'build-compiler',
                          'desk-api',
                          'vault-kms',
                        ])
                          ListTile(
                            dense: true,
                            selected: _selectedMaster == name,
                            selectedTileColor: Colors.transparent,
                            title: Text(name),
                            onTap: () => setState(() => _selectedMaster = name),
                          ),
                      ],
                    ),
                  ),
                  detail: _selectedMaster == null
                      ? null
                      : _paneLabel(context, 'Details for $_selectedMaster'),
                  semanticsIdentifier: 'showcase-master-detail',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        _card(
          context,
          'AppCodeViewer (0.24)',
          'Selectable monospace viewer with line numbers, wrap toggle, copy, JSON pretty-printing, and search within.',
          const AppCodeViewer(
            filename: 'release.json',
            language: AppCodeLanguage.json,
            prettyPrintJson: true,
            maxHeight: 260,
            code:
                '{"service":"build-compiler","status":"healthy","replicas":3,"regions":["ap-southeast-2","us-west-2"]}',
            semanticsIdentifier: 'showcase-code-viewer',
          ),
        ),
        const SizedBox(height: 24),
        _card(
          context,
          'AppSessionReplayPlayer (0.25)',
          'Session replay with timeline scrubber, inactivity ranges, event markers, transport controls, and a synchronised event rail.',
          AppSessionReplayPlayer(
            duration: const Duration(minutes: 2, seconds: 10),
            title: 'Session 8f2c',
            subtitle: 'Checkout flow',
            events: const [
              AppReplayEvent(
                id: 'e1',
                offset: Duration(seconds: 4),
                kind: AppReplayEventKind.navigation,
                title: 'Opened /projects',
              ),
              AppReplayEvent(
                id: 'e2',
                offset: Duration(seconds: 18),
                kind: AppReplayEventKind.click,
                title: 'Clicked Deploy',
              ),
              AppReplayEvent(
                id: 'e3',
                offset: Duration(seconds: 46),
                kind: AppReplayEventKind.network,
                title: 'POST /v1/deployments',
                statusCode: 502,
              ),
              AppReplayEvent(
                id: 'e4',
                offset: Duration(seconds: 48),
                kind: AppReplayEventKind.error,
                title: 'Unhandled promise rejection',
              ),
            ],
            inactivityRanges: const [
              AppReplayInactivityRange(
                start: Duration(seconds: 60),
                end: Duration(seconds: 95),
              ),
            ],
            frameBuilder: (context, position) =>
                _paneLabel(context, 'Frame at ${position.inSeconds}s'),
            semanticsIdentifier: 'showcase-session-replay',
          ),
        ),
      ],
    );
  }
}
