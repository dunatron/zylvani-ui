import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../badges/app_avatar.dart';
import '../buttons/zylvani_interactive_surface.dart';
import 'app_chart_state.dart';

/// Semantic tone for an [AppTimelineEntry] status node.
enum AppTimelineTone { neutral, info, success, warning, danger, accent }

/// Single chronological event inside [AppActivityTimeline].
@immutable
class AppTimelineEntry {
  const AppTimelineEntry({
    required this.id,
    required this.title,
    required this.timestamp,
    this.description,
    this.actorName,
    this.actorInitials,
    this.tone = AppTimelineTone.neutral,
    this.filledNode = true,
    this.metadataTags = const <String>[],
    this.semanticsIdentifier,
  });

  final String id;
  final String title;
  final String timestamp;
  final String? description;
  final String? actorName;
  final String? actorInitials;
  final AppTimelineTone tone;
  final bool filledNode;
  final List<String> metadataTags;
  final String? semanticsIdentifier;
}

/// Vertical chronological activity feed with semantic status nodes, crisp
/// hairline rail, optional actor [AppAvatar], tabular timestamps, and subtle
/// metadata pills.
class AppActivityTimeline extends StatelessWidget {
  const AppActivityTimeline({
    super.key,
    required this.entries,
    this.breadcrumbMode = false,
    this.semanticsIdentifier,
    this.loading = false,
    this.error,
    this.onRetry,
    this.emptyTitle,
    this.emptyBody,
  });

  final List<AppTimelineEntry> entries;

  /// When true, renders compact single-line telemetry breadcrumbs (tabular
  /// timestamp, tone/category badge, message, and expandable metadata).
  final bool breadcrumbMode;

  final String? semanticsIdentifier;

  /// Cold-load placeholder. When true, the plot is replaced by the shared
  /// chart skeleton and empty/error data is ignored.
  final bool loading;

  /// Recoverable failure copy. When non-null, the plot is replaced by the
  /// shared chart error state.
  final String? error;

  /// Retry for [error].
  final VoidCallback? onRetry;

  /// Overrides the default empty title.
  final String? emptyTitle;

  /// Overrides the default empty body.
  final String? emptyBody;

