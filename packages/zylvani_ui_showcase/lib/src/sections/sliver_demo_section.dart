import 'package:flutter/material.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

class _DemoComponentItem {
  const _DemoComponentItem({
    required this.id,
    required this.name,
    required this.category,
    required this.status,
    required this.summary,
  });

  final String id;
  final String name;
  final String category;
  final String status;
  final String summary;
}

const _demoItems = <_DemoComponentItem>[
  _DemoComponentItem(
    id: 'sliver-page',
    name: 'ZylvaniSliverPage',
    category: 'Slivers',
    status: 'Stable',
    summary:
        'Single CustomScrollView root with responsive gutters and max-width.',
  ),
  _DemoComponentItem(
    id: 'sliver-header',
    name: 'ZylvaniSliverHeader',
    category: 'Slivers',
    status: 'Stable',
    summary: 'Pinned page header with breadcrumbs, actions, and scroll border.',
  ),
  _DemoComponentItem(
    id: 'sliver-filter',
    name: 'ZylvaniSliverFilterBar',
    category: 'Slivers',
    status: 'Stable',
    summary:
        'Pinned search + chip bar that preserves TextField focus on scroll.',
  ),
  _DemoComponentItem(
    id: 'sliver-section',
    name: 'ZylvaniSliverSection',
    category: 'Slivers',
    status: 'Stable',
    summary: 'Sticky SliverMainAxisGroup section header with collapse support.',
  ),
  _DemoComponentItem(
    id: 'sliver-list',
    name: 'ZylvaniSliverList',
    category: 'Slivers',
    status: 'Stable',
    summary: 'Virtualized list with density gaps, dividers, and pagination.',
  ),
  _DemoComponentItem(
    id: 'sliver-grid',
    name: 'ZylvaniSliverCardGrid',
    category: 'Slivers',
    status: 'Stable',
    summary: 'Adaptive 1–4 column SliverGrid with mobile compact row fallback.',
  ),
  _DemoComponentItem(
    id: 'drawer',
    name: 'AppSideDrawer',
    category: 'Overlays',
    status: 'Stable',
    summary:
        'Smooth right/left overlay drawer with Escape dismiss and mobile sheet.',
  ),
  _DemoComponentItem(
    id: 'dialog',
    name: 'AppModalDialog',
    category: 'Overlays',
    status: 'Stable',
    summary:
        'Canonical modal dialog with focus return and fullscreen mobile mode.',
  ),
  _DemoComponentItem(
    id: 'palette',
    name: 'AppCommandPalette',
    category: 'Overlays',
    status: 'Stable',
    summary: 'Keyboard-driven command palette for quick jumps and actions.',
  ),
  _DemoComponentItem(
    id: 'button',
    name: 'AppButton',
    category: 'Controls',
    status: 'Stable',
    summary:
        'Primary, secondary, ghost, and danger actions with loading state.',
  ),
  _DemoComponentItem(
    id: 'table',
    name: 'AppDataTable',
    category: 'Controls',
    status: 'Stable',
    summary:
        'Priority-aware data table that adapts cleanly on narrow viewports.',
  ),
  _DemoComponentItem(
    id: 'toast',
    name: 'AppToast',
    category: 'Overlays',
    status: 'Stable',
    summary: 'Floating inverse toast inset past persistent shell navigation.',
  ),
];

/// Live interactive Sliver Design System demo showing all 7 sliver primitives
/// working together with real filtering, sticky sections, and Grid/List toggle.
class SliverDemoShowcaseSection extends StatefulWidget {
  const SliverDemoShowcaseSection({super.key});

  @override
  State<SliverDemoShowcaseSection> createState() =>
      _SliverDemoShowcaseSectionState();
}

