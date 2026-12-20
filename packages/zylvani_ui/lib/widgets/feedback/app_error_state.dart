import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/tokens/breakpoints.dart';
import '../../theme/tokens/measure.dart';
import '../buttons/app_button.dart';
import '../buttons/app_button_variant.dart';
import '../buttons/zylvani_interactive_surface.dart';
import '../layout/v_gap.dart';
import '../typography/app_text.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// Canonical Warm Obsidian error state surface with danger icon badge,
/// headline, description, Retry CTA, optional ghost action, and expandable
/// [technicalDetails].
class AppErrorState extends StatefulWidget {
  const AppErrorState({
    super.key,
    required this.title,
    required this.body,
    this.onRetry,
    this.retryLabel = 'Try again',
    this.ghostLabel,
    this.onGhost,
    this.icon = AppIcons.errorOutline,
    this.technicalDetails,
    this.compact = false,
    this.framed = false,
    this.actionSemanticsIdentifier,
    this.ghostActionSemanticsIdentifier,
    this.semanticsIdentifier,
  });

  final String title;

  /// Supporting copy; writers keep it to one sentence (up to 3 lines).
  final String body;

  /// Secondary retry action.
  final VoidCallback? onRetry;
  final String retryLabel;

  final String? ghostLabel;
  final VoidCallback? onGhost;

  final IconData icon;

  /// Optional expandable technical error payload / stack trace summary.
  final String? technicalDetails;

  final bool compact;
  final bool framed;

  /// Walk id for the retry button ([onRetry]).
  final String? actionSemanticsIdentifier;

  final String? ghostActionSemanticsIdentifier;

  /// Container id flows wait on, e.g. issues-error.
  final String? semanticsIdentifier;

  @override
  State<AppErrorState> createState() => _AppErrorStateState();
}

class _AppErrorStateState extends State<AppErrorState> {
  bool _showDetails = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final theme = ZylvaniTheme.of(context);
    final reduceMotion = zylvaniReduceMotionOf(context);
    final duration = reduceMotion ? Duration.zero : ZylvaniPrimitiveMotion.fast;
    final width = MediaQuery.sizeOf(context).width;
    final desktop = width >= ZylvaniBreakpoints.navigationPhoneMax;
    final actionHeight = widget.compact
        ? spacing.controlSm
        : (desktop ? spacing.controlMd : spacing.hitTarget);

    final hasLeadingAction = widget.onRetry != null;
    final actions = <Widget>[
      if (widget.onRetry != null)
        AppButton(
          label: widget.retryLabel,
          onPressed: widget.onRetry,
          variant: AppButtonVariant.secondary,
          size: widget.compact ? AppButtonSize.sm : AppButtonSize.md,
          minHeight: actionHeight,
          semanticsIdentifier: widget.actionSemanticsIdentifier,
        ),
      if (widget.ghostLabel != null)
        Transform.translate(
          offset: Offset(hasLeadingAction ? 0 : -spacing.s4, 0),
          child: AppButton(
            label: widget.ghostLabel!,
            onPressed: widget.onGhost,
            variant: AppButtonVariant.ghost,
            size: widget.compact ? AppButtonSize.sm : AppButtonSize.md,
            minHeight: actionHeight,
            semanticsIdentifier: widget.ghostActionSemanticsIdentifier,
          ),
        ),
    ];

    final badgeSize = widget.compact ? 38.0 : 48.0;
    final iconSize = widget.compact ? 18.0 : 22.0;

    Widget content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: badgeSize,
          height: badgeSize,
          decoration: BoxDecoration(
            color: theme.colors.errorBg,
            borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.md),
            border: Border.all(
              color: theme.colors.error.withValues(alpha: 0.35),
            ),
          ),
          child: Icon(widget.icon, size: iconSize, color: colors.dangerFg),
        ),
        widget.compact ? VGap.md() : VGap.lg(),
        Semantics(
          header: true,
          child: AppText.title(widget.title, textAlign: TextAlign.start),
        ),
        VGap.sm(),
        ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: ZylvaniMeasure.readingWidth,
          ),
          child: AppText.body(
            widget.body,
            color: colors.fgMuted,
            textAlign: TextAlign.start,
            maxLines: widget.compact ? 2 : 3,
            overflow: TextOverflow.visible,
          ),
        ),
        if (widget.technicalDetails != null &&
            widget.technicalDetails!.isNotEmpty) ...[
          VGap.md(),
          Semantics(
            expanded: _showDetails,
            child: ZylvaniInteractiveSurface(
              onTap: () => setState(() => _showDetails = !_showDetails),
              pressScale: 1.0,
              borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.sm),
              restingColor: theme.colors.raised,
              hoverColor: theme.colors.muted,
              restingBorderColor: theme.colors.borderSubtle,
              hoverBorderColor: theme.colors.border,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              semanticLabel: _showDetails
                  ? 'Hide technical details'
                  : 'Show technical details',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedRotation(
                    turns: _showDetails ? 0.25 : 0.0,
                    duration: duration,
                    child: Icon(
                      Icons.chevron_right_rounded,
                      size: 16,
                      color: theme.colors.textMuted,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      _showDetails
                          ? 'Hide technical details'
                          : 'Technical details',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.caption.copyWith(
                        color: theme.colors.textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            duration: duration,
            crossFadeState: _showDetails
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild: const SizedBox.shrink(),
            secondChild: Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colors.bg,
                borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.sm),
                border: Border.all(color: theme.colors.border),
              ),
              child: SelectableText(
                widget.technicalDetails!,
                style: theme.typography.monoSm.copyWith(
                  color: theme.colors.textMuted,
                ),
              ),
            ),
          ),
        ],
        if (actions.isNotEmpty) ...[
          widget.compact ? VGap.md() : VGap.lg(),
          Wrap(
            spacing: spacing.s2,
            runSpacing: spacing.s2,
            alignment: WrapAlignment.start,
            children: actions,
          ),
        ],
      ],
    );

    if (widget.framed) {
      content = Container(
        width: double.infinity,
        padding: EdgeInsets.all(widget.compact ? spacing.s4 : spacing.s6),
        decoration: BoxDecoration(
          color: theme.colors.surface,
          borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.card),
          border: Border.all(color: theme.colors.borderSubtle),
        ),
        child: content,
      );
    } else {
      content = Padding(
        padding: EdgeInsets.symmetric(
          vertical: widget.compact ? spacing.s4 : spacing.s8,
        ),
        child: content,
      );
    }

    return Semantics(
      // Async result: announced when it appears. No alert/status role here,
      // because Flutter rejects a role together with liveRegion.
      container: true,
      liveRegion: true,
      identifier: widget.semanticsIdentifier,
      child: content,
    );
  }
}
