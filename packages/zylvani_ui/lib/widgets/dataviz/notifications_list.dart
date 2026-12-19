import 'package:flutter/material.dart';

import '../../theme/zylvani_tokens.dart';

enum NotificationKind { issue, alert, billing, team, ai }

class ZylvaniNotification {
  const ZylvaniNotification({
    required this.title,
    required this.detail,
    required this.time,
    required this.day,
    this.id,
    this.kind = NotificationKind.issue,
    this.unread = false,
    this.failed = false,
    this.actionLabel,
  });

  /// Stable delivery id when the row maps to a server notification.
  final String? id;

  /// Delivery failed. Shown as a danger "Failed" badge, independent of read
  /// state, with [actionLabel] (e.g. Retry) wired to [NotificationsList.onAction].
  final bool failed;
  final String? actionLabel;

  final String title;
  final String detail;
  final String time;

  /// Group label, e.g. "Today", "Yesterday".
  final String day;
  final NotificationKind kind;
  final bool unread;
}

/// Grouped-by-day notifications. Unread rows are tinted with a dot. Row min
/// height 64. Use [showZylvaniNotificationsSheet] for the adaptive container.
class NotificationsList extends StatelessWidget {
  const NotificationsList({
    super.key,
    required this.items,
    this.loading = false,
    this.onOpen,
    this.onMarkAllRead,
    this.onOpenSettings,
    this.onAction,
  });

  final ValueChanged<ZylvaniNotification>? onAction;

  final List<ZylvaniNotification> items;
  final bool loading;
  final ValueChanged<ZylvaniNotification>? onOpen;
  final VoidCallback? onMarkAllRead;
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final c = context.tColors;
    final t = context.tText;
    final header = Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
      child: Row(
        children: [
          Expanded(
            child: Text('Notifications', style: t.title.copyWith(color: c.fg)),
          ),
          if (items.any((n) => n.unread) && onMarkAllRead != null)
            TextButton(
              onPressed: onMarkAllRead,
              child: const Text('Mark all read'),
            ),
        ],
      ),
    );
    if (loading) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          header,
          for (var i = 0; i < 4; i++)
            Container(
              height: 64,
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
              decoration: BoxDecoration(
                color: c.skeletonBase,
                borderRadius: BorderRadius.circular(context.tRadii.sm),
              ),
            ),
        ],
      );
    }
    if (items.isEmpty) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          header,
          Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              children: [
                Icon(Icons.done_all, size: 28, color: c.fgSubtle),
                const SizedBox(height: 8),
                Text(
                  "You’re all caught up",
                  style: t.bodyStrong.copyWith(color: c.fg),
                ),
                if (onOpenSettings != null)
                  TextButton(
                    onPressed: onOpenSettings,
                    child: const Text('Notification settings'),
                  ),
              ],
            ),
          ),
        ],
      );
    }
    final children = <Widget>[header];
    String? day;
    for (final n in items) {
      if (n.day != day) {
        day = n.day;
        children.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(
              n.day,
              style: t.captionStrong.copyWith(color: c.fgMuted),
            ),
          ),
        );
      }
      children.add(_row(context, n));
    }
    return Column(mainAxisSize: MainAxisSize.min, children: children);
  }

  Widget _row(BuildContext context, ZylvaniNotification n) {
    final c = context.tColors;
    final t = context.tText;
    final (icon, fg, bg) = switch (n.kind) {
      NotificationKind.issue => (
        Icons.bug_report_outlined,
        c.dangerFg,
        c.dangerSoft,
      ),
      NotificationKind.alert => (
        Icons.notifications_active_outlined,
        c.warningFg,
        c.warningSoft,
      ),
      NotificationKind.billing => (
        Icons.credit_card_outlined,
        c.fgMuted,
        c.bgMuted,
      ),
      NotificationKind.team => (Icons.group_outlined, c.accentFg, c.accentSoft),
      NotificationKind.ai => (Icons.auto_awesome_outlined, c.aiFg, c.aiSoft),
    };
    return Material(
      color: n.unread
          ? c.accentSoft.withValues(alpha: 0.5)
          : Colors.transparent,
      child: InkWell(
        onTap: onOpen == null ? null : () => onOpen!(n),
        overlayColor: ZylvaniStates.overlay(c),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(context.tRadii.sm),
                  ),
                  child: Icon(icon, size: 16, color: fg),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        n.title,
                        style: (n.unread ? t.bodyStrong : t.body).copyWith(
                          color: c.fg,
                        ),
                      ),
                      Text(
                        n.detail,
                        style: t.caption.copyWith(color: c.fgMuted),
                      ),
                      if (n.failed)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Row(
                            children: [
                              Semantics(
                                label: 'Delivery status: Failed',
                                excludeSemantics: true,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: c.dangerSoft,
                                    border: Border.all(color: c.dangerBorder),
                                    borderRadius: BorderRadius.circular(
                                      context.tRadii.sm,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.close,
                                        size: 12,
                                        color: c.dangerFg,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Failed',
                                        style: t.captionStrong.copyWith(
                                          color: c.dangerFg,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (n.actionLabel != null && onAction != null)
                                TextButton(
                                  onPressed: () => onAction!(n),
                                  child: Text(n.actionLabel!),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(n.time, style: t.caption.copyWith(color: c.fgSubtle)),
                    if (n.unread)
                      Semantics(
                        label: 'Unread',
                        child: Container(
                          margin: const EdgeInsets.only(top: 6),
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: c.accent,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Popover (≥ 900, 400 wide), side sheet (720–899) or bottom sheet (< 720).
Future<void> showZylvaniNotificationsSheet(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  final w = MediaQuery.sizeOf(context).width;
  final c = context.tColors;
  if (w < 720) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.86,
      ),
      builder: (ctx) => SingleChildScrollView(child: builder(ctx)),
    );
  }
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close notifications',
    barrierColor: w < 900 ? c.scrim : Colors.transparent,
    pageBuilder: (ctx, _, _) => Align(
      alignment: w < 900 ? Alignment.centerRight : Alignment.topRight,
      child: Padding(
        padding: w < 900
            ? EdgeInsets.zero
            : const EdgeInsets.fromLTRB(0, 52, 16, 0),
        child: Material(
          color: c.bgRaised,
          elevation: 0,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: c.border),
            borderRadius: BorderRadius.circular(w < 900 ? 0 : ctx.tRadii.md),
          ),
          child: SizedBox(
            width: ZylvaniDataViz.notificationsWidth,
            height: w < 900 ? double.infinity : null,
            child: SingleChildScrollView(child: builder(ctx)),
          ),
        ),
      ),
    ),
  );
}
