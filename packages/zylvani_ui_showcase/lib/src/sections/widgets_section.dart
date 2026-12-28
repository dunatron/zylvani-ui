import 'package:flutter/material.dart';
import 'package:zylvani_ui/telemetry.dart';
import 'package:zylvani_ui/zylvani_ui.dart';
import 'telemetry_showcase_card.dart';
import 'ops_analytics_showcase_card.dart';
import 'deferred_widgets_showcase.dart';
import 'primitives_021_026_showcase.dart';
import 'primitives_027_showcase.dart';
import 'tracing_telemetry_showcase_card.dart';

/// Dedicated v0.8.0 High-Craft Widgets showcase section.
///
/// Interactive playground for Command Palette, Popover Menu, Toasts,
/// Sparkline Metric Cards, Activity Timeline, Key-Value Inspector, Code Block,
/// File Dropzone, OTP Input, Toggle Button Group, Rating, and Split Pane.
class WidgetsShowcaseSection extends StatefulWidget {
  const WidgetsShowcaseSection({super.key});

  @override
  State<WidgetsShowcaseSection> createState() => _WidgetsShowcaseSectionState();
}

class _WidgetsShowcaseSectionState extends State<WidgetsShowcaseSection> {
  String _lastCommand = 'Press ⌘K or click the button to launch';
  String _lastMenuAction = 'No menu action triggered yet';
  String _otpValue = '';
  bool _otpShowError = false;
  double _rating = 4.0;
  double _splitRatio = 0.42;
  final AppSplitPaneController _multiSplitController = AppSplitPaneController(
    initialFractions: const [0.24, 0.50, 0.26],
  );
  List<double> _multiSplitFractions = const [0.24, 0.50, 0.26];
  String _selectedTreeId = 'app_split_pane';
  String _filterSearch = '';
  List<AppFilterChipItem> _activeFilters = const [
    AppFilterChipItem(
      id: 'env',
      label: 'Env',
      value: 'Production',
      icon: Icons.cloud_outlined,
    ),
    AppFilterChipItem(
      id: 'region',
      label: 'Region',
      value: 'ap-southeast',
      icon: Icons.public_rounded,
    ),
    AppFilterChipItem(
      id: 'status',
      label: 'Status',
      value: 'Operational',
      icon: Icons.check_circle_outline_rounded,
    ),
  ];
  String _overlayResult = 'Trigger a drawer or modal to preview';
  int _interactiveCardClicks = 0;
  List<String> _selectedRegions = const ['ap-southeast', 'us-west'];
  String _contextMenuStatus = 'Right-click or long-press the card below';
  String _inlineTitle = 'Warm Obsidian Release v0.11';
  DateTimeRange? _selectedRange = DateTimeRange(
    start: DateTime.now().subtract(const Duration(days: 6)),
    end: DateTime.now(),
  );
  Set<({String name, String region, String status, String latency})>
  _v2TableSelected = {_v2TableRows.first};
  // v0.12.0 Tier 2 Product Widgets state
  List<AppLogEntry> _demoLogs = [
    AppLogEntry(
      timestamp: DateTime(2026, 12, 20, 9, 41, 12, 104),
      level: AppLogLevel.info,
      source: 'compiler',
      message: 'Deterministic context graph compiled in 38 ms (14 modules)',
    ),
    AppLogEntry(
      timestamp: DateTime(2026, 12, 20, 9, 41, 13, 482),
      level: AppLogLevel.debug,
      source: 'edge',
      message: 'Warm cache hit for token bundle zylvani-v0.12.0',
    ),
    AppLogEntry(
      timestamp: DateTime(2026, 12, 20, 9, 41, 15, 92),
      level: AppLogLevel.warn,
      source: 'media',
      message: 'Transcode queue depth reached 85% on eu-central worker',
    ),
    AppLogEntry(
      timestamp: DateTime(2026, 12, 20, 9, 41, 17, 619),
      level: AppLogLevel.error,
      source: 'vault',
      message: 'Key rotation dry-run rejected expired signing lease',
    ),
  ];
  List<AppKanbanLane<String>> _kanbanLanes = const [
    AppKanbanLane<String>(
      id: 'queued',
      title: 'Queued',
      wipLimit: 3,
      cards: [
        AppKanbanCard<String>(
          id: 'k1',
          title: 'Token parity check',
          subtitle: 'Verify light + dark WCAG contrast',
          badge: 'Design',
          assignee: 'Aria',
          data: 'k1',
        ),
        AppKanbanCard<String>(
          id: 'k2',
          title: 'Waveform scrub physics',
          subtitle: 'Add keyboard arrow seek',
          badge: 'Media',
          assignee: 'Soren',
          data: 'k2',
        ),
      ],
    ),
    AppKanbanLane<String>(
      id: 'active',
      title: 'In Progress',
      wipLimit: 1,
      cards: [
        AppKanbanCard<String>(
          id: 'k3',
          title: 'Build diff split view',
          subtitle: 'Align hunk rows cleanly',
          badge: 'Build',
          assignee: 'Mina',
          data: 'k3',
        ),
        AppKanbanCard<String>(
          id: 'k4',
          title: 'Vault secret rotation',
          subtitle: 'Live strength meter tokens',
          badge: 'Vault',
          assignee: 'Kael',
          data: 'k4',
        ),
      ],
    ),
    AppKanbanLane<String>(
      id: 'done',
      title: 'Shipped',
      cards: [
        AppKanbanCard<String>(
          id: 'k5',
          title: 'Warm Obsidian v0.12',
          subtitle: 'Tier 2 product widgets',
          badge: 'Release',
          assignee: 'Team',
          data: 'k5',
        ),
      ],
    ),
  ];
  bool _mediaPlaying = false;
  Duration _mediaPosition = const Duration(minutes: 1, seconds: 42);
  static const Duration _mediaDuration = Duration(minutes: 4, seconds: 30);
  double _mediaSpeed = 1.0;
  bool _mediaMuted = false;
  int _kanbanSeq = 6;
  // v0.13.0 Tier 3 Craft & Delight state
  final List<({String id, String title, String tag})> _sortableItems = [
    (id: 's1', title: 'Compile deterministic context graph', tag: 'Build'),
    (id: 's2', title: 'Verify Warm Obsidian WCAG AA tokens', tag: 'Design'),
    (id: 's3', title: 'Rotate signing lease on edge worker', tag: 'Vault'),
    (id: 's4', title: 'Publish waveform scrubber preset', tag: 'Media'),
  ];
  String _lastMention = 'Type @ or # in the box below to trigger suggestions';
  Color _pickedColor = ZylvaniPrimitiveColors.cobalt500;
  double _comparePosition = 0.52;

  static const List<
    ({String name, String region, String status, String latency})
  >
  _v2TableRows = [
    (
      name: 'edge-gateway-01',
      region: 'ap-southeast',
      status: 'Healthy',
      latency: '14 ms',
    ),
    (
      name: 'build-worker-04',
      region: 'us-west',
      status: 'Healthy',
      latency: '28 ms',
    ),
    (
      name: 'media-transcode-02',
      region: 'eu-central',
      status: 'Degraded',
      latency: '92 ms',
    ),
    (
      name: 'vault-signer-01',
      region: 'ap-southeast',
      status: 'Healthy',
      latency: '9 ms',
    ),
  ];

  static const List<AppTreeNode<String>> _workbenchTree = [
    AppTreeNode<String>(
      id: 'packages',
      label: 'packages',
      icon: Icons.folder_outlined,
      children: [
        AppTreeNode<String>(
          id: 'zylvani_ui',
          label: 'zylvani_ui',
          icon: Icons.widgets_outlined,
          badge: 'v0.9',
          children: [
            AppTreeNode<String>(
              id: 'app_split_pane',
              label: 'app_split_pane.dart',
              icon: Icons.vertical_split_rounded,
              data:
                  'Multi-pane workbench with slide-over-top physics below minContentExtent.',
            ),
            AppTreeNode<String>(
              id: 'app_tree_view',
              label: 'app_tree_view.dart',
              icon: Icons.account_tree_outlined,
              data:
                  'Collapsible workspace tree with indent hairlines and keyboard navigation.',
            ),
            AppTreeNode<String>(
              id: 'app_segmented_bar',
              label: 'app_segmented_bar.dart',
              icon: Icons.bar_chart_rounded,
              data:
                  'Proportional breakdown bar with animated widths and tabular legend.',
            ),
          ],
        ),
        AppTreeNode<String>(
          id: 'tokens',
          label: 'tokens',
          icon: Icons.palette_outlined,
          badge: '192',
          children: [
            AppTreeNode<String>(
              id: 'warm_obsidian',
              label: 'warm_obsidian.json',
              icon: Icons.data_object_rounded,
              data: 'W3C DTCG semantic tokens for Mono Dark and Mono Light.',
            ),
          ],
        ),
      ],
    ),
  ];

