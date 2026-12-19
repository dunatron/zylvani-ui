import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../badges/app_avatar.dart';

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
    this.semanticsIdentifier,
  });

  final List<AppTimelineEntry> entries;
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < entries.length; i++)
            _TimelineRow(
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
                        Text(
                          entry.timestamp,
                          style: type.caption.copyWith(
                            color: colors.textSubtle,
                            fontFeatures: const [FontFeature.tabularFigures()],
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
