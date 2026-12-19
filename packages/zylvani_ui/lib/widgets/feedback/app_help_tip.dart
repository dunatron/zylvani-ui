import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../buttons/app_button.dart';
import '../buttons/app_button_variant.dart';
import '../typography/app_text.dart';
import 'app_dialog.dart';
import 'app_help_content.dart';

/// Compact info icon that shows a short [summary] on hover and the full
/// [message] in a scrollable dialog on tap.
class AppHelpTip extends StatelessWidget {
  const AppHelpTip({
    super.key,
    required this.message,
    this.title,
    this.summary,
  });

  factory AppHelpTip.fromContent(AppHelpContent content) {
    return AppHelpTip(
      message: content.body,
      title: content.title,
      summary: content.summary,
    );
  }

  final String message;
  final String? title;
  final String? summary;

  static const Duration waitDuration = Duration(milliseconds: 200);
  static const Duration showDuration = Duration(seconds: 12);
  static const double maxTooltipWidth = 320;
  static const double dialogMaxWidth = 560;

  String get _tooltip {
    final short = summary?.trim();
    if (short != null && short.isNotEmpty) return short;
    return _firstSentence(message);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    return Tooltip(
      message: _tooltip,
      waitDuration: waitDuration,
      showDuration: showDuration,
      preferBelow: true,
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.symmetric(horizontal: 16),
      constraints: const BoxConstraints(maxWidth: maxTooltipWidth),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => _showDialog(context),
        child: Padding(
          padding: const EdgeInsets.only(left: 4),
          child: SizedBox(
            width: 20,
            height: 20,
            child: Center(
              child: Icon(
                AppIcons.infoOutline,
                size: 14,
                color: colors.fgSubtle,
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showDialog(BuildContext context) {
    showAppDialog<void>(
      context: context,
      title: title ?? 'About this metric',
      maxWidth: dialogMaxWidth,
      body: AppText.body(message),
      actions: [
        Builder(
          builder: (dialogContext) => AppButton(
            label: 'Close',
            variant: AppButtonVariant.ghost,
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
        ),
      ],
    );
  }

  static String _firstSentence(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return trimmed;
    final match = RegExp(r'^[^.!?\n]+[.!?]?').firstMatch(trimmed);
    final sentence = match?.group(0)?.trim();
    if (sentence == null || sentence.isEmpty) {
      return trimmed.length <= 160 ? trimmed : '${trimmed.substring(0, 157)}…';
    }
    return sentence;
  }
}
