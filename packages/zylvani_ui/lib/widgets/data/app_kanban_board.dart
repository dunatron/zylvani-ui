import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../buttons/zylvani_interactive_surface.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// Card model rendered inside an [AppKanbanLane].
@immutable
class AppKanbanCard<T> {
  const AppKanbanCard({
    required this.id,
    required this.title,
    required this.data,
    this.subtitle,
    this.badge,
    this.assignee,
  });

  final String id;
  final String title;
  final T data;
  final String? subtitle;
  final String? badge;
  final String? assignee;
}

/// Lane (column) model for [AppKanbanBoard].
@immutable
class AppKanbanLane<T> {
  const AppKanbanLane({
    required this.id,
    required this.title,
    required this.cards,
    this.wipLimit,
    this.accentColor,
  });

  final String id;
  final String title;
  final List<AppKanbanCard<T>> cards;
  final int? wipLimit;
  final Color? accentColor;
}

/// Payload passed when a card is dragged across lanes.
@immutable
class _KanbanDragPayload<T> {
  const _KanbanDragPayload({required this.card, required this.fromLaneId});

  final AppKanbanCard<T> card;
  final String fromLaneId;
}

/// Callback signature invoked when a card moves from one lane to another.
typedef AppKanbanMoveCallback<T> =
    void Function(AppKanbanCard<T> card, String fromLaneId, String toLaneId);

/// Horizontal scrollable multi-lane Kanban board with count pills, WIP limit
/// warnings, drag-and-drop card moves across lanes with drop-zone highlight,
/// optional per-lane "+ Add" action, and keyboard move-to-next-lane support.
class AppKanbanBoard<T> extends StatelessWidget {
  const AppKanbanBoard({
    super.key,
    required this.lanes,
    this.onCardMoved,
    this.onCardTap,
    this.onAddCard,
    this.cardBuilder,
    this.laneWidth = 280,
    this.minLaneHeight = 260,
    this.semanticsIdentifier,
  });

  final List<AppKanbanLane<T>> lanes;
  final AppKanbanMoveCallback<T>? onCardMoved;
  final ValueChanged<AppKanbanCard<T>>? onCardTap;
  final ValueChanged<String>? onAddCard;
  final Widget Function(BuildContext context, AppKanbanCard<T> card)?
  cardBuilder;
  final double laneWidth;
  final double minLaneHeight;
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final duration = zylvaniReduceMotionOf(context)
        ? Duration.zero
        : ZylvaniPrimitiveMotion.fast;

