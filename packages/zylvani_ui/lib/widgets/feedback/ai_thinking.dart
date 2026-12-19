import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/zylvani_tokens.dart';
import '../branding/blade_loader.dart';

/// Blade loader plus the two AI wash bars used while a reply is forming.
class AiThinking extends StatefulWidget {
  const AiThinking({
    super.key,
    this.label = 'Reading events…',
    this.hint,
  });

  final String label;

  /// Shown beside the label in the catalogue. Omitted on a live reply.
  final String? hint;

  @override
  State<AiThinking> createState() => _AiThinkingState();
}

class _AiThinkingState extends State<AiThinking>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = context.zylvaniMotion.shimmerPeriod == Duration.zero;
    if (reduced) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final reduced = context.zylvaniMotion.shimmerPeriod == Duration.zero;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const BladeLoader(size: 18),
            const SizedBox(width: 8),
            Text(
              widget.label,
              style: context.zylvaniTypography.label.copyWith(
                color: colors.fg,
              ),
            ),
            if (widget.hint != null) ...[
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  widget.hint!,
                  style: context.zylvaniTypography.caption.copyWith(
                    color: colors.fgSubtle,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        _Bar(widthFactor: 0.8, motion: _controller, reduced: reduced),
        const SizedBox(height: 8),
        _Bar(widthFactor: 0.56, motion: _controller, reduced: reduced),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.widthFactor,
    required this.motion,
    required this.reduced,
  });

  final double widthFactor;
  final Animation<double> motion;
  final bool reduced;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    return FractionallySizedBox(
      widthFactor: widthFactor,
      alignment: Alignment.centerLeft,
      child: ClipRRect(
        borderRadius: radii.fullAll,
        child: SizedBox(
          height: 10,
          child: reduced
              ? ColoredBox(color: colors.aiSoft)
              : AnimatedBuilder(
                  animation: motion,
                  builder: (context, _) {
                    final t = motion.value;
                    return DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment(-1.4 + t * 2.8, 0),
                          end: Alignment(-0.2 + t * 2.8, 0),
                          colors: [
                            colors.aiSoft,
                            colors.aiBorder,
                            colors.aiSoft,
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
