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

/// Controls & Data Display section: buttons matrix, inputs/forms, chips/badges,
/// [ZylvaniDataTable], [AppEmptyState], and [AppErrorState].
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
  String _selectedRole = 'Admin';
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
            'Buttons across variants/sizes/states, form inputs, chips & badges, ZylvaniDataTable, and canonical empty/error states.',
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
                  Text('Variants (md)', style: type.label.copyWith(color: colors.textMuted)),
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
                      const AppButton(
                        label: 'Disabled',
                        onPressed: null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text('Sizes', style: type.label.copyWith(color: colors.textMuted)),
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
                      SizedBox(
                        width: 260,
                        child: TextField(
                          decoration: const InputDecoration(
                            labelText: 'Workspace Slug',
                            hintText: 'zylvani-core',
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 220,
                        child: DropdownButtonFormField<String>(
                          initialValue: _selectedRole,
                          decoration: const InputDecoration(labelText: 'Role'),
                          items: const [
                            DropdownMenuItem(value: 'Admin', child: Text('Admin')),
                            DropdownMenuItem(value: 'Builder', child: Text('Builder')),
                            DropdownMenuItem(value: 'Viewer', child: Text('Viewer')),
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
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Switch(
                            value: _switchVal,
                            onChanged: (v) => setState(() => _switchVal = v),
                          ),
                          const SizedBox(width: 6),
                          Text('Strict token checks', style: type.body),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Checkbox(
                            value: _checkVal,
                            onChanged: (v) =>
                                setState(() => _checkVal = v ?? false),
                          ),
                          Text('Auto-sync presets', style: type.body),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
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
                final narrow = constraints.maxWidth < ZylvaniBreakpoints.compactMax;
                final emptyCard = _CardBox(
                  child: AppEmptyState(
                    title: 'No projects yet',
                    body:
                        'Create a workspace project to start compiling architecture context.',
                    primaryLabel: 'New Project',
                    onPrimary: () =>
                        showZylvaniToast(context, message: 'Create project tapped'),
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
