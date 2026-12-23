import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/tokens/breakpoints.dart';
import '../../theme/tokens/measure.dart';

/// Numbered onboarding / multi-step form progress.
///
/// States use [ZylvaniColors.fg] / [ZylvaniColors.fgMuted] /
/// [ZylvaniColors.fgSubtle] / [ZylvaniColors.dangerFg] — never accent fills
/// (unlike [ZylvaniStepper]). Below [ZylvaniBreakpoints.navigationPhoneMax]
/// the compact line is `Step N of M · label`.
class FormStepper extends StatelessWidget {
  const FormStepper({
    super.key,
    required this.steps,
    required this.current,
    this.errorStep,
    this.axis = Axis.vertical,
    this.compact,
    this.forcedStates,
  });

  final List<String> steps;

  /// Zero-based index of the current step.
  final int current;

  /// Zero-based index of a step that failed validation, if any.
  final int? errorStep;

  /// Vertical rail (onboarding) or horizontal numbered row.
  /// Compact phone chrome ignores this and always shows the caption line.
  final Axis axis;

  /// When set, compact vs full follows this instead of the window width.
  final bool? compact;

  /// Catalogue-only: [WidgetState.error] marks the current step as error;
  /// [WidgetState.disabled] mutes the whole stepper.
  final Set<WidgetState>? forcedStates;

  static const double _markerSize = 20;

  @override
  Widget build(BuildContext context) {
    assert(steps.isNotEmpty, 'FormStepper requires at least one step');
    final phone =
        MediaQuery.sizeOf(context).width < ZylvaniBreakpoints.navigationPhoneMax;
    final useCompact = compact ?? phone;
    final forced = forcedStates ?? const <WidgetState>{};
    final disabled = forced.contains(WidgetState.disabled);
    final effectiveError = forced.contains(WidgetState.error)
        ? current
        : errorStep;

    final clamped = current.clamp(0, steps.length - 1);
    if (useCompact) {
      return _CompactHeader(
        index: clamped,
        total: steps.length,
        label: steps[clamped],
        disabled: disabled,
        hasError: effectiveError == clamped,
      );
    }

    if (axis == Axis.vertical) {
      return Opacity(
        opacity: disabled ? 0.56 : 1,
        child: IgnorePointer(
          ignoring: disabled,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < steps.length; i++) ...[
                if (i > 0) const SizedBox(height: ZylvaniSpace.xs),
                _StepRow(
                  label: steps[i],
                  index: i,
                  current: clamped,
                  errorStep: effectiveError,
                  expandLabel: true,
                ),
              ],
            ],
          ),
        ),
      );
    }

    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final children = <Widget>[];
    for (var i = 0; i < steps.length; i++) {
      final done = i < clamped;
      final now = i == clamped;
      if (i > 0) {
        children.add(
          Container(
            width: ZylvaniSpace.xl,
            height: 2,
            margin: EdgeInsets.symmetric(horizontal: spacing.s2),
            color: done || now ? colors.fgMuted : colors.border,
          ),
        );
      }
      children.add(
        _StepRow(
          label: steps[i],
          index: i,
          current: clamped,
          errorStep: effectiveError,
        ),
      );
    }

    return Opacity(
      opacity: disabled ? 0.56 : 1,
      child: IgnorePointer(
        ignoring: disabled,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: children),
        ),
      ),
    );
  }
}

class _CompactHeader extends StatelessWidget {
  const _CompactHeader({
    required this.index,
    required this.total,
    required this.label,
    required this.disabled,
    required this.hasError,
  });

  final int index;
  final int total;
  final String label;
  final bool disabled;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final typography = context.zylvaniTypography;
    final color = disabled
        ? colors.fgDisabled
        : (hasError ? colors.dangerFg : colors.fgMuted);
    final text = 'Step ${index + 1} of $total · $label';
    return Semantics(
      label: text,
      excludeSemantics: true,
      child: Text(
        text,
        style: typography.caption.copyWith(color: color),
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.label,
    required this.index,
    required this.current,
    this.errorStep,
    this.expandLabel = false,
  });

  final String label;
  final int index;
  final int current;
  final int? errorStep;
  final bool expandLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final typography = context.zylvaniTypography;
    final done = index < current;
    final now = index == current;
    final err = index == errorStep;

    final Color tone;
    if (err) {
      tone = colors.dangerFg;
    } else if (now) {
      tone = colors.fg;
    } else if (done) {
      tone = colors.fgMuted;
    } else {
      tone = colors.fgSubtle;
    }

    final text = Text(
      label,
      style: (now ? typography.label : typography.body).copyWith(color: tone),
    );

    return Semantics(
      label:
          '$label, ${done
              ? 'done'
              : now
              ? 'current step'
              : 'upcoming'}${err ? ', has an error' : ''}',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: expandLabel ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: FormStepper._markerSize,
            height: FormStepper._markerSize,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.transparent,
              border: Border.all(
                color: err
                    ? colors.dangerFg
                    : (now
                          ? colors.fg
                          : (done ? colors.fgMuted : colors.borderStrong)),
                width: now || err ? 2 : 1,
              ),
            ),
            child: done && !err
                ? Icon(AppIcons.check, size: 12, color: colors.fgMuted)
                : Text(
                    '${index + 1}',
                    style: typography.captionStrong.copyWith(
                      color: tone,
                      fontSize: 11,
                    ),
                  ),
          ),
          const SizedBox(width: ZylvaniSpace.xs),
          if (expandLabel) Expanded(child: text) else text,
        ],
      ),
    );
  }
}