    return ZylvaniTestSemantics(
      identifier: semanticsIdentifier ?? 'app-kanban-board',
      label: 'Kanban board with ${lanes.length} lanes',
      container: true,
      explicitChildNodes: true,
      child: RepaintBoundary(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (
                int laneIndex = 0;
                laneIndex < lanes.length;
                laneIndex++
              ) ...[
                if (laneIndex > 0)
                  const SizedBox(width: ZylvaniPrimitiveSpace.s4),
                _buildLane(
                  context: context,
                  lane: lanes[laneIndex],
                  laneIndex: laneIndex,
                  colors: colors,
                  type: type,
                  duration: duration,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLane({
    required BuildContext context,
    required AppKanbanLane<T> lane,
    required int laneIndex,
    required ZylvaniSemanticColors colors,
    required ZylvaniTypography type,
    required Duration duration,
  }) {
    final overWip = lane.wipLimit != null && lane.cards.length > lane.wipLimit!;
    final nextLaneId = laneIndex + 1 < lanes.length
        ? lanes[laneIndex + 1].id
        : null;

    return DragTarget<_KanbanDragPayload<T>>(
      onWillAcceptWithDetails: (details) =>
          onCardMoved != null && details.data.fromLaneId != lane.id,
      onAcceptWithDetails: (details) {
        onCardMoved?.call(details.data.card, details.data.fromLaneId, lane.id);
      },
      builder: (context, candidateData, rejectedData) {
        final isTargeted = candidateData.isNotEmpty;
        return AnimatedContainer(
          duration: duration,
          curve: ZylvaniPrimitiveMotion.emphasizedCurve,
          width: laneWidth,
          constraints: BoxConstraints(minHeight: minLaneHeight),
          padding: const EdgeInsets.all(ZylvaniPrimitiveSpace.s3),
          decoration: BoxDecoration(
            color: isTargeted
                ? colors.accent.withValues(alpha: 0.08)
                : colors.raised,
            borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.lg),
            border: Border.all(
              color: isTargeted
                  ? colors.accent
                  : overWip
                  ? colors.warn.withValues(alpha: 0.6)
                  : colors.borderSubtle,
              width: isTargeted ? 1.5 : 1.0,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Lane header
              Row(
                children: [
                  if (lane.accentColor != null) ...[
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: lane.accentColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Text(
                      lane.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: type.bodyStrong.copyWith(color: colors.text),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: overWip ? colors.warnBg : colors.surface,
                      borderRadius: BorderRadius.circular(
                        ZylvaniPrimitiveRadius.pill,
                      ),
                      border: Border.all(
                        color: overWip
                            ? colors.warn.withValues(alpha: 0.45)
                            : colors.borderSubtle,
                      ),
                    ),
                    child: Text(
                      lane.wipLimit != null
                          ? '${lane.cards.length}/${lane.wipLimit}'
                          : '${lane.cards.length}',
                      style: type.monoSm.copyWith(
                        color: overWip ? colors.warn : colors.textMuted,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
              if (overWip) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      size: 14,
                      color: colors.warn,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        'WIP limit exceeded',
                        style: type.caption.copyWith(color: colors.warn),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: ZylvaniPrimitiveSpace.s3),
              if (lane.cards.isEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: ZylvaniPrimitiveSpace.s6,
                    horizontal: ZylvaniPrimitiveSpace.s3,
                  ),
                  decoration: BoxDecoration(
                    color: colors.bg.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(
                      ZylvaniPrimitiveRadius.md,
                    ),
                    border: Border.all(color: colors.borderSubtle),
                  ),
                  child: Text(
                    isTargeted ? 'Drop card here' : 'No items',
                    textAlign: TextAlign.center,
                    style: type.caption.copyWith(
                      color: isTargeted ? colors.accent : colors.textSubtle,
                    ),
                  ),
                )
              else
                for (int i = 0; i < lane.cards.length; i++) ...[
                  if (i > 0) const SizedBox(height: ZylvaniPrimitiveSpace.s2),
                  _buildDraggableCard(
                    context: context,
                    card: lane.cards[i],
                    laneId: lane.id,
                    nextLaneId: nextLaneId,
                    colors: colors,
                    type: type,
                  ),
                ],
              if (onAddCard != null) ...[
                const SizedBox(height: ZylvaniPrimitiveSpace.s3),
                ZylvaniInteractiveSurface(
                  semanticsIdentifier: 'kanban-add-${lane.id}',
                  semanticLabel: 'Add item to ${lane.title}',
                  onTap: () => onAddCard!(lane.id),
                  borderRadius: BorderRadius.circular(
                    ZylvaniPrimitiveRadius.md,
                  ),
                  restingColor: Colors.transparent,
                  hoverColor: colors.hoverOverlay,
                  restingBorderColor: colors.borderSubtle,
                  padding: const EdgeInsets.symmetric(
                    horizontal: ZylvaniPrimitiveSpace.s3,
                    vertical: ZylvaniPrimitiveSpace.s2,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.add_rounded,
                        size: 16,
                        color: colors.textMuted,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          'Add card',
                          overflow: TextOverflow.ellipsis,
                          style: type.labelSm.copyWith(color: colors.textMuted),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildDraggableCard({
    required BuildContext context,
    required AppKanbanCard<T> card,
    required String laneId,
    required String? nextLaneId,
    required ZylvaniSemanticColors colors,
    required ZylvaniTypography type,
  }) {
    final content = _buildCardSurface(
      context: context,
      card: card,
      laneId: laneId,
      nextLaneId: nextLaneId,
      colors: colors,
      type: type,
    );

    if (onCardMoved == null) return content;

    return Draggable<_KanbanDragPayload<T>>(
      data: _KanbanDragPayload<T>(card: card, fromLaneId: laneId),
      feedback: Material(
        color: Colors.transparent,
        child: SizedBox(
          width: laneWidth - ZylvaniPrimitiveSpace.s6,
          child: Opacity(opacity: 0.92, child: content),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.35, child: content),
      child: content,
    );
  }

  Widget _buildCardSurface({
    required BuildContext context,
    required AppKanbanCard<T> card,
    required String laneId,
    required String? nextLaneId,
    required ZylvaniSemanticColors colors,
    required ZylvaniTypography type,
  }) {
    return ZylvaniInteractiveSurface(
      semanticsIdentifier: 'kanban-card-${card.id}',
      semanticLabel:
          '${card.title}${card.badge != null ? ', ${card.badge}' : ''}',
      onTap: onCardTap != null ? () => onCardTap!(card) : null,
      borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.md),
      restingColor: colors.surface,
      hoverColor: colors.hoverOverlay,
      restingBorderColor: colors.borderSubtle,
      hoverBorderColor: colors.border,
      padding: const EdgeInsets.all(ZylvaniPrimitiveSpace.s3),
      child: cardBuilder != null
          ? cardBuilder!(context, card)
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        card.title,
                        style: type.bodyStrong.copyWith(color: colors.text),
                      ),
                    ),
                    if (onCardMoved != null && nextLaneId != null)
                      ZylvaniInteractiveSurface(
                        semanticsIdentifier: 'kanban-advance-${card.id}',
                        semanticLabel: 'Move ${card.title} to next lane',
                        onTap: () => onCardMoved!(card, laneId, nextLaneId),
                        borderRadius: BorderRadius.circular(
                          ZylvaniPrimitiveRadius.xs,
                        ),
                        restingColor: Colors.transparent,
                        hoverColor: colors.hoverOverlay,
                        restingBorderColor: Colors.transparent,
                        padding: const EdgeInsets.all(2),
                        child: Icon(
                          Icons.arrow_forward_rounded,
                          size: 14,
                          color: colors.textSubtle,
                        ),
                      ),
                  ],
                ),
                if (card.subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    card.subtitle!,
                    style: type.caption.copyWith(color: colors.textMuted),
                  ),
                ],
                if (card.badge != null || card.assignee != null) ...[
                  const SizedBox(height: ZylvaniPrimitiveSpace.s2),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (card.badge != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: colors.infoBg,
                            borderRadius: BorderRadius.circular(
                              ZylvaniPrimitiveRadius.pill,
                            ),
                          ),
                          child: Text(
                            card.badge!,
                            style: type.labelSm.copyWith(color: colors.info),
                          ),
                        ),
                      if (card.assignee != null)
                        Text(
                          card.assignee!,
                          style: type.caption.copyWith(
                            color: colors.textSubtle,
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
    );
  }
}
