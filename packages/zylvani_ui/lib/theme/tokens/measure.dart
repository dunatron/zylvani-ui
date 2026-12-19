/// Remaining max-width measures. Pages themselves are never capped.
///
/// Use these only for fields, prose, dialogs, overlays, the auth card,
/// compact board chrome, range controls, and the few map panes listed
/// below. Everything else stretches with the body column.
abstract final class ZylvaniMeasure {
  /// Smallest readable RED chart pane before wrapping.
  static const double redChartMin = 320;

  /// Readable map chrome; these are widget measures, not page caps.
  static const double serviceMapHoverCard = 240;
  static const double serviceMapFind = 260;
  static const double serviceMapNodeIcon = 30;
  static const double serviceMapLegendLine = 32;
  static const double serviceMapLegendStroke = 3;
  static const serviceMapEdgeLabel = 196.0;

  /// Heatmap count-legend ramp.
  static const double heatmapLegend = 160;

  /// Heatmap element ranking beside the stage, and the full-screen
  /// right overlay (HEATMAP_SPEC.md › Element ranking).
  static const double heatmapRanking = 360;

  /// Heatmap page menu button and URL field in the command bar.
  static const double heatmapPageMenu = 280;
  static const double heatmapUrlField = 360;

  /// Phone height of the Screens heatmap workspace sliver.
  static const double heatmapScreensWorkspacePhone = 640;

  /// Phone map sheet: about 70% of the body, so the first ranking rows stay
  /// visible above the scrim.
  static const double heatmapSheetFraction = 0.7;

  /// Phone full-screen ranking and More sheets.
  static const double heatmapFsSheetFraction = 0.6;

  /// Full-screen pinch zoom limit on the stage.
  static const double heatmapMaxZoom = 4;

  /// Board edit: the Add widget side panel, and the phone sheet's share of
  /// the body (BOARD_EDIT_SPEC.md › Catalogue chrome).
  static const double boardCatalogue = 360;
  static const double boardSheetFraction = 0.7;

  /// Header action packing widths while editing a board.
  static const double boardActionAdd = 148;
  static const double boardActionCancel = 92;
  static const double boardActionDone = 84;
  static const double boardActionEdit = 96;

  /// Header action packing widths on the report page and report builder.
  static const double reportActionSave = 96;
  static const double reportActionShare = 112;

  /// Countries map (GEO_SPEC.md): card map, phone map, drill-down map
  /// floor, and the drill-down ranked table beside the map.
  static const double geoMapCard = 280;
  static const double geoMapPhone = 200;
  static const double geoMapPage = 360;
  static const double geoTable = 360;
  static const double geoSheetFraction = 0.6;

  /// Phone country sheet never shrinks below this share of the body.
  static const double geoSheetMinFraction = 0.4;

  /// Country / continent filter chip label: never clipped under the ✕.
  static const double geoChipLabelMin = 72;
  static const double geoChipLabelMax = 200;

  /// Top pages: project and pageviews columns.
  static const double geoPagesProject = 120;
  static const double geoPagesCount = 80;

  /// Scoped metric chart height, shared on phone and desktop.
  static const double metricChart = 220;

  /// Conservative stacked waterfall row estimate until its lazy row is laid out.
  static const double traceStackedSpanRow = 64;
  static const double traceSpanSheetFraction = 0.6;

  /// Fixed Logs Tail control: icon, full label, and comfortable button padding.
  static const double signalTail = 112;

  /// Compact label slot in trace span metadata.
  /// Readable scoped service nodes include project/environment on a second line.
  static const double serviceMapScopedNode = 320;

  /// Trace detail service-map canvas (mock 06 tab).
  static const double traceServiceMapHeight = 440;
  static const double serviceMapPanMargin = 200;
  static const double traceMetadataLabel = 88;
  static const double keyboardFocusRing = 2;

  /// Global nav rail width (labels use [ZylvaniTextStyles.railLabel]).
  static const double rail = 80;

  /// Shell top bar height (v2 chrome).
  static const double topBar = 48;

  /// Context submenu width beside the rail.
  static const double submenu = 220;

  /// Trailing count column on submenu rows (tab badges).
  static const double submenuCountWidth = 40;

  /// Phone bottom navigation bar height.
  static const double bottomBar = 64;

  /// Top-bar jump / command-palette trigger field width.
  static const double jumpField = 240;

  /// Vertical pitch of one rail item (icon + label).
  static const double railItem = 64;

  /// On-call incident badge dot diameter on the rail.
  static const double railDot = 6;

  /// Minimum touch target below 600.
  static const double hitTarget = 44;

  /// Drawer and sheet rows below 600.
  static const double sheetRow = 48;

  /// Explicitly short control (number or select). Fields fill by default;
  /// the caller passes this in — [AppTextField] does not apply it itself.
  static const double field = 480;