class _SliverDemoShowcaseSectionState extends State<SliverDemoShowcaseSection> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String _selectedCategory = 'All';
  bool _gridMode = true;

  static const _categories = ['All', 'Slivers', 'Overlays', 'Controls'];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<_DemoComponentItem> get _filtered {
    final q = _query.trim().toLowerCase();
    return _demoItems.where((item) {
      final catOk =
          _selectedCategory == 'All' || item.category == _selectedCategory;
      final qOk =
          q.isEmpty ||
          item.name.toLowerCase().contains(q) ||
          item.summary.toLowerCase().contains(q) ||
          item.category.toLowerCase().contains(q);
      return catOk && qOk;
    }).toList();
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _selectedCategory = 'All';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final radii = theme.radii;
    final items = _filtered;

    final grouped = <String, List<_DemoComponentItem>>{};
    for (final item in items) {
      grouped.putIfAbsent(item.category, () => []).add(item);
    }

    return ZylvaniSliverPage(
      topPadding: 16,
      semanticsIdentifier: 'showcase-sliver-page',
      header: ZylvaniSliverHeader(
        title: 'Sliver Design System',
        semanticsIdentifier: 'showcase-sliver-header',
        subtitle:
            'Single CustomScrollView root with pinned header, focus-safe filter bar, sticky collapsible sections, adaptive grid, and virtualized list.',
        breadcrumbs: const [
          AppBreadcrumbItem(label: 'Design System'),
          AppBreadcrumbItem(label: 'Slivers'),
        ],
        actions: [
          AppButton(
            label: _gridMode ? 'Switch to List' : 'Switch to Grid',
            semanticsIdentifier: 'showcase-sliver-layout-toggle',
            size: AppButtonSize.sm,
            variant: AppButtonVariant.secondary,
            onPressed: () => setState(() => _gridMode = !_gridMode),
          ),
        ],
      ),
      filterBar: ZylvaniSliverFilterBar(
        semanticsIdentifier: 'showcase-sliver-filter',
        searchSemanticsIdentifier: 'showcase-sliver-search',
        searchController: _searchController,
        searchHint: 'Filter primitives…',
        onSearchChanged: (value) => setState(() => _query = value),
        filters: [
          AppSegmentedControl<String>(
            key: const ValueKey('sliver-category-segmented'),
            label: 'Filter primitives by category',
            semanticsIdentifier: 'showcase-sliver-category-tabs',
            selected: _selectedCategory,
            options: [
              for (final cat in _categories)
                AppSegmentedOption<String>(value: cat, label: cat),
            ],
            onChanged: (cat) => setState(() => _selectedCategory = cat),
          ),
        ],
        trailing: [
          AnimatedSwitcher(
            duration: context.zylvaniDuration(
              const Duration(milliseconds: 180),
            ),
            child: Text(
              '${items.length} of ${_demoItems.length}',
              key: ValueKey('sliver-count-${items.length}'),
              style: type.caption.copyWith(color: colors.textMuted),
            ),
          ),
        ],
      ),
      slivers: [
        if (items.isEmpty)
          ZylvaniSliverState.empty(
            title: 'No matching primitives',
            body:
                'No components matched "$_query" in $_selectedCategory. Clear filters to see the full catalog.',
            primaryLabel: 'Reset filters',
            onPrimary: _resetFilters,
          )
        else
          for (final entry in grouped.entries)
            ZylvaniSliverSection(
              title: entry.key,
              count: entry.value.length,
              subtitle: 'Sticky collapsible SliverMainAxisGroup',
              collapsible: true,
              sticky: true,
              sliver: _gridMode
                  ? ZylvaniSliverCardGrid<_DemoComponentItem>(
                      items: entry.value,
                      mainAxisExtent: 124,
                      mediumColumns: 2,
                      expandedColumns: 3,
                      largeColumns: 3,
                      itemBuilder: (context, item, _) => _DemoCard(item: item),
                      compactItemBuilder: (context, item, _) =>
                          _DemoListRow(item: item),
                    )
                  : ZylvaniSliverList<_DemoComponentItem>(
                      items: entry.value,
                      showDividers: true,
                      itemBuilder: (context, item, _) =>
                          _DemoListRow(item: item),
                    ),
            ),
        if (items.isNotEmpty)
          SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(radii.sm),
                border: Border.all(color: colors.border),
              ),
              child: Text(
                'Tip: Type in the search field and scroll — ZylvaniSliverFilterBar preserves input focus across scroll thresholds.',
                style: type.caption.copyWith(color: colors.textMuted),
              ),
            ),
          ),
      ],
    );
  }
}

class _DemoCard extends StatelessWidget {
  const _DemoCard({required this.item});

  final _DemoComponentItem item;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final card = theme.card;
    final isFlat = theme.config.surfaceStyle == ZylvaniSurfaceStyle.flat;
    final isElevated =
        theme.config.surfaceStyle == ZylvaniSurfaceStyle.elevated;

    return ZylvaniInteractiveSurface(
      onTap: () => showAppToast(
        context: context,
        title: '${item.name} · ${item.category}',
      ),
      showTopHighlight: true,
      borderRadius: BorderRadius.circular(card.radius),
      padding: EdgeInsets.all(card.padding * 0.75),
      restingColor: card.backgroundColor,
      hoverColor: colors.raised,
      restingBorderColor: isFlat ? Colors.transparent : card.borderColor,
      hoverBorderColor: colors.borderStrong,
      shadows: isElevated ? theme.elevation.e1 : const [],
      hoverShadows: theme.elevation.e1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: type.label.copyWith(
                    color: colors.text,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: colors.accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(theme.radii.xs),
                ),
                child: Text(
                  item.status,
                  style: type.caption.copyWith(color: colors.accent),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Text(
              item.summary,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: type.caption.copyWith(color: colors.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

class _DemoListRow extends StatelessWidget {
  const _DemoListRow({required this.item});

  final _DemoComponentItem item;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;

    return ZylvaniInteractiveSurface(
      onTap: () => showAppToast(
        context: context,
        title: '${item.name} · ${item.category}',
      ),
      borderRadius: BorderRadius.circular(theme.radii.sm),
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      restingColor: Colors.transparent,
      hoverColor: colors.surface,
      restingBorderColor: Colors.transparent,
      hoverBorderColor: colors.border,
      pressScale: 0.995,
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              item.name,
              style: type.label.copyWith(
                color: colors.text,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            flex: 4,
            child: Text(
              item.summary,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: type.body.copyWith(color: colors.textMuted),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            item.category,
            style: type.caption.copyWith(color: colors.accent),
          ),
        ],
      ),
    );
  }
}