  @override
  void dispose() {
    _multiSplitController.dispose();
    super.dispose();
  }

  Set<String> _formatToggles = {'bold', 'code'};
  Set<String> _viewToggle = {'split'};
  int _uploadCounter = 3;
  List<AppUploadedFile> _files = const [
    AppUploadedFile(
      id: 'f1',
      name: 'warm-obsidian-tokens.json',
      sizeLabel: '42 KB',
    ),
    AppUploadedFile(
      id: 'f2',
      name: 'release-bundle-v08.zip',
      sizeLabel: '14.8 MB',
      progress: 0.68,
    ),
  ];

  void _openCommandPalette(BuildContext context) {
    showAppCommandPalette(
      context: context,
      semanticsIdentifier: 'showcase-command-palette',
      items: [
        AppCommandItem(
          id: 'new-workspace',
          label: 'Create Workspace',
          subtitle: 'Spin up a new Warm Obsidian environment',
          group: 'Workspace',
          icon: Icons.add_box_outlined,
          shortcutKeys: const ['⌘', 'N'],
          keywords: const ['create', 'project'],
          onSelected: () =>
              setState(() => _lastCommand = 'Ran: Create Workspace'),
        ),
        AppCommandItem(
          id: 'switch-theme',
          label: 'Toggle Appearance Mode',
          subtitle: 'Switch between Warm Obsidian Dark & Light',
          group: 'Workspace',
          icon: Icons.contrast_rounded,
          shortcutKeys: const ['⇧', '⌘', 'L'],
          keywords: const ['dark', 'light', 'theme'],
          onSelected: () =>
              setState(() => _lastCommand = 'Ran: Toggle Appearance Mode'),
        ),
        AppCommandItem(
          id: 'deploy-preview',
          label: 'Deploy Preview Build',
          subtitle: 'Compile assets and publish to staging',
          group: 'Actions',
          icon: Icons.rocket_launch_outlined,
          shortcutKeys: const ['⌘', 'D'],
          keywords: const ['ship', 'release'],
          onSelected: () =>
              setState(() => _lastCommand = 'Ran: Deploy Preview Build'),
        ),
        AppCommandItem(
          id: 'export-tokens',
          label: 'Export DTCG Tokens',
          subtitle: 'Download W3C design token JSON bundle',
          group: 'Actions',
          icon: Icons.data_object_rounded,
          shortcutKeys: const ['⌘', 'E'],
          onSelected: () =>
              setState(() => _lastCommand = 'Ran: Export DTCG Tokens'),
        ),
        AppCommandItem(
          id: 'purge-cache',
          label: 'Purge Edge Cache',
          subtitle: 'Invalidate all regional edge nodes immediately',
          group: 'Danger Zone',
          icon: Icons.delete_sweep_outlined,
          destructive: true,
          onSelected: () =>
              setState(() => _lastCommand = 'Ran: Purge Edge Cache'),
        ),
      ],
    );
  }