  @override
  Widget build(BuildContext context) {
    // One reserved row keeps an empty timeline the same height as a
    // single-entry ready timeline. Extra entries grow the ready chart.
    final layoutEntries = entries.isEmpty
        ? const [
            AppTimelineEntry(id: 'reserve', title: 'Event', timestamp: '00:00'),
          ]
        : entries;
    final placeholder = AppChartStateView.maybe(
      loading: loading,
      error: error,
      empty: entries.isEmpty,
      height: 72,
      emptyTitle: emptyTitle ?? 'No activity',
      emptyBody: emptyBody ?? 'Events will appear here as they happen.',
      onRetry: onRetry,
      semanticsIdentifier: semanticsIdentifier,
    );
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final isDark = theme.brightness == Brightness.dark;

    Color toneColor(AppTimelineTone tone) => switch (tone) {
      AppTimelineTone.neutral => colors.textMuted,
      AppTimelineTone.info => colors.info,
      AppTimelineTone.success => colors.success,
      AppTimelineTone.warning => colors.warn,
      AppTimelineTone.danger => colors.error,
      AppTimelineTone.accent => colors.accent,
    };

    return ZylvaniTestSemantics(
      identifier: semanticsIdentifier ?? 'app-activity-timeline',
      label: 'Activity timeline',
      container: true,
      explicitChildNodes: true,
      child: placeholder != null
          ? AppChartStateView.holdSize(
              ready: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < layoutEntries.length; i++)
                    breadcrumbMode
                        ? _BreadcrumbRow(
                            entry: layoutEntries[i],
                            nodeColor: toneColor(layoutEntries[i].tone),
                            colors: colors,
                            type: type,
                          )
                        : _TimelineRow(
                            entry: layoutEntries[i],
                            nodeColor: toneColor(layoutEntries[i].tone),
                            isLast: i == layoutEntries.length - 1,
                            colors: colors,
                            type: type,
                            isDark: isDark,
                          ),
                ],
              ),
              placeholder: placeholder,
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < entries.length; i++)
                  breadcrumbMode
                      ? _BreadcrumbRow(
                          entry: entries[i],
                          nodeColor: toneColor(entries[i].tone),
                          colors: colors,
                          type: type,
                        )
                      : _TimelineRow(
                          entry: entries[i],
                          nodeColor: toneColor(entries[i].tone),
                          isLast: i == entries.length - 1,
                          colors: colors,
                          type: type,
                          isDark: isDark,
                        ),
              ],
            ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.entry,
    required this.nodeColor,
    required this.isLast,
    required this.colors,
    required this.type,
    required this.isDark,
  });

  final AppTimelineEntry entry;
  final Color nodeColor;
  final bool isLast;
  final ZylvaniSemanticColors colors;
  final ZylvaniTypography type;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return ZylvaniTestSemantics(
      identifier: entry.semanticsIdentifier ?? 'timeline-entry-${entry.id}',
      label: '${entry.title}, ${entry.timestamp}',
      container: true,
      explicitChildNodes: true,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Node + vertical hairline rail
            SizedBox(
              width: 24,
              child: Column(
                children: [
                  const SizedBox(height: 5),
                  Container(
                    width: 11,
                    height: 11,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: entry.filledNode ? nodeColor : colors.surface,
                      border: Border.all(
                        color: nodeColor,
                        width: entry.filledNode ? 0 : 2,
                      ),
                    ),
                  ),
                  if (!isLast)
                    Expanded(
                      child: Container(
                        width: 1,
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        color: colors.borderSubtle,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            // Entry content
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: isLast ? 0 : 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        if (entry.actorInitials != null) ...[
                          AppAvatar(
                            initials: entry.actorInitials,
                            size: AppAvatarSize.sm,
                            semanticLabel: entry.actorName,
                          ),
                          const SizedBox(width: 8),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                entry.title,
                                style: type.body.copyWith(
                                  color: colors.text,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              if (entry.actorName != null)
                                Text(
                                  entry.actorName!,
                                  style: type.caption.copyWith(
                                    color: colors.textSubtle,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            entry.timestamp,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: type.caption.copyWith(
                              color: colors.textSubtle,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (entry.description != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        entry.description!,
                        style: type.caption.copyWith(
                          color: colors.textMuted,
                          height: 1.45,
                        ),
                      ),
                    ],
                    if (entry.metadataTags.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final tag in entry.metadataTags)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: colors.raised,
                                borderRadius: BorderRadius.circular(
                                  ZylvaniPrimitiveRadius.pill,
                                ),
                                border: Border.all(
                                  color: isDark
                                      ? Colors.transparent
                                      : colors.borderSubtle,
                                ),
                              ),
                              child: Text(
                                tag,
                                style: type.monoSm.copyWith(
                                  fontSize: 11,
                                  color: colors.textMuted,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BreadcrumbRow extends StatefulWidget {
  const _BreadcrumbRow({
    required this.entry,
    required this.nodeColor,
    required this.colors,
    required this.type,
  });

  final AppTimelineEntry entry;
  final Color nodeColor;
  final ZylvaniSemanticColors colors;
  final ZylvaniTypography type;

  @override
  State<_BreadcrumbRow> createState() => _BreadcrumbRowState();
}

class _BreadcrumbRowState extends State<_BreadcrumbRow> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final colors = widget.colors;
    final type = widget.type;
    final hasDetails =
        (entry.description != null && entry.description!.isNotEmpty) ||
        entry.metadataTags.isNotEmpty;
    final category = entry.actorName ?? entry.tone.name;

    return ZylvaniTestSemantics(
      identifier: entry.semanticsIdentifier ?? 'breadcrumb-entry-${entry.id}',
      label: '${entry.timestamp}, $category, ${entry.title}',
      container: true,
      explicitChildNodes: true,
      child: Container(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: colors.borderSubtle)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ZylvaniInteractiveSurface(
              onTap: hasDetails
                  ? () => setState(() => _expanded = !_expanded)
                  : null,
              restingColor: Colors.transparent,
              hoverColor: colors.hoverOverlay,
              restingBorderColor: Colors.transparent,
              semanticLabel: '${entry.title} at ${entry.timestamp}',
              padding: const EdgeInsets.symmetric(
                horizontal: ZylvaniPrimitiveSpace.s2,
                vertical: ZylvaniPrimitiveSpace.s1,
              ),
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      entry.timestamp,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: type.mono.copyWith(
                        fontSize: 11,
                        color: colors.textSubtle,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: ZylvaniPrimitiveSpace.s2),
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: widget.nodeColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(
                          ZylvaniPrimitiveRadius.xs,
                        ),
                      ),
                      child: Text(
                        category,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: type.mono.copyWith(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: widget.nodeColor,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: ZylvaniPrimitiveSpace.s2),
                  Expanded(
                    child: Text(
                      entry.title,
                      style: type.body.copyWith(
                        fontSize: 12,
                        color: colors.text,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (hasDetails)
                    Icon(
                      _expanded
                          ? Icons.expand_more_rounded
                          : Icons.chevron_right_rounded,
                      size: 15,
                      color: colors.textMuted,
                    ),
                ],
              ),
            ),
            if (_expanded && hasDetails)
              Container(
                color: colors.raised,
                padding: const EdgeInsets.fromLTRB(
                  ZylvaniPrimitiveSpace.s3,
                  ZylvaniPrimitiveSpace.s1,
                  ZylvaniPrimitiveSpace.s3,
                  ZylvaniPrimitiveSpace.s2,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (entry.description != null &&
                        entry.description!.isNotEmpty)
                      Text(
                        entry.description!,
                        style: type.mono.copyWith(
                          fontSize: 11,
                          color: colors.textMuted,
                        ),
                      ),
                    if (entry.metadataTags.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          for (final tag in entry.metadataTags)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: colors.surface,
                                borderRadius: BorderRadius.circular(
                                  ZylvaniPrimitiveRadius.xs,
                                ),
                                border: Border.all(color: colors.border),
                              ),
                              child: Text(
                                tag,
                                style: type.mono.copyWith(
                                  fontSize: 10,
                                  color: colors.textMuted,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
