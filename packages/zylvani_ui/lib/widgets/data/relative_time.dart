import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../overlays/app_tooltip.dart';

class RelativeTime extends StatelessWidget {
  const RelativeTime(this.dateTime, {super.key, this.now, this.style});

  final DateTime dateTime;

  /// Clock for the relative label. Defaults to [DateTime.now].
  ///
  /// Pass a fixed instant for fixtures so the label does not change between
  /// frames.
  final DateTime? now;
  final TextStyle? style;

  static String format(DateTime dateTime, {DateTime? now}) {
    final n = now ?? DateTime.now();
    final diff = n.difference(dateTime);
    if (diff.isNegative || diff.inSeconds < 60) return 'just now';
    if (diff.inMinutes < 60) {
      final minutes = diff.inMinutes;
      return minutes == 1 ? '1 min ago' : '$minutes min ago';
    }
    if (diff.inHours < 24) {
      final hours = diff.inHours;
      final minutes = diff.inMinutes % 60;
      final hr = hours == 1 ? '1 hr' : '$hours hr';
      if (minutes == 0) return '$hr ago';
      final min = minutes == 1 ? '1 min' : '$minutes min';
      return '$hr $min ago';
    }
    if (diff.inDays < 30) {
      final days = diff.inDays;
      return days == 1 ? '1 day ago' : '$days days ago';
    }
    if (diff.inDays < 365) {
      final months = (diff.inDays / 30).floor();
      return months == 1 ? '1 month ago' : '$months months ago';
    }
    final years = (diff.inDays / 365).floor();
    return years == 1 ? '1 year ago' : '$years years ago';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final typography = context.zylvaniTypography;
    return AppTooltip(
      message: dateTime.toUtc().toIso8601String(),
      child: Text(
        format(dateTime, now: now),
        style: style ?? typography.labelSm.copyWith(color: colors.fgMuted),
      ),
    );
  }
}
