import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../branding/blade_loader.dart';
import 'ai_panel.dart';

/// One line in an investigation's working list.
class AiStep {
  const AiStep({
    required this.label,
    this.done = false,
    this.code,
  });

  final String label;
  final bool done;

  /// Inline source token, shown after [label].
  final String? code;
}

/// Completed steps in success, the current step with the blade loader.
class AiStepList extends StatelessWidget {
  const AiStepList({super.key, required this.steps});

  final List<AiStep> steps;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          if (i > 0) const SizedBox(height: 6),
          _StepRow(step: steps[i]),
        ],
      ],
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.step});

  final AiStep step;

  @override
  Widget build(BuildContext context) {
    final palette = context.zylvaniColors;
    final type = context.zylvaniTypography;
    final color = step.done ? palette.successFg : palette.fgMuted;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (step.done)
          Icon(AppIcons.checkCircleOutline, size: 14, color: color)
        else
          const BladeLoader(size: 16),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            step.label,
            style: type.caption.copyWith(color: color),
          ),
        ),
        if (step.code != null) ...[
          const SizedBox(width: 6),
          AiInlineCode(step.code!),
          Text(
            '…',
            style: type.caption.copyWith(color: color),
          ),
        ],
      ],
    );
  }
}
