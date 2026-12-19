import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';

/// Caption under the scope bar when some series or projects are missing.
///
/// Anatomy: 14 px info icon + [message] in [ZylvaniColors.fgSubtle] caption,
/// then an [accentFg] inline link (default `Which?`).
class PartialDataCaption extends StatelessWidget {
  const PartialDataCaption({
    super.key,
    required this.message,
    this.linkLabel = 'Which?',
    this.onLink,
  });

  static const double _iconSize = 14;

  final String message;

  /// Inline link after the message (default `Which?`).
  final String linkLabel;

  final VoidCallback? onLink;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final typography = context.zylvaniTypography;
    final caption = typography.caption.copyWith(color: colors.fgSubtle);
    final linkStyle = typography.caption.copyWith(color: colors.accentFg);

    final hasLink = linkLabel.isNotEmpty && onLink != null;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(
          AppIcons.infoOutline,
          size: _iconSize,
          color: colors.fgSubtle,
        ),
        SizedBox(width: spacing.s2),
        Flexible(
          child: Text.rich(
            TextSpan(
              style: caption,
              children: [
                TextSpan(text: message),
                if (hasLink) ...[
                  const TextSpan(text: ' · '),
                  WidgetSpan(
                    alignment: PlaceholderAlignment.baseline,
                    baseline: TextBaseline.alphabetic,
                    child: MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        onTap: onLink,
                        child: Text(linkLabel, style: linkStyle),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
