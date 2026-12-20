import 'package:flutter/material.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

class _SampleRow {
  const _SampleRow(this.name, this.owner, this.status, this.latencyMs);

  final String name;
  final String owner;
  final String status;
  final int latencyMs;
}

const _sampleRows = [
  _SampleRow('desk-api', 'Platform', 'Healthy', 42),
  _SampleRow('build-compiler', 'Core', 'Healthy', 18),
  _SampleRow('media-transcoder', 'Media', 'Degraded', 184),
  _SampleRow('vault-kms', 'Security', 'Healthy', 9),
];

/// Controls & Data Display section: buttons matrix, expanded Warm Obsidian
/// input types, chips/badges, new widgets showcase (accordion, avatars,
/// breadcrumbs, pagination, progress, banners, skeletons, stepper),
/// [ZylvaniDataTable], and canonical empty/error states.
class ControlsDataShowcaseSection extends StatefulWidget {
  const ControlsDataShowcaseSection({super.key});

  @override
  State<ControlsDataShowcaseSection> createState() =>
      _ControlsDataShowcaseSectionState();
}

class _ControlsDataShowcaseSectionState
    extends State<ControlsDataShowcaseSection> {
  bool _switchVal = true;
  bool _checkVal = true;
  bool _auditAlerts = true;
  bool _strictMode = false;
  String _selectedRole = 'Admin';
  String _selectedRegion = 'ap-southeast-2';
  String _deployStrategy = 'canary';
  int _replicas = 3;
  double _rateLimit = 65;
  DateTime? _releaseDate = DateTime(2026, 12, 20);
  List<String> _tags = const ['design-system', 'warm-obsidian', 'v0.7'];
  int _currentPage = 3;
  int _currentStep = 1;
  bool _bannerVisible = true;
  double _progress = 0.72;
  final Set<String> _selectedChips = {'Mono', 'Slivers'};
  final Set<int> _selectedTableRows = {0};

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final card = theme.card;

    return ZylvaniSliverPage(
      topPadding: 16,
      header: const ZylvaniSliverHeader(
        title: 'Controls & Data Display',
        subtitle:
            'Buttons, Warm Obsidian input suite, navigation & feedback widgets, ZylvaniDataTable, and canonical states.',
      ),
      slivers: [
        ZylvaniSliverSection(
          title: 'Buttons Matrix',
          sticky: false,
          sliver: SliverToBoxAdapter(
            child: _CardBox(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Variants (md)',
                    style: type.label.copyWith(color: colors.textMuted),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      AppButton(
                        label: 'Primary',
                        variant: AppButtonVariant.primary,
                        onPressed: () {},
                      ),
                      AppButton(
                        label: 'Secondary',
                        variant: AppButtonVariant.secondary,
                        onPressed: () {},
                      ),
                      AppButton(
                        label: 'Ghost',
                        variant: AppButtonVariant.ghost,
                        onPressed: () {},
                      ),
                      AppButton(
                        label: 'Danger',
                        variant: AppButtonVariant.danger,
                        onPressed: () {},
                      ),
                      AppButton(
                        label: 'Loading',
                        loading: true,
                        onPressed: () {},
                      ),
                      const AppButton(label: 'Disabled', onPressed: null),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Sizes',
                    style: type.label.copyWith(color: colors.textMuted),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      AppButton(
                        label: 'Small',
                        size: AppButtonSize.sm,
                        onPressed: () {},
                      ),
                      AppButton(
                        label: 'Medium',
                        size: AppButtonSize.md,
                        onPressed: () {},
                      ),
                      AppButton(
                        label: 'Large',
                        size: AppButtonSize.lg,
                        onPressed: () {},
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        ZylvaniSliverSection(
          title: 'Inputs, Forms & Chips',
          subtitle:
              'Password, multi-line text area, searchable select, date picker, tag input, stepper, slider, radios, and toggle tiles.',
          sticky: false,
          sliver: SliverToBoxAdapter(
            child: _CardBox(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: [
                      const SizedBox(
                        width: 260,
                        child: TextField(
                          decoration: InputDecoration(
                            labelText: 'Workspace Slug',
                            hintText: 'zylvani-core',
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 260,
                        child: AppPasswordField(
                          label: 'API Secret',
                          hint: 'Enter passphrase',
                          showStrengthIndicator: true,
                          helperText: 'Use 12+ chars for strong rating',
                          semanticsIdentifier: 'showcase-password-field',
                        ),
                      ),
                      SizedBox(
                        width: 240,
                        child: AppSelect<String>(
                          label: 'Deployment Region',
                          value: _selectedRegion,
                          searchable: true,
                          semanticsIdentifier: 'showcase-select-region',
                          options: const [
                            AppSelectOption(
                              value: 'ap-southeast-2',
                              label: 'Sydney (ap-southeast-2)',
                              subtitle: '14ms latency',
                              icon: Icons.public_rounded,
                            ),
                            AppSelectOption(
                              value: 'us-west-2',
                              label: 'Oregon (us-west-2)',
                              subtitle: '118ms latency',
                              icon: Icons.public_rounded,
                            ),
                            AppSelectOption(
                              value: 'eu-central-1',
                              label: 'Frankfurt (eu-central-1)',
                              subtitle: '230ms latency',
                              icon: Icons.public_rounded,
                            ),
                          ],
                          onChanged: (v) => setState(() => _selectedRegion = v),
                        ),
                      ),
                      SizedBox(
                        width: 220,
                        child: AppDatePickerField(
                          label: 'Target Release Date',
                          value: _releaseDate,
                          semanticsIdentifier: 'showcase-date-picker',
                          onChanged: (d) => setState(() => _releaseDate = d),
                        ),
                      ),
                      SizedBox(
                        width: 220,
                        child: DropdownButtonFormField<String>(
                          initialValue: _selectedRole,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Role'),
                          items: const [
                            DropdownMenuItem(
                              value: 'Admin',
                              child: Text('Admin'),
                            ),
                            DropdownMenuItem(
                              value: 'Builder',
                              child: Text('Builder'),
                            ),
                            DropdownMenuItem(
                              value: 'Viewer',
                              child: Text('Viewer'),
                            ),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _selectedRole = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: [
                      SizedBox(
                        width: 340,
                        child: AppTextArea(
                          label: 'Release Notes',
                          hint: 'Summarize what changed in this build...',
                          helperText: 'Shown in deployment audit log',
                          maxLength: 280,
                          semanticsIdentifier: 'showcase-text-area',
                        ),
                      ),
                      SizedBox(
                        width: 340,
                        child: AppTagInput(
                          label: 'Labels',
                          tags: _tags,
                          helperText:
                              'Press Enter or comma to add, Backspace to remove',
                          semanticsIdentifier: 'showcase-tag-input',
                          onChanged: (next) => setState(() => _tags = next),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 24,
                    runSpacing: 16,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      AppNumberStepper(
                        label: 'Worker Replicas',
                        value: _replicas,
                        min: 1,
                        max: 16,
                        suffix: 'x',
                        semanticsIdentifier: 'showcase-number-stepper',
                        onChanged: (v) => setState(() => _replicas = v),
                      ),
                      SizedBox(
                        width: 280,
                        child: AppSlider(
                          label: 'Rate Limit Budget',
                          value: _rateLimit,
                          min: 10,
                          max: 100,
                          valueFormatter: (v) => '${v.round()} req/s',
                          semanticsIdentifier: 'showcase-slider',
                          onChanged: (v) => setState(() => _rateLimit = v),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 24,
                    runSpacing: 16,
                    children: [
                      SizedBox(
                        width: 300,
                        child: AppRadioList<String>(
                          label: 'Rollout Strategy',
                          value: _deployStrategy,
                          semanticsIdentifier: 'showcase-radio-group',
                          options: const [
                            AppRadioOption(
                              value: 'canary',
                              label: 'Canary (10% traffic)',
                              subtitle: 'Auto-promotes after 5m healthy',
                            ),
                            AppRadioOption(
                              value: 'blue-green',
                              label: 'Blue / Green',
                              subtitle: 'Instant cutover with warm standby',
                            ),
                            AppRadioOption(
                              value: 'rolling',
                              label: 'Rolling Update',
                              subtitle: 'Zero-downtime batch replacement',
                            ),
                          ],
                          onChanged: (v) => setState(() => _deployStrategy = v),
                        ),
                      ),
                      SizedBox(
                        width: 320,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AppSwitchTile(
                              title: 'Strict token checks',
                              subtitle: 'Enforce 50/50 WCAG AA contrast in CI',
                              value: _switchVal,
                              semanticsIdentifier: 'showcase-switch-tile',
                              onChanged: (v) => setState(() => _switchVal = v),
                            ),
                            AppSwitchTile(
                              title: 'Zero-latency audit alerts',
                              subtitle: 'Stream policy events to live console',
                              value: _auditAlerts,
                              onChanged: (v) =>
                                  setState(() => _auditAlerts = v),
                            ),
                            const SizedBox(height: 4),
                            AppCheckboxTile(
                              title: 'Auto-sync presets',
                              subtitle:
                                  'Propagate theme updates across workspaces',
                              value: _checkVal,
                              semanticsIdentifier: 'showcase-checkbox-tile',
                              onChanged: (v) => setState(() => _checkVal = v),
                            ),
                            AppCheckboxTile(
                              title: 'Require signed releases',
                              value: _strictMode,
                              onChanged: (v) => setState(() => _strictMode = v),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final tag in ['Mono', 'Slivers', 'DTCG', 'WCAG AA'])
                        AppSelectableChip(
                          key: ValueKey('controls-chip-$tag'),
                          semanticsIdentifier:
                              'showcase-chip-${tag.toLowerCase().replaceAll(' ', '-')}',
                          label: Text(tag),
                          selected: _selectedChips.contains(tag),
                          onSelected: (sel) => setState(() {
                            if (sel) {
                              _selectedChips.add(tag);
                            } else {
                              _selectedChips.remove(tag);
                            }
                          }),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        ZylvaniSliverSection(
          title: 'Navigation, Feedback & Surfaces',
          subtitle:
              'Breadcrumb, stepper, pagination, avatars, banners, progress bars, accordion, and skeletons.',
          sticky: false,
          sliver: SliverToBoxAdapter(
            child: _CardBox(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Breadcrumb',
                    style: type.labelSm.copyWith(color: colors.textMuted),
                  ),
                  const SizedBox(height: 6),
                  AppBreadcrumb(
                    semanticsIdentifier: 'showcase-breadcrumb',
                    segments: [
                      AppBreadcrumbSegment(
                        label: 'Workspace',
                        icon: Icons.workspaces_outline,
                        onTap: () => showZylvaniToast(
                          context,
                          message: 'Navigated to Workspace',
                        ),
                      ),
                      AppBreadcrumbSegment(
                        label: 'Design System',
                        onTap: () => showZylvaniToast(
                          context,
                          message: 'Navigated to Design System',
                        ),
                      ),
                      const AppBreadcrumbSegment(label: 'Components v0.7'),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Multi-step Stepper',
                    style: type.labelSm.copyWith(color: colors.textMuted),
                  ),
                  const SizedBox(height: 8),
                  AppStepper(
                    currentStep: _currentStep,
                    semanticsIdentifier: 'showcase-stepper',
                    onStepTapped: (i) => setState(() => _currentStep = i),
                    steps: const [
                      AppStep(title: 'Configure', subtitle: 'Tokens & presets'),
                      AppStep(title: 'Verify', subtitle: 'WCAG AA checks'),
                      AppStep(title: 'Release', subtitle: 'Tag & deploy'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      AppButton(
                        label: 'Prev Step',
                        size: AppButtonSize.sm,
                        variant: AppButtonVariant.ghost,
                        onPressed: _currentStep > 0
                            ? () => setState(() => _currentStep--)
                            : null,
                      ),
                      AppButton(
                        label: 'Next Step',
                        size: AppButtonSize.sm,
                        variant: AppButtonVariant.secondary,
                        onPressed: _currentStep < 2
                            ? () => setState(() => _currentStep++)
                            : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Pagination',
                    style: type.labelSm.copyWith(color: colors.textMuted),
                  ),
                  const SizedBox(height: 8),
                  AppPagination(
                    currentPage: _currentPage,
                    totalPages: 12,
                    semanticsIdentifier: 'showcase-pagination',
                    onPageChanged: (p) => setState(() => _currentPage = p),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Avatars & Avatar Group',
                    style: type.labelSm.copyWith(color: colors.textMuted),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 16,
                    runSpacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: const [
                      AppAvatar(
                        initials: 'TR',
                        size: AppAvatarSize.sm,
                        status: AppAvatarStatus.online,
                      ),
                      AppAvatar(
                        initials: 'ZV',
                        size: AppAvatarSize.md,
                        status: AppAvatarStatus.busy,
                      ),
                      AppAvatar(
                        icon: Icons.bolt_rounded,
                        size: AppAvatarSize.lg,
                        status: AppAvatarStatus.away,
                      ),
                      AppAvatarGroup(
                        maxVisible: 4,
                        avatars: [
                          AppAvatar(
                            initials: 'AL',
                            status: AppAvatarStatus.online,
                          ),
                          AppAvatar(initials: 'MK'),
                          AppAvatar(initials: 'JR'),
                          AppAvatar(initials: 'SP'),
                          AppAvatar(initials: 'DT'),
                          AppAvatar(initials: 'CN'),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Progress Bars',
                    style: type.labelSm.copyWith(color: colors.textMuted),
                  ),
                  const SizedBox(height: 8),
                  AppProgressBar(
                    label: 'Artifact compilation',
                    value: _progress,
                    tone: AppProgressBarTone.accent,
                    semanticsIdentifier: 'showcase-progress-bar',
                  ),
                  const SizedBox(height: 10),
                  const AppProgressBar(
                    label: 'Syncing edge nodes',
                    value: null,
                    tone: AppProgressBarTone.success,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Progress rings & connection',
                    style: type.labelSm.copyWith(color: colors.textMuted),
                  ),
                  const SizedBox(height: 8),
                  const Wrap(
                    spacing: 16,
                    runSpacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      AppProgressRing(
                        value: 0.72,
                        caption: 'Encode',
                        semanticsIdentifier: 'showcase-progress-ring',
                      ),
                      AppProgressRing(
                        caption: 'Indexing',
                        tone: AppProgressRingTone.success,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  AppConnectionBanner(
                    status: AppConnectionStatus.reconnecting,
                    detail: 'Live tail paused while the socket recovers.',
                    onRetry: () {},
                    semanticsIdentifier: 'showcase-connection-banner',
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      AppButton(
                        label: '25%',
                        size: AppButtonSize.sm,
                        variant: AppButtonVariant.ghost,
                        onPressed: () => setState(() => _progress = 0.25),
                      ),
                      AppButton(
                        label: '72%',
                        size: AppButtonSize.sm,
                        variant: AppButtonVariant.ghost,
                        onPressed: () => setState(() => _progress = 0.72),
                      ),
                      AppButton(
                        label: '100%',
                        size: AppButtonSize.sm,
                        variant: AppButtonVariant.ghost,
                        onPressed: () => setState(() => _progress = 1.0),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Banners',
                    style: type.labelSm.copyWith(color: colors.textMuted),
                  ),
                  const SizedBox(height: 8),
                  if (_bannerVisible) ...[
                    AppBanner(
                      tone: AppBannerTone.info,
                      title: 'Unified sliding-pill motion enabled',
                      body:
                          'Tabs, segmented controls, and pagination now share the 220ms emphasized curve.',
                      actionLabel: 'Inspect',
                      onAction: () => showZylvaniToast(
                        context,
                        message: 'Inspecting motion tokens',
                      ),
                      onDismiss: () => setState(() => _bannerVisible = false),
                      semanticsIdentifier: 'showcase-banner-info',
                    ),
                    const SizedBox(height: 8),
                  ] else ...[
                    AppButton(
                      label: 'Restore Info Banner',
                      size: AppButtonSize.sm,
                      variant: AppButtonVariant.secondary,
                      onPressed: () => setState(() => _bannerVisible = true),
                    ),
                    const SizedBox(height: 8),
                  ],
                  const AppBanner(
                    tone: AppBannerTone.success,
                    title: 'All 50 WCAG AA contrast pairs verified',
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Accordion',
                    style: type.labelSm.copyWith(color: colors.textMuted),
                  ),
                  const SizedBox(height: 8),
                  AppAccordion(
                    semanticsIdentifier: 'showcase-accordion',
                    items: [
                      AppAccordionItem(
                        title: 'Warm Obsidian surface hierarchy',
                        subtitle: 'Borderless bento layers and tonal pills',
                        initiallyExpanded: true,
                        body: Text(
                          'Every interactive control uses subtle translucent hover fills, zero harsh focus outlines on pointer clicks, and constant 500-weight labels.',
                          style: type.body.copyWith(color: colors.textMuted),
                        ),
                      ),
                      AppAccordionItem(
                        title: 'Accessibility & keyboard navigation',
                        subtitle:
                            'True :focus-visible ring via ZylvaniFocusVisibility',
                        body: Text(
                          'Press Tab or Arrow keys to reveal the crisp 2px focus ring; pointer clicks automatically suppress focus outlines.',
                          style: type.body.copyWith(color: colors.textMuted),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Skeleton Loaders',
                    style: type.labelSm.copyWith(color: colors.textMuted),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: const [
                      AppSkeleton.circle(size: 36),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppSkeleton.line(width: 180, height: 12),
                            SizedBox(height: 8),
                            AppSkeleton.line(width: 260, height: 10),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        ZylvaniSliverSection(
          title: 'ZylvaniDataTable',
          count: _sampleRows.length,
          sticky: false,
          sliver: SliverToBoxAdapter(
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: card.backgroundColor,
                borderRadius: BorderRadius.circular(card.radius),
                border: Border.all(color: card.borderColor),
              ),
              child: ZylvaniDataTable<_SampleRow>(
                rows: _sampleRows,
                selected: _selectedTableRows,
                onSelect: (index, checked) => setState(() {
                  if (checked) {
                    _selectedTableRows.add(index);
                  } else {
                    _selectedTableRows.remove(index);
                  }
                }),
                columns: [
                  ZylvaniColumn<_SampleRow>(
                    label: 'Service',
                    priority: ZylvaniColumnPriority.primary,
                    flex: 2,
                    cell: (context, row) => Text(
                      row.name,
                      style: type.label.copyWith(color: colors.text),
                    ),
                  ),
                  ZylvaniColumn<_SampleRow>(
                    label: 'Team',
                    cell: (context, row) => Text(
                      row.owner,
                      style: type.body.copyWith(color: colors.textMuted),
                    ),
                  ),
                  ZylvaniColumn<_SampleRow>(
                    label: 'Status',
                    cell: (context, row) => Text(
                      row.status,
                      style: type.label.copyWith(
                        color: row.status == 'Healthy'
                            ? colors.success
                            : colors.warn,
                      ),
                    ),
                  ),
                  ZylvaniColumn<_SampleRow>(
                    label: 'p95 (ms)',
                    numeric: true,
                    priority: ZylvaniColumnPriority.key,
                    cell: (context, row) => Text(
                      '${row.latencyMs} ms',
                      style: type.monoSm.copyWith(color: colors.text),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        ZylvaniSliverSection(
          title: 'Empty & Error States',
          sticky: false,
          sliver: SliverToBoxAdapter(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final narrow =
                    constraints.maxWidth < ZylvaniBreakpoints.compactMax;
                final emptyCard = _CardBox(
                  child: AppEmptyState(
                    title: 'No projects yet',
                    body:
                        'Create a workspace project to start compiling architecture context.',
                    primaryLabel: 'New Project',
                    onPrimary: () => showZylvaniToast(
                      context,
                      message: 'Create project tapped',
                    ),
                  ),
                );
                final errorCard = _CardBox(
                  child: AppErrorState(
                    title: 'Could not load deployments',
                    body:
                        'The control plane timed out after 10 seconds. Try again or check status.',
                    onRetry: () =>
                        showZylvaniToast(context, message: 'Retrying request…'),
                  ),
                );

                if (narrow) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      emptyCard,
                      const SizedBox(height: 12),
                      errorCard,
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: emptyCard),
                    const SizedBox(width: 16),
                    Expanded(child: errorCard),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _CardBox extends StatelessWidget {
  const _CardBox({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final card = theme.card;
    return Container(
      padding: EdgeInsets.all(card.padding),
      decoration: BoxDecoration(
        color: card.backgroundColor,
        borderRadius: BorderRadius.circular(card.radius),
        border: theme.config.surfaceStyle == ZylvaniSurfaceStyle.flat
            ? null
            : Border.all(color: card.borderColor),
        boxShadow: theme.config.surfaceStyle == ZylvaniSurfaceStyle.elevated
            ? theme.elevation.e1
            : const [],
      ),
      child: child,
    );
  }
}