  /// Org Feed: two-line desktop row and a readable project chip column.
  static const double feedRow = 56;
  static const double feedProject = 160;

  /// Readable paragraph column (68ch at an 8px body ch).
  static const double proseCh = 68;
  static const double prose = 544;

  /// Empty/error body reading width — wrap within ~560, not full desktop.
  static const double readingWidth = 560;

  /// Small dialog / confirm.
  static const double dialogSm = 400;

  /// Standard dialog / sheet.
  static const double dialogMd = 560;

  /// Large dialog.
  static const double dialogLg = 720;

  /// Desktop side overlay (Logs, Fleet, EVENT, Map, Perf) from 720 up.
  static const double overlay = 560;

  /// Explorer facets column (Logs / Traces).
  static const double facetsWidth = 240;

  /// Gap between the facet track and the results table (Logs / Traces).
  static const double explorerFacetTableGap = ZylvaniSpace.md;

  /// Query workbench left rail (Tables, History, Saved).
  static const double queryWorkbenchRailWidth = 260;

  /// Trailing mono count column inside [facetsWidth] (avoid table edge clip).
  static const double facetCountWidth = 44;

  /// Logs explorer level histogram plot track (X-18).
  static const double logsExplorerHistogramHeight = 120;

  /// Minimum bar width in the logs explorer histogram.
  static const double logsExplorerHistogramMinBarWidth = 2;

  /// Left count axis for compact explorer charts.
  static const double histogramCountAxisWidth = 40;

  /// Explorer detail panel beside the result table.
  static const double detailPanelWidth = 360;

  /// Result table floor when the detail panel is open at 1440.
  static const double explorerTableMin = 600;

  /// Phone explorer list panel minimum (about three 36 px rows + header).
  static const double explorerPhoneTableMin = 144;

  /// Auth form card.
  static const double authCard = 440;

  /// Auth pages that need a little more than the card (sign-in list).
  static const double authWide = 520;

  /// Compact board chrome (pickers, command palettes) — not a page cap.
  static const double boardCompact = 600;

  /// Trailing range control on a page header.
  static const double range = 196;

  /// Phone range control.
  static const double rangeCompact = 176;

  /// AI conversation sidebar.
  static const double aiSidebar = 300;

  /// Collapsed AI conversation sidebar.
  static const double aiSidebarCollapsed = 72;

  /// Replay URL / inspector chip.
  static const double replayPane = 420;

  /// Bounded native replay inspector surfaces; web uses the page slivers.
  static const double replayInspectorNarrowHeight = 260;
  static const double replayInspectorPhoneHeight = 320;

  /// Replay playback speed selector.
  static const double replaySpeed = 88;

  /// Full whiteboard title before truncation (not a page cap).
  static const double boardTitle = 480;

  /// Service-map skeleton / meta block.
  static const double mapMeta = 160;

  /// Auto-fill card grids (projects).
  static const double cardMin = 280;

  /// Chart-pair stacks below this pane width.
  static const double breakdownStack = 480;

  /// Issue detail rail sits beside the body from this pane width.
  static const double issueRailMin = 360;

  /// Issue-detail rail trend sparkline height.
  static const double railSpark = 28;

  /// Issue detail Events chart bar track (axis band adds the rest to ~90 px).
  static const double issueEventsChartBar = 56;

  /// Label column on issue detail inline field rows.
  static const double detailFieldLabel = 112;

  /// KPI tile floor for a measured wrap (Overview, Performance).
  /// Four columns when the pane fits `4 × kpiMinTile + 3 × s4`.
  static const double kpiMinTile = 120;

  /// Viz sparkline pane (Series table, compact tiles).
  static const double vizSparkWidth = 60;
  static const double vizSparkHeight = 20;

  /// Gap between adjacent uptime day bars (mock 08).
  static const double vizUptimeGap = 2;

  /// Header title slot floor. Below this the lowest-priority action
  /// overflows so the title keeps a usable clause.
  static const double titleMin = 200;

  /// Issue-detail title-text floor at 1024. `packPageActions` must
  /// move Create GitHub issue into More before the title TEXT drops
  /// below this. Pills are reserved beside this floor, not inside it.
  static const double titleIssue = 320;

  /// Trace waterfall name column.
  static const double spanName = 240;

  /// Issue event list default width (snapped; clamped to [issueListMin]
  /// and [issueListMax]). Below [ZylvaniBreakpoints.expandedMin] the
  /// Events split uses [titleIssue] (320) as the default start instead.
  static const double issueList = 368;
  static const double issueListMin = 240;

  /// Events list floor from [ZylvaniBreakpoints.expandedMin] (1280) and
  /// [ZylvaniBreakpoints.largeMin] (1440): event titles keep ~30+
  /// characters. The extra width comes from the event pane, not the rail.
  static const double issueListMinExpanded = 320;
  static const double issueListMinLarge = 360;
  static const double issueListMax = 400;

