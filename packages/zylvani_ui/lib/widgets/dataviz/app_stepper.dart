import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/keyboard_focus_ring.dart';

/// Step definition for [AppStepper].
class AppStep {
  const AppStep({required this.title, this.subtitle});

  final String title;
  final String? subtitle;
}

/// Horizontal multi-step progress indicator with completed check pills, active
/// tonal pill highlight, upcoming muted steps, optional clickable completed
/// steps, smooth 180ms hover, and `:focus-visible`.
class AppStepper extends StatelessWidget {
  const AppStepper({
    super.key,
    required this.steps,
    required this.currentStep,
    this.onStepTapped,
    this.semanticsIdentifier,
  });

  final List<AppStep> steps;

  /// 0-indexed active step.
  final int currentStep;

  /// Optional callback when a completed step (`index < currentStep`) is tapped.
  final ValueChanged<int>? onStepTapped;
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final colors = ZylvaniTheme.of(context).colors;

    return ZylvaniTestSemantics(
      identifier: semanticsIdentifier,
      label: 'Step ${currentStep + 1} of ${steps.length}',
      container: true,
      explicitChildNodes: true,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < steps.length; i++) ...[
              if (i > 0)
                Container(
                  width: 28,
                  height: 1.5,
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  color: i <= currentStep ? colors.textMuted : colors.border,
                ),
              _StepPill(
                index: i,
                step: steps[i],
                completed: i < currentStep,
                active: i == currentStep,
                onTap: (i < currentStep && onStepTapped != null)
                    ? () => onStepTapped!(i)
                    : null,
                semanticsIdentifier: semanticsIdentifier != null
                    ? '$semanticsIdentifier-step-$i'
                    : null,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StepPill extends StatefulWidget {
  const _StepPill({
    required this.index,
    required this.step,
    required this.completed,
    required this.active,
    required this.onTap,
    this.semanticsIdentifier,
  });

  final int index;
  final AppStep step;
  final bool completed;
  final bool active;
  final VoidCallback? onTap;
  final String? semanticsIdentifier;

  @override
  State<_StepPill> createState() => _StepPillState();
}

class _StepPillState extends State<_StepPill> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final isDark = theme.brightness == Brightness.dark;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final duration =
        reducedMotion ? Duration.zero : const Duration(milliseconds: 180);
    final interactive = widget.onTap != null;

    final activeBg = Color.alphaBlend(
      colors.text.withValues(alpha: isDark ? 0.12 : 0.09),
      colors.surface,
    );
    final hoverBg = colors.text.withValues(alpha: isDark ? 0.06 : 0.05);

    final bg = widget.active
        ? activeBg
        : _hovered && interactive
            ? hoverBg
            : Colors.transparent;

    final circleBg = widget.completed
        ? colors.accent
        : widget.active
            ? colors.text
            : colors.raised;

    final circleFg = widget.completed
        ? colors.accentInk
        : widget.active
            ? colors.bg
            : colors.textMuted;

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier,
      label: widget.step.title,
      selected: widget.active,
      button: interactive,
      child: KeyboardFocusRing(
        radius: BorderRadius.circular(theme.radii.full),
        child: Focus(
          canRequestFocus: interactive,
          onKeyEvent: (_, event) {
            if (interactive &&
                event is KeyDownEvent &&
                (event.logicalKey == LogicalKeyboardKey.enter ||
                    event.logicalKey == LogicalKeyboardKey.space)) {
              widget.onTap!();
              return KeyEventResult.handled;
            }
            return KeyEventResult.ignored;
          },
          child: MouseRegion(
            cursor: interactive
                ? SystemMouseCursors.click
                : SystemMouseCursors.basic,
            onEnter: (_) => setState(() => _hovered = true),
            onExit: (_) => setState(() => _hovered = false),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.onTap,
              child: AnimatedContainer(
                duration: duration,
                curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(theme.radii.full),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedContainer(
                      duration: duration,
                      curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: circleBg,
                      ),
                      alignment: Alignment.center,
                      child: widget.completed
                          ? Icon(
                              Icons.check_rounded,
                              size: 13,
                              color: circleFg,
                            )
                          : Text(
                              '${widget.index + 1}',
                              style: type.caption.copyWith(
                                color: circleFg,
                                fontWeight: FontWeight.w500,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.step.title,
                          style: type.labelSm.copyWith(
                            color: widget.active || widget.completed
                                ? colors.text
                                : colors.textMuted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (widget.step.subtitle != null)
                          Text(
                            widget.step.subtitle!,
                            style: type.caption.copyWith(
                              color: colors.textSubtle,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
