import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../branding/ai_mark.dart';
import '../overlays/key_cap.dart';

/// Follow-up field. Sparkle, the prompt, and a return-key chip.
///
/// Pass [child] for a real text field. With no child, the hint is static.
class AiPromptField extends StatelessWidget {
  const AiPromptField({
    super.key,
    this.hint = 'Ask a follow-up…',
    this.child,
    this.trailing,
  });

  final String hint;
  final Widget? child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: radii.mdAll,
        border: Border.all(color: colors.borderStrong),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
        child: Row(
          children: [
            AiMark(size: 14, color: colors.ai),
            const SizedBox(width: 8),
            Expanded(
              child:
                  child ??
                  Text(
                    hint,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.zylvaniTypography.body.copyWith(
                      color: colors.fgSubtle,
                    ),
                  ),
            ),
            const SizedBox(width: 8),
            trailing ?? KeyCap.enter(),
          ],
        ),
      ),
    );
  }
}
