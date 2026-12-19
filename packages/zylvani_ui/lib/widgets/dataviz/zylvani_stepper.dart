import 'package:flutter/material.dart';

import '../../theme/zylvani_tokens.dart';
import '_support.dart';

/// Numbered steps for onboarding and multi-step forms. Number 24,
/// connector 32 × 2. Compact shows "Step 2 of 4 · Conditions".
///
/// Compact vs full follows the **pane** unless [axis] is vertical. A
/// 240-wide rail is always compact by pane size; pass [Axis.vertical]
/// so the rail never paints the compact header.
@Deprecated('Use AppStepper instead; will be removed in v1.0.0.')
class ZylvaniStepper extends StatelessWidget {
  const ZylvaniStepper({
    super.key,
    required this.steps,
    required this.current,
    this.errorStep,
    this.axis = Axis.horizontal,
    this.compact,
  });

  final List<String> steps;
  final int current;
  final int? errorStep;

  /// Horizontal (default) uses the pane: compact header below
  /// [ZylvaniBreakpoints.compactMax], numbered row otherwise.
  /// Vertical is a rail and never shows the compact header.
  final Axis axis;

  /// When set, compact vs full follows this instead of the pane.
  /// Use the window width so a padded stacked stepper still matches
  /// [ZylvaniBreakpoints.compactMax].
  final bool? compact;

  @override
  Widget build(BuildContext context) {
    final c = context.tColors;
    final t = context.tText;
    return LayoutBuilder(
      builder: (context, box) {
        if (axis == Axis.horizontal && (compact ?? paneSize(box).isCompact)) {
          return Semantics(
            label: 'Step ${current + 1} of ${steps.length}: ${steps[current]}',
            excludeSemantics: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Step ${current + 1} of ${steps.length} · ${steps[current]}',
                  style: t.label.copyWith(color: c.fg),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: (current + 1) / steps.length,
                    minHeight: 4,
                    color: c.accent,
                    backgroundColor: c.bgEmphasis,
                  ),
                ),
              ],
            ),
          );
        }
        if (axis == Axis.vertical) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < steps.length; i++) ...[
                if (i > 0) const SizedBox(height: 16),
                _StepChip(
                  label: steps[i],
                  index: i,
                  current: current,
                  errorStep: errorStep,
                  expandLabel: true,
                ),
              ],
            ],
          );
        }
        final children = <Widget>[];
        for (var i = 0; i < steps.length; i++) {
          final done = i < current;
          final now = i == current;
          if (i > 0) {
            children.add(
              Container(
                width: 32,
                height: 2,
                margin: const EdgeInsets.symmetric(horizontal: 8),
                color: done || now ? c.accent : c.border,
              ),
            );
          }
          children.add(
            _StepChip(
              label: steps[i],
              index: i,
              current: current,
              errorStep: errorStep,
            ),
          );
        }
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: children),
        );
      },
    );
  }
}

class _StepChip extends StatelessWidget {
  const _StepChip({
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
    final c = context.tColors;
    final t = context.tText;
    final done = index < current;
    final now = index == current;
    final err = index == errorStep;
    final text = Text(
      label,
      style: (now ? t.label : t.body).copyWith(
        color: now ? c.fg : (done ? c.fgMuted : c.fgSubtle),
      ),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done ? c.accent : (now ? c.accentSoft : c.bgMuted),
              border: Border.all(
                color: err
                    ? c.danger
                    : (now ? c.accent : (done ? c.accent : c.border)),
                width: now || err ? 2 : 1,
              ),
            ),
            child: done
                ? Icon(Icons.check, size: 14, color: c.fgOnAccent)
                : Text(
                    '${index + 1}',
                    style: t.captionStrong.copyWith(
                      color: err ? c.dangerFg : (now ? c.accentFg : c.fgMuted),
                    ),
                  ),
          ),
          const SizedBox(width: 8),
          if (expandLabel) Expanded(child: text) else text,
        ],
      ),
    );
  }
}
