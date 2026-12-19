import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../buttons/zylvani_interactive_surface.dart';
import 'lttb_downsample.dart';

/// Single facet value with occurrence count inside a [ZylvaniFacetGroup].
@immutable
class ZylvaniFacetValue {
  const ZylvaniFacetValue({
    required this.value,
    required this.count,
    this.label,
    this.tone = ZylvaniTelemetryTone.accent,
  });

  final String value;
  final int count;
  final String? label;
  final ZylvaniTelemetryTone tone;

  String get displayLabel => label ?? value;
}

/// Collapsible group of facet values inside [AppFacetRail].
@immutable
class ZylvaniFacetGroup {
  const ZylvaniFacetGroup({
    required this.id,
    required this.label,
    required this.values,
    this.initiallyExpanded = true,
    this.initialVisibleCount = 5,
  });

  final String id;
  final String label;
  final List<ZylvaniFacetValue> values;
  final bool initiallyExpanded;
  final int initialVisibleCount;
}

/// Collapsible telemetry facet filter rail with search input, proportional
/// count bars, quick `+` include and `-` exclude actions, active filter
/// indicators, and per-group "Show more" toggle.
class AppFacetRail extends StatefulWidget {
  const AppFacetRail({
    super.key,
    required this.groups,
    this.included = const <String, Set<String>>{},
    this.excluded = const <String, Set<String>>{},
    this.onInclude,
    this.onExclude,
    this.searchable = true,
    this.searchHint = 'Filter facets…',
    this.title = 'Facets',
    this.semanticsIdentifier,
  });

  final List<ZylvaniFacetGroup> groups;
  final Map<String, Set<String>> included;
  final Map<String, Set<String>> excluded;
  final void Function(String groupId, String value)? onInclude;
  final void Function(String groupId, String value)? onExclude;
  final bool searchable;
  final String searchHint;
  final String title;
  final String? semanticsIdentifier;

  @override
  State<AppFacetRail> createState() => _AppFacetRailState();
}

class _AppFacetRailState extends State<AppFacetRail> {
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _collapsedGroups = <String>{};
  final Set<String> _expandedCounts = <String>{};
  String _query = '';

  @override
  void initState() {
    super.initState();
    for (final g in widget.groups) {
      if (!g.initiallyExpanded) {
        _collapsedGroups.add(g.id);
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Color _resolveTone(ZylvaniTelemetryTone tone, ZylvaniSemanticColors colors) =>
      switch (tone) {
        ZylvaniTelemetryTone.neutral => colors.textMuted,
        ZylvaniTelemetryTone.info => colors.info,
        ZylvaniTelemetryTone.success => colors.success,
        ZylvaniTelemetryTone.warning => colors.warn,
        ZylvaniTelemetryTone.danger => colors.error,
        ZylvaniTelemetryTone.accent => colors.accent,
      };

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final q = _query.trim().toLowerCase();

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-facet-rail',
      label: widget.title,
      container: true,
      explicitChildNodes: true,
      child: Container(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.md),
          border: Border.all(color: colors.border),
        ),
        padding: const EdgeInsets.all(ZylvaniPrimitiveSpace.s3),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.title,
              style: type.label.copyWith(color: colors.text),
            ),
            if (widget.searchable) ...[
              const SizedBox(height: ZylvaniPrimitiveSpace.s2),
              ZylvaniTestSemantics(
                identifier: 'facet-rail-search',
                label: widget.searchHint,
                child: TextField(
                  controller: _searchController,
                  onChanged: (v) => setState(() => _query = v),
                  style: type.body.copyWith(fontSize: 13, color: colors.text),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: widget.searchHint,
                    hintStyle: type.caption.copyWith(color: colors.textSubtle),
                    prefixIcon: Icon(
                      Icons.filter_list_rounded,
                      size: 15,
                      color: colors.textMuted,
                    ),
                    prefixIconConstraints: const BoxConstraints(
                      minWidth: 30,
                      minHeight: 28,
                    ),
                    filled: true,
                    fillColor: colors.raised,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: ZylvaniPrimitiveSpace.s2,
                      vertical: ZylvaniPrimitiveSpace.s1,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(
                        ZylvaniPrimitiveRadius.sm,
                      ),
                      borderSide: BorderSide(color: colors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(
                        ZylvaniPrimitiveRadius.sm,
                      ),
                      borderSide: BorderSide(color: colors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(
                        ZylvaniPrimitiveRadius.sm,
                      ),
                      borderSide: BorderSide(color: colors.focusRing),
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: ZylvaniPrimitiveSpace.s2),
            for (final group in widget.groups)
              _buildGroup(context, group, q, colors, type),
          ],
        ),
      ),
    );
  }

