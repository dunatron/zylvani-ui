import 'package:flutter/material.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

/// Layouts & Overlays section: interactive split shell preview and live
/// triggers for [AppModalDialog], [AppSideDrawer], [AppToast], and
/// [AppCommandPalette].
class LayoutsOverlaysShowcaseSection extends StatefulWidget {
  const LayoutsOverlaysShowcaseSection({super.key});

  @override
  State<LayoutsOverlaysShowcaseSection> createState() =>
      _LayoutsOverlaysShowcaseSectionState();
}

class _LayoutsOverlaysShowcaseSectionState
    extends State<LayoutsOverlaysShowcaseSection> {
  String _selectedSplitItem = 'Project Alpha';

  void _openDrawer(BuildContext context, AppSideDrawerSide side) {
    showAppSideDrawer<void>(
      context: context,
      side: side,
      title: side == AppSideDrawerSide.right
          ? 'Inspector Drawer'
          : 'Navigation Drawer',
      subtitle: 'Canonical AppSideDrawer · Press Escape or tap scrim to close',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppTextField(label: 'Project Name', hint: 'Zylvani Build'),
          const SizedBox(height: 16),
          const AppTextField(
            label: 'Notes',
            hint: 'Drawer owns its own scroll surface and focus scope.',
            minLines: 3,
            maxLines: 3,
          ),
          const SizedBox(height: 16),
          for (int i = 1; i <= 6; i++)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text('Activity event #$i'),
              subtitle: const Text(
                'Scrolls independently of page behind scrim',
              ),
            ),
        ],
      ),
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          AppButton(
            label: 'Cancel',
            variant: AppButtonVariant.ghost,
            size: AppButtonSize.sm,
            onPressed: () => Navigator.of(context).pop(),
          ),
          const SizedBox(width: 8),
          AppButton(
            label: 'Save Changes',
            size: AppButtonSize.sm,
            onPressed: () {
              Navigator.of(context).pop();
              showAppToast(context: context, title: 'Drawer changes saved');
            },
          ),
        ],
      ),
    );
  }

  void _openDialog(BuildContext context) {
    showAppModalDialog<void>(
      context: context,
      title: 'Confirm Design System Release',
      body: const Text(
        'This canonical AppModalDialog adapts to full-screen on compact phones and returns keyboard focus to the trigger on close.',
      ),
      actions: [
        AppButton(
          label: 'Cancel',
          variant: AppButtonVariant.ghost,
          size: AppButtonSize.sm,
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
        AppButton(
          label: 'Publish v0.3.0',
          size: AppButtonSize.sm,
          onPressed: () {
            Navigator.of(context, rootNavigator: true).pop();
            showAppToast(context: context, title: 'Release dialog confirmed');
          },
        ),
      ],
    );
  }

  Future<void> _openCommandPalette(BuildContext context) async {
    final selected = await showAppCommandPalette(
      context: context,
      placeholder: 'Search sections and actions…',
      semanticsIdentifier: 'showcase-command-palette',
      recentItems: const [
        AppCommandItem(
          id: 'overview',
          label: 'Overview & Brand',
          icon: Icons.dashboard_outlined,
          group: 'Jump to',
        ),
      ],
      dataSource: const StaticAppCommandDataSource(
        groups: [
          AppCommandGroup(
            id: 'jump',
            title: 'Jump to',
            items: [
              AppCommandItem(
                id: 'overview',
                label: 'Overview & Brand',
                icon: Icons.dashboard_outlined,
                subtitle: 'Section',
              ),
              AppCommandItem(
                id: 'slivers',
                label: 'Sliver Design System',
                icon: Icons.view_stream_outlined,
                subtitle: 'Section',
              ),
            ],
          ),
          AppCommandGroup(
            id: 'actions',
            title: 'Actions',
            items: [
              AppCommandItem(
                id: 'export',
                label: 'Export ZylvaniThemeConfig',
                icon: AppIcons.code,
                shortcutKeys: ['⌘', 'E'],
              ),
            ],
          ),
        ],
      ),
    );
    if (selected == null || !context.mounted) return;
    showAppToast(context: context, title: 'Selected command: ${selected.id}');
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final radii = theme.radii;

    const splitItems = ['Project Alpha', 'Zylvani Build', 'Zylvani Desk'];

    return ZylvaniSliverPage(
      topPadding: 16,
      header: const ZylvaniSliverHeader(
        title: 'Layouts & Overlays',
        subtitle:
            'Hybrid desktop split shell preview and interactive triggers for dialogs, drawers, toasts, and command palette.',
      ),
      slivers: [
        ZylvaniSliverSection(
          title: 'Interactive Overlay Triggers',
          sticky: false,
          sliver: SliverToBoxAdapter(
            child: Container(
              padding: EdgeInsets.all(theme.card.padding),
              decoration: BoxDecoration(
                color: theme.card.backgroundColor,
                borderRadius: BorderRadius.circular(theme.card.radius),
                border: Border.all(color: theme.card.borderColor),
              ),
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  AppButton(
                    label: 'Open Right Drawer',
                    onPressed: () =>
                        _openDrawer(context, AppSideDrawerSide.right),
                  ),
                  AppButton(
                    label: 'Open Left Drawer',
                    variant: AppButtonVariant.secondary,
                    onPressed: () =>
                        _openDrawer(context, AppSideDrawerSide.left),
                  ),
                  AppButton(
                    label: 'Open AppModalDialog',
                    variant: AppButtonVariant.secondary,
                    onPressed: () => _openDialog(context),
                  ),
                  AppButton(
                    label: 'Show AppToast',
                    variant: AppButtonVariant.ghost,
                    onPressed: () => showAppToast(
                      context: context,
                      title: 'AppToast respects shell navigation insets',
                      actionLabel: 'Undo',
                      onAction: () {},
                    ),
                  ),
                  AppButton(
                    label: 'Command Palette (⌘K)',
                    variant: AppButtonVariant.ghost,
                    onPressed: () => _openCommandPalette(context),
                  ),
                ],
              ),
            ),
          ),
        ),
        ZylvaniSliverSection(
          title: 'Split Shell Preview',
          subtitle:
              'Fixed sidebar chrome + independent content & inspector panes',
          sticky: false,
          sliver: SliverToBoxAdapter(
            child: Container(
              height: 280,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(radii.md),
                border: Border.all(color: colors.border),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Mini sidebar
                  Container(
                    width: 188,
                    color: theme.shell.sidebarBackground,
                    padding: const EdgeInsets.all(12),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const ZylvaniLogo(size: 18),
                          const SizedBox(height: 16),
                          for (final item in splitItems)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: InkWell(
                                onTap: () =>
                                    setState(() => _selectedSplitItem = item),
                                borderRadius: BorderRadius.circular(radii.sm),
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _selectedSplitItem == item
                                        ? colors.raised
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(
                                      radii.sm,
                                    ),
                                  ),
                                  child: Text(
                                    item,
                                    style: type.label.copyWith(
                                      color: _selectedSplitItem == item
                                          ? colors.text
                                          : colors.textMuted,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  VerticalDivider(width: 1, color: colors.border),
                  // Content pane
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: LayoutBuilder(
                        builder: (context, paneConstraints) =>
                            SingleChildScrollView(
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  minHeight: paneConstraints.maxHeight,
                                ),
                                child: IntrinsicHeight(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _selectedSplitItem,
                                        style: type.title.copyWith(
                                          color: colors.text,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        'Hybrid shell: fixed sidebar chrome surrounds a ZylvaniSliverPage content surface. Below 720px, detail panes promote to ZylvaniDrawer full-screen sheets.',
                                        style: type.body.copyWith(
                                          color: colors.textMuted,
                                        ),
                                      ),
                                      const Spacer(),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: [
                                          AppButton(
                                            label: 'Inspect in Drawer',
                                            size: AppButtonSize.sm,
                                            variant: AppButtonVariant.secondary,
                                            onPressed: () => _openDrawer(
                                              context,
                                              AppSideDrawerSide.right,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
