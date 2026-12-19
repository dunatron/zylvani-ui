import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_typography.dart';
import 'copy_icon_button.dart';

class CopyableText extends StatelessWidget {
  const CopyableText(
    this.text, {
    super.key,
    this.displayText,
    this.mono = true,
    this.maxLines = 1,
    this.copyTooltip = 'Copy',
    this.successMessage = 'Copied',
  });

  final String text;
  final String? displayText;
  final bool mono;
  final int maxLines;
  final String copyTooltip;
  final String successMessage;

  @override
  Widget build(BuildContext context) {
    final typography = context.zylvaniTypography;
    final style = mono ? typography.monoSm : typography.body;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            displayText ?? text,
            style: style,
            maxLines: maxLines,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        CopyIconButton(
          text: text,
          tooltip: copyTooltip,
          successMessage: successMessage,
        ),
      ],
    );
  }
}