  Widget _buildGroup(
    BuildContext context,
    ZylvaniFacetGroup group,
    String q,
    ZylvaniSemanticColors colors,
    ZylvaniTypography type,
  ) {
    final matching = q.isEmpty
        ? group.values
        : group.values
              .where(
                (v) =>
                    v.displayLabel.toLowerCase().contains(q) ||
                    v.value.toLowerCase().contains(q) ||
                    group.label.toLowerCase().contains(q),
              )
              .toList(growable: false);

    if (q.isNotEmpty && matching.isEmpty) {
      return const SizedBox.shrink();
    }

    final collapsed = _collapsedGroups.contains(group.id);
    final showAll = _expandedCounts.contains(group.id);
    final visible = showAll
        ? matching
        : matching.take(group.initialVisibleCount).toList(growable: false);
    final maxCount = matching.fold<int>(1, (m, v) => math.max(m, v.count));
    final incSet = widget.included[group.id] ?? const <String>{};
    final excSet = widget.excluded[group.id] ?? const <String>{};
    final activeCount = incSet.length + excSet.length;

    return Padding(
      padding: const EdgeInsets.only(bottom: ZylvaniPrimitiveSpace.s2),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ZylvaniInteractiveSurface(
            onTap: () {
              setState(() {
                if (collapsed) {
                  _collapsedGroups.remove(group.id);
                } else {
                  _collapsedGroups.add(group.id);
                }
              });
            },
            borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.xs),
            semanticLabel: '${group.label} facet group',
            semanticsIdentifier: 'facet-group-${group.id}',
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: ZylvaniPrimitiveSpace.s1,
              ),
              child: Row(
                children: [
                  Icon(
                    collapsed
                        ? Icons.chevron_right_rounded
                        : Icons.expand_more_rounded,
                    size: 16,
                    color: colors.textMuted,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      group.label,
                      style: type.label.copyWith(
                        fontSize: 12,
                        color: colors.text,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (activeCount > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: colors.accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(
                          ZylvaniPrimitiveRadius.pill,
                        ),
                      ),
                      child: Text(
                        '$activeCount',
                        style: type.mono.copyWith(
                          fontSize: 10,
                          color: colors.text,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (!collapsed) ...[
            for (final item in visible)
              _FacetValueRow(
                groupId: group.id,
                item: item,
                ratio: (item.count / maxCount).clamp(0.0, 1.0),
                isIncluded: incSet.contains(item.value),
                isExcluded: excSet.contains(item.value),
                barColor: _resolveTone(item.tone, colors),
                onInclude: widget.onInclude == null
                    ? null
                    : () => widget.onInclude!(group.id, item.value),
                onExclude: widget.onExclude == null
                    ? null
                    : () => widget.onExclude!(group.id, item.value),
              ),
            if (matching.length > group.initialVisibleCount)
              Align(
                alignment: Alignment.centerLeft,
                child: ZylvaniInteractiveSurface(
                  onTap: () {
                    setState(() {
                      if (showAll) {
                        _expandedCounts.remove(group.id);
                      } else {
                        _expandedCounts.add(group.id);
                      }
                    });
                  },
                  semanticLabel: showAll ? 'Show less' : 'Show more',
                  semanticsIdentifier: 'facet-more-${group.id}',
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: ZylvaniPrimitiveSpace.s1,
                      vertical: 2,
                    ),
                    child: Text(
                      showAll
                          ? 'Show less'
                          : 'Show ${matching.length - group.initialVisibleCount} more',
                      style: type.caption.copyWith(
                        color: colors.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _FacetValueRow extends StatelessWidget {
  const _FacetValueRow({
    required this.groupId,
    required this.item,
    required this.ratio,
    required this.isIncluded,
    required this.isExcluded,
    required this.barColor,
    required this.onInclude,
    required this.onExclude,
  });

  final String groupId;
  final ZylvaniFacetValue item;
  final double ratio;
  final bool isIncluded;
  final bool isExcluded;
  final Color barColor;
  final VoidCallback? onInclude;
  final VoidCallback? onExclude;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;

    final rowBg = isIncluded
        ? colors.infoBg
        : (isExcluded ? colors.errorBg : Colors.transparent);

    return Container(
      margin: const EdgeInsets.only(bottom: 3),
      padding: const EdgeInsets.symmetric(
        horizontal: ZylvaniPrimitiveSpace.s1,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: rowBg,
        borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.xs),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.displayLabel,
                  style: type.mono.copyWith(
                    fontSize: 12,
                    color: isExcluded ? colors.error : colors.text,
                    decoration:
                        isExcluded ? TextDecoration.lineThrough : null,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '${item.count}',
                style: type.mono.copyWith(
                  fontSize: 11,
                  color: colors.textMuted,
                ),
              ),
              if (onInclude != null) ...[
                const SizedBox(width: 4),
                ZylvaniInteractiveSurface(
                  onTap: onInclude,
                  borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.xs),
                  semanticLabel: 'Include ${item.displayLabel}',
                  semanticsIdentifier: 'facet-include-$groupId-${item.value}',
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: Icon(
                      Icons.add_rounded,
                      size: 14,
                      color: isIncluded ? colors.info : colors.textMuted,
                    ),
                  ),
                ),
              ],
              if (onExclude != null) ...[
                const SizedBox(width: 2),
                ZylvaniInteractiveSurface(
                  onTap: onExclude,
                  borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.xs),
                  semanticLabel: 'Exclude ${item.displayLabel}',
                  semanticsIdentifier: 'facet-exclude-$groupId-${item.value}',
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: Icon(
                      Icons.remove_rounded,
                      size: 14,
                      color: isExcluded ? colors.error : colors.textMuted,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 3),
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: SizedBox(
              height: 3,
              child: Stack(
                children: [
                  Container(color: colors.borderSubtle),
                  FractionallySizedBox(
                    widthFactor: ratio,
                    child: Container(
                      color: barColor.withValues(alpha: 0.65),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