  void _addSampleFile() {
    final n = _uploadCounter++;
    setState(() {
      _files = [
        ..._files,
        AppUploadedFile(
          id: 'f$n',
          name: 'artifact-0$n.png',
          sizeLabel: '${(n * 1.4).toStringAsFixed(1)} MB',
        ),
      ];
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;

    return ZylvaniSliverPage(
      topPadding: 16,
      header: const ZylvaniSliverHeader(
        title: 'Widgets & Patterns',
        subtitle:
            'High-craft Warm Obsidian overlays, bento sparklines, timelines, inspector surfaces, and tactile inputs.',
      ),
      slivers: [
        // 1. Command Palette, Popover Menu, Kbd & Toasts
        ZylvaniSliverSection(
          title: 'Command Palette, Popover & Toasts',
          sticky: false,
          sliver: SliverToBoxAdapter(
            child: _SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      AppButton(
                        label: 'Open Command Palette',
                        icon: Icons.search_rounded,
                        variant: AppButtonVariant.primary,
                        semanticsIdentifier: 'showcase-open-command-palette',
                        onPressed: () => _openCommandPalette(context),
                      ),
                      AppPopoverMenu(
                        semanticsIdentifier: 'showcase-popover-menu',
                        entries: [
                          AppMenuItem(
                            label: 'Edit Configuration',
                            icon: Icons.tune_rounded,
                            shortcutKeys: const ['⌘', 'E'],
                            onSelected: () => setState(
                              () => _lastMenuAction =
                                  'Selected: Edit Configuration',
                            ),
                          ),
                          AppMenuItem(
                            label: 'Duplicate',
                            icon: Icons.copy_all_rounded,
                            shortcutKeys: const ['⌘', 'D'],
                            onSelected: () => setState(
                              () => _lastMenuAction = 'Selected: Duplicate',
                            ),
                          ),
                          AppMenuItem(
                            label: 'Share Link',
                            icon: Icons.ios_share_rounded,
                            onSelected: () => setState(
                              () => _lastMenuAction = 'Selected: Share Link',
                            ),
                          ),
                          const AppMenuDivider(),
                          AppMenuItem(
                            label: 'Archive Workspace',
                            icon: Icons.archive_outlined,
                            destructive: true,
                            onSelected: () => setState(
                              () => _lastMenuAction =
                                  'Selected: Archive Workspace',
                            ),
                          ),
                        ],
                        builder: (context, toggle, isOpen) => AppButton(
                          label: 'Open Popover Menu',
                          icon: isOpen
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          variant: AppButtonVariant.secondary,
                          semanticsIdentifier: 'showcase-open-popover',
                          onPressed: toggle,
                        ),
                      ),
                      AppButton(
                        label: 'Success Toast',
                        icon: Icons.check_circle_outline_rounded,
                        variant: AppButtonVariant.secondary,
                        semanticsIdentifier: 'showcase-trigger-toast',
                        onPressed: () => showAppToast(
                          context: context,
                          title: 'Deployment promoted',
                          description:
                              'Release v0.8.0 is now serving 100% of traffic.',
                          tone: AppToastTone.success,
                          actionLabel: 'Undo',
                          onAction: () => setState(
                            () => _lastCommand = 'Toast action: Undo clicked',
                          ),
                        ),
                      ),
                      AppButton(
                        label: 'Warning Toast',
                        variant: AppButtonVariant.ghost,
                        onPressed: () => showAppToast(
                          context: context,
                          title: 'Rate limit approaching',
                          description: '84% of hourly quota consumed.',
                          tone: AppToastTone.warning,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 16,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            'Shortcuts: ',
                            style: type.caption.copyWith(
                              color: colors.textMuted,
                            ),
                          ),
                          const AppShortcutHint(keys: ['⌘', 'K']),
                          const AppShortcutHint(keys: ['⇧', '⌘', 'P']),
                          const AppShortcutHint(keys: ['⌥', '⏎']),
                        ],
                      ),
                      Text(
                        '$_lastCommand  ·  $_lastMenuAction',
                        style: type.caption.copyWith(color: colors.textSubtle),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),

        // 2. Bento Metric Cards & Interactive Sparklines
        ZylvaniSliverSection(
          title: 'KPI Metric Tiles & Sparklines',
          sticky: false,
          sliver: SliverToBoxAdapter(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final cols = constraints.maxWidth >= 880
                    ? 3
                    : (constraints.maxWidth >= 560 ? 2 : 1);
                final spacing = 14.0;
                final itemWidth =
                    (constraints.maxWidth - spacing * (cols - 1)) / cols;

                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: [
                    SizedBox(
                      width: itemWidth,
                      child: AppMetricTile(
                        label: 'Active Sessions',
                        value: '18,420',
                        delta: '+14.2%',
                        subtitle: 'Hover sparkline to scrub',
                        trend: AppMetricTrend.up,
                        semanticsIdentifier: 'metric-active-sessions',
                        sparklineValues: const [
                          12400,
                          13100,
                          12950,
                          14200,
                          15100,
                          14800,
                          16300,
                          16900,
                          17400,
                          18420,
                        ],
                      ),
                    ),
                    SizedBox(
                      width: itemWidth,
                      child: AppMetricTile(
                        label: 'Median Latency',
                        value: '24 ms',
                        delta: '-8.4%',
                        subtitle: 'Global p50 edge response',
                        trend: AppMetricTrend.down,
                        polarity: AppMetricPolarity.lowerIsBetter,
                        semanticsIdentifier: 'metric-latency',
                        sparklineValues: const [
                          34,
                          31,
                          33,
                          29,
                          28,
                          30,
                          27,
                          26,
                          25,
                          24,
                        ],
                      ),
                    ),
                    SizedBox(
                      width: itemWidth,
                      child: AppMetricTile(
                        label: 'Error Rate',
                        value: '0.18%',
                        delta: '+0.04%',
                        subtitle: '5xx responses (24h window)',
                        trend: AppMetricTrend.up,
                        polarity: AppMetricPolarity.lowerIsBetter,
                        semanticsIdentifier: 'metric-error-rate',
                        sparklineValues: const [
                          0.11,
                          0.12,
                          0.10,
                          0.14,
                          0.13,
                          0.15,
                          0.19,
                          0.17,
                          0.16,
                          0.18,
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),

        // 3. Code Block & Key-Value Inspector
        ZylvaniSliverSection(
          title: 'Code Block & Key-Value Inspector',
          sticky: false,
          sliver: SliverToBoxAdapter(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 820;
                const codeBlock = AppCodeBlock(
                  filename: 'theme_setup.dart',
                  language: 'dart',
                  semanticsIdentifier: 'showcase-code-block',
                  code: '''final theme = ZylvaniThemeData.monoDark(
  config: const ZylvaniThemeConfig(
    density: ZylvaniDensity.comfortable,
    radiusScale: ZylvaniRadiusScale.rounded,
  ),
);''',
                );

                final kvList = AppKeyValueList(
                  semanticsIdentifier: 'showcase-kv-list',
                  items: const [
                    AppKeyValueItem(
                      label: 'Workspace ID',
                      value: 'ws_01JFK92M4X8Q',
                      monospace: true,
                      copyable: true,
                      badge: 'Production',
                      semanticsIdentifier: 'kv-workspace-id',
                    ),
                    AppKeyValueItem(
                      label: 'API Signing Key',
                      value: 'zv_live_9821f4a0d3c7e2b9',
                      secret: true,
                      copyable: true,
                      semanticsIdentifier: 'kv-signing-key',
                    ),
                    AppKeyValueItem(
                      label: 'Region',
                      value: 'ap-southeast-2 (Auckland)',
                    ),
                    AppKeyValueItem(
                      label: 'Monthly Throughput',
                      value: '4,812,940 events',
                    ),
                  ],
                );

                if (wide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Expanded(child: codeBlock),
                      const SizedBox(width: 14),
                      Expanded(child: kvList),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [codeBlock, const SizedBox(height: 14), kvList],
                );
              },
            ),
          ),
        ),

        // 4. Activity Timeline
        ZylvaniSliverSection(
          title: 'Activity Timeline',
          sticky: false,
          sliver: SliverToBoxAdapter(
            child: _SectionCard(
              child: const AppActivityTimeline(
                semanticsIdentifier: 'showcase-activity-timeline',
                entries: [
                  AppTimelineEntry(
                    id: 'deploy',
                    title: 'Release v0.8.0 promoted to production',
                    actorName: 'Tron',
                    actorInitials: 'TR',
                    timestamp: '2m ago',
                    tone: AppTimelineTone.success,
                    description:
                        'All 192 tokens passed WCAG AA verification and zero-shift interaction checks.',
                    metadataTags: ['v0.8.0', 'ap-southeast-2', '100%'],
                  ),
                  AppTimelineEntry(
                    id: 'pr',
                    title: 'Merged pull request #45',
                    actorName: 'Design Systems',
                    actorInitials: 'DS',
                    timestamp: '18m ago',
                    tone: AppTimelineTone.accent,
                    description:
                        'Added Command Palette, Sparkline Metric Cards, OTP Input, and Split Pane.',
                    metadataTags: ['13 widgets', '0 warnings'],
                  ),
                  AppTimelineEntry(
                    id: 'alert',
                    title: 'Latency spike mitigated automatically',
                    timestamp: '1h ago',
                    tone: AppTimelineTone.warning,
                    filledNode: false,
                    description:
                        'Edge cache warm-up reduced p95 response time from 142ms back to 24ms.',
                  ),
                  AppTimelineEntry(
                    id: 'init',
                    title: 'Warm Obsidian palette locked',
                    timestamp: '3h ago',
                    tone: AppTimelineTone.neutral,
                    filledNode: false,
                  ),
                ],
              ),
            ),
          ),
        ),

        // 5. Tactile Inputs: OTP, Dropzone, Toggle Group & Rating
        ZylvaniSliverSection(
          title: 'OTP, File Dropzone, Toggles & Rating',
          sticky: false,
          sliver: SliverToBoxAdapter(
            child: _SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 28,
                    runSpacing: 20,
                    crossAxisAlignment: WrapCrossAlignment.start,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AppOtpInput(
                            label: 'Verification Code (6-digit)',
                            semanticsIdentifier: 'showcase-otp-input',
                            errorText: _otpShowError
                                ? 'Code expired — request a new one'
                                : null,
                            onChanged: (v) => setState(() => _otpValue = v),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 12,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'Entered: ${_otpValue.isEmpty ? '—' : _otpValue}',
                                style: type.caption.copyWith(
                                  color: colors.textSubtle,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              AppSelectableChip(
                                label: const Text('Toggle Error'),
                                selected: _otpShowError,
                                onSelected: (v) =>
                                    setState(() => _otpShowError = v),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Multi-Select & Single-Select Toggle Groups',
                            style: type.caption.copyWith(
                              color: colors.textMuted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              AppToggleButtonGroup<String>(
                                semanticsIdentifier: 'showcase-format-toggles',
                                multiSelect: true,
                                selected: _formatToggles,
                                onChanged: (next) =>
                                    setState(() => _formatToggles = next),
                                options: const [
                                  AppToggleOption(
                                    value: 'bold',
                                    icon: Icons.format_bold_rounded,
                                    label: 'Bold',
                                  ),
                                  AppToggleOption(
                                    value: 'italic',
                                    icon: Icons.format_italic_rounded,
                                    label: 'Italic',
                                  ),
                                  AppToggleOption(
                                    value: 'code',
                                    icon: Icons.code_rounded,
                                    label: 'Code',
                                  ),
                                ],
                              ),
                              AppToggleButtonGroup<String>(
                                semanticsIdentifier: 'showcase-view-toggle',
                                multiSelect: false,
                                allowEmpty: false,
                                selected: _viewToggle,
                                onChanged: (next) =>
                                    setState(() => _viewToggle = next),
                                options: const [
                                  AppToggleOption(
                                    value: 'list',
                                    icon: Icons.view_list_rounded,
                                    label: 'List',
                                  ),
                                  AppToggleOption(
                                    value: 'split',
                                    icon: Icons.vertical_split_rounded,
                                    label: 'Split',
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Interactive & Read-Only Rating',
                            style: type.caption.copyWith(
                              color: colors.textMuted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 20,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              AppRating(
                                value: _rating,
                                semanticsIdentifier: 'showcase-rating',
                                onChanged: (v) => setState(() => _rating = v),
                              ),
                              const AppRating(
                                value: 4.5,
                                readOnly: true,
                                semanticsIdentifier: 'showcase-rating-readonly',
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Divider(height: 1, color: colors.borderSubtle),
                  const SizedBox(height: 18),
                  AppFileDropzone(
                    semanticsIdentifier: 'showcase-file-dropzone',
                    files: _files,
                    onPickFiles: _addSampleFile,
                    onRemoveFile: (file) => setState(
                      () => _files = _files
                          .where((f) => f.id != file.id)
                          .toList(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // 6. Multi-Pane Slide-Over-Top Workbench (v0.9.0)
        ZylvaniSliverSection(
          title: 'Multi-Pane Slide-Over-Top Workbench',
          sticky: false,
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    Text(
                      'Drag any divider all the way across — panes stop resizing at minContentExtent and slide cleanly under their neighbor (${(_multiSplitFractions[0] * 100).round()}% · ${(_multiSplitFractions[1] * 100).round()}% · ${(_multiSplitFractions[2] * 100).round()}%)',
                      style: type.caption.copyWith(
                        color: colors.textMuted,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        AppButton(
                          label: _multiSplitController.isCollapsed(0)
                              ? 'Expand Left'
                              : 'Collapse Left',
                          variant: AppButtonVariant.secondary,
                          size: AppButtonSize.sm,
                          semanticsIdentifier: 'showcase-split-toggle-left',
                          onPressed: () {
                            _multiSplitController.toggle(0);
                            setState(() {});
                          },
                        ),
                        AppButton(
                          label: _multiSplitController.isCollapsed(2)
                              ? 'Expand Right'
                              : 'Collapse Right',
                          variant: AppButtonVariant.secondary,
                          size: AppButtonSize.sm,
                          semanticsIdentifier: 'showcase-split-toggle-right',
                          onPressed: () {
                            _multiSplitController.toggle(2);
                            setState(() {});
                          },
                        ),
                        AppButton(
                          label: 'Reset',
                          variant: AppButtonVariant.ghost,
                          size: AppButtonSize.sm,
                          semanticsIdentifier: 'showcase-split-reset',
                          onPressed: () {
                            _multiSplitController.reset();
                            setState(() {});
                          },
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 300,
                  child: AppSplitPane.multi(
                    semanticsIdentifier: 'showcase-multi-split-pane',
                    controller: _multiSplitController,
                    onFractionsChanged: (f) =>
                        setState(() => _multiSplitFractions = f),
                    panes: [
                      AppSplitPaneItem(
                        id: 'explorer',
                        title: 'Explorer',
                        icon: Icons.folder_outlined,
                        initialFraction: 0.24,
                        minContentExtent: 190,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(6, 2, 6, 8),
                                child: Text(
                                  'EXPLORER',
                                  style: type.caption.copyWith(
                                    color: colors.textSubtle,
                                    letterSpacing: 0.8,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: SingleChildScrollView(
                                  child: AppTreeView<String>(
                                    semanticsIdentifier: 'showcase-tree-view',
                                    nodes: _workbenchTree,
                                    selectedId: _selectedTreeId,
                                    initialExpandedIds: const {
                                      'packages',
                                      'zylvani_ui',
                                      'tokens',
                                    },
                                    onSelected: (node) => setState(
                                      () => _selectedTreeId = node.id,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      AppSplitPaneItem(
                        id: 'editor',
                        title: 'Editor / Spec',
                        icon: Icons.code_rounded,
                        initialFraction: 0.50,
                        minContentExtent: 260,
                        child: SingleChildScrollView(
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.description_outlined,
                                      size: 16,
                                      color: colors.accent,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        '$_selectedTreeId.dart',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: type.monoSm.copyWith(
                                          color: colors.text,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    const AppStatusPill(
                                      tone: AppStatusTone.operational,
                                      label: 'Synced',
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Slide-Over-Top Physics',
                                  style: type.label.copyWith(
                                    color: colors.text,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Drag either divider past a pane\'s minContentExtent (190px / 260px / 210px). Instead of crushing the inner layout, the pane locks its content width and the neighboring pane slides smoothly over top with a progressive occlusion scrim and cast edge shadow. Drag all the way to collapse to 0px, or double-click any divider to toggle.',
                                  style: type.caption.copyWith(
                                    color: colors.textMuted,
                                    height: 1.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      AppSplitPaneItem(
                        id: 'inspector',
                        title: 'Inspector',
                        icon: Icons.tune_rounded,
                        initialFraction: 0.26,
                        minContentExtent: 210,
                        child: SingleChildScrollView(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'INSPECTOR',
                                  style: type.caption.copyWith(
                                    color: colors.textSubtle,
                                    letterSpacing: 0.8,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                AppKeyValueList(
                                  semanticsIdentifier:
                                      'showcase-split-inspector',
                                  items: [
                                    AppKeyValueItem(
                                      label: 'Selected',
                                      value: _selectedTreeId,
                                      monospace: true,
                                    ),
                                    const AppKeyValueItem(
                                      label: 'Min Width',
                                      value: '210 px',
                                      monospace: true,
                                    ),
                                    const AppKeyValueItem(
                                      label: 'Snap',
                                      value: '28 px',
                                      monospace: true,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Classic 2-pane split (backwards-compatible) — ${(_splitRatio * 100).round()}% / ${((1 - _splitRatio) * 100).round()}%',
                  style: type.caption.copyWith(
                    color: colors.textSubtle,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 110,
                  child: AppSplitPane(
                    semanticsIdentifier: 'showcase-split-pane',
                    initialRatio: _splitRatio,
                    onRatioChanged: (r) => setState(() => _splitRatio = r),
                    left: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Text(
                        'Left Pane (bounded 20%–80%)',
                        style: type.caption.copyWith(color: colors.textMuted),
                      ),
                    ),
                    right: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Text(
                        'Right Pane (double-click divider to reset)',
                        style: type.caption.copyWith(color: colors.textMuted),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // 7. Side Drawer, Modal Dialogs & Tooltips (v0.9.0)
        ZylvaniSliverSection(
          title: 'Drawers, Modals & Tooltips',
          sticky: false,
          sliver: SliverToBoxAdapter(
            child: _SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      AppButton(
                        label: 'Open Side Drawer',
                        icon: Icons.dock_rounded,
                        variant: AppButtonVariant.primary,
                        semanticsIdentifier: 'showcase-open-side-drawer',
                        onPressed: () async {
                          await showAppSideDrawer<void>(
                            context: context,
                            title: 'Workspace Inspector',
                            subtitle: 'Slide-in Warm Obsidian inspector panel',
                            semanticsIdentifier: 'showcase-side-drawer',
                            body: const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AppStatusPill(tone: AppStatusTone.operational),
                                SizedBox(height: 16),
                                AppKeyValueList(
                                  items: [
                                    AppKeyValueItem(
                                      label: 'Environment',
                                      value: 'production',
                                      monospace: true,
                                    ),
                                    AppKeyValueItem(
                                      label: 'Release',
                                      value: 'v0.9.0',
                                      monospace: true,
                                    ),
                                    AppKeyValueItem(
                                      label: 'Region',
                                      value: 'ap-southeast-2',
                                      monospace: true,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            footer: Builder(
                              builder: (ctx) => Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  AppButton(
                                    label: 'Close',
                                    variant: AppButtonVariant.ghost,
                                    onPressed: () => Navigator.of(ctx).pop(),
                                  ),
                                  const SizedBox(width: 8),
                                  AppButton(
                                    label: 'Apply Changes',
                                    variant: AppButtonVariant.primary,
                                    onPressed: () => Navigator.of(ctx).pop(),
                                  ),
                                ],
                              ),
                            ),
                          );
                          if (mounted) {
                            setState(
                              () => _overlayResult = 'Closed Side Drawer',
                            );
                          }
                        },
                      ),
                      AppButton(
                        label: 'Open Modal Dialog',
                        icon: Icons.crop_square_rounded,
                        variant: AppButtonVariant.secondary,
                        semanticsIdentifier: 'showcase-open-modal',
                        onPressed: () async {
                          await showAppModalDialog<void>(
                            context: context,
                            title: 'Publish Design Tokens',
                            subtitle:
                                'Compile 192 W3C DTCG tokens for all targets.',
                            icon: Icons.rocket_launch_outlined,
                            semanticsIdentifier: 'showcase-modal-dialog',
                            body: Text(
                              'This generates Dart and CSS outputs and validates all 50 WCAG AA contrast pairs before tagging.',
                              style: type.body.copyWith(
                                color: colors.textMuted,
                              ),
                            ),
                            actions: [
                              Builder(
                                builder: (ctx) => AppButton(
                                  label: 'Cancel',
                                  variant: AppButtonVariant.ghost,
                                  onPressed: () => Navigator.of(ctx).pop(),
                                ),
                              ),
                              Builder(
                                builder: (ctx) => AppButton(
                                  label: 'Publish',
                                  variant: AppButtonVariant.primary,
                                  onPressed: () => Navigator.of(ctx).pop(),
                                ),
                              ),
                            ],
                          );
                          if (mounted) {
                            setState(
                              () => _overlayResult = 'Closed Modal Dialog',
                            );
                          }
                        },
                      ),
                      AppButton(
                        label: 'Destructive Confirm',
                        icon: Icons.delete_outline_rounded,
                        variant: AppButtonVariant.danger,
                        semanticsIdentifier: 'showcase-open-confirm',
                        onPressed: () async {
                          final confirmed = await showAppConfirmDialog(
                            context: context,
                            title: 'Revoke Signing Key?',
                            message:
                                'Active sessions using this signing key will be invalidated immediately. This action cannot be undone.',
                            confirmLabel: 'Revoke Key',
                            destructive: true,
                            semanticsIdentifier: 'showcase-confirm-dialog',
                          );
                          if (mounted) {
                            setState(
                              () => _overlayResult = confirmed == true
                                  ? 'Confirmed destructive action'
                                  : 'Cancelled destructive action',
                            );
                          }
                        },
                      ),
                      AppTooltip(
                        message: 'Quick Command Palette',
                        shortcutKeys: const ['⌘', 'K'],
                        semanticsIdentifier: 'showcase-tooltip-cmd',
                        child: AppButton(
                          label: 'Hover for Tooltip',
                          variant: AppButtonVariant.ghost,
                          onPressed: () {},
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _overlayResult,
                    style: type.caption.copyWith(color: colors.textSubtle),
                  ),
                ],
              ),
            ),
          ),
        ),

        // 8. Filter Bar, Status Pills, Copy Chips & Proportional Breakdown (v0.9.0)
        ZylvaniSliverSection(
          title: 'Filter Bar, Status Pills, Copy Chips & Breakdown Bar',
          sticky: false,
          sliver: SliverToBoxAdapter(
            child: _SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppFilterBar(
                    semanticsIdentifier: 'showcase-filter-bar',
                    searchQuery: _filterSearch,
                    searchPlaceholder: 'Filter deployments...',
                    onSearchChanged: (q) => setState(() => _filterSearch = q),
                    triggers: [
                      AppButton(
                        label: 'Add Filter',
                        icon: Icons.add_rounded,
                        variant: AppButtonVariant.secondary,
                        size: AppButtonSize.sm,
                        onPressed: () {
                          final id = 'tag-${_activeFilters.length + 1}';
                          setState(() {
                            _activeFilters = [
                              ..._activeFilters,
                              AppFilterChipItem(
                                id: id,
                                label: 'Tier',
                                value: 'Edge #${_activeFilters.length + 1}',
                              ),
                            ];
                          });
                        },
                      ),
                    ],
                    activeFilters: _activeFilters,
                    onRemoveFilter: (chip) => setState(
                      () => _activeFilters = _activeFilters
                          .where((c) => c.id != chip.id)
                          .toList(),
                    ),
                    onClearAll: () => setState(() {
                      _activeFilters = const [];
                      _filterSearch = '';
                    }),
                  ),
                  const SizedBox(height: 20),
                  const AppDivider(label: 'LIVE STATUS PILLS'),
                  const SizedBox(height: 14),
                  const Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      AppStatusPill(tone: AppStatusTone.operational),
                      AppStatusPill(tone: AppStatusTone.building),
                      AppStatusPill(tone: AppStatusTone.degraded),
                      AppStatusPill(tone: AppStatusTone.paused),
                      AppStatusPill(tone: AppStatusTone.offline),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const AppDivider(label: 'INLINE COPY CHIPS'),
                  const SizedBox(height: 14),
                  const Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      AppCopyChip(
                        value: 'ws_01j9z8x4m2k7p5',
                        displayLabel: 'ws_01j9…k7p5',
                        prefixIcon: Icons.key_rounded,
                        semanticsIdentifier: 'showcase-copy-chip-id',
                      ),
                      AppCopyChip(
                        value: 'https://desk.zylvani.com/design-system',
                        displayLabel: 'desk.zylvani.com/design-system',
                        prefixIcon: Icons.link_rounded,
                        semanticsIdentifier: 'showcase-copy-chip-url',
                      ),
                      AppCopyChip(
                        value: 'sha256:9f84a2c1e07b',
                        prefixIcon: Icons.fingerprint_rounded,
                        semanticsIdentifier: 'showcase-copy-chip-sha',
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const AppDivider(
                    label: 'EXTERNAL LINKS, ID CHIPS & COPY CONTROLS',
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 16,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      AppExternalLink(
                        url: 'https://desk.zylvani.com/design-system',
                        label: 'Open design system',
                        onOpen: () => showAppToast(
                          context: context,
                          title: 'Open https://desk.zylvani.com/design-system',
                          tone: AppToastTone.info,
                        ),
                        semanticsIdentifier: 'showcase-external-link',
                      ),
                      AppExternalLink(
                        url: 'https://build.zylvani.com',
                        mono: true,
                        onOpen: () => showAppToast(
                          context: context,
                          title: 'Open https://build.zylvani.com',
                          tone: AppToastTone.info,
                        ),
                        semanticsIdentifier: 'showcase-external-link-url',
                      ),
                      const CopyIconButton(
                        text: 'zylvani-ui',
                        tooltip: 'Copy package name',
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      AppIdChip(
                        value: 'ac26e98f4d2b41c0a7e3',
                        label: 'commit',
                        truncateMiddle: 11,
                        tapTooltip: 'Open commit',
                        onTap: () => showAppToast(
                          context: context,
                          title: 'Open commit ac26e98f4d2b41c0a7e3',
                          tone: AppToastTone.info,
                        ),
                        semanticsIdentifier: 'showcase-id-chip-commit',
                      ),
                      const AppIdChip(
                        value: 'zb_live_7f3a9c2e',
                        label: 'key',
                        semanticsIdentifier: 'showcase-id-chip-key',
                      ),
                      const AppIdChip(
                        value: 'agentic-project-from-scratch',
                        label: 'slug',
                        semanticsIdentifier: 'showcase-id-chip-slug',
                      ),
                      const AppIdChip(
                        value:
                            '9f84a2c1e07b4d6e8a1c3f5b7d9e0a2c4e6f8b0d2a4c6e8f',
                        label: 'sha256',
                        truncateMiddle: 14,
                        semanticsIdentifier: 'showcase-id-chip-sha',
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const AppDivider(label: 'PROPORTIONAL BREAKDOWN BAR'),
                  const SizedBox(height: 14),
                  const AppSegmentedBar(
                    semanticsIdentifier: 'showcase-segmented-bar',
                    segments: [
                      AppSegmentedBarSegment(
                        label: 'Edge Compute',
                        value: 44,
                        formattedValue: '44%',
                      ),
                      AppSegmentedBarSegment(
                        label: 'Vector Index',
                        value: 26,
                        formattedValue: '26%',
                      ),
                      AppSegmentedBarSegment(
                        label: 'Object Storage',
                        value: 19,
                        formattedValue: '19%',
                      ),
                      AppSegmentedBarSegment(
                        label: 'Telemetry',
                        value: 11,
                        formattedValue: '11%',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),

        // 9. Surface Cards, Dividers & Empty States (v0.9.0)
        ZylvaniSliverSection(
          title: 'Surface Cards, Dividers & Empty States',
          sticky: false,
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 760;
                    final cards = [
                      AppSurfaceCard(
                        variant: AppSurfaceCardVariant.bento,
                        semanticsIdentifier: 'showcase-card-bento',
                        header: Text(
                          'Bento Surface',
                          style: type.label.copyWith(color: colors.text),
                        ),
                        child: Text(
                          'Borderless Warm Obsidian card resting cleanly on the canvas background.',
                          style: type.caption.copyWith(color: colors.textMuted),
                        ),
                      ),
                      AppSurfaceCard(
                        variant: AppSurfaceCardVariant.elevated,
                        semanticsIdentifier: 'showcase-card-elevated',
                        header: Text(
                          'Elevated Surface',
                          style: type.label.copyWith(color: colors.text),
                        ),
                        child: Text(
                          'Floating raised frame for inspector details and focal content.',
                          style: type.caption.copyWith(color: colors.textMuted),
                        ),
                      ),
                      AppSurfaceCard(
                        variant: AppSurfaceCardVariant.outlined,
                        semanticsIdentifier: 'showcase-card-interactive',
                        onTap: () => setState(() => _interactiveCardClicks++),
                        header: Text(
                          'Interactive Card',
                          style: type.label.copyWith(color: colors.text),
                        ),
                        footer: Text(
                          'Clicked $_interactiveCardClicks times',
                          style: type.caption.copyWith(
                            color: colors.textSubtle,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        child: Text(
                          'Hover and click for smooth 180ms tonal elevation with :focus-visible.',
                          style: type.caption.copyWith(color: colors.textMuted),
                        ),
                      ),
                    ];
                    if (wide) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (var i = 0; i < cards.length; i++) ...[
                            if (i > 0) const SizedBox(width: 14),
                            Expanded(child: cards[i]),
                          ],
                        ],
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < cards.length; i++) ...[
                          if (i > 0) const SizedBox(height: 12),
                          cards[i],
                        ],
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),
                const AppDivider(
                  label: 'Today',
                  labelAlignment: AppDividerLabelAlignment.start,
                ),
                const SizedBox(height: 16),
                AppSurfaceCard(
                  variant: AppSurfaceCardVariant.bento,
                  child: AppEmptyState(
                    semanticsIdentifier: 'showcase-empty-state',
                    title: 'No pipelines configured yet',
                    body:
                        'Connect a repository or import a Warm Obsidian template to start streaming build telemetry.',
                    primaryLabel: 'Create Pipeline',
                    onPrimary: () => showAppToast(
                      context: context,
                      title: 'Pipeline wizard launched',
                      tone: AppToastTone.info,
                    ),
                    ghostLabel: 'Read Docs',
                    onGhost: () {},
                  ),
                ),
                const SizedBox(height: 24),
                const AppDivider(
                  label: 'Tier 1 Primitives (v0.11.0)',
                  labelAlignment: AppDividerLabelAlignment.start,
                ),
                const SizedBox(height: 16),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 720;
                    final comboboxCard = AppSurfaceCard(
                      variant: AppSurfaceCardVariant.bento,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'AppCombobox (Multi-select)',
                            style: type.label.copyWith(color: colors.textMuted),
                          ),
                          const SizedBox(height: 10),
                          AppCombobox<String>(
                            semanticsIdentifier: 'showcase-v011-combobox',
                            multiSelect: true,
                            selectedValues: _selectedRegions,
                            placeholder: 'Select deployment regions…',
                            searchHint: 'Filter regions…',
                            items: const [
                              AppComboboxItem(
                                value: 'ap-southeast',
                                label: 'ap-southeast',
                                subtitle: 'Auckland / Sydney edge',
                              ),
                              AppComboboxItem(
                                value: 'us-west',
                                label: 'us-west',
                                subtitle: 'Oregon compute cluster',
                              ),
                              AppComboboxItem(
                                value: 'eu-central',
                                label: 'eu-central',
                                subtitle: 'Frankfurt sovereign node',
                              ),
                              AppComboboxItem(
                                value: 'ap-northeast',
                                label: 'ap-northeast',
                                subtitle: 'Tokyo low-latency POP',
                              ),
                            ],
                            onMultiChanged: (vals) =>
                                setState(() => _selectedRegions = vals),
                          ),
                        ],
                      ),
                    );
                    final inlineAndDateCard = AppSurfaceCard(
                      variant: AppSurfaceCardVariant.bento,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'AppInlineEdit & AppDateRangePicker',
                            style: type.label.copyWith(color: colors.textMuted),
                          ),
                          const SizedBox(height: 10),
                          AppInlineEdit(
                            semanticsIdentifier: 'showcase-v011-inline-edit',
                            value: _inlineTitle,
                            validator: (v) => v.length < 3
                                ? 'Use at least 3 characters'
                                : null,
                            onSave: (next) {
                              setState(() => _inlineTitle = next);
                              showAppToast(
                                context: context,
                                title: 'Title updated',
                                description: next,
                                tone: AppToastTone.success,
                              );
                            },
                          ),
                          const SizedBox(height: 12),
                          AppDateRangePicker(
                            semanticsIdentifier: 'showcase-v011-date-range',
                            value: _selectedRange,
                            onChanged: (r) =>
                                setState(() => _selectedRange = r),
                          ),
                        ],
                      ),
                    );
                    if (wide) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: comboboxCard),
                          const SizedBox(width: 12),
                          Expanded(child: inlineAndDateCard),
                        ],
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        comboboxCard,
                        const SizedBox(height: 12),
                        inlineAndDateCard,
                      ],
                    );
                  },
                ),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 720;
                    final contextMenuCard = AppContextMenu(
                      semanticsIdentifier: 'showcase-v011-context-menu',
                      items: [
                        AppContextMenuItem(
                          label: 'Duplicate workspace',
                          icon: Icons.copy_all_rounded,
                          shortcutKeys: const ['⌘', 'D'],
                          onSelected: () => setState(
                            () => _contextMenuStatus = 'Duplicated workspace',
                          ),
                        ),
                        AppContextMenuItem(
                          label: 'Inspect tokens',
                          icon: Icons.code_rounded,
                          shortcutKeys: const ['⌘', 'I'],
                          onSelected: () => setState(
                            () => _contextMenuStatus = 'Opened token inspector',
                          ),
                        ),
                        const AppContextMenuDivider(label: 'Danger zone'),
                        AppContextMenuItem(
                          label: 'Archive release',
                          icon: Icons.archive_outlined,
                          destructive: true,
                          onSelected: () => setState(
                            () => _contextMenuStatus = 'Archived release',
                          ),
                        ),
                      ],
                      child: AppSurfaceCard(
                        variant: AppSurfaceCardVariant.bento,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'AppContextMenu',
                              style: type.label.copyWith(
                                color: colors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _contextMenuStatus,
                              style: type.body.copyWith(color: colors.text),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Right-click or long-press anywhere inside this card.',
                              style: type.caption.copyWith(
                                color: colors.textSubtle,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                    final bottomSheetCard = AppSurfaceCard(
                      variant: AppSurfaceCardVariant.bento,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'AppBottomSheet',
                            style: type.label.copyWith(color: colors.textMuted),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Responsive modal sheet (560px centered on desktop, full-width on mobile).',
                            style: type.caption.copyWith(
                              color: colors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 12),
                          AppButton(
                            semanticsIdentifier: 'showcase-v011-sheet-btn',
                            label: 'Open Bottom Sheet',
                            variant: AppButtonVariant.secondary,
                            size: AppButtonSize.sm,
                            onPressed: () => showAppBottomSheet<void>(
                              context: context,
                              title: 'Deployment summary',
                              subtitle: 'Warm Obsidian v0.11.0 rollout',
                              footer: Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  AppButton(
                                    label: 'Close',
                                    variant: AppButtonVariant.ghost,
                                    size: AppButtonSize.sm,
                                    onPressed: () =>
                                        Navigator.of(context).pop(),
                                  ),
                                  const SizedBox(width: 8),
                                  AppButton(
                                    label: 'Confirm',
                                    size: AppButtonSize.sm,
                                    onPressed: () =>
                                        Navigator.of(context).pop(),
                                  ),
                                ],
                              ),
                              builder: (sheetCtx) => Text(
                                'All 192 tokens, 50 WCAG AA contrast pairs, and Tier 1 primitives are verified and ready.',
                                style: type.body.copyWith(
                                  color: colors.textMuted,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                    if (wide) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: contextMenuCard),
                          const SizedBox(width: 12),
                          Expanded(child: bottomSheetCard),
                        ],
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        contextMenuCard,
                        const SizedBox(height: 12),
                        bottomSheetCard,
                      ],
                    );
                  },
                ),
                const SizedBox(height: 12),
                AppErrorState(
                  semanticsIdentifier: 'showcase-v011-error-state',
                  framed: true,
                  compact: true,
                  title: 'Build stream disconnected',
                  body:
                      'The edge collector timed out while fetching the latest artifact manifest.',
                  technicalDetails:
                      'HTTP 504 Gateway Timeout\nendpoint: /v1/artifacts/manifest\nrequest_id: req_019b8c7d',
                  onRetry: () => showAppToast(
                    context: context,
                    title: 'Retrying manifest sync',
                    tone: AppToastTone.info,
                  ),
                  ghostLabel: 'View status',
                  onGhost: () {},
                ),
                const SizedBox(height: 12),
                AppDataTable<
                  ({String name, String region, String status, String latency})
                >(
                  rows: _v2TableRows,
                  shrinkWrap: true,
                  showColumnControl: true,
                  semanticsIdentifier: 'showcase-node-table',
                  selectedRows: _v2TableSelected,
                  onSelectionChanged: (rows) =>
                      setState(() => _v2TableSelected = rows),
                  footer: _v2TableSelected.isEmpty
                      ? null
                      : Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text('${_v2TableSelected.length} selected'),
                              AppButton(
                                label: 'Restart',
                                variant: AppButtonVariant.secondary,
                                size: AppButtonSize.sm,
                                onPressed: () => showAppToast(
                                  context: context,
                                  title:
                                      'Restart queued for ${_v2TableSelected.length} node(s)',
                                  tone: AppToastTone.info,
                                ),
                              ),
                              AppButton(
                                label: 'Clear selection',
                                variant: AppButtonVariant.ghost,
                                size: AppButtonSize.sm,
                                onPressed: () =>
                                    setState(() => _v2TableSelected = {}),
                              ),
                            ],
                          ),
                        ),
                  columns: [
                    AppTableColumn(
                      id: 'node',
                      label: 'Node',
                      flex: 2,
                      sortable: true,
                      copyValue: (r) => r.name,
                      cellBuilder: (ctx, r) => Text(r.name),
                    ),
                    AppTableColumn(
                      id: 'region',
                      label: 'Region',
                      sortable: true,
                      cellBuilder: (ctx, r) => Text(r.region),
                    ),
                    AppTableColumn(
                      id: 'status',
                      label: 'Status',
                      cellBuilder: (ctx, r) => Text(r.status),
                    ),
                    AppTableColumn(
                      id: 'latency',
                      label: 'Latency',
                      numeric: true,
                      width: 96,
                      cellBuilder: (ctx, r) => Text(r.latency),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Tier 2 Product Widgets (v0.12.0) ────────────────────────────────
              Padding(
                padding: const EdgeInsets.only(top: 28, bottom: 12),
                child: Text(
                  'Tier 2 Product Widgets (v0.12.0)',
                  style: type.heading.copyWith(color: colors.text),
                ),
              ),
              // 1. AppDiffViewer
              _SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'AppDiffViewer (Zylvani Build)',
                      style: type.title.copyWith(color: colors.text),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Unified & split diff viewer with stats pills, tabular line numbers, semantic tints, and zero-width-jump Copy Patch.',
                      style: type.body.copyWith(color: colors.textMuted),
                    ),
                    const SizedBox(height: 16),
                    AppDiffViewer.fromPatch(
                      filePath:
                          'packages/zylvani_build/lib/compiler/graph.dart',
                      patch: '''@@ -14,6 +14,7 @@ class ContextGraph {
   final Map<String, ModuleNode> nodes;
-  final bool allowCycles;
+  final bool deterministicOrder;
+  final int maxDepth;
 
   List<String> resolveOrder() {
-    return nodes.keys.toList();
+    return (nodes.keys.toList()..sort());
   }
 }''',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // 2. AppLogViewer
              _SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'AppLogViewer (Build & Desk)',
                      style: type.title.copyWith(color: colors.text),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Streaming monospace log console with severity pills, search filter, timestamp/follow toggles, and copy/clear actions.',
                      style: type.body.copyWith(color: colors.textMuted),
                    ),
                    const SizedBox(height: 16),
                    AppLogViewer(
                      title: 'Build Worker Stream',
                      height: 220,
                      entries: _demoLogs,
                      onClear: () => setState(() => _demoLogs = []),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // 3. AppJsonInspector
              _SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'AppJsonInspector (Build & Desk)',
                      style: type.title.copyWith(color: colors.text),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Interactive collapsible JSON tree with semantic type colors, Expand/Collapse All, search highlight, and click-to-copy.',
                      style: type.body.copyWith(color: colors.textMuted),
                    ),
                    const SizedBox(height: 16),
                    const AppJsonInspector(
                      title: 'Deployment Manifest',
                      data: {
                        'service': 'zylvani-desk',
                        'version': '0.12.0',
                        'healthy': true,
                        'replicas': 3,
                        'rollbackTarget': null,
                        'regions': ['ap-southeast', 'us-west', 'eu-central'],
                        'metrics': {'p95LatencyMs': 18.4, 'uptimePct': 99.98},
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // 4. AppKanbanBoard
              _SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'AppKanbanBoard (Desk & Build)',
                      style: type.title.copyWith(color: colors.text),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Multi-lane Kanban board with WIP limit warnings, drag-and-drop moves, quick-advance buttons, and per-lane add action.',
                      style: type.body.copyWith(color: colors.textMuted),
                    ),
                    const SizedBox(height: 16),
                    AppKanbanBoard<String>(
                      lanes: _kanbanLanes,
                      onCardMoved: (card, fromId, toId) {
                        setState(() {
                          _kanbanLanes = _kanbanLanes.map((lane) {
                            if (lane.id == fromId) {
                              return AppKanbanLane<String>(
                                id: lane.id,
                                title: lane.title,
                                wipLimit: lane.wipLimit,
                                accentColor: lane.accentColor,
                                cards: lane.cards
                                    .where((c) => c.id != card.id)
                                    .toList(),
                              );
                            }
                            if (lane.id == toId) {
                              return AppKanbanLane<String>(
                                id: lane.id,
                                title: lane.title,
                                wipLimit: lane.wipLimit,
                                accentColor: lane.accentColor,
                                cards: [...lane.cards, card],
                              );
                            }
                            return lane;
                          }).toList();
                        });
                      },
                      onAddCard: (laneId) {
                        final id = 'k${_kanbanSeq++}';
                        setState(() {
                          _kanbanLanes = _kanbanLanes.map((lane) {
                            if (lane.id != laneId) return lane;
                            return AppKanbanLane<String>(
                              id: lane.id,
                              title: lane.title,
                              wipLimit: lane.wipLimit,
                              accentColor: lane.accentColor,
                              cards: [
                                ...lane.cards,
                                AppKanbanCard<String>(
                                  id: id,
                                  title: 'New task #$id',
                                  subtitle: 'Added interactively',
                                  badge: 'New',
                                  data: id,
                                ),
                              ],
                            );
                          }).toList();
                        });
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // 5. Real Data-Viz Charts
              _SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Data-Viz Charts — Bar, Area & Donut',
                      style: type.title.copyWith(color: colors.text),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'RepaintBoundary-isolated CustomPaint charts with hover scrub guides, dynamic readouts, and tabular numerals.',
                      style: type.body.copyWith(color: colors.textMuted),
                    ),
                    const SizedBox(height: 16),
                    const AppBarChart(
                      seriesLabels: ['Build', 'Deploy'],
                      data: [
                        AppBarChartDatum(label: 'Mon', values: [42, 28]),
                        AppBarChartDatum(label: 'Tue', values: [58, 41]),
                        AppBarChartDatum(label: 'Wed', values: [64, 52]),
                        AppBarChartDatum(label: 'Thu', values: [49, 37]),
                        AppBarChartDatum(label: 'Fri', values: [76, 61]),
                      ],
                    ),
                    const SizedBox(height: 24),
                    const AppAreaChart(
                      labels: [
                        '00:00',
                        '04:00',
                        '08:00',
                        '12:00',
                        '16:00',
                        '20:00',
                      ],
                      series: [
                        AppAreaSeries(
                          name: 'Requests/s',
                          values: [120, 145, 290, 410, 365, 280],
                        ),
                        AppAreaSeries(
                          name: 'Cache Hits',
                          values: [98, 128, 255, 370, 330, 250],
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    const AppDonutChart(
                      centerLabel: 'Workloads',
                      slices: [
                        AppDonutSlice(label: 'Zylvani Build', value: 48),
                        AppDonutSlice(label: 'Zylvani Desk', value: 27),
                        AppDonutSlice(label: 'Zylvani Media', value: 15),
                        AppDonutSlice(label: 'Zylvani Vault', value: 10),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Chart states — loading, empty, error',
                      style: type.title.copyWith(color: colors.text),
                    ),
                    const SizedBox(height: 12),
                    const AppBarChart(
                      data: [],
                      height: 160,
                      semanticsIdentifier: 'showcase-bar-chart-empty',
                    ),
                    const SizedBox(height: 12),
                    const AppAreaChart(
                      series: [],
                      labels: [],
                      height: 160,
                      loading: true,
                      semanticsIdentifier: 'showcase-area-chart-loading',
                    ),
                    const SizedBox(height: 12),
                    AppTimeSeriesChart(
                      series: const [],
                      height: 160,
                      error: 'Query timed out after 8s.',
                      onRetry: () {},
                      semanticsIdentifier: 'showcase-timeseries-error',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // 6. AppMarkdownEditor
              _SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'AppMarkdownEditor (Desk & Build)',
                      style: type.title.copyWith(color: colors.text),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Write / Preview / Split toolbar editor with selection-aware formatting buttons and a built-in zero-dependency Markdown preview.',
                      style: type.body.copyWith(color: colors.textMuted),
                    ),
                    const SizedBox(height: 16),
                    const AppMarkdownEditor(
                      initialMode: AppMarkdownMode.split,
                      initialValue: '''## Release Notes v0.12.0

Shipped **Tier 2** product widgets with *Warm Obsidian* parity:
- `AppDiffViewer` & `AppLogViewer`
- `AppJsonInspector` & `AppKanbanBoard`
> Every painter is wrapped in `RepaintBoundary`.''',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // 7. AppSecretField
              _SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'AppSecretField (Vault & Desk)',
                      style: type.title.copyWith(color: colors.text),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Masked secret input with Reveal/Hide toggle, zero-width-jump Copy, key generator trigger, and live strength meter.',
                      style: type.body.copyWith(color: colors.textMuted),
                    ),
                    const SizedBox(height: 16),
                    AppSecretField(
                      label: 'Production Signing Key',
                      initialValue: 'zv_live_9f8a7b6c5d4e3f2a1b0c9d8e!',
                      showStrengthMeter: true,
                      onGenerate: () =>
                          'zv_live_${DateTime.now().millisecondsSinceEpoch}X9!kQ',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // 8. AppMediaTransport
              _SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'AppMediaTransport (Zylvani Media)',
                      style: type.title.copyWith(color: colors.text),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Playback transport bar with interactive waveform scrubber, tabular duration, speed cycle pill, mute toggle, and sync status badge.',
                      style: type.body.copyWith(color: colors.textMuted),
                    ),
                    const SizedBox(height: 16),
                    AppMediaTransport(
                      title: 'Studio Session — Master Take 04.wav',
                      subtitle: '48 kHz · 24-bit · Stereo',
                      duration: _mediaDuration,
                      position: _mediaPosition,
                      isPlaying: _mediaPlaying,
                      playbackSpeed: _mediaSpeed,
                      isMuted: _mediaMuted,
                      syncStatus: AppMediaSyncStatus.onDevice,
                      onPlayPause: () =>
                          setState(() => _mediaPlaying = !_mediaPlaying),
                      onSeek: (pos) => setState(() => _mediaPosition = pos),
                      onSpeedChanged: (spd) =>
                          setState(() => _mediaSpeed = spd),
                      onMuteToggled: () =>
                          setState(() => _mediaMuted = !_mediaMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Tier 3 Craft & Delight (v0.13.0)',
                      style: type.headline.copyWith(color: colors.text),
                    ),
                  ),
                  const AppBadge(label: 'v0.13.0', mono: true),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'High-craft interaction primitives: drag-and-keyboard sortable lists, @/# mention autocomplete, ? keyboard shortcut cheatsheet, WCAG-aware color picker, and before/after compare slider.',
                style: type.body.copyWith(color: colors.textMuted),
              ),
              const SizedBox(height: 16),
              _SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AppSortableList',
                      style: type.title.copyWith(color: colors.text),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Drag by the handle, use the compact up/down buttons, or focus a row and press Alt+Up / Alt+Down.',
                      style: type.body.copyWith(color: colors.textMuted),
                    ),
                    const SizedBox(height: 16),
                    AppSortableList<({String id, String title, String tag})>(
                      items: _sortableItems,
                      itemKey: (item, _) => ValueKey(item.id),
                      showMoveButtons: true,
                      onReorder: (oldIndex, newIndex) {
                        setState(() {
                          final moved = _sortableItems.removeAt(oldIndex);
                          _sortableItems.insert(newIndex, moved);
                        });
                      },
                      itemBuilder: (context, item, index, isDragging) {
                        return Row(
                          children: [
                            Text(
                              '${index + 1}.',
                              style: type.monoSm.copyWith(
                                color: colors.textSubtle,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                item.title,
                                style: type.body.copyWith(
                                  color: colors.text,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: AppBadge(label: item.tag, quiet: true),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AppMentionInput',
                      style: type.title.copyWith(color: colors.text),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _lastMention,
                      style: type.body.copyWith(color: colors.textMuted),
                    ),
                    const SizedBox(height: 14),
                    AppMentionInput(
                      label: 'Release note',
                      helperText:
                          'Try typing @aria or #build and press Enter or Tab.',
                      triggers: const [
                        AppMentionTrigger(
                          symbol: '@',
                          label: 'People',
                          options: [
                            AppMentionOption(
                              id: 'aria',
                              label: 'Aria Chen',
                              subtitle: 'Design Systems',
                            ),
                            AppMentionOption(
                              id: 'soren',
                              label: 'Soren Lind',
                              subtitle: 'Media Engine',
                            ),
                            AppMentionOption(
                              id: 'mina',
                              label: 'Mina Park',
                              subtitle: 'Build Control Plane',
                            ),
                          ],
                        ),
                        AppMentionTrigger(
                          symbol: '#',
                          label: 'References',
                          options: [
                            AppMentionOption(
                              id: 'build-142',
                              label: 'Context Compiler v2',
                              subtitle: 'Zylvani Build',
                              icon: Icons.tag_rounded,
                            ),
                            AppMentionOption(
                              id: 'desk-89',
                              label: 'Warm Obsidian v0.13',
                              subtitle: 'Zylvani Desk',
                              icon: Icons.tag_rounded,
                            ),
                          ],
                        ),
                      ],
                      onMentionSelected: (trigger, option) {
                        setState(() {
                          _lastMention =
                              'Inserted ${trigger.symbol}${option.handle} (${option.label})';
                        });
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AppShortcutCheatsheet',
                      style: type.title.copyWith(color: colors.text),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Responsive ? keyboard shortcut overlay with live search filter, FocusScope trapping, and Escape dismissal.',
                      style: type.body.copyWith(color: colors.textMuted),
                    ),
                    const SizedBox(height: 14),
                    AppButton(
                      label: 'Open Shortcut Cheatsheet',
                      icon: Icons.keyboard_rounded,
                      onPressed: () {
                        showAppShortcutCheatsheet(
                          context,
                          subtitle: 'Press Esc to close or type to filter.',
                          groups: const [
                            AppShortcutGroup(
                              title: 'Navigation',
                              icon: Icons.explore_outlined,
                              entries: [
                                AppShortcutEntry(
                                  label: 'Open command palette',
                                  keys: ['⌘', 'K'],
                                ),
                                AppShortcutEntry(
                                  label: 'Jump to workspace',
                                  keys: ['G', 'W'],
                                ),
                                AppShortcutEntry(
                                  label: 'Toggle sidebar',
                                  keys: ['⌘', 'B'],
                                ),
                              ],
                            ),
                            AppShortcutGroup(
                              title: 'Editing & Lists',
                              icon: Icons.tune_rounded,
                              entries: [
                                AppShortcutEntry(
                                  label: 'Move item up',
                                  keys: ['Alt', '↑'],
                                ),
                                AppShortcutEntry(
                                  label: 'Move item down',
                                  keys: ['Alt', '↓'],
                                ),
                                AppShortcutEntry(
                                  label: 'Show shortcuts',
                                  keys: ['?'],
                                ),
                              ],
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AppColorPicker',
                      style: type.title.copyWith(color: colors.text),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Curated Warm Obsidian token swatches, live-validated #RRGGBB input, WCAG contrast ratio badge, and zero-width-jump Copy Hex.',
                      style: type.body.copyWith(color: colors.textMuted),
                    ),
                    const SizedBox(height: 14),
                    AppColorPicker(
                      label: 'Accent token preview',
                      value: _pickedColor,
                      onChanged: (c) => setState(() => _pickedColor = c),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'AppCompareSlider',
                            style: type.title.copyWith(color: colors.text),
                          ),
                        ),
                        Text(
                          '${(_comparePosition * 100).round()}%',
                          style: type.monoSm.copyWith(
                            color: colors.textMuted,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Drag anywhere on the surface or focus and use ArrowLeft / ArrowRight / Home / End to scrub.',
                      style: type.body.copyWith(color: colors.textMuted),
                    ),
                    const SizedBox(height: 14),
                    AppCompareSlider(
                      position: _comparePosition,
                      onChanged: (v) => setState(() => _comparePosition = v),
                      beforeLabel: 'Wireframe',
                      afterLabel: 'Warm Obsidian',
                      height:
                          200 *
                          MediaQuery.textScalerOf(
                            context,
                          ).scale(1).clamp(1.0, 2.0),
                      before: Container(
                        color: colors.raised,
                        alignment: Alignment.center,
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.grid_4x4_rounded,
                              size: 32,
                              color: colors.textSubtle,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Draft Layout Blueprint',
                              style: type.label.copyWith(
                                color: colors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      after: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              colors.raised,
                              colors.accent.withValues(alpha: 0.28),
                            ],
                          ),
                        ),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.auto_awesome_rounded,
                              size: 32,
                              color: colors.accent,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Warm Obsidian Production Surface',
                              style: type.label.copyWith(color: colors.text),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const TelemetryShowcaseCard(),
              const SizedBox(height: 24),
              const TracingTelemetryShowcaseCard(),
              const SizedBox(height: 24),
              const OpsAnalyticsShowcaseCard(),
              const SizedBox(height: 24),
              const DeferredWidgetsShowcase(),
              const SizedBox(height: 24),
              const Primitives021To026Showcase(),
              const SizedBox(height: 24),
              const Primitives027Showcase(),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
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
      child: child,
    );
  }
}
