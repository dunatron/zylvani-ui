import 'package:flutter/material.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

/// Layouts & Overlays section: interactive split shell preview and live
/// triggers for [AppDialog], [ZylvaniDrawer], [ZylvaniToast], and
/// [ShellCommandPalette].
class LayoutsOverlaysShowcaseSection extends StatefulWidget {
  const LayoutsOverlaysShowcaseSection({super.key});

  @override
  State<LayoutsOverlaysShowcaseSection> createState() =>
      _LayoutsOverlaysShowcaseSectionState();
}

class _LayoutsOverlaysShowcaseSectionState
    extends State<LayoutsOverlaysShowcaseSection> {
  String _selectedSplitItem = 'Project Alpha';

  void _openDrawer(BuildContext context, ZylvaniDrawerSide side) {
    showZylvaniDrawer<void>(
      context: context,
      side: side,
      title: side == ZylvaniDrawerSide.right
          ? 'Inspector Drawer'
          : 'Navigation Drawer',
      subtitle:
          'Wired to ZylvaniDrawerTheme · Press Escape or tap scrim to close',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const TextField(
            decoration: InputDecoration(
              labelText: 'Project Name',
              hintText: 'Zylvani Build',
            ),
          ),
          const SizedBox(height: 16),
          const TextField(
            maxLines: 3,
            decoration: InputDecoration(
              labelText: 'Notes',
              hintText: 'Drawer owns its own scroll surface and focus scope.',
            ),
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
              showZylvaniToast(context, message: 'Drawer changes saved');
            },
          ),
        ],
      ),
    );
  }

  void _openDialog(BuildContext context) {
    showAppDialog<void>(
      context: context,
      title: 'Confirm Design System Release',
      body: const Text(
        'This canonical AppDialog adapts to full-screen on compact phones and returns keyboard focus to the trigger on close.',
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
            showZylvaniToast(context, message: 'Release dialog confirmed');
          },
        ),
      ],
    );
  }

  void _openCommandPalette(BuildContext context) {
    final zTheme = ZylvaniTheme.of(context);
    showDialog<void>(
      context: context,
      useRootNavigator: true,
      builder: (dialogContext) => ZylvaniTheme(
        data: zTheme,
        child: Theme(
          data: zTheme.toMaterialTheme(),
          child: Dialog(
            backgroundColor: Colors.transparent,
            elevation: 0,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560, maxHeight: 420),
              child: ShellCommandPalette(
                groups: const [
                  ShellPaletteGroup(
                    caption: 'Jump to',
                    items: [
                      ShellPaletteItem(
                        id: 'overview',
                        label: 'Overview & Brand',
                        icon: Icons.dashboard_outlined,
                        kind: ShellPaletteKind.jump,
                        trailing: 'Section',
                      ),
                      ShellPaletteItem(
                        id: 'slivers',
                        label: 'Sliver Design System',
                        icon: Icons.view_stream_outlined,
                        kind: ShellPaletteKind.jump,
                        trailing: 'Section',
                      ),
                    ],
                  ),
                  ShellPaletteGroup(
                    caption: 'Actions',
                    items: [
                      ShellPaletteItem(
                        id: 'export',
                        label: 'Export ZylvaniThemeConfig',
                        icon: AppIcons.code,
                        kind: ShellPaletteKind.action,
                        trailing: '⌘E',
                      ),
                    ],
                  ),
                ],
                onSelect: (id) {
                  Navigator.of(dialogContext).pop();
                  showZylvaniToast(context, message: 'Selected command: $id');
                },
              ),
            ),
          ),
        ),
      ),
    );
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
                        _openDrawer(context, ZylvaniDrawerSide.right),
                  ),
                  AppButton(
                    label: 'Open Left Drawer',
                    variant: AppButtonVariant.secondary,
                    onPressed: () =>
                        _openDrawer(context, ZylvaniDrawerSide.left),
                  ),
                  AppButton(
                    label: 'Open AppDialog',
                    variant: AppButtonVariant.secondary,
                    onPressed: () => _openDialog(context),
                  ),
                  AppButton(
                    label: 'Show ZylvaniToast',
                    variant: AppButtonVariant.ghost,
                    onPressed: () => showZylvaniToast(
                      context,
                      message: 'ZylvaniToast respects shell navigation insets',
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
                                              ZylvaniDrawerSide.right,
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