  /// Event-pane floor beside the issue Events list. If the window cannot
  /// fit [issueListMin] plus this, the list collapses to a header pager.
  static const double eventPaneMin = 480;

  /// Search field floor. The top-bar field collapses only below this.
  static const double searchField = 168;

  /// Logs message search. Fits "Search messages" with a leading icon.
  static const double searchMessages = searchField + ZylvaniSpace.xl;

  /// Fallback Issue header-pill reservation when the caller does not
  /// pass a measured [PageHeader.inlineMetaWidth]. Folded Open ▾ is
  /// wider than this — Issue detail measures the pills.
  static const double issueMeta = 152;

  /// Issue / event pager (previous + n of N + next).
  static const double issuePager = 112;

  /// Logs list pane floor that keeps the Tail action labelled.
  static const double logsTail = 320;

  /// Logs list pane floor that keeps Message at [ZylvaniTableColumns.message]
  /// with labelled Severity and Time. Wider than [issueListMin] — Logs must
  /// not reuse the issue-list 240.
  static const double logsListMin =
      ZylvaniTableColumns.time +
      ZylvaniTableColumns.severity +
      ZylvaniTableColumns.message +
      ZylvaniTableColumns.horizontalPadding * 2 +
      ZylvaniTableColumns.gutter * 2;

  /// Sub-pixel slack for measured-width comparisons (layout rounding).
  static const double fitEpsilon = 0.5;
}

/// Named gap scale. 4 / 8 / 12 / 16 / 24 / 32 / 48 only.
///
/// Do not add 20 / 28 / 36. A 20 is [lg] (24) or [md] (16) if it is an
/// inner gap. A stacked 16+12 is one [md]; a stacked 24+12 is one [lg].
/// Delete the extra padding — do not name the sum.
abstract final class ZylvaniSpace {
  static const double none = 0;
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;

  /// Horizontal page gutter at every breakpoint. Equals [md].
  /// Use [BuildContext.zylvaniPageGutter] / [BuildContext.zylvaniPagePaddingH]
  /// in widgets so pages cannot drift from this token.
  static const double pageGutter = md;
}

/// Shared table column measures. Feature tables must not invent 120s.
abstract final class ZylvaniTableColumns {
  /// Relative time (`59 minutes ago`) stays one line.
  static const double time = 120;

  /// Record-list column spec (prod e430c707 FIX): the title column flexes
  /// and never drops below [titleMin]; Project, Environment and a
  /// right-aligned short `ListTime` (`14m ago`) take fixed widths.
  static const double titleMin = 240;
  static const double project = 140;
  static const double environment = 112;
  static const double listTime = 96;

  /// Status pages Subscribers (`2 (1 pending)`).
  static const double subscribers = 120;
  static const double severity = 120;

  /// Status pages list Overall pill (`Degraded performance`, …).
  static const double statusOverall = 168;
  static const double service = 120;
  static const double trace = 120;

  /// Message floor. Never shrink the Logs Message cell below this.
  static const double message = 160;

  /// Traces explorer: duration bar and value together (X-02).
  static const double tracesDuration = 160;

  /// Severity when the pane cannot keep a labelled pill and the Message floor.
  static const double severityDot = ZylvaniSpace.xl;

  /// Fleet fixed columns. Each includes the [gutter]; Name flexes after them.
  /// `Supervisor` / `Collector` stay one word on one line.
  static const double kind = 96;

  /// Host keeps a readable prefix (`grok-box-01…`) before it ellipsizes.
  static const double host = 140;

  /// Host gives way to Name down to this, so Host truncates before Name.
  static const double hostMin = 72;

  /// Fleet Name floor. Name is the last column to truncate.
  static const double fleetName = 160;

  /// Below this window width the Fleet Name cell drops its inline short id
  /// (still in the row menu and the detail pane).
  static const double fleetInlineIdMin = 1100;

  /// `Last seen` header and `59m ago` stay one line.
  static const double lastSeen = 88;
  static const double version = 88;

  /// `Unreachable` / `Over quota` health pill.
  static const double health = 120;
  static const double configHash = 120;
  static const double platform = 104;
  static const double gutter = 16;
  static const double horizontalPadding = 12;
}

/// Settings and form pages: 240 label column from 720, stacked on compact.
abstract final class ZylvaniFormMetrics {
  static const double labelColumn = 240;

  /// Readable form column on settings and editor pages (mocks ≤ 720).
  static const double formColumnMax = ZylvaniMeasure.dialogLg;

  /// Title and help column in [FormSettingsSection] beside the fields.
  static const double settingsLeadColumn = 280;
}
