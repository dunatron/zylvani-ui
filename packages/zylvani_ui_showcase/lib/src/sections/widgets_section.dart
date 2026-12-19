import 'package:flutter/material.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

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
                              () => _lastMenuAction = 'Selected: Edit Configuration',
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
                              () => _lastMenuAction = 'Selected: Archive Workspace',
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
                          description: 'Release v0.8.0 is now serving 100% of traffic.',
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
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Shortcuts: ',
                            style: type.caption.copyWith(color: colors.textMuted),
                          ),
                          const SizedBox(width: 6),
                          const AppShortcutHint(keys: ['⌘', 'K']),
                          const SizedBox(width: 8),
                          const AppShortcutHint(keys: ['⇧', '⌘', 'P']),
                          const SizedBox(width: 8),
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
          title: 'Bento Metric Cards & Sparklines',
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
                      child: AppMetricCard(
                        label: 'Active Sessions',
                        value: '18,420',
                        delta: '+14.2%',
                        caption: 'Hover sparkline to scrub',
                        tone: AppSparklineTone.positive,
                        semanticsIdentifier: 'metric-active-sessions',
                        sparklineValues: const [
                          12400, 13100, 12950, 14200, 15100, 14800,
                          16300, 16900, 17400, 18420,
                        ],
                        sparklineFormatter: (v) => v.round().toString(),
                      ),
                    ),
                    SizedBox(
                      width: itemWidth,
                      child: AppMetricCard(
                        label: 'Median Latency',
                        value: '24 ms',
                        delta: '-8.4%',
                        caption: 'Global p50 edge response',
                        tone: AppSparklineTone.accent,
                        semanticsIdentifier: 'metric-latency',
                        sparklineValues: const [
                          34, 31, 33, 29, 28, 30, 27, 26, 25, 24,
                        ],
                        sparklineFormatter: (v) => '${v.round()} ms',
                      ),
                    ),
                    SizedBox(
                      width: itemWidth,
                      child: AppMetricCard(
                        label: 'Error Rate',
                        value: '0.18%',
                        delta: '+0.04%',
                        caption: '5xx responses (24h window)',
                        tone: AppSparklineTone.negative,
                        semanticsIdentifier: 'metric-error-rate',
                        sparklineValues: const [
                          0.11, 0.12, 0.10, 0.14, 0.13, 0.15, 0.19, 0.17, 0.16, 0.18,
                        ],
                        sparklineFormatter: (v) => '${v.toStringAsFixed(2)}%',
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
                  children: [
                    codeBlock,
                    const SizedBox(height: 14),
                    kvList,
                  ],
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
                          Row(
                            mainAxisSize: MainAxisSize.min,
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
                              const SizedBox(width: 12),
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

        // 6. Resizable Split Pane
        ZylvaniSliverSection(
          title: 'Resizable Split Pane',
          sticky: false,
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Drag the hairline divider handle — current ratio: ${(_splitRatio * 100).round()}% / ${((1 - _splitRatio) * 100).round()}%',
                  style: type.caption.copyWith(
                    color: colors.textMuted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 220,
                  child: AppSplitPane(
                    semanticsIdentifier: 'showcase-split-pane',
                    initialRatio: _splitRatio,
                    onRatioChanged: (r) => setState(() => _splitRatio = r),
                    left: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Explorer',
                            style: type.label.copyWith(
                              color: colors.text,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 10),
                          for (final item in const [
                            'app_command_palette.dart',
                            'app_sparkline.dart',
                            'app_split_pane.dart',
                            'app_toast.dart',
                          ])
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.description_outlined,
                                    size: 14,
                                    color: colors.textSubtle,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      item,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: type.monoSm.copyWith(
                                        color: colors.textMuted,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    right: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Inspector Preview',
                            style: type.label.copyWith(
                              color: colors.text,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Resize either side freely between 20% and 80%. The center handle widens and highlights with 180ms emphasized easing on hover and drag.',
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
              ],
            ),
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
